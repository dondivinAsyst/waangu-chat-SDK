import Foundation

/// Clock style used for in-chat message timestamps.
public enum ChatTimeFormat: String, CaseIterable, Sendable, Codable, Hashable {
    case hour24
    case hour12

    /// English label, for logs and for callers with no translation service.
    ///
    /// Not for the settings screen: CoreKit holds no translation keys, so a UI
    /// that reads this shows English in every language. `FeatureChat` adds a
    /// `displayName(translationService:)` that resolves properly.
    public var fallbackDisplayName: String {
        switch self {
        case .hour24: return "24-hour"
        case .hour12: return "12-hour"
        }
    }
}

/// Shared formatter for chat bubble timestamps.
/// Default is 24-hour (`HH:mm`). Switch globally via `preferredFormat`.
public enum ChatTimeFormatting {
    public static let didChangeNotification = Notification.Name("CoreKit.ChatTimeFormat.didChange")

    private static let storageKey = "chat.preferredTimeFormat"
    private static let formatterLock = NSLock()
    private static var formatterCache: [ChatTimeFormat: DateFormatter] = [:]

    public static var preferredFormat: ChatTimeFormat {
        get {
            guard let raw = UserDefaults.standard.string(forKey: storageKey),
                  let format = ChatTimeFormat(rawValue: raw) else {
                return .hour24
            }
            return format
        }
        set {
            guard preferredFormat != newValue else { return }
            UserDefaults.standard.set(newValue.rawValue, forKey: storageKey)
            NotificationCenter.default.post(name: didChangeNotification, object: nil)
        }
    }

    public static func formatTime(_ date: Date, format: ChatTimeFormat? = nil) -> String {
        formatter(for: format ?? preferredFormat).string(from: date)
    }

    /// Trailing stamp on a list row (chat list, channels, call log): the clock for
    /// today in the user's 12/24-hour preference, the localised "Yesterday", the
    /// short date beyond that.
    public static func rowTime(_ date: Date, calendar: Calendar = .current) -> String {
        if calendar.isDateInToday(date) { return formatTime(date) }
        if calendar.isDateInYesterday(date) { return relativeDayFormatter.string(from: date) }
        return shortDateFormatter.string(from: date)
    }

    /// Day plus clock, e.g. "Today, 14:05", "Yesterday, 2:05 PM", "2 Dec 2026, 14:05".
    /// The day word comes from the system, so it is localised; the clock follows the
    /// 12/24-hour preference.
    public static func dayAndTime(_ date: Date, calendar: Calendar = .current) -> String {
        let isRecent = calendar.isDateInToday(date) || calendar.isDateInYesterday(date)
        let day = (isRecent ? relativeDayFormatter : mediumDateFormatter).string(from: date)
        return "\(day), \(formatTime(date))"
    }

    /// `.doesRelativeDateFormatting` is what yields the localised "Today" / "Yesterday";
    /// hardcoding the words would ship English to every locale.
    private static let relativeDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.doesRelativeDateFormatting = true
        return formatter
    }()

    private static let shortDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateStyle = .short
        formatter.timeStyle = .none
        return formatter
    }()

    private static let mediumDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    private static func formatter(for format: ChatTimeFormat) -> DateFormatter {
        formatterLock.lock()
        defer { formatterLock.unlock() }

        if let cached = formatterCache[format] {
            return cached
        }

        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.timeZone = .current
        formatter.dateStyle = .none
        formatter.timeStyle = .none
        switch format {
        case .hour24:
            formatter.dateFormat = "HH:mm"
        case .hour12:
            formatter.dateFormat = "h:mm a"
        }
        formatterCache[format] = formatter
        return formatter
    }
}
