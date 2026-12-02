import WaanguCoreKit

/// The single place FeatureChat turns a translation key into text.
///
/// Views and view models used to carry their own copy of the same lookup
/// (`resolve(key:module:args:).value ?? key`), about 166 of them. They keep their
/// short `t(_:)` / `common(_:)` helpers, which now forward here, so the module,
/// the fallback and any future change (logging a missing key, say) live in one spot.
extension Optional where Wrapped == any TranslationServiceProtocol {

    /// A key from the chat module. Falls back to `fallback` when given, else to the
    /// key itself, when no service is wired or the key is missing.
    func chatText(_ key: String, args: [String] = [], fallback: String? = nil) -> String {
        self?.resolve(key: key, module: ChatTranslationKeys.MODULE, args: args).value ?? fallback ?? key
    }

    /// A key from the shared `common` module. Falls back to `fallback` when given,
    /// else to the capitalised key (`"cancel"` reads `"Cancel"`).
    func commonText(_ key: String, fallback: String? = nil) -> String {
        self?.resolve(key: key, module: ChatTranslationKeys.COMMON_MODULE).value ?? fallback ?? key.capitalized
    }
}
