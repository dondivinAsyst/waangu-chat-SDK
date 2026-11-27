//
//  OpeningHoursValidator.swift
//  FeatureChat
//
//  The rules of a weekly schedule — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §2.
//

import Foundation

enum OpeningHoursValidator {

    /// Monday is `1`, Sunday `7`.
    static let days = 1...7

    /// Minutes since midnight for an `HH:mm` text, or nil when it is not one.
    static func minutes(_ time: String) -> Int? {
        let parts = time.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, parts[0].count == 2, parts[1].count == 2,
              let hours = Int(parts[0]), let minutes = Int(parts[1]),
              (0...23).contains(hours), (0...59).contains(minutes)
        else { return nil }
        return hours * 60 + minutes
    }

    /// `true` when every slot is on a valid day, written `HH:mm`, closes after it opens
    /// (a slot crossing midnight is split in two, so closing at or before opening is
    /// refused) and no two slots of the same day overlap.
    static func isValid(_ intervals: [OpeningInterval]) -> Bool {
        var byDay: [Int: [(open: Int, close: Int)]] = [:]
        for interval in intervals {
            guard days.contains(interval.day),
                  let open = minutes(interval.opensAt),
                  let close = minutes(interval.closesAt),
                  open < close
            else { return false }
            byDay[interval.day, default: []].append((open, close))
        }
        for slots in byDay.values {
            let sorted = slots.sorted { $0.open < $1.open }
            for (previous, next) in zip(sorted, sorted.dropFirst()) where next.open < previous.close {
                return false
            }
        }
        return true
    }
}
