//
//  QRCodeImage.swift
//  FeatureChat
//
//  Turns the `qrCodePng` of a contact link into an image.
//

import UIKit

enum QRCodeImage {

    /// The contract names the field `qrCodePng` without saying how the PNG is written. Base64 is
    /// read as plain or as a `data:image/png;base64,` URL; anything else gives nil, and the screen
    /// then shows the link without an image.
    static func image(from text: String?) -> UIImage? {
        guard var raw = text?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { return nil }
        if raw.hasPrefix("data:"), let comma = raw.firstIndex(of: ",") {
            raw = String(raw[raw.index(after: comma)...])
        }
        guard let data = Data(base64Encoded: raw, options: .ignoreUnknownCharacters) else { return nil }
        return UIImage(data: data)
    }
}
