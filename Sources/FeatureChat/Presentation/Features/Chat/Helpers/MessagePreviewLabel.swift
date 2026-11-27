// FeatureChat/Presentation/Features/Chat/Helpers/MessagePreviewLabel.swift
//
// One line standing for a message — its text, or the reply preview's label for
// its kind. Shared by the pinned bar and the Starred messages list.

import Foundation

enum MessagePreviewLabel {
    static func text(for message: MessageDataItem, t: (String) -> String) -> String {
        let text = message.message.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty { return text }
        switch message.typeMessage {
        case .IMAGE:               return t(ChatTranslationKeys.REPLY_PHOTO)
        case .VIDEO, .VIDEO_NOTE:  return t(ChatTranslationKeys.REPLY_VIDEO)
        case .AUDIO, .VOICE:       return t(ChatTranslationKeys.REPLY_AUDIO)
        case .DOCUMENT:            return t(ChatTranslationKeys.REPLY_DOCUMENT)
        case .CONTACT:             return t(ChatTranslationKeys.REPLY_CONTACT)
        case .LOCATION:            return t(ChatTranslationKeys.REPLY_LOCATION)
        case .POLL:                return t(ChatTranslationKeys.REPLY_POLL)
        default:                   return t(ChatTranslationKeys.REPLY_FALLBACK_MESSAGE)
        }
    }
}
