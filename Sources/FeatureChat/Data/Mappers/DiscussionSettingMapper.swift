//
//  DiscussionSettingMapper.swift
//  FeatureChat
//
//  Settings are stored in two places:
//   - ConversationModel: isPinned, isArchived (fast fields for list sorting)
//   - ChatPreferenceModel: all rich settings (mute, lock, wallpaper, ephemeral, etc.)
//
//  This mapper bridges UserConversationSetting ↔ both models.
//

import Foundation

enum DiscussionSettingMapper {

    // MARK: - ConversationModel ↔ UserConversationSetting (pin/archive only)

    /// Apply pin/archive from a setting onto a ConversationModel, returning updated copy.
    ///
    /// A copy of the row with only these fields changed. Rebuilding the row
    /// through its initializer dropped every field not listed there (`groupId`,
    /// `mergedIntoId`, the business scope, `pinnedAt`), so pinning or archiving
    /// a merged alias or a group quietly unlinked it.
    static func apply(
        _ setting: UserConversationSetting,
        to conversation: ConversationModel
    ) -> ConversationModel {
        var updated = conversation
        updated.isPinned = setting.isPinned ?? conversation.isPinned
        updated.isArchived = setting.isArchived ?? conversation.isArchived
        // `pinnedAt` orders pinned conversations. A pin made here gets a local
        // time until the next sync brings the server's (sync contract); an
        // unpin has none.
        if !updated.isPinned {
            updated.pinnedAt = nil
        } else if !conversation.isPinned {
            updated.pinnedAt = setting.pinnedAt ?? Date()
        }
        updated.updatedAt = Date()
        return updated
    }

    /// Extract pin/archive from a ConversationModel into a partial UserConversationSetting.
    static func toDomain(_ conversation: ConversationModel) -> UserConversationSetting {
        UserConversationSetting(
            conversation: conversation.id,
            isPinned: conversation.isPinned,
            isArchived: conversation.isArchived
        )
    }

    // MARK: - ChatPreferenceModel ↔ UserConversationSetting (full preferences)

    /// Build a full UserConversationSetting by merging ConversationModel (pin/archive)
    /// with a ChatPreferenceModel (mute, ephemeral, lock, etc.).
    static func mergedSetting(
        from conversation: ConversationModel,
        preference: ChatPreferenceModel?
    ) -> UserConversationSetting {
        UserConversationSetting(
            conversation: conversation.id,
            isMuted: preference?.isMuted,
            muteEndAt: preference?.mutedUntil,
            isPinned: conversation.isPinned,
            pinnedAt: conversation.pinnedAt,
            isArchived: conversation.isArchived,
            ephemeralMessageDuration: preference?.disappearingMessagesSeconds,
            updatedAt: preference?.updatedAt ?? conversation.updatedAt
        )
    }
}
