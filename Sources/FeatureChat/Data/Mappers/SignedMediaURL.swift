// FeatureChat/Data/Mappers/SignedMediaURL.swift
//
// A media link stored in a message may be signed, and a signed link stops
// working after 15 minutes (`downloadUrlExpiresInSeconds` = 900). The file
// itself does not move: its storage `key` is in the link's path, and
// `presigned-download` turns it back into a fresh link.

import Foundation

enum SignedMediaURL {

    /// The storage key of a signed link, or nil when the link is not signed or
    /// carries no key.
    ///
    /// Storage links are path-style, `/{bucket}/{key}`
    /// (`…:9000/waangu-chat-media/default/message/WAANGU_….jpg`): the key is the
    /// path without its first segment. An unsigned link does not expire and is
    /// left as it is, so it never costs a request.
    static func storageKey(of urlString: String) -> String? {
        guard let components = URLComponents(string: urlString),
              isSigned(components)
        else { return nil }

        let segments = components.path
            .split(separator: "/", omittingEmptySubsequences: true)
        guard segments.count >= 2 else { return nil }
        return segments.dropFirst().joined(separator: "/")
    }

    private static func isSigned(_ components: URLComponents) -> Bool {
        (components.queryItems ?? []).contains {
            $0.name.caseInsensitiveCompare("X-Amz-Signature") == .orderedSame
        }
    }
}
