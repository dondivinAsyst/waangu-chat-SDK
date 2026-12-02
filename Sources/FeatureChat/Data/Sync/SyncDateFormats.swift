import Foundation

// ─────────────────────────────────────────────────────────────
// MARK: SinceCursor
// ─────────────────────────────────────────────────────────────
// `/me/*/sync` pages by advancing `since`, and hands back `nextSinceCursor` to
// advance it with — but not in one shape. Conversations return a timestamp;
// calls return `MTc4Njk1NDQ5MjAxMnxzeW5jfEFGVEVS`, which is base64 for
// `1786954492012|sync|AFTER`.
//
// Both reduce to an instant, so both are read here. A cursor that resists both
// readings is not fatal: the caller falls back to the newest item in the page,
// which is the same watermark by another route.

enum SinceCursor {

    static func date(from cursor: String?) -> Date? {
        guard let raw = cursor?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty else { return nil }

        if let date = LenientISO8601.date(from: raw) { return date }
        return epochMillisDate(in: raw) ?? decodedEpochMillisDate(in: raw)
    }

    /// Base64 cursors carry the millisecond watermark in their first field.
    private static func decodedEpochMillisDate(in cursor: String) -> Date? {
        // Tolerate the unpadded base64url some backends emit.
        var normalized = cursor
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = normalized.count % 4
        if remainder > 0 {
            normalized += String(repeating: "=", count: 4 - remainder)
        }

        guard let data = Data(base64Encoded: normalized),
              let decoded = String(data: data, encoding: .utf8) else { return nil }

        return epochMillisDate(in: decoded)
    }

    private static func epochMillisDate(in value: String) -> Date? {
        let leading = value.prefix { $0.isNumber }
        // Milliseconds since epoch are 13 digits and will be for the next few
        // centuries. Anything shorter is a page number or an id, not a time.
        guard leading.count >= 12, let millis = Double(leading) else { return nil }
        return Date(timeIntervalSince1970: millis / 1000)
    }
}
