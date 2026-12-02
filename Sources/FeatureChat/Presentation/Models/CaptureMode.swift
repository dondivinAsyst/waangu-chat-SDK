import WaanguCoreKit

/// Photo or video, as offered by both in-app cameras (chat attachment camera and
/// the Stories camera). One definition so the two pickers cannot drift apart.
///
/// `allCases` is photo-first; a picker that wants another order lists it explicitly.
enum CaptureMode: String, CaseIterable {
    case photo = "PHOTO"
    case video = "VIDEO"

    var icon: String {
        switch self {
        case .photo: return "camera.fill"
        case .video: return "video.fill"
        }
    }

    /// Translated label; falls back to the raw value when no service is wired.
    func title(using translationService: (any TranslationServiceProtocol)?) -> String {
        let key: String
        switch self {
        case .photo: key = ChatTranslationKeys.STORIES_PHOTO_LABEL
        case .video: key = ChatTranslationKeys.STORIES_VIDEO_LABEL
        }
        return translationService.chatText(key, fallback: rawValue)
    }
}
