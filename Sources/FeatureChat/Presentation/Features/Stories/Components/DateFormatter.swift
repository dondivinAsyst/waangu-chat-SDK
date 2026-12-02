import Foundation
import WaanguCoreKit

func formatDate(_ date: Date) -> String {
    let calendar = Calendar.current
    let now = Date()
    let secondsAgo = now.timeIntervalSince(date)

    // If viewed within the last 60 seconds → "Just now"
    if secondsAgo < 60 {
        return "Just now"
    }

    return ChatTimeFormatting.dayAndTime(date, calendar: calendar)
}
