import XCTest
import SwiftUI
@testable import WaanguFeatureChat

/// What is drawn on a photo must stay on the same spot of the photo through a
/// resize, a rotation, a crop and the export.
final class MediaEditorGeometryTests: XCTestCase {

    private let container = CGSize(width: 380, height: 600)

    private func image(_ width: CGFloat, _ height: CGFloat) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image {
            UIColor.red.setFill()
            $0.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
    }

    private func cropper(session: MediaCropSession? = nil) -> CropViewModel {
        let model = CropViewModel()
        model.configure(source: image(400, 200), session: session, containerSize: container)
        return model
    }

    private func info(rendered: CGSize, point: CGPoint) -> MediaInfo {
        var info = MediaEditorBridge.freshMediaInfo(for: MediaItem(type: .image, fileSize: 0))
        info.imageRenderedSize = rendered
        info.lines = [Line(points: [point], color: .red, lineWidth: 4)]
        return info
    }

    private func assertEqual(_ a: CGPoint, _ b: CGPoint, line: UInt = #line) {
        XCTAssertEqual(a.x, b.x, accuracy: 0.5, line: line)
        XCTAssertEqual(a.y, b.y, accuracy: 0.5, line: line)
    }

    func test_resize_scalesStrokesWithThePhoto() {
        var media = info(rendered: CGSize(width: 400, height: 200), point: CGPoint(x: 100, y: 50))
        media.updateRenderedSize(CGSize(width: 200, height: 100))
        assertEqual(media.lines[0].points[0], CGPoint(x: 50, y: 25))
        XCTAssertEqual(media.lines[0].lineWidth, 2, accuracy: 0.01)
    }

    func test_firstMeasure_movesNothing() {
        var media = info(rendered: .zero, point: CGPoint(x: 10, y: 10))
        media.updateRenderedSize(CGSize(width: 200, height: 100))
        assertEqual(media.lines[0].points[0], CGPoint(x: 10, y: 10))
    }

    func test_quarterTurn_windowTakesTheTurnedShape_withoutExtraZoom() {
        let model = cropper()
        model.rotateQuarterTurn()
        XCTAssertEqual(model.cropRect.width / model.cropRect.height, 0.5, accuracy: 0.01)
        XCTAssertEqual(model.effectiveZoomScale, model.cropRect.width / model.layoutRect.height, accuracy: 0.01)
        XCTAssertTrue(CGRect(origin: .zero, size: container).insetBy(dx: -0.5, dy: -0.5).contains(model.cropRect))
    }

    func test_fourTurns_comeBackToTheOriginal() {
        let model = cropper()
        for _ in 0..<4 { model.rotateQuarterTurn() }
        XCTAssertTrue(model.isOriginal)
    }

    func test_quarterTurn_movesTheTopLeftCornerToTheTopRight() throws {
        let model = cropper()
        model.rotateQuarterTurn()
        let edit = try XCTUnwrap(model.photoEdit(from: CGSize(width: 400, height: 200), previous: nil))
        assertEqual(CGPoint.zero.applying(edit), CGPoint(x: model.cropRect.width, y: 0))
        XCTAssertEqual(edit.rotationDegrees, 90, accuracy: 0.1)
    }

    func test_croppingAgain_thenResetting_putsStrokesBack() throws {
        let rendered = CGSize(width: 400, height: 200)
        let start = CGPoint(x: 150, y: 80)

        let first = cropper()
        first.cropRect = first.layoutRect.insetBy(dx: 60, dy: 30)
        var media = info(rendered: rendered, point: start)
        media.applyPhotoEdit(
            try XCTUnwrap(first.photoEdit(from: rendered, previous: nil)), newSize: first.cropRect.size)
        let session = try XCTUnwrap(first.exportSession())

        let second = cropper(session: session)
        second.resetAll()
        media.applyPhotoEdit(
            try XCTUnwrap(second.photoEdit(from: media.imageRenderedSize, previous: session)),
            newSize: second.cropRect.size)
        media.updateRenderedSize(rendered)

        assertEqual(media.lines[0].points[0], start)
    }

    func test_stickers_areSeparate_andTurnWithThePhoto() throws {
        let rendered = CGSize(width: 400, height: 200)
        var media = info(rendered: rendered, point: .zero)
        media.stickers = [EditorSticker(emoji: "A", center: CGPoint(x: 0, y: 0)), EditorSticker(emoji: "B")]

        let model = cropper()
        model.rotateQuarterTurn()
        media.applyPhotoEdit(
            try XCTUnwrap(model.photoEdit(from: rendered, previous: nil)), newSize: model.cropRect.size)

        XCTAssertEqual(media.stickers.map(\.emoji), ["A", "B"])
        XCTAssertEqual(media.stickers[0].center.x, 1, accuracy: 0.01)
        XCTAssertEqual(media.stickers[1].center.x, 0.5, accuracy: 0.01)
        XCTAssertEqual(media.stickers[1].rotationDegrees, 90, accuracy: 0.1)
        XCTAssertTrue(MediaEditorBridge.hasEdits(media))
    }

    func test_cornerDrag_staysInsideThePhoto() {
        var rect = CGRect(x: 50, y: 50, width: 200, height: 200)
        let overlay = DraggableCropOverlay(
            cropRect: Binding(get: { rect }, set: { rect = $0 }),
            containerSize: container, imageBounds: CGRect(x: 10, y: 10, width: 360, height: 580))
        // `resizeCrop` starts from the rect captured when the drag began (zero here),
        // so only the bounds and the minimum are checked.
        overlay.resizeCrop(handle: .bottomRight, translation: CGSize(width: 9_000, height: 9_000))
        XCTAssertEqual(rect.maxX, 370, accuracy: 0.5)
        XCTAssertEqual(rect.maxY, 590, accuracy: 0.5)
    }

    func test_export_drawsTheStickerOnThePhoto() throws {
        let size = CGSize(width: 100, height: 100)
        let plain = MediaEditorExporter.compositeLines(lines: [], onto: image(100, 100), size: size)
        let stuck = MediaEditorExporter.compositeLines(
            lines: [], stickers: [EditorSticker(emoji: "😀", sizeRatio: 0.5)], onto: image(100, 100), size: size)
        XCTAssertNotEqual(plain.pngData(), stuck.pngData())
    }

    func test_video_isShownWhole_insideTheTrimmerInsets() {
        let editor = CGSize(width: 400, height: 780)
        XCTAssertEqual(
            MediaInfo.videoRenderedSize(videoSize: CGSize(width: 1600, height: 800), containerSize: editor),
            CGSize(width: 400, height: 200))
        let portrait = MediaInfo.videoRenderedSize(
            videoSize: CGSize(width: 900, height: 1600), containerSize: editor)
        XCTAssertEqual(portrait.height, 640, accuracy: 0.5)
    }

    func test_overlays_useTheMedia_orTheContainerBeforeItIsMeasured() {
        let editor = CGSize(width: 400, height: 780)
        var media = info(rendered: .zero, point: .zero)
        media.textOffset = CGSize(width: 10, height: -20)
        XCTAssertEqual(media.overlaySize(in: editor), editor)
        media.imageRenderedSize = CGSize(width: 400, height: 200)
        XCTAssertEqual(media.textCenter(in: media.overlaySize(in: editor)), CGPoint(x: 210, y: 80))
    }
}
