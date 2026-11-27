//
//  BusinessContactLink.swift
//  FeatureChat
//
//  The contact link and QR of a business — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §3.
//

import Foundation

/// What the link opens.
public enum ContactLinkTarget: String, CaseIterable, Sendable {
    case chat = "CHAT"
    /// Needs a valid phone number on the business: the server refuses otherwise.
    case whatsapp = "WHATSAPP"
}

public struct BusinessContactLink: Equatable, Sendable {
    public let chatLink: String?
    public let whatsappLink: String?
    public let qrTarget: String?
    /// The QR code image as the server sent it (`qrCodePng`). Decoding is the screen's job.
    public let qrCodePNG: String?

    public init(chatLink: String? = nil, whatsappLink: String? = nil, qrTarget: String? = nil,
                qrCodePNG: String? = nil) {
        self.chatLink = chatLink
        self.whatsappLink = whatsappLink
        self.qrTarget = qrTarget
        self.qrCodePNG = qrCodePNG
    }

    /// The link to share for `target`, when the server returned one.
    public func link(for target: ContactLinkTarget) -> String? {
        switch target {
        case .chat:     return chatLink
        case .whatsapp: return whatsappLink
        }
    }
}

/// The longest prefilled message the link can carry (contract §3).
public let businessContactLinkMaxTextLength = 200
