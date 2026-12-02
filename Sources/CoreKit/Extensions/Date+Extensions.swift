//
//  Date+Extensions.swift
//  AppModules
//
//  Created by Don divin on 5/5/26.
//

import Foundation

public extension Date {
    /// Same stamp as a chat-list row: see `ChatTimeFormatting.rowTime`.
    var dayOrTimeRepresentation: String {
        ChatTimeFormatting.rowTime(self)
    }
    
    var formatToTime: String {
        ChatTimeFormatting.formatTime(self)
    }
    
    func toString(format: String) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = format
        return dateFormatter.string(from: self)
    }
    
    var relativeDateString: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(self) {
            return "Today"
        } else if calendar.isDateInYesterday(self) {
            return "Yesterday"
        } else if isCurrentWeek {
            return toString(format: "EEEE")
        } else if isCurrentYear {
            return toString(format: "E, MMM d")
        } else {
            return toString(format: "MMM dd, yyyy")
        }
    }
    func toISO8601String() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        return formatter.string(from: self)
    }

    private var isCurrentWeek: Bool {
        return Calendar.current.isDate(self, equalTo: Date(), toGranularity: .weekOfYear)
    }
    
    private var isCurrentYear: Bool {
        return Calendar.current.isDate(self, equalTo: Date(), toGranularity: .year)
    }
    
    func isSameDay(as otherDate: Date) -> Bool {
        let calendar = Calendar.current
        return calendar.isDate(self, inSameDayAs: otherDate)
    }
}
