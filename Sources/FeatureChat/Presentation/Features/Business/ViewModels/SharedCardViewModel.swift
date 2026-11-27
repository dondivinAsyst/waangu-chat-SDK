//
//  SharedCardViewModel.swift
//  FeatureChat
//
//  The card of a shared message, validated by Core before any commerce action is shown.
//

import Foundation

@MainActor
final class SharedCardViewModel: ObservableObject {

    enum State: Equatable {
        case loading
        case ready(SharedCard)
        /// Withdrawn, refused or not found: the message text stays, no action is offered.
        case unavailable
        /// Not found just after the message arrived: the card is normally readable at once, and
        /// within two minutes after a Core incident. Retry is offered, not a final "unavailable".
        case retryLater
        /// A failure that may pass (network, outage): retry is offered.
        case failed(String)
    }

    let conversationId: String
    let codeMessage: String
    /// When the message arrived, if the caller knows it.
    let receivedAt: Date?

    /// How long after receipt a 404 still means "try again later" (contract §4).
    static let retryWindow: TimeInterval = 120

    @Published private(set) var state: State = .loading

    private let sharing: any BusinessSharingUseCasesProtocol
    private let now: () -> Date

    init(conversationId: String, codeMessage: String, receivedAt: Date? = nil,
         sharing: any BusinessSharingUseCasesProtocol, now: @escaping () -> Date = Date.init) {
        self.conversationId = conversationId
        self.codeMessage = codeMessage
        self.receivedAt = receivedAt
        self.sharing = sharing
        self.now = now
    }

    /// `true` while a 404 may still pass: the message arrived less than two minutes ago.
    var isJustReceived: Bool {
        guard let receivedAt else { return false }
        return now().timeIntervalSince(receivedAt) <= Self.retryWindow
    }

    func load() async {
        state = .loading
        do {
            state = .ready(try await sharing.card(conversationId: conversationId, codeMessage: codeMessage))
        } catch let error as BusinessError {
            switch error {
            // A withdrawn or refused share reads the same to the buyer (contract §4, §7).
            case .unavailable where isJustReceived:  state = .retryLater
            case .unavailable, .forbidden, .refused: state = .unavailable
            default:                                 state = .failed(BusinessStrings.message(for: error))
            }
        } catch {
            state = .failed(BusinessStrings.message(for: error))
        }
    }
}
