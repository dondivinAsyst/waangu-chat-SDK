import XCTest
import WaanguCoreKit
@testable import WaanguFeatureChat

/// CoreKit has a `Channel` too.
private typealias Channel = WaanguFeatureChat.Channel

/// A channel's room must not depend on the server answering quickly: it opens on
/// what the channel list already read, and a failed read offers a retry instead of
/// a spinner that never ends.
@MainActor
final class ChannelRoomLoadingTests: XCTestCase {

    private let channelId = "ch-\(UUID().uuidString)"
    private lazy var listed = Channel(
        id: channelId, name: "Listed", conversationId: "conv-\(UUID().uuidString)", subscriberCount: 1)

    // MARK: - Opening on the list's channel

    func test_aChannelTheListRead_opensBeforeTheServerAnswers() async throws {
        let repository = ScriptedChannels(channels: [listed], byId: .waitForRelease)
        let list = makeList(repository)
        await list.load()
        let room = makeRoom(repository, list: list)

        let loading = Task { await room.load() }
        try await waitUntil { room.channel != nil }

        XCTAssertEqual(room.channel?.name, "Listed")
        XCTAssertFalse(room.isLoading, "the spinner is gone while the server is still thinking")
        XCTAssertNil(room.loadError)

        repository.release(with: Channel(
            id: channelId, name: "Fresh", conversationId: listed.conversationId, subscriberCount: 5))
        await loading.value

        XCTAssertEqual(room.channel?.name, "Fresh", "the server's answer replaces the list's copy")
        XCTAssertEqual(room.followerCount, 5)
    }

    func test_aFailedRefresh_keepsTheRoomOpen_withoutAnError() async {
        let repository = ScriptedChannels(channels: [listed], byId: .fail)
        let list = makeList(repository)
        await list.load()
        let room = makeRoom(repository, list: list)

        await room.load()

        XCTAssertEqual(room.channel?.name, "Listed")
        XCTAssertNil(room.loadError)
        XCTAssertNil(room.errorMessage)
    }

    // MARK: - Nothing to open on

    func test_aFailedRead_showsWhy_andRetryOpensTheRoom() async {
        let repository = ScriptedChannels(channels: [], byId: .fail)
        let room = makeRoom(repository, list: makeList(repository))

        await room.load()

        XCTAssertNil(room.channel)
        XCTAssertNotNil(room.loadError, "the room says what went wrong")
        XCTAssertFalse(room.isLoading, "and stops spinning")
        XCTAssertFalse(room.canPost, "nobody is offered a composer for an unknown channel")

        repository.byId = .answer(listed)
        await room.load()

        XCTAssertNil(room.loadError)
        XCTAssertEqual(room.channel?.name, "Listed")
    }

    // MARK: - Helpers

    private func makeList(_ repository: ScriptedChannels) -> ChannelsViewModel {
        ChannelsViewModel(
            useCases: ChannelUseCases(repository: repository),
            discussionUseCases: FakeDiscussionUseCases(),
            conversationRoomUseCases: QuietRoomUseCases(),
            uploadAvatar: NoUpload(),
            translationService: nil
        )
    }

    private func makeRoom(_ repository: ScriptedChannels, list: ChannelsViewModel) -> ChannelRoomViewModel {
        ChannelRoomViewModel(
            channelId: channelId,
            channelUseCases: ChannelUseCases(repository: repository),
            uploadAvatar: NoUpload(),
            roomUseCases: QuietRoomUseCases(),
            messagesUseCases: FakeMessagesUseCases(),
            voiceRecordingViewModel: VoiceRecordingViewModel(opusAudioService: NoAudio(), logger: SilentLogger()),
            discussionUseCases: FakeDiscussionUseCases(),
            postViews: NoViews(),
            translationService: nil,
            channelsViewModel: list
        )
    }

    private func waitUntil(_ condition: @MainActor () -> Bool, file: StaticString = #file, line: UInt = #line) async throws {
        for _ in 0..<200 where !condition() {
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        XCTAssertTrue(condition(), "condition never became true", file: file, line: line)
    }
}

// MARK: - Doubles

private struct ReadFailed: Error {}
private struct NotUsed: Error {}

/// Answers `channel(id:)` as scripted; can hold it until the test releases it.
private final class ScriptedChannels: ChannelRepositoryProtocol, @unchecked Sendable {
    enum ById { case answer(Channel), fail, waitForRelease }

    let channels: [Channel]
    var byId: ById
    private var waiting: CheckedContinuation<Channel, Never>?
    private var released: Channel?

    init(channels: [Channel], byId: ById) {
        self.channels = channels
        self.byId = byId
    }

    func release(with channel: Channel) {
        if let waiting {
            self.waiting = nil
            waiting.resume(returning: channel)
        } else {
            released = channel
        }
    }

    func channel(id: String) async throws -> Channel {
        switch byId {
        case .answer(let channel): return channel
        case .fail: throw ReadFailed()
        case .waitForRelease:
            if let released { return released }
            return await withCheckedContinuation { waiting = $0 }
        }
    }

    func channels(page: Int, size: Int) async throws -> [Channel] { channels }
    func subscribedChannels() async throws -> [Channel] { channels }
    func channel(forConversationId conversationId: String) async throws -> Channel? { nil }
    func create(_ draft: NewChannelDraft) async throws -> Channel { throw NotUsed() }
    func update(channelId: String, name: String?, type: ChannelType?, image: String?,
                description: String?) async throws -> Channel { throw NotUsed() }
    func admins(channelId: String) async throws -> [ChannelAdmin] { [] }
    func addAdmin(channelId: String, userId: String, userName: String) async throws { throw NotUsed() }
    func removeAdmin(channelId: String, userId: String) async throws { throw NotUsed() }
    func subscribe(channelId: String) async throws -> ChannelSubscriptionOutcome { throw NotUsed() }
    func unsubscribe(channelId: String) async throws -> ChannelSubscriptionOutcome { throw NotUsed() }
    func generateInviteLink(channelId: String, expiresIn: Int?, maxUses: Int?) async throws -> ChannelInviteLink { throw NotUsed() }
    func getInviteLink(channelId: String) async throws -> ChannelInviteLink { throw NotUsed() }
    func revokeInviteLink(channelId: String) async throws { throw NotUsed() }
    func joinByCode(inviteCode: String) async throws -> (channel: Channel, wasAlreadySubscribed: Bool) { throw NotUsed() }
}

/// An empty room. Only what loading touches is real; the rest stops the test if used.
private struct QuietRoomUseCases: ConversationRoomUseCasesProtocol, LoadMessagesPageUseCaseProtocol,
    ObserveMessagesUseCaseProtocol, SendMessageUseCaseProtocol, MarkMessagesAsReadUseCaseProtocol {

    func execute(conversationId: String, before cursor: Date?, pageSize: Int) async throws -> ChatRoomPaginationResult {
        ChatRoomPaginationResult(messages: [], allMediaMessages: [], oldestLoadedDate: nil, hasMore: false)
    }
    func execute(conversationId: String) -> AsyncStream<Result<[MessageDataItem], DatabaseError>> {
        AsyncStream { $0.finish() }
    }
    func execute(_ request: SendMessageRequest) async -> String? { nil }
    func execute(messages: [MessageDataItem], conversationId: String) async {}
    func republishRead(message: MessageDataItem, conversationId: String) async {}

    var loadMessagesPage: LoadMessagesPageUseCaseProtocol { self }
    var observeMessages: ObserveMessagesUseCaseProtocol { self }
    var sendMessage: SendMessageUseCaseProtocol { self }
    var markMessagesAsRead: MarkMessagesAsReadUseCaseProtocol { self }

    var observeTyping: ObserveTypingUseCaseProtocol { fatalError("not used") }
    var sendTyping: SendTypingUseCaseProtocol { fatalError("not used") }
    var publishOutgoingMessage: PublishOutgoingMessageUseCaseProtocol { fatalError("not used") }
    var publishDeleteMessage: PublishDeleteMessageUseCaseProtocol { fatalError("not used") }
    var modifyMessage: ModifyMessageUseCaseProtocol { fatalError("not used") }
    var reactToMessage: ReactToMessageUseCaseProtocol { fatalError("not used") }
    var votePoll: VotePollUseCaseProtocol { fatalError("not used") }
    var flagMessage: FlagMessageUseCaseProtocol { fatalError("not used") }
    var reportMessage: ReportMessageUseCaseProtocol { fatalError("not used") }
    var forwardMessages: ForwardMessagesUseCaseProtocol { fatalError("not used") }
    var markVoicePlayed: MarkVoicePlayedUseCaseProtocol { fatalError("not used") }
    var publishLiveLocation: PublishLiveLocationUseCaseProtocol { fatalError("not used") }
    var session: ChatRoomSessionUseCaseProtocol { fatalError("not used") }
    func observeRealtimeConnectionState() -> AsyncStream<RealtimeConnectionState> { fatalError("not used") }
    func realtimeConnectionState() async -> RealtimeConnectionState { fatalError("not used") }
    func isInboxSubscribed() async -> Bool { fatalError("not used") }
    func subscriptionDiagnostics() async -> [RealtimeSubscriptionDiagnostic] { fatalError("not used") }
    func outboxDiagnostics() async throws -> ChatOutboxSnapshot { fatalError("not used") }
}

private struct NoUpload: UploadProfilePhotoUseCaseProtocol {
    func execute(imageData: Data) async -> Result<String, AppError> { fatalError("not used") }
}

private struct NoViews: ChannelPostViewCounting {
    func viewCounts(conversationId: String) async -> [String: Int] { [:] }
}

private struct NoAudio: OpusAudioServiceProtocol {
    func startRecording() async throws -> AsyncStream<AudioLevel> { throw NotUsed() }
    func pauseRecording() async throws { throw NotUsed() }
    func resumeRecording() async throws { throw NotUsed() }
    func stopRecording() async throws -> VoiceRecordingResult { throw NotUsed() }
    func cancelRecording() async throws {}
    var isRecording: Bool { get async { false } }
    var recordingDuration: TimeInterval { get async { 0 } }
    func playVoiceMessage(at url: URL) async throws { throw NotUsed() }
    func pausePlayback() async throws {}
    func stopPlayback() async throws {}
    var isPlaying: Bool { get async { false } }
    var playbackTime: TimeInterval { get async { 0 } }
    var playbackDuration: TimeInterval { get async { 0 } }
    func convertToOpus(fileAt url: URL) async throws -> URL { throw NotUsed() }
    func convertFromOpus(fileAt url: URL) async throws -> URL { throw NotUsed() }
    func deleteAudioFile(at url: URL) async throws {}
    func cleanupTemporaryFiles() async {}
}
