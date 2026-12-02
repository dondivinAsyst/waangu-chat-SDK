import Foundation

/// The one-line description of a replied-to message, shared by the composer's
/// "Replying to" bar (`ReplyViewSwiftUI`) and the quote inside a bubble
/// (`ReplyPreviewView`).
///
/// Each view used to keep its own list and they disagreed: a voice note read
/// "Voice message" in the composer but "Audio" in the bubble, and calls, payments
/// and channel invites fell back to "Message" in the bubble only.
enum ReplySnippet {

    static func text(for message: MessageDataItem, translate t: (String) -> String) -> String {
        if message.isDeleted {
            return t(ChatTranslationKeys.MESSAGE_DELETED)
        }
        if message.isViewOnce {
            return t(ChatTranslationKeys.CHAT_VIEW_ONCE_MESSAGE)
        }
        switch message.typeMessage {
        case .TEXT:
            return message.message.text
        case .IMAGE:
            return t(ChatTranslationKeys.REPLY_PHOTO)
        case .VIDEO, .VIDEO_NOTE:
            return t(ChatTranslationKeys.REPLY_VIDEO)
        case .STATUS:
            // A text-only status quotes its words; a photo/video status reads "Status".
            if !hasStatusMediaAttachment(message) {
                return message.message.text.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            return t(ChatTranslationKeys.REPLY_STATUS)
        case .AUDIO:
            return t(ChatTranslationKeys.REPLY_AUDIO)
        case .VOICE:
            return t(ChatTranslationKeys.REPLY_VOICE_MESSAGE)
        case .CALL_AUDIO:
            return t(ChatTranslationKeys.REPLY_VOICE_CALL)
        case .CALL_VIDEO:
            return t(ChatTranslationKeys.REPLY_VIDEO_CALL)
        case .MISSING_CALL_AUDIO:
            return t(ChatTranslationKeys.REPLY_MISSED_VOICE_CALL)
        case .MISSING_CALL_VIDEO:
            return t(ChatTranslationKeys.REPLY_MISSED_VIDEO_CALL)
        case .DOCUMENT:
            return t(ChatTranslationKeys.REPLY_DOCUMENT)
        case .CONTACT:
            return t(ChatTranslationKeys.REPLY_CONTACT)
        case .LOCATION:
            return t(ChatTranslationKeys.REPLY_LOCATION)
        case .POLL:
            return t(ChatTranslationKeys.REPLY_POLL)
        case .ISMONEY:
            return t(ChatTranslationKeys.REPLY_PAYMENT)
        case .GROUP_CREATED:
            return t(ChatTranslationKeys.REPLY_GROUP_CREATED)
        case .CHANNEL_INVITE:
            return t(ChatTranslationKeys.REPLY_CHANNEL_INVITE)
        case .GROUP_UPDATED, .USER_ADDED_TO_GROUP, .USER_JOINED_GROUP, .USER_LEFT_GROUP,
             .USER_REMOVED_FROM_GROUP, .USER_PROMOTED_TO_ADMIN, .USER_DEMOTED_FROM_ADMIN:
            // System records — the composer offers no reply action on them, so
            // this arm only exists to keep the switch exhaustive.
            return t(ChatTranslationKeys.REPLY_FALLBACK_MESSAGE)
        }
    }

    /// A status reply carries a photo or video when any media field is filled.
    static func hasStatusMediaAttachment(_ message: MessageDataItem) -> Bool {
        guard message.typeMessage == .STATUS else { return false }
        return [message.message.thumbnail, message.message.image, message.message.video]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .contains { !$0.isEmpty }
    }
}
