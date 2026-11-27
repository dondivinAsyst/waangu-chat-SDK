//
//  ConversationBusinessesViewModel.swift
//  FeatureChat
//
//  The businesses of one conversation, and the requests of that conversation.
//

import Foundation

@MainActor
final class ConversationBusinessesViewModel: ObservableObject {

    let conversationId: String

    @Published private(set) var businesses: [ConversationBusiness] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let useCases: any ConversationBusinessUseCasesProtocol

    init(conversationId: String, useCases: any ConversationBusinessUseCasesProtocol) {
        self.conversationId = conversationId
        self.useCases = useCases
    }

    func load() async {
        isLoading = businesses.isEmpty
        defer { isLoading = false }
        do {
            businesses = try await useCases.businesses(conversationId: conversationId)
            errorMessage = nil
        } catch {
            if businesses.isEmpty { errorMessage = BusinessStrings.message(for: error) }
        }
    }
}
