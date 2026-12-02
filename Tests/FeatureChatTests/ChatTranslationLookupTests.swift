import XCTest
import WaanguCoreKit
@testable import WaanguFeatureChat

/// Records which module each key was asked for, and answers "<module>:<key>".
private final class ModuleEchoTranslationService: TranslationServiceProtocol {
    private(set) var lastArgs: [String] = []

    func resolve(key: String, module: String, args: [String]) -> TranslationResult {
        lastArgs = args
        return TranslationResult(key: key, module: module, locale: activeLocale,
                                 value: "\(module):\(key)", resolution: .module)
    }
    func resolveAll(keys: [String], module: String, args: [String]) -> [TranslationResult] {
        keys.map { resolve(key: $0, module: module, args: args) }
    }
    func resolveRequests(_ requests: [(key: String, args: [String])], module: String) -> [TranslationResult] {
        requests.map { resolve(key: $0.key, module: module, args: $0.args) }
    }
    func updatePayload(_ payload: TranslationPayload) {}
    func updatePayload(from data: Data, using mapper: ([String: Any]) -> TranslationPayload?) {}
    func reloadPayload(for locale: String) {}
    var activePayloadVersion: Int { 1 }
    var activeLocale: String { "en" }
}

final class ChatTranslationLookupTests: XCTestCase {

    // MARK: - Behaviour

    func test_chatText_readsTheChatModuleAndPassesArgs() {
        let echo = ModuleEchoTranslationService()
        let service: (any TranslationServiceProtocol)? = echo

        XCTAssertEqual(service.chatText("k", args: ["1"]), "\(ChatTranslationKeys.MODULE):k")
        XCTAssertEqual(echo.lastArgs, ["1"])
    }

    func test_commonText_readsTheCommonModule() {
        let service: (any TranslationServiceProtocol)? = ModuleEchoTranslationService()
        XCTAssertEqual(service.commonText("cancel"), "\(ChatTranslationKeys.COMMON_MODULE):cancel")
    }

    func test_withoutAService_fallsBackAsTheOldCopiesDid() {
        let none: (any TranslationServiceProtocol)? = nil

        XCTAssertEqual(none.chatText("chat_title"), "chat_title")
        XCTAssertEqual(none.chatText("chat_title", fallback: "Chats"), "Chats")
        XCTAssertEqual(none.commonText("cancel"), "Cancel")
    }

    // MARK: - Guard: no new copies of the lookup

    /// The lookup used to be copied into ~166 views. A new inline copy of the
    /// standard pattern should call `chatText` / `commonText` instead.
    func test_noViewCopiesTheStandardLookup() throws {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()   // FeatureChatTests
            .deletingLastPathComponent()   // Tests
            .deletingLastPathComponent()   // Packages
            .appendingPathComponent("Sources/FeatureChat")
        let pattern = try NSRegularExpression(
            pattern: #"\?\s*\.resolve\(\s*key:\s*key,\s*module:\s*ChatTranslationKeys\.(COMMON_)?MODULE"#)

        let files = (FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL } ?? [])
            .filter { $0.pathExtension == "swift" && $0.lastPathComponent != "ChatTranslationLookup.swift" }
        XCTAssertGreaterThan(files.count, 500, "FeatureChat sources not found at \(sources.path)")

        let offenders = try files.filter { file in
            let text = try String(contentsOf: file, encoding: .utf8)
            return pattern.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
        }.map(\.lastPathComponent)

        XCTAssertEqual(offenders, [], "Use translationService.chatText(_:) / commonText(_:) instead")
    }
}
