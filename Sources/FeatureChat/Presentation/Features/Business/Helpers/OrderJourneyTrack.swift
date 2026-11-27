//
//  OrderJourneyTrack.swift
//  FeatureChat
//
//  The order's steps as nodes on a line: done steps are filled with a check, the current one is
//  ringed, the rest are grey. Used on both sides of an order (buyer's request and order, merchant's
//  order), each with its own labels.
//

import SwiftUI
import WaanguSharedUI

struct OrderJourneyTrack: View {

    let labels: [String]
    /// Index of the current step; `labels.count` means every step is done.
    let current: Int
    /// The current node pulses while the other person has to act.
    var isWaiting = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(labels.indices, id: \.self) { index in
                step(index)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(labels.indices.contains(current) ? labels[current] : (labels.last ?? ""))
    }

    private func step(_ index: Int) -> some View {
        let isDone = index < current
        let isCurrent = index == current
        return VStack(spacing: 6) {
            ZStack {
                // The line to the next node, drawn from this node's centre.
                if index < labels.count - 1 {
                    GeometryReader { proxy in
                        Rectangle()
                            .fill(index < current ? ChatColors.primary : AppColors.chipBorder)
                            .frame(width: proxy.size.width, height: 2)
                            .offset(x: proxy.size.width / 2, y: 11)
                    }
                    .frame(height: 24)
                }
                node(isDone: isDone, isCurrent: isCurrent)
            }
            Text(labels[index])
                .font(.caption.weight(isCurrent ? .semibold : .regular))
                .foregroundStyle(isCurrent ? ChatColors.primary : ChatColors.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }

    private func node(isDone: Bool, isCurrent: Bool) -> some View {
        ZStack {
            Circle()
                .fill(isDone ? ChatColors.primary : ChatColors.cardBackground)
            Circle()
                .strokeBorder(isDone || isCurrent ? ChatColors.primary : AppColors.chipBorder, lineWidth: 2)
            if isDone {
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.white)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.4).combined(with: .opacity))
            } else if isCurrent {
                Circle()
                    .fill(ChatColors.primary)
                    .frame(width: 8, height: 8)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.4).combined(with: .opacity))
            }
        }
        .frame(width: 24, height: 24)
        .background {
            if isCurrent && isWaiting && !reduceMotion { WaitingRing() }
        }
    }
}

/// A ring that grows out of the node and fades, again and again.
private struct WaitingRing: View {
    @State private var expanded = false

    var body: some View {
        Circle()
            .stroke(ChatColors.primary.opacity(expanded ? 0 : 0.35), lineWidth: 10)
            .scaleEffect(expanded ? 1.8 : 1)
            .onAppear {
                withAnimation(.businessEase(1.6).repeatForever(autoreverses: false)) { expanded = true }
            }
    }
}
