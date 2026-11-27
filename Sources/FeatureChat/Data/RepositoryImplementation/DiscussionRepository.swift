import Foundation
import WaanguCoreKit

class DiscussionRepository: DiscussionRepositoryProtocol {

    private let localDataSource: LocalDiscussionDataSourceProtocol
    private let remoteConversationSyncDataSource: RemoteConversationSyncDataSourceProtocol
    private let database: any DatabaseRepositoryProtocol
    private let syncCursorStore: SyncCursorStore
    private let fieldCrypto: any FieldEncryptionServiceProtocol
    private let chatActionsDataSource: LocalChatActionsDataSourceProtocol

    /// Bloc 8, §39 — les échecs de synchronisation laissent une trace, y
    /// compris en RELEASE où les `print` disparaissaient.
    private let telemetry: any SyncTelemetryEmitting

    /// Nom de flux pour la télémétrie.
    private static let conversationsStream = "chat_conversations"
    /// Sync contract: `nextSince` is the server time before the first page,
    /// minus 5 seconds. Used only when the server sends no readable position.
    private static let nextSinceMargin: TimeInterval = 5

    /// A server string that carries something: `nil` and `""` both mean absent.
    private static func nonEmpty(_ value: String?) -> String? {
        guard let value, !value.isEmpty else { return nil }
        return value
    }

    /// Bloc 8, §33 — un appareil révoqué ne synchronise pas.
    private let revocationGuard: any DeviceRevocationChecking

    /// Identité de cet appareil, pour interroger le garde.
    private let deviceInfoProvider: any DeviceInfoProvidingProtocol

    init(
        localDataSource: LocalDiscussionDataSourceProtocol,
        remoteConversationSyncDataSource: RemoteConversationSyncDataSourceProtocol,
        database: any DatabaseRepositoryProtocol,
        syncCursorStore: SyncCursorStore,
        fieldCrypto: any FieldEncryptionServiceProtocol,
        chatActionsDataSource: LocalChatActionsDataSourceProtocol,
        // Défaut muet plutôt qu'optionnel : un appelant qui doit écrire
        // `telemetry?.emit(...)` finit par en oublier un.
        telemetry: any SyncTelemetryEmitting = NoOpSyncTelemetry(),
        revocationGuard: any DeviceRevocationChecking = AllowAllDeviceRevocation(),
        deviceInfoProvider: any DeviceInfoProvidingProtocol
    ) {
        self.localDataSource = localDataSource
        self.remoteConversationSyncDataSource = remoteConversationSyncDataSource
        self.database = database
        self.syncCursorStore = syncCursorStore
        self.fieldCrypto = fieldCrypto
        self.chatActionsDataSource = chatActionsDataSource
        self.telemetry = telemetry
        self.revocationGuard = revocationGuard
        self.deviceInfoProvider = deviceInfoProvider
    }

    func fetchDiscussions() async throws -> [DiscussionChatItem] {
        try await localDataSource.fetchDiscussions()
    }

    func deduplicateConversationsIfNeeded() async {
        await ConversationDeduplicationService(database: database).runIfNeeded()
    }

    func getDiscussionById(conversationId: String) async throws -> DiscussionChatItem? {
        let discussions = try await localDataSource.fetchDiscussions()
        return discussions.first { $0.conversationId == conversationId }
    }

    func saveDiscussion(_ discussion: DiscussionChatItem) async throws {
        try await localDataSource.saveDiscussion(discussion)
    }

    /// Saves the setting here, then sends to the server what changed in the
    /// user's own state (sync contract: pin, archive and mute are server
    /// states, they follow the account from one device to another).
    ///
    /// The local write comes first, so the screen answers at once. A write the
    /// server does not take is logged and left: the next conversations sync
    /// brings the server's state back, and the row returns to it.
    ///
    /// The disappearing-messages timer is the exception: it belongs to the
    /// conversation, not to this user, and the server can refuse it (a group
    /// member who is not an admin gets 403). It is sent first, and a refusal
    /// is thrown before anything is saved here, so the screen says so and the
    /// setting does not claim a timer the others do not have.
    func updateDiscussionSetting(_ discussion: DiscussionChatItem) async throws {
        let before = try? await database.fetchOne(ConversationModel.self, id: discussion.conversationId)
        let preferenceBefore = await storedPreference(conversationId: discussion.conversationId)

        if let seconds = discussion.setting?.ephemeralMessageDuration,
           seconds != (preferenceBefore?.disappearingMessagesSeconds ?? 0) {
            let serverId = await localDataSource.outboundConversationId(for: discussion.conversationId)
            try await remoteConversationSyncDataSource.setDisappearingMessages(conversationId: serverId, seconds: seconds)
        }

        try await localDataSource.updateDiscussionSetting(discussion)

        guard let before, let setting = discussion.setting else { return }
        let changes = Self.stateChanges(
            from: setting,
            pinned: before.isPinned,
            archived: before.isArchived,
            muted: preferenceBefore?.isMuted ?? false,
            muteUntil: preferenceBefore?.mutedUntil
        )
        guard !changes.isEmpty else { return }

        let serverId = await localDataSource.outboundConversationId(for: discussion.conversationId)
        for change in changes {
            do {
                try await remoteConversationSyncDataSource.changeConversationState(conversationId: serverId, change)
            } catch {
                debugLog("state change \(change) for \(serverId) not taken by the server — the next sync restores its state: \(error)",
                         category: "sync")
            }
        }
    }

    /// What a setting changes in the user's state, as server writes.
    ///
    /// Only the fields the setting carries, and only those that differ from
    /// what is stored. A mute already active is sent again when its end date
    /// changes.
    static func stateChanges(
        from setting: UserConversationSetting,
        pinned: Bool,
        archived: Bool,
        muted: Bool,
        muteUntil: Date?
    ) -> [ConversationStateChange] {
        var changes: [ConversationStateChange] = []
        if let isPinned = setting.isPinned, isPinned != pinned {
            changes.append(isPinned ? .pin : .unpin)
        }
        if let isArchived = setting.isArchived, isArchived != archived {
            changes.append(isArchived ? .archive : .unarchive)
        }
        if let isMuted = setting.isMuted {
            if isMuted != muted {
                changes.append(isMuted ? .mute(until: setting.muteEndAt) : .unmute)
            } else if isMuted, let until = setting.muteEndAt, until != muteUntil {
                changes.append(.mute(until: until))
            }
        }
        return changes
    }

    /// The preference row of a conversation, keyed by its local id — the same
    /// lookup as `GRDBChatPreferenceDataSource`.
    private static func preferenceQuery(conversationId: String) -> QuerySpec {
        QuerySpec(
            filter: FilterSpec(
                "target_type == %@ AND target_key == %@",
                .string(PreferenceTargetTypeModel.conversation.rawValue),
                .string(conversationId)
            ),
            limit: 1
        )
    }

    /// The preference row held for a conversation (keyed by local id), if any.
    private func storedPreference(conversationId: String) async -> ChatPreferenceModel? {
        let query = Self.preferenceQuery(conversationId: conversationId)
        return try? await database.fetch(ChatPreferenceModel.self, query: query).first
    }

    func fetchMessages(_ conversationId: String) async throws -> [MessageDataItem] {
        try await localDataSource.fetchMessages(conversationId)
    }

    func fetchMessagesWithPagination(
        conversationId: String,
        before cursor: Date?,
        pageSize: Int
    ) async throws -> [MessageDataItem] {
        try await localDataSource.fetchMessagesWithPagination(
            conversationId: conversationId,
            before: cursor,
            pageSize: pageSize
        )
    }

    func deleteDiscussion(conversationId: String) async throws {
        try await localDataSource.deleteDiscussion(conversationId: conversationId)
    }

    func deleteAllDiscussionMessages(conversationId: String) async throws {
        try await localDataSource.deleteAllDiscussionMessages(conversationId: conversationId)
    }

    func clearUnreadCount(conversationId: String) async throws {
        try await localDataSource.clearUnreadCount(conversationId: conversationId)
    }

    func saveDraft(conversationId: String, text: String) async throws {
        try await localDataSource.saveDraft(conversationId: conversationId, text: text)
    }

    func fetchDraft(conversationId: String) async throws -> String? {
        try await localDataSource.fetchDraft(conversationId: conversationId)
    }

    func outboundConversationId(for localConversationId: String) async -> String {
        await localDataSource.outboundConversationId(for: localConversationId)
    }

    func outboundGroupId(for localConversationId: String) async -> String? {
        await localDataSource.outboundGroupId(for: localConversationId)
    }
    
    // MARK: - Sync
    
    func syncConversations(since: Date?, limit: Int) async throws -> ConversationSyncResult {
        // Bloc 8, §33 — REVOKED_DEVICE_CANNOT_SYNC_SENSITIVE_DATA.
        //
        // Avant la première requête, pas après : la révocation doit empêcher la
        // donnée d'arriver, pas seulement son écriture.
        do {
            try await revocationGuard.validateNotRevoked(
                deviceId: deviceInfoProvider.captureDeviceContext().deviceId
            )
        } catch {
            await telemetry.emit(.deviceRevoked(deviceIDHash: ""))
            throw error
        }

        var allConversationIds: [String] = []
        var totalCreated = 0
        var totalUpdated = 0
        var currentSince = since
        // The page cursor of a `hasMore` answer: sent back with the same `since` (contract v4).
        var pageCursor: String?
        var serverTime: Date?
        var hasMore = true
        
        // Keep fetching while hasMore is true (pagination)
        while hasMore {
            let response = try await remoteConversationSyncDataSource.syncConversations(
                since: currentSince,
                limit: limit,
                cursor: pageCursor
            )
            
            guard let data = response.data else {
                throw DiscussionSyncError.noData
            }
            
            // Parse server time (only once)
            // Fractions accepted: the plain formatter refuses `…T10:51:00.123Z` (B52).
            if serverTime == nil, let serverTimeString = data.serverTime.isEmpty ? nil : data.serverTime,
               let parsedServerTime = ISO8601Timestamp.date(from: serverTimeString) {
                serverTime = parsedServerTime
            }
            
            // Échecs de la page courante. Remis à zéro à chaque page : une
            // page entièrement appliquée doit pouvoir avancer le curseur même
            // si une page antérieure a échoué — ce cas ne se produit pas
            // aujourd'hui puisqu'un échec interrompt, mais l'invariant reste
            // vrai si la boucle change.
            var failures: [(String, Error)] = []

            // Bloc 8, §16 et P0-4 — la page s'applique **atomiquement**, et le
            // curseur ne franchit qu'une page entièrement écrite.
            //
            // Une vraie transaction depuis B51 : soit la page entière est
            // écrite, soit rien ne l'est (une erreur annule tout), et les autres
            // tâches ne voient pas une page à moitié appliquée. Un rejeu reste
            // sûr : chaque écriture est un upsert par identité de conversation.
            do {
            try await database.withTransaction {
            // Process conversations in this batch
            for changedConv in data.changedConversations {
                do {
                    // Collect conversation ID for Phase 2
                    allConversationIds.append(changedConv.conversationId)
                    
                    // Does this conversation already exist here, under any of
                    // the identities it can be stored under? Matching on the
                    // primary key alone is what put two rows in the inbox for
                    // one person: a chat started on this device is stored under
                    // a local id and carries the server's id in `serverId`, so
                    // the server's own id never matched anything.
                    if let existingConv = try await existingConversation(for: changedConv) {
                        try await handleUpdatedConversation(changedConv, existing: existingConv)
                        totalUpdated += 1
                    } else {
                        try await handleCreatedConversation(changedConv)
                        totalCreated += 1
                    }
                } catch {
                    // Bloc 8, P0-5/P0-6 — l'échec est **retenu**, pas avalé.
                    //
                    // La version précédente écrivait un `print` et continuait la
                    // boucle ; le curseur avançait ensuite quand même. La
                    // conversation non écrite était donc franchie
                    // définitivement : la synchronisation suivante repartait
                    // après elle. Perte silencieuse en fonctionnement normal,
                    // pas seulement au crash.
                    failures.append((changedConv.conversationId, error))
                }
            }

            // Lever dans la transaction : c'est ce qui l'annule, et ce qui fait
            // rejouer la page au lieu de franchir la conversation non écrite.
            if let first = failures.first {
                throw DiscussionSyncError.pageNotFullyApplied(
                    failedConversationID: first.0,
                    failedCount: failures.count,
                    underlying: first.1
                )
            }
            }
            } catch {
                // §39 — l'échec laisse une trace, y compris en RELEASE où les
                // `print` d'origine disparaissaient.
                await telemetry.emit(
                    .syncFailed(stream: Self.conversationsStream,
                                code: SyncError.malformedPayload(reason: "apply").telemetryCode)
                )
                throw error
            }

            // Sync contract — `removedConversations` (first page of a round).
            // Applied before the cursor below can move: a failure throws, and
            // the round is replayed rather than leaving the conversation behind.
            // Deleting a conversation that is already gone is a no-op, so a
            // replay is safe.
            let removedIds = try await applyRemovedConversations(data.removedConversations ?? [])
            if !removedIds.isEmpty {
                allConversationIds.removeAll { removedIds.contains($0) }
            }

            // Check if there are more pages. The server sends paging inside
            // `data`; the top level is kept as a fallback.
            hasMore = data.hasMore ?? response.hasMore ?? false
            let pageNextCursor = data.nextCursor ?? response.nextCursor
            
            // §16 — le curseur ne franchit que des données réellement écrites.
            //
            // Une page partiellement appliquée n'avance pas le curseur : mieux
            // vaut re-télécharger la page au prochain passage (les écritures
            // sont idempotentes par `conversationId`) que sauter à jamais
            // l'élément perdu.
            if hasMore, let next = pageNextCursor, !next.isEmpty, next != pageCursor {
                // Contract v4: the next page is asked with the same `since` and `cursor = nextCursor`.
                // The position (`nextSinceCursor`) is null until the last page: nothing is saved
                // here, so a failure on a later page replays from the old position.
                pageCursor = next
            } else if let position = Self.nonEmpty(data.nextSince) ?? Self.nonEmpty(data.nextSinceCursor) {
                // Sync contract: the next round sends `since` = the last
                // `nextSince` received. Saved as the position itself, so it is
                // what the next launch reads back; `nextSinceCursor` is only a
                // fallback for a server that does not send `nextSince` yet.
                // Never the phone's clock: without a readable date, the server
                // time of the round's first page minus 5 s, as the contract
                // computes `nextSince`.
                syncCursorStore.saveConversationsCursor(
                    position,
                    syncedThrough: ISO8601Timestamp.date(from: data.nextSince)
                        ?? ISO8601Timestamp.date(from: data.nextSinceCursor)
                        ?? serverTime?.addingTimeInterval(-Self.nextSinceMargin)
                )
                let nextCursor = data.nextSinceCursor ?? position
                if hasMore {
                    // A server that sends a date as the position of a page (before the page cursor):
                    // advance `since`, as before. An opaque position is not "from the start":
                    // restarting from nil would ask page 1 again forever, so paging stops (B53).
                    if let next = ISO8601Timestamp.date(from: nextCursor) {
                        currentSince = next
                        pageCursor = nil
                    } else {
                        debugLog("next page has no page cursor and no date position — paging stops (B53)", category: "sync")
                        hasMore = false
                    }
                } else {
                    hasMore = false
                }
            } else {
                hasMore = false
            }
        }
        
        return ConversationSyncResult(
            createdCount: totalCreated,
            updatedCount: totalUpdated,
            serverTime: serverTime,
            nextCursor: nil, // Already saved in store
            hasMore: false,  // We fetched all pages
            conversationIds: allConversationIds // For Phase 2 message sync
        )
    }
    
    // MARK: - Private Sync Helpers

    /// The locally stored row this server conversation belongs to, if any.
    ///
    /// Three identities have to be tried, because a conversation can be stored
    /// under any of them:
    /// 1. the server id as primary key — a conversation this device learned
    ///    about from the server;
    /// 2. `server_id` — a conversation started here, linked on ACK;
    /// 3. the peer — a conversation started here whose ACK never carried
    ///    `oldConversationId`, so nothing ever linked it.
    ///
    /// Only (3) needs the peer, and only for direct conversations: a group is
    /// keyed by its group id and a broadcast channel by its conversation id, so
    /// neither can be ambiguous — and neither carries a peer to look up.
    /// The local row stored under a server conversation id: as primary key, or
    /// as `server_id` for a conversation started on this device.
    ///
    /// Each lookup is followed through `mergedIntoId`: a duplicate that was
    /// merged away is still listed by the server and still arrives here, and
    /// updating the shell rather than the surviving thread would put this
    /// conversation's activity somewhere the inbox does not look.
    ///
    /// - Parameter followingAlias: false to get the row itself. A delete must
    ///   not follow the alias: the survivor of a merge can be another server
    ///   conversation with the same person, which is still live.
    private func storedConversation(
        serverId: String,
        followingAlias: Bool = true
    ) async -> ConversationModel? {
        let byServerId = QuerySpec(
            filter: FilterSpec("server_id == %@", .string(serverId)),
            limit: 1
        )
        let row: ConversationModel?
        if let byId = try? await database.fetchOne(ConversationModel.self, id: serverId) {
            row = byId
        } else {
            row = try? await database.fetch(ConversationModel.self, query: byServerId).first
        }
        guard let row else { return nil }
        guard followingAlias else { return row }
        return await ConversationAliasResolver.resolved(row, in: database)
    }

    /// `pinnedAt` from the server's `userState` (sync contract).
    ///
    /// Not pinned → no time. Pinned with a readable `pinnedAt` → the server's,
    /// the one every device sorts by. Pinned without one (a server that does not
    /// send it yet) → the time already held, so the order does not jump.
    static func applyPinnedAt(_ state: UserConversationStateDTO?, to conversation: inout ConversationModel) {
        guard let state, state.pinned != nil || state.pinnedAt != nil else { return }
        guard conversation.isPinned else {
            conversation.pinnedAt = nil
            return
        }
        conversation.pinnedAt = ISO8601Timestamp.date(from: state.pinnedAt) ?? conversation.pinnedAt
    }

    /// The server's settings of a conversation that the settings screens read
    /// from the preference row (keyed by the local conversation id). Written
    /// only when something differs; an absent field changes nothing.
    ///
    /// - `muted` / `muteUntil` (sync contract, `userState`): stored as received.
    ///   The server decides when a dated mute ends and then answers
    ///   `muted: false`, so no date is compared here. `muted: true` without
    ///   `muteUntil` is a mute without limit.
    /// - `disappearingMessagesSeconds` (disappearing-messages contract): the
    ///   conversation's timer, shared by every member; 0 = off.
    private func applyServerPreferences(
        _ dto: ChangedConversationDTO,
        conversationId: String
    ) async throws {
        let muted = dto.userState?.muted
        let muteUntil = muted == true ? ISO8601Timestamp.date(from: dto.userState?.muteUntil) : nil
        let disappearing = dto.disappearingMessagesSeconds
        guard muted != nil || disappearing != nil else { return }

        let query = Self.preferenceQuery(conversationId: conversationId)
        let preference = try await database.fetch(ChatPreferenceModel.self, query: query).first
        let isNew = preference == nil
        // No row yet and nothing but defaults to write: the default already says so.
        if isNew, muted != true, (disappearing ?? 0) == 0 { return }
        var row = preference ?? ChatPreferenceModel(conversationId: conversationId)

        var changed = isNew
        if let muted, row.isMuted != muted || row.mutedUntil != muteUntil {
            row.isMuted = muted
            row.mutedUntil = muteUntil
            changed = true
        }
        if let disappearing, row.disappearingMessagesSeconds != disappearing {
            row.disappearingMessagesSeconds = disappearing
            changed = true
        }
        guard changed else { return }
        row.updatedAt = Date()
        try await database.save(row)
    }

    /// Deletes, on this device, the conversations the server says this account
    /// no longer sees (`NO_LONGER_MEMBER` or `DELETED`).
    ///
    /// Goes through `deleteDiscussion`, the same local delete as a delete from
    /// the list, under the local id the row is stored with. The per-conversation
    /// message cursor goes too: if the account is added back, its feed starts
    /// from the beginning again instead of resuming after messages that were
    /// just deleted here.
    ///
    /// - Returns: the server ids that were handled, present locally or not.
    private func applyRemovedConversations(_ removed: [RemovedConversationDTO]) async throws -> Set<String> {
        var handled = Set<String>()
        for entry in removed {
            let serverId = entry.conversationId.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !serverId.isEmpty else { continue }
            handled.insert(serverId)

            guard let stored = await storedConversation(serverId: serverId, followingAlias: false) else { continue }
            try await localDataSource.deleteDiscussion(conversationId: stored.id)
            syncCursorStore.clearMessagesSync(for: serverId)
            debugLog("conversation \(serverId) removed by sync (\(entry.reason ?? "no reason")) — deleted locally",
                     category: "sync")
        }
        return handled
    }

    private func existingConversation(
        for dto: ChangedConversationDTO
    ) async throws -> ConversationModel? {
        // Primary key, `server_id`, each followed through `mergedIntoId`.
        if let stored = await storedConversation(serverId: dto.conversationId) {
            return stored
        }

        guard ConversationTypeMapper.isDirect(dto.conversationType), let peer = dto.peer else { return nil }
        return await DirectConversationLookup.unlinked(
            peerUserId: peer.userId,
            phone: peer.phone,
            in: database
        )
    }

    private func handleCreatedConversation(_ dto: ChangedConversationDTO) async throws {
        let conversationType = ConversationTypeMapper.model(from: dto.conversationType)
        let groupId = conversationType == .group ? dto.conversationId : nil
        
        // Parse lastActivityAt
        // Le backend envoie des fractions de seconde (`…T10:51:00.123Z`), que
        // l'`ISO8601DateFormatter` par défaut refuse : le repli sur `Date()`
        // datait alors chaque conversation de l'heure de la synchronisation (B52).
        let lastActivityAt = ISO8601Timestamp.date(from: dto.lastActivityAt) ?? Date()
        
        // Prepare last message fields if message exists
        var lastMessageText: String? = nil
        var lastMessageType: MessageTypeModel? = nil
        var lastMessageSenderName: String? = nil
        
        if let lastMessageDTO = dto.messages {
            lastMessageText = nil  // Will be set after message is saved
            lastMessageType = MessageModelMapper.mapInboundType(lastMessageDTO.typeMessage)
            lastMessageSenderName = fieldCrypto.encrypt(lastMessageDTO.senderName)
        }
        
        // 1. Create ConversationModel FIRST (before any messages/participants)
        var conversation = ConversationModel(
            id: dto.conversationId,
            serverId: dto.conversationId,
            groupId: groupId,
            type: conversationType,
            title: PeerDisplayName.sanitizedOrNil(
                dto.displayTitle,
                identifiers: [dto.conversationId, dto.peer?.userId ?? ""]
            ),
            avatarURL: dto.displayAvatar,
            lastMessageText: lastMessageText,
            lastMessageType: lastMessageType,
            lastMessageSenderName: lastMessageSenderName,
            lastMessageAt: lastActivityAt,
            unreadCount: dto.userState?.unreadCount ?? 0,
            isPinned: dto.userState?.pinned ?? false,
            isArchived: dto.userState?.archived ?? false,
            createdAt: lastActivityAt,
            updatedAt: Date()
        )
        Self.applyPinnedAt(dto.userState, to: &conversation)

        // ✅ SAVE CONVERSATION FIRST (satisfies foreign key constraint)
        try await database.save(conversation)
        try await applyServerPreferences(dto, conversationId: conversation.id)

        // 2. Create peer participant for DIRECT conversations (now conversation exists)
        if conversationType == .direct, let peer = dto.peer {
            try await createPeerParticipant(
                peer: peer,
                conversationId: dto.conversationId
            )
        }
        
        // 3. Insert last message if exists and update conversation with preview
        if let lastMessageDTO = dto.messages,
           let messageModel = MessageModelMapper.toModel(
               from: lastMessageDTO,
               fieldCrypto: fieldCrypto
           ) {
            var message = messageModel
            message.conversationId = dto.conversationId
            try await database.save(message)
            
            // Now update conversation with last message preview text
            conversation.lastMessageText = fieldCrypto.encryptOptional(MessageModelMapper.buildLastMessagePreview(
                MessageModelMapper.toDomain(message, fieldCrypto: fieldCrypto)
            ))
            try await database.save(conversation)
        }
    }
    
    /// Applies a server conversation onto the row that already represents it.
    ///
    /// `existing.id` is the local identity and every child row keys off it —
    /// which is not always `dto.conversationId`. Writing participants and
    /// messages under the server id instead would orphan them from the thread
    /// they belong to, and leave the thread looking empty.
    private func handleUpdatedConversation(
        _ dto: ChangedConversationDTO,
        existing: ConversationModel
    ) async throws {
        var existingConv = existing
        let localId = existingConv.id
        // Read before anything below touches it — the forward-only guards on
        // `lastMessageAt`/the preview fields compare against what this row
        // already claimed, not against whatever this same sync is about to
        // write into it.
        let previousLastMessageAt = existingConv.lastMessageAt

        // Parse lastActivityAt
        // Le backend envoie des fractions de seconde (`…T10:51:00.123Z`), que
        // l'`ISO8601DateFormatter` par défaut refuse : le repli sur `Date()`
        // datait alors chaque conversation de l'heure de la synchronisation (B52).
        let lastActivityAt = ISO8601Timestamp.date(from: dto.lastActivityAt) ?? Date()

        // Update metadata
        // Sanitized: `displayTitle` carries the peer's account id whenever the
        // server has no name for them, and the inbox falls back to this title.
        let incomingTitle = PeerDisplayName.sanitized(
            dto.displayTitle,
            identifiers: [dto.conversationId, dto.peer?.userId ?? ""]
        )
        // The personal sync names a team-inbox row too only when this account is in the conversation
        // (the merchant account itself): it is then a conversation of this user, kept once.
        if !existingConv.isPersonal {
            existingConv.type = .direct
            existingConv.businessScopeId = nil
            existingConv.businessPeerId = nil
        }
        // A conversation with a business keeps the business's name and logo: the server names it
        // after the merchant account, and the buyer must see only the business.
        if existingConv.type != .business {
            existingConv.title = incomingTitle.isEmpty ? existingConv.title : incomingTitle
            existingConv.avatarURL = dto.displayAvatar ?? existingConv.avatarURL
        }
        // Never overwritten: the row we are updating may be the survivor of a
        // merge, reached by following the alias this sync actually named. Its
        // own server id is the one the outbound path publishes to.
        if existingConv.serverId == nil { existingConv.serverId = dto.conversationId }
        
        // Update last activity — forward only. A resync can report activity
        // older than what real-time sync already caught this device up to (a
        // paginated or stale batch, or a channel this device just posted to
        // itself), and letting it step backward reorders the inbox and rolls
        // the preview back to a message the user has already moved past.
        if previousLastMessageAt == nil || lastActivityAt >= previousLastMessageAt! {
            existingConv.lastMessageAt = lastActivityAt
        }

        // Increment unread count using YOUR logic
        let serverUnread = dto.userState?.unreadCount ?? 0
        if serverUnread > existingConv.unreadCount {
            existingConv.unreadCount += (serverUnread - existingConv.unreadCount)
        }
        
        // Update user state
        existingConv.isPinned = dto.userState?.pinned ?? existingConv.isPinned
        existingConv.isArchived = dto.userState?.archived ?? existingConv.isArchived
        Self.applyPinnedAt(dto.userState, to: &existingConv)
        try await applyServerPreferences(dto, conversationId: localId)

        // Heal a broadcast that was stored as something else. Rows written before
        // `saveDiscussion` learned about channels were retyped `.group` by the
        // first post, which hid them from the channel list *and* from the chats
        // list. The server is the authority on what a conversation is, so when it
        // says BROADCAST, believe it. Deliberately one-way: nothing here retypes
        // a group or a direct chat, whose stored identity is settled locally.
        if ConversationTypeMapper.model(from: dto.conversationType) == .channel,
           existingConv.type != .channel {
            existingConv.type = .channel
        }

        existingConv.updatedAt = Date()
        
        try await database.save(existingConv)
        
        // Update/create peer participant for conversations with a peer (a business one included)
        if existingConv.type.hasPeer, let peer = dto.peer {
            try await createPeerParticipant(
                peer: peer,
                conversationId: localId
            )
        }
        
        // Update last message if provided
        if let lastMessageDTO = dto.messages,
           let messageModel = MessageModelMapper.toModel(
               from: lastMessageDTO,
               fieldCrypto: fieldCrypto
           ) {
            var message = messageModel
            message.conversationId = localId
            
            // Check if message already exists
            if let storedMessage = try? await database.fetchOne(
                MessageModel.self,
                id: message.id
            ) {
                // Update existing message
                message.deliveryStatus = storedMessage.deliveryStatus
                message.createdAt = storedMessage.createdAt
            }
            
            try await database.save(message)

            // Update conversation last message preview — same forward-only
            // guard as `lastMessageAt` above: this DTO's message can be older
            // than the one already reflected in the preview, and the message
            // row itself is still worth persisting either way.
            if previousLastMessageAt == nil || message.timestamp >= previousLastMessageAt! {
                existingConv.lastMessageText = fieldCrypto.encryptOptional(MessageModelMapper.buildLastMessagePreview(
                    MessageModelMapper.toDomain(message, fieldCrypto: fieldCrypto)
                ))
                existingConv.lastMessageSenderName = fieldCrypto.encrypt(lastMessageDTO.senderName)
                existingConv.lastMessageType = MessageModelMapper.mapInboundType(lastMessageDTO.typeMessage)
                try await database.save(existingConv)
            }
        }
    }
    
    private func createPeerParticipant(
        peer: PeerInfoDTO,
        conversationId: String
    ) async throws {
        let participantId = ChatDeterministicId.uuid(from: "\(conversationId)_\(peer.userId)")
        
        // Check if participant already exists
        if let _ = try? await database.fetchOne(
            ConversationParticipantModel.self,
            id: participantId
        ) {
            // Already exists, skip
            return
        }
        
        let participant = ConversationParticipantModel(
            id: participantId,
            conversationId: conversationId,
            userId: peer.userId,
            contactId: nil,
            phone: peer.phone ?? "",  // ✅ Provide default for optional phone
            role: .member,
            // `displayName` is non-optional on the wire, so the server fills it
            // with the peer's account id when it cannot resolve a name. Keeping
            // that id would put it straight on the inbox row. Encrypted like
            // every other stored name — the read side decrypts either way.
            displayName: fieldCrypto.encrypt(
                PeerDisplayName.sanitized(peer.displayName, identifiers: [peer.userId, conversationId])
            ),
            avatarURL: peer.avatarUrl,
            customColor: nil,
            joinedAt: Date(),
            addedByUserId: nil,
            leftAt: nil,
            removedByUserId: nil,
            leaveReason: nil,
            createdAt: Date(),
            updatedAt: Date()
        )
        
        try await database.save(participant)
    }
    
    // MARK: - Phase 2: Message Sync
    
    func syncConversationMessages(conversationId: String, since: Date?, limit: Int) async throws -> Int {
        var totalMessagesSynced = 0
        
        // ✅ VERIFY CONVERSATION EXISTS FIRST
        guard let requested = try? await database.fetchOne(
            ConversationModel.self,
            id: conversationId
        ) else {
            debugLog("[Sync] Warning: Conversation \(conversationId) not found, skipping message sync")
            return 0
        }

        // Une conversation fusionnée (alias, `mergedIntoId`) se synchronise
        // encore sous son id serveur, mais ses messages vont à la survivante :
        // rangés sous l'alias, que rien n'affiche, ils disparaissaient du fil
        // (un message envoyé est revenu sous l'alias et a quitté la salle).
        // Le serveur et le curseur gardent l'id demandé.
        let storageConversationId = await ConversationAliasResolver.resolved(requested, in: database)?.id
            ?? conversationId
        let isGroupConversation = requested.type == .group

        // ✅ Load cursor if not provided
        var messageSince = since
        if messageSince == nil {
            // Curseur serveur à 6–9 décimales (`…T08:14:55.347195400Z`) : le
            // formateur par défaut le refusait, et la reprise partait de
            // l'horloge du téléphone au lieu de la position serveur (B53).
            if let lastCursor = syncCursorStore.getMessagesCursor(for: conversationId),
               let cursorDate = ISO8601Timestamp.date(from: lastCursor) {
                messageSince = cursorDate
                debugLog("[Sync] Messages: Resuming conversation \(conversationId) from cursor: \(lastCursor)")
            } else if let lastSyncDate = syncCursorStore.getMessagesLastSyncDate(for: conversationId) {
                messageSince = lastSyncDate
                debugLog("[Sync] Messages: Resuming conversation \(conversationId) from last sync: \(lastSyncDate)")
            }
        }
        
        var pageSince = messageSince
        // The page cursor of a `hasMore` answer: sent back with the same `since`.
        var pageCursor: String?
        var reachedLastPage = false
        var seenTimelineIds = Set<String>()
        var lastResponse: MessageSyncResponseDTO?
        while true {
            let response = try await remoteConversationSyncDataSource.syncConversationMessages(
                conversationId: conversationId,
                since: pageSince,
                limit: limit,
                cursor: pageCursor
            )
            lastResponse = response
        
            guard let data = response.data else {
                throw DiscussionSyncError.noData
            }
        
            // Process timeline items and extract messages
            for item in data.items {
                // Only process MESSAGE type timeline items
                guard item.type == "MESSAGE", let timelineMessage = item.message else {
                    continue
                }
                // `nextSince` steps back one millisecond, so the last item of a page comes again.
                guard seenTimelineIds.insert(item.timelineId).inserted else { continue }
            
                // ✅ Handle SYSTEM messages as ChatActions (checkpoints)
                if (timelineMessage.isMessageSystem == true && timelineMessage.typeMessage == "SYSTEM")
                    || timelineMessage.typeMessage.uppercased() == ConversationSystemRecord.disappearingChangedType {
                    debugLog("[Sync] Converting SYSTEM message to ChatAction: \(timelineMessage.content)")
                    try await handleSystemMessageAsChatAction(
                        timelineMessage: timelineMessage,
                        conversationId: storageConversationId
                    )
                    continue
                }
            
                // Convert TimelineMessageDTO to InboundMessageDTO
                let inboundMessage = Self.mapTimelineMessageToInbound(
                    timelineMessage: timelineMessage,
                    conversationId: conversationId
                )
            
                // Convert to MessageModel using existing mapper
                if let messageModel = MessageModelMapper.toModel(
                    from: inboundMessage,
                    fieldCrypto: fieldCrypto
                ) {
                    var message = messageModel
                    message.conversationId = storageConversationId
                    var removedByServer = false

                    // Check if message already exists
                    let existing = try? await database.fetchOne(
                        MessageModel.self,
                        id: message.id
                    )
                    // Ticks of a message this account sent (MESSENGER-16.4): the
                    // server's copy says how far it got — in a group, through
                    // `readByAll` / `deliveredToAll`, never through `status`.
                    let isOwnMessage = timelineMessage.senderId == CurrentSessionInfo.shared.currentUid
                    let syncedOwnStatus = isOwnMessage
                        ? GroupReadAggregate.syncedOwnStatus(
                            isGroup: isGroupConversation,
                            serverStatus: timelineMessage.status,
                            readByAll: timelineMessage.readByAll,
                            deliveredToAll: timelineMessage.deliveredToAll
                        )
                        : nil
                    if existing == nil, let syncedOwnStatus {
                        message.deliveryStatus = syncedOwnStatus
                    }

                    if let existing {
                        // Update existing message
                        message.deliveryStatus = isOwnMessage
                            ? GroupReadAggregate.reconciled(
                                local: existing.deliveryStatus,
                                synced: syncedOwnStatus,
                                isGroup: isGroupConversation,
                                readByAll: timelineMessage.readByAll
                            )
                            : existing.deliveryStatus
                        message.createdAt = existing.createdAt
                        // Set once by the server at sending; a copy without it
                        // must not make the message permanent.
                        if message.expiresAt == nil {
                            message.expiresAt = existing.expiresAt
                        }
                    }

                    // MESSENGER-05.7: the server's copy says whether the message
                    // is pinned (for everyone) and starred (by this account).
                    // Without them, what this phone knew is kept — the copy
                    // rebuilt from the timeline would otherwise clear both.
                    message.isStarred = timelineMessage.starred ?? existing?.isStarred ?? false
                    message.isPinned = timelineMessage.pinned ?? existing?.isPinned ?? false

                    // As on the realtime path, nothing "un-deletes" a message
                    // (B44): a message deleted here keeps its local delete
                    // state and its own content — emptied only once a delete
                    // for everyone is confirmed, by the ACK path.
                    if let existing, existing.isDeleted {
                        message.isDeleted = true
                        message.deletedAt = existing.deletedAt
                        message.isDeletedForAll = existing.isDeletedForAll
                        message.content = existing.content
                        message.searchText = nil
                    } else if timelineMessage.deleted == true {
                        // Sync contract — a message deleted elsewhere comes back
                        // with `deleted: true`. The server's copy is the one
                        // before the delete: none of its content is kept.
                        message.isDeleted = true
                        message.deletedAt = Date()
                        message.content = ChatSyncDelegate.redactedContent(of: message.content)
                        message.searchText = nil
                        removedByServer = true
                    }

                    try await database.save(message)
                    totalMessagesSynced += 1

                    // Deleted for everyone or expired (disappearing messages):
                    // replies quoting it lose the quote, and files received
                    // for it go, as on the realtime delete path.
                    if removedByServer {
                        await ChatSyncDelegate.redactQuotes(
                            ofDeletedMessage: message.id,
                            conversationId: storageConversationId,
                            database: database
                        )
                        if let existing {
                            ChatRoomMessageMediaCleanup.deleteMediaFiles(
                                for: MessageModelMapper.toDomain(existing, fieldCrypto: fieldCrypto)
                            )
                        }
                    }
                }
            }
        

            let more = response.hasMore ?? data.hasMore ?? false
            guard more else {
                reachedLastPage = true
                break
            }

            // Sync contract, common rule: while `hasMore`, ask again with the
            // same `since` and `cursor = nextCursor`. A cursor that does not
            // change stops the loop, so a bad answer cannot loop forever.
            if let next = Self.nonEmpty(data.nextCursor ?? response.nextCursor) {
                guard next != pageCursor else { break }
                pageCursor = next
                continue
            }

            // A server without page cursors (contract v4): ask again from
            // `nextSince`. Not mixed with cursor paging: once a cursor was
            // followed, a page without one ends the round.
            guard pageCursor == nil,
                  let nextText = response.nextSince ?? data.nextSince,
                  let next = ISO8601Timestamp.date(from: nextText),
                  next != pageSince else { break }
            pageSince = next
        }

        // Sync contract: when `hasMore` is false, save `nextSince` — the server
        // time taken before the first page, minus 5 s. Not the response's
        // `timestamp`, which is taken after the page and would skip items
        // projected late. Saved only after the last page: a round that stopped
        // early replays from the old position next time.
        if reachedLastPage,
           let position = Self.nonEmpty(lastResponse?.nextSince ?? lastResponse?.data?.nextSince)
            ?? Self.nonEmpty(lastResponse?.timestamp) {
            syncCursorStore.saveMessagesCursor(position, for: conversationId)
        }
        
        return totalMessagesSynced
    }
    
    // MARK: - Starred messages (MESSENGER-05.7)

    func starredMessages(limit: Int) async throws -> [StarredMessage] {
        var entries: [StarredMessage] = []
        var cursor: String?
        // A cursor that does not move, or ten pages, end the read: a bad
        // answer cannot loop forever.
        for _ in 0..<10 {
            let response = try await remoteConversationSyncDataSource.starredMessages(cursor: cursor, limit: limit)
            for item in response.data ?? [] {
                guard let code = item.codeMessage, !code.isEmpty,
                      let model = try? await database.fetchOne(MessageModel.self, id: code),
                      !model.isDeleted
                else { continue }
                let conversation = try? await database.fetchOne(ConversationModel.self, id: model.conversationId)
                let message = MessageModelMapper.toDomain(model, fieldCrypto: fieldCrypto)
                entries.append(StarredMessage(
                    message: message,
                    conversationId: model.conversationId,
                    isGroup: conversation?.type == .group,
                    conversationTitle: conversation?.title ?? (message.senderName.isEmpty ? nil : message.senderName),
                    starredAt: item.starredAt.flatMap { ISO8601Timestamp.date(from: $0) }
                ))
            }
            guard response.hasMore == true,
                  let next = Self.nonEmpty(response.nextCursor), next != cursor else { break }
            cursor = next
        }
        return entries
    }

    func markVoicePlayed(codeMessage: String, conversationId: String) async throws {
        let serverId = await localDataSource.outboundConversationId(for: conversationId)
        try await remoteConversationSyncDataSource.markVoicePlayed(codeMessage: codeMessage,
                                                                   conversationId: serverId)
    }

    // MARK: - Timeline Message Mapper
    
    static func mapTimelineMessageToInbound(
        timelineMessage: TimelineMessageDTO,
        conversationId: String
    ) -> InboundMessageDTO {
        // Convert sentAt ISO8601 string to timestamp
        let timestamp: Double? = {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: timelineMessage.sentAt) {
                return date.timeIntervalSince1970
            }
            formatter.formatOptions = [.withInternetDateTime]
            return formatter.date(from: timelineMessage.sentAt)?.timeIntervalSince1970
        }()
        
        return InboundMessageDTO(
            senderId: timelineMessage.senderId,
            senderName: timelineMessage.senderName ?? "",
            senderPhone: timelineMessage.senderPhone,
            senderAvatar: timelineMessage.senderAvatar,
            receiverId: nil,  // Not present in timeline response
            groupId: nil,     // Will be inferred from conversationType
            conversationId: conversationId,
            codeMessage: timelineMessage.codeMessage,
            content: timelineMessage.content,
            reply: timelineMessage.reply,
            typeMessage: timelineMessage.typeMessage,
            status: timelineMessage.status,
            forwarded: timelineMessage.forwarded,
            viewOnce: timelineMessage.viewOnce,
            isMoney: timelineMessage.isMoney,
            transactionId: timelineMessage.transactionId,
            isMessageSystem: timelineMessage.isMessageSystem,
            tenantId: nil,
            country: nil,
            timestamp: timestamp,
            commerceShare: timelineMessage.commerceShare,
            expiresAt: timelineMessage.expiresAt?.date?.timeIntervalSince1970,
            mediaDurationMs: timelineMessage.mediaDurationMs,
            waveform: timelineMessage.waveform
        )
    }
    
    // MARK: - System Message to ChatAction Converter
    
    /// Converts SYSTEM messages (like CONVERSATION_CREATED, CONTACT_BLOCKED, etc.)
    /// into ChatAction checkpoints so they display properly in the timeline
    private func handleSystemMessageAsChatAction(
        timelineMessage: TimelineMessageDTO,
        conversationId: String
    ) async throws {
        // The same reading as every other inbound path. Housekeeping
        // (CONVERSATION_CREATED) and unknown kinds are not stored.
        let actionType: ChatActionType
        var commerceEvent: CommerceOrderEvent?
        let kind: ConversationSystemRecord.Kind = timelineMessage.typeMessage.uppercased() == ConversationSystemRecord.disappearingChangedType
            ? .action(.disappearingMessagesChanged)
            : ConversationSystemRecord.kind(content: timelineMessage.content)
        switch kind {
        case .action(let type):
            actionType = type
        case .commerceOrder(let event):
            actionType = .commerceOrder
            commerceEvent = event
        case .conversationCreated:
            return
        case .unknown:
            debugLog("[Sync] Unknown SYSTEM message type: \(timelineMessage.content)")
            return
        }
        
        // Parse timestamp
        let timestamp: Date = {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: timelineMessage.sentAt) {
                return date
            }
            formatter.formatOptions = [.withInternetDateTime]
            return formatter.date(from: timelineMessage.sentAt) ?? Date()
        }()
        
        // Create ChatActionItem
        let chatAction = ChatActionItem(
            id: timelineMessage.codeMessage,  // Use message ID as action ID
            conversationId: conversationId,
            actionType: actionType,
            performedBy: actionType == .disappearingMessagesChanged
                ? (ConversationSystemRecord.disappearingChange(in: timelineMessage.content)?.actorId ?? timelineMessage.senderId)
                : timelineMessage.senderId,
            // System messages have no target, except a commerce event: it names its request.
            targetId: commerceEvent?.orderRequestId,
            metadata: actionType == .disappearingMessagesChanged
                ? ConversationSystemRecord.disappearingMetadata(content: timelineMessage.content,
                                                                performedByName: timelineMessage.senderName)
                : commerceEvent.map(ConversationSystemRecord.commerceMetadata)
                ?? (timelineMessage.senderName != nil ? ["performedByName": timelineMessage.senderName!] : nil),
            timestamp: timestamp
        )
        
        // Save to database
        try await chatActionsDataSource.saveChatAction(chatAction)
        debugLog("[Sync] Saved SYSTEM message as ChatAction: \(actionType.rawValue)")
    }
    
    // MARK: - Master Sync Orchestrator
    
    func performFullSync(limit: Int) async throws {
        // ✅ Record sync start
        SyncHealthMonitor.shared.recordSyncStart(topic: .conversations)
        
        // ✅ Load last sync cursor/date from storage
        var conversationsSince: Date? = nil
        // The saved position is `nextSince`, with fractions: the plain
        // formatter refused it and fell through to the date saved beside it.
        if let lastCursor = syncCursorStore.getConversationsCursor(),
           let cursorDate = ISO8601Timestamp.date(from: lastCursor) {
            conversationsSince = cursorDate
            debugLog("[Sync] Resuming from last cursor: \(lastCursor)")
        } else if let lastSyncDate = syncCursorStore.getConversationsLastSyncDate() {
            conversationsSince = lastSyncDate
            debugLog("[Sync] Resuming from last sync date: \(lastSyncDate)")
        } else {
            debugLog("[Sync] No previous sync found, starting from beginning")
        }
        
        var conversationsHasMore = true
        var totalConversationsSynced = 0
        
        debugLog("[Sync] Starting full synchronization...")
        
        // Keep alternating between Phase 1 and Phase 2 until no more conversations
        while conversationsHasMore {
            // PHASE 1: Fetch batch of conversations
            debugLog("[Sync] Phase 1: Fetching conversations (since: \(conversationsSince?.description ?? "nil"))...")
            let convResult = try await syncConversations(since: conversationsSince, limit: limit)
            
            totalConversationsSynced += convResult.createdCount + convResult.updatedCount
            
            debugLog("[Sync] Phase 1 complete: \(convResult.createdCount) created, \(convResult.updatedCount) updated, \(convResult.conversationIds.count) total IDs")
            
            // PHASE 2: Sync messages for all conversations in this batch
            if !convResult.conversationIds.isEmpty {
                debugLog("[Sync] Phase 2: Syncing messages for \(convResult.conversationIds.count) conversations...")
                
                for (index, conversationId) in convResult.conversationIds.enumerated() {
                    do {
                        let messageCount = try await syncConversationMessages(
                            conversationId: conversationId,
                            since: nil, // TODO: Track per-conversation last sync time
                            limit: limit
                        )
                        debugLog("[Sync] Phase 2: [\(index + 1)/\(convResult.conversationIds.count)] Conversation \(conversationId) - \(messageCount) messages synced")
                    } catch {
                        debugLog("[Sync] Phase 2: Failed to sync messages for \(conversationId): \(error)")
                        // Continue with other conversations
                    }
                }
                
                debugLog("[Sync] Phase 2 complete for batch")
            }
            
            // Check if we need to fetch more conversations
            conversationsHasMore = convResult.hasMore
            
            if conversationsHasMore {
                // Update cursor for next conversation fetch
                if let serverTime = convResult.serverTime {
                    conversationsSince = serverTime
                    debugLog("[Sync] More conversations available, will fetch next batch...")
                } else {
                    // No server time, stop to avoid infinite loop
                    debugLog("[Sync] Warning: hasMore=true but no serverTime, stopping")
                    conversationsHasMore = false
                }
            } else {
                debugLog("[Sync] No more conversations to fetch")
            }
        }
        
        // ✅ Record successful sync
        SyncHealthMonitor.shared.recordSyncSuccess(topic: .conversations, itemsSynced: totalConversationsSynced)
        
        // Disappearing messages: what came due while the app was away goes now.
        // After the sync, so messages it just brought in are swept too.
        await MessageExpiry.removeExpiredMessages(database: database, fieldCrypto: fieldCrypto)

        debugLog("[Sync] Full synchronization complete!")
    }
}


// MARK: - Sync Error

/// Renommé au Bloc 8 : `SyncError` désigne désormais la taxonomie publique de
/// CoreKit (`SyncErrors.swift`). Un type local du même nom l'occultait dans
/// tout `FeatureChat` — le module qui doit précisément l'adopter — et aurait
/// obligé à écrire `CoreKit.SyncError` partout ailleurs.
enum DiscussionSyncError: Error {
    case noData

    /// Une page n'a pas été appliquée en entier — le curseur n'a pas avancé.
    ///
    /// Bloc 8, P0-5. Distingué de `noData` parce que la reprise diffère : ici
    /// la page est re-téléchargeable telle quelle, et la relancer est le
    /// comportement correct.
    case pageNotFullyApplied(
        failedConversationID: String,
        failedCount: Int,
        underlying: Error
    )
}
