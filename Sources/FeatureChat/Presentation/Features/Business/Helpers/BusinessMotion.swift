//
//  BusinessMotion.swift
//  FeatureChat
//
//  How every Business screen moves, as the design specifies it: one easing curve
//  (`cubic-bezier(.2,.8,.2,1)`: quick start, soft landing) and the « rise » sections make when a
//  screen opens (0.6 s, 14 pt up, 80 ms apart).
//

import SwiftUI

extension Animation {
    static func businessEase(_ duration: Double) -> Animation {
        .timingCurve(0.2, 0.8, 0.2, 1, duration: duration)
    }
}

/// A section fades in while rising 14 pt, `index` × 80 ms after the screen opens. With Reduce
/// Motion it only fades.
struct BusinessRise: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 14)
            .onAppear {
                withAnimation(.businessEase(0.6).delay(Double(index) * 0.08)) { shown = true }
            }
    }
}

extension View {
    func businessRise(_ index: Int) -> some View {
        modifier(BusinessRise(index: index))
    }
}
