import SwiftUI
import UIKit

/// An emoji placed on the media. Position and size are relative to the media, so
/// they survive any change of its on-screen size.
struct EditorSticker: Identifiable, Equatable {
    let id = UUID()
    var emoji: String
    /// 0…1 on both axes of the media.
    var center = CGPoint(x: 0.5, y: 0.5)
    /// Font size as a fraction of the media's width.
    var sizeRatio: CGFloat = 0.22
    var rotationDegrees: Double = 0
}

/// Every sticker on the media, each moved, pinched and rotated on its own.
struct StickerLayerView: View {
    @Binding var stickers: [EditorSticker]
    let canvasSize: CGSize
    let containerSize: CGSize
    @Binding var isDragging: Bool
    @Binding var isInDeleteZone: Bool

    var body: some View {
        ZStack {
            ForEach($stickers) { $sticker in
                StickerItemView(
                    sticker: $sticker,
                    canvasSize: canvasSize,
                    onDrag: { center in
                        isDragging = true
                        isInDeleteZone = StoryTextDeleteZoneMetrics.contains(containerPoint(center))
                    },
                    onDrop: { center in
                        let shouldDelete = StoryTextDeleteZoneMetrics.contains(containerPoint(center))
                        isDragging = false
                        isInDeleteZone = false
                        if shouldDelete { stickers.removeAll { $0.id == sticker.id } }
                        return shouldDelete
                    }
                )
            }
        }
        .frame(width: canvasSize.width, height: canvasSize.height)
    }

    /// Canvas points to the editor's points: the canvas is centred in the container.
    private func containerPoint(_ point: CGPoint) -> CGPoint {
        CGPoint(
            x: point.x + (containerSize.width - canvasSize.width) / 2,
            y: point.y + (containerSize.height - canvasSize.height) / 2
        )
    }
}

private struct StickerItemView: View {
    @Binding var sticker: EditorSticker
    let canvasSize: CGSize
    let onDrag: (CGPoint) -> Void
    /// Returns true when the drop removed the sticker.
    let onDrop: (CGPoint) -> Bool

    @State private var dragStart: CGPoint?
    @State private var pinchStart: CGFloat?
    @State private var rotationStart: Double?

    private var point: CGPoint {
        CGPoint(x: sticker.center.x * canvasSize.width, y: sticker.center.y * canvasSize.height)
    }

    var body: some View {
        Text(sticker.emoji)
            .font(.system(size: sticker.sizeRatio * canvasSize.width))
            .fixedSize()
            .rotationEffect(.degrees(sticker.rotationDegrees))
            .contentShape(Rectangle())
            .gesture(drag.simultaneously(with: pinch).simultaneously(with: rotate))
            .position(point)
    }

    private var drag: some Gesture {
        DragGesture(coordinateSpace: .global)
            .onChanged { value in
                let start = dragStart ?? point
                dragStart = start
                setPoint(CGPoint(x: start.x + value.translation.width, y: start.y + value.translation.height))
                onDrag(point)
            }
            .onEnded { _ in
                dragStart = nil
                guard !onDrop(point) else { return }
                sticker.center = CGPoint(
                    x: min(max(sticker.center.x, 0), 1),
                    y: min(max(sticker.center.y, 0), 1)
                )
            }
    }

    private var pinch: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                let start = pinchStart ?? sticker.sizeRatio
                pinchStart = start
                sticker.sizeRatio = min(max(start * value, 0.06), 0.9)
            }
            .onEnded { _ in pinchStart = nil }
    }

    private var rotate: some Gesture {
        RotationGesture()
            .onChanged { angle in
                let start = rotationStart ?? sticker.rotationDegrees
                rotationStart = start
                sticker.rotationDegrees = start + angle.degrees
            }
            .onEnded { _ in rotationStart = nil }
    }

    private func setPoint(_ new: CGPoint) {
        guard canvasSize.width > 0, canvasSize.height > 0 else { return }
        sticker.center = CGPoint(x: new.x / canvasSize.width, y: new.y / canvasSize.height)
    }
}

extension EditorSticker {
    /// Draws the sticker into the current UIKit context, for the exported photo.
    func draw(in size: CGSize, context: CGContext) {
        let text = NSAttributedString(
            string: emoji,
            attributes: [.font: UIFont.systemFont(ofSize: sizeRatio * size.width)]
        )
        let bounds = text.size()
        context.saveGState()
        context.translateBy(x: center.x * size.width, y: center.y * size.height)
        context.rotate(by: CGFloat(rotationDegrees) * .pi / 180)
        text.draw(at: CGPoint(x: -bounds.width / 2, y: -bounds.height / 2))
        context.restoreGState()
    }
}
