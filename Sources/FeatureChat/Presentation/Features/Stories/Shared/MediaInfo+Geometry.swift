import SwiftUI

/// Keeps everything placed on a photo (strokes, text, stickers) attached to the
/// photo when its on-screen size changes or it is cropped and rotated.
extension MediaInfo {

    /// Space the editors keep free above and below a video for the trimmer.
    static let videoVerticalInset: CGFloat = 70

    /// Where a video of `videoSize` shows in an editor of `containerSize`.
    static func videoRenderedSize(videoSize: CGSize, containerSize: CGSize) -> CGSize {
        MediaEditorBridge.fittedImageRect(
            forImageSize: videoSize,
            inFrameSize: CGSize(
                width: containerSize.width,
                height: containerSize.height - 2 * videoVerticalInset
            )
        ).size
    }

    /// The area overlays are placed in: the media once measured, else the container.
    func overlaySize(in containerSize: CGSize) -> CGSize {
        imageRenderedSize.width > 0 ? imageRenderedSize : containerSize
    }

    /// Centre of the text overlay, in points of `size`.
    func textCenter(in size: CGSize) -> CGPoint {
        CGPoint(x: size.width / 2 + textOffset.width, y: size.height / 2 + textOffset.height)
    }

    /// The photo is now displayed at `newSize`; same picture, different scale.
    mutating func updateRenderedSize(_ newSize: CGSize) {
        guard newSize.width > 0, newSize.height > 0 else { return }
        let old = imageRenderedSize
        imageRenderedSize = newSize
        guard old.width > 0, abs(old.width - newSize.width) > 0.5 || abs(old.height - newSize.height) > 0.5 else {
            return
        }
        let factor = newSize.width / old.width
        let scale = CGAffineTransform(scaleX: factor, y: factor)
        lines = lines.map { $0.applying(scale) }
        currentLine = currentLine?.applying(scale)
        textOffset = CGSize(width: textOffset.width * factor, height: textOffset.height * factor)
        lastOffset = textOffset
    }

    /// The photo was cropped or rotated. `edit` maps points on the photo as it was
    /// displayed (`imageRenderedSize`) to points on the new photo at `newSize`.
    mutating func applyPhotoEdit(_ edit: CGAffineTransform, newSize: CGSize) {
        let old = imageRenderedSize
        guard old.width > 0, old.height > 0, newSize.width > 0, newSize.height > 0 else { return }

        lines = lines.map { $0.applying(edit) }
        currentLine = nil

        stickers = stickers.map { sticker in
            var moved = sticker
            let center = CGPoint(x: sticker.center.x * old.width, y: sticker.center.y * old.height).applying(edit)
            moved.center = CGPoint(x: center.x / newSize.width, y: center.y / newSize.height)
            moved.sizeRatio = sticker.sizeRatio * old.width * edit.uniformScale / newSize.width
            moved.rotationDegrees += edit.rotationDegrees
            return moved
        }

        if !overLayText.isEmpty {
            let center = CGPoint(x: old.width / 2 + textOffset.width, y: old.height / 2 + textOffset.height)
                .applying(edit)
            // Text stays reachable even when its spot was cropped away.
            let x = min(max(center.x, 0), newSize.width)
            let y = min(max(center.y, 0), newSize.height)
            textOffset = CGSize(width: x - newSize.width / 2, height: y - newSize.height / 2)
            lastOffset = textOffset
        }
        imageRenderedSize = newSize
    }
}

extension Line {
    func applying(_ transform: CGAffineTransform) -> Line {
        Line(
            points: points.map { $0.applying(transform) },
            color: color,
            lineWidth: lineWidth * transform.uniformScale
        )
    }
}

extension CGAffineTransform {
    var uniformScale: CGFloat { sqrt(abs(a * d - b * c)) }
    var rotationDegrees: Double { Double(atan2(b, a)) * 180 / .pi }
}
