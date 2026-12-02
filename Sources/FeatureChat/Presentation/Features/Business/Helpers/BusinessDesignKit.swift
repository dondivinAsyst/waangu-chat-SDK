//
//  BusinessDesignKit.swift
//  FeatureChat
//
//  The pieces every Business screen of the design (v5) is made of, with the design's values:
//  section titles, white cards of rows, notes, the two button styles, inputs, chips, the
//  segmented control, initials, sheets and toasts. Colours come from `AppColors` only.
//

import SwiftUI
import WaanguSharedUI

// MARK: - Page

extension View {
    /// The grey page every Business screen sits on.
    func businessPage() -> some View {
        background(Color(.systemGroupedBackground).ignoresSafeArea())
    }
}

// MARK: - Section, card, rows, note

/// `.sec`: 13/500 grey, 20 pt above, 32 pt from the edges, 8 pt below.
struct BusinessSectionTitle: View {
    let title: String
    var trailing: String?

    var body: some View {
        HStack {
            Text(title)
            Spacer(minLength: 8)
            if let trailing { Text(trailing) }
        }
        .font(.system(size: 13, weight: .medium))
        .foregroundStyle(ChatColors.secondaryText)
        .padding(.top, 20)
        .padding(.horizontal, 32)
        .padding(.bottom, 8)
    }
}

/// `.card`: white, radius 22, 16 pt from the edges. Rows are separated with `BusinessDivider`.
struct BusinessRowsCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .background(ChatColors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .padding(.horizontal, 16)
    }
}

/// The 1 pt line between two rows (`.row+.row`), optionally starting after the icon column.
struct BusinessDivider: View {
    var leading: CGFloat = 0

    var body: some View {
        Rectangle()
            .fill(ChatColors.separator.opacity(0.45))
            .frame(height: 1)
            .padding(.leading, leading)
    }
}

/// `.row`: icon, title over a grey sub line, trailing value or chevron; 56 pt tall at least.
struct BusinessRow: View {
    var icon: String?
    let title: String
    var subtitle: String?
    var value: String?
    var showsChevron = true
    var tint: Color = ChatColors.primaryText

    var body: some View {
        HStack(spacing: 12) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .regular))
                    .foregroundStyle(ChatColors.primary)
                    .frame(width: 24)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.appCallout)
                    .foregroundStyle(tint)
                if let subtitle {
                    Text(subtitle)
                        .font(.appFootnote)
                        .foregroundStyle(ChatColors.secondaryText)
                        .multilineTextAlignment(.leading)
                }
            }
            Spacer(minLength: 8)
            if let value {
                Text(value)
                    .font(.appSubheadline)
                    .foregroundStyle(ChatColors.secondaryText)
                    .lineLimit(1)
            }
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }
}

/// A row that does something when tapped.
struct BusinessRowButton: View {
    var icon: String?
    let title: String
    var subtitle: String?
    var value: String?
    var showsChevron = true
    var tint: Color = ChatColors.primaryText
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            BusinessRow(icon: icon, title: title, subtitle: subtitle, value: value,
                        showsChevron: showsChevron, tint: tint)
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

/// `.note`: 13 pt, line height 1.4, grey, 10 pt below the card, 32 pt from the edges.
struct BusinessNote: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.appFootnote)
            .lineSpacing(3)
            .foregroundStyle(ChatColors.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 10)
            .padding(.horizontal, 32)
    }
}

/// An empty card's centred message.
struct BusinessEmptyText: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.appSubheadline)
            .foregroundStyle(ChatColors.secondaryText)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .padding(.horizontal, 16)
    }
}

// MARK: - Buttons

/// `.btn2`: white pill, 52 pt, 1.5 pt grey ring, 16/600.
struct BusinessSecondaryButton: View {
    let title: String
    var icon: String?
    var tint: Color = ChatColors.primary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon).font(.system(size: 16, weight: .semibold)) }
                Text(title).lineLimit(1)
            }
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(Capsule().fill(ChatColors.cardBackground))
            .overlay(Capsule().strokeBorder(AppColors.chipBorder, lineWidth: 1.5))
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

/// A pair of buttons side by side: the secondary one takes 1 part, the primary 1.5.
struct BusinessButtonPair: View {
    let secondary: BusinessSecondaryButton
    let primary: BusinessPrimaryButton

    var body: some View {
        GeometryReader { proxy in
            let unit = (proxy.size.width - 10) / 2.5
            HStack(spacing: 10) {
                secondary.frame(width: unit)
                primary.frame(width: unit * 1.5)
            }
        }
        .frame(height: 52)
    }
}

// MARK: - Inputs

/// `.lbl`: 13/500 grey, 12 pt above, 6 pt below.
struct BusinessFieldLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(ChatColors.secondaryText)
            .padding(.top, 12)
            .padding(.horizontal, 4)
            .padding(.bottom, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// `.inp`: white, radius 16, 50 pt, 17 pt text; multi-line from 96 pt.
struct BusinessTextField: View {
    let placeholder: String
    @Binding var text: String
    var multiline = false
    var keyboard: UIKeyboardType = .default

    var body: some View {
        Group {
            if multiline {
                TextField(placeholder, text: $text, axis: .vertical)
                    .lineLimit(4...10)
                    .lineSpacing(4)
                    .padding(.vertical, 12)
                    .frame(minHeight: 96, alignment: .topLeading)
            } else {
                TextField(placeholder, text: $text)
                    .keyboardType(keyboard)
                    .frame(height: 50)
            }
        }
        .font(.system(size: 17))
        .foregroundStyle(ChatColors.primaryText)
        .padding(.horizontal, 16)
        .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: AppCornerRadius.lg, style: .continuous))
    }
}

// MARK: - Chips, segmented control, initials, badge

/// `.chip`: 36 pt, 14 pt padding, 15/500. On: primary with white text. Off: white.
struct BusinessChip: View {
    let title: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(isOn ? Color.white : ChatColors.primaryText)
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(Capsule().fill(isOn ? ChatColors.primary : ChatColors.cardBackground))
                .overlay(Capsule().strokeBorder(Color.black.opacity(isOn ? 0 : 0.08), lineWidth: 0.5))
                .animation(.easeInOut(duration: 0.3), value: isOn)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// `.seg`: grey track, radius 20, 3 pt inset; a white knob slides under the chosen label (0.38 s).
struct BusinessSegmented<Value: Hashable>: View {
    let options: [(Value, String)]
    @Binding var selection: Value

    var body: some View {
        GeometryReader { proxy in
            let count = CGFloat(max(options.count, 1))
            let width = (proxy.size.width - 6) / count
            let index = CGFloat(options.firstIndex { $0.0 == selection } ?? 0)
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(ChatColors.cardBackground)
                    .shadow(color: .black.opacity(0.1), radius: 2, y: 1)
                    .frame(width: width, height: 34)
                    .offset(x: 3 + width * index)
                HStack(spacing: 0) {
                    ForEach(options, id: \.0) { value, label in
                        Button { selection = value } label: {
                            Text(label)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(selection == value ? ChatColors.primaryText : ChatColors.secondaryText)
                                .frame(width: width, height: 34)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selection == value ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 3)
            }
            .frame(height: 40)
            .background(RoundedRectangle(cornerRadius: AppCornerRadius.xl, style: .continuous).fill(AppColors.chipBorder))
            .animation(.businessEase(0.38), value: selection)
        }
        .frame(height: 40)
        .padding(.horizontal, 16)
    }
}

/// `.ini`: a name's initials on a pale primary circle (40 pt, 14/600).
struct BusinessInitials: View {
    let name: String
    var size: CGFloat = 40

    var body: some View {
        Text(Self.initials(of: name))
            .font(.system(size: size * 0.35, weight: .semibold))
            .foregroundStyle(ChatColors.primary)
            .frame(width: size, height: size)
            .background(Circle().fill(ChatColors.primary.opacity(0.12)))
            .accessibilityHidden(true)
    }

    static func initials(of name: String) -> String {
        let parts = name.split(separator: " ").prefix(2)
        let letters = parts.compactMap(\.first).map { String($0).uppercased() }.joined()
        return letters.isEmpty ? "?" : letters
    }
}

/// A small status pill: a dot and a label (13/600) on a soft tint of the same colour.
struct BusinessStatusPill: View {
    let text: String
    var tint: Color = ChatColors.primary

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(tint).frame(width: 8, height: 8)
            Text(text).font(.system(size: 13, weight: .semibold))
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Capsule().fill(tint.opacity(0.12)))
    }
}

// MARK: - Sheets and toasts

extension View {
    /// `.sheet`: grey background, top radius 28, grab handle.
    func businessSheetStyle(_ detents: Set<PresentationDetent> = [.medium, .large]) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .presentationDetents(detents)
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(28)
    }

    /// `.toast`: a dark rounded card 16 pt from the edges, above the bottom bar, for 2.6 s.
    func businessToast(_ message: Binding<String?>) -> some View {
        modifier(BusinessToastModifier(message: message))
    }
}

private struct BusinessToastModifier: ViewModifier {
    @Binding var message: String?
    @State private var hideTask: Task<Void, Never>?

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let message {
                Text(message)
                    .font(.system(size: 14))
                    .lineSpacing(2)
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color.black.opacity(0.85), in: RoundedRectangle(cornerRadius: AppCornerRadius.lg, style: .continuous))
                    .shadow(color: .black.opacity(0.18), radius: 12, y: 8)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 96)
                    .transition(.opacity.combined(with: .offset(y: 16)))
                    .accessibilityAddTraits(.updatesFrequently)
                    .onAppear { scheduleHide() }
                    .onChange(of: message) { _, _ in scheduleHide() }
            }
        }
        .animation(.businessEase(0.38), value: message)
    }

    private func scheduleHide() {
        hideTask?.cancel()
        hideTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.6))
            guard !Task.isCancelled else { return }
            message = nil
        }
    }
}

/// The bar fixed at the bottom of a screen whose page shows through a fade (personal screens).
struct BusinessFadedBottomBar<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 8)
            .background(
                LinearGradient(
                    stops: [.init(color: Color(.systemGroupedBackground).opacity(0), location: 0),
                            .init(color: Color(.systemGroupedBackground), location: 0.3)],
                    startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            )
    }
}

// MARK: - Wrapping

/// Lays children out left to right, starting a new line when the next one does not fit.
struct BusinessWrapLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.map { $0.map { $0.size.height }.max() ?? 0 }.reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: proposal.width ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            let height = row.map { $0.size.height }.max() ?? 0
            for item in row {
                subviews[item.index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(item.size))
                x += item.size.width + spacing
            }
            y += height + spacing
        }
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> [[(index: Int, size: CGSize)]] {
        var rows: [[(index: Int, size: CGSize)]] = [[]]
        var x: CGFloat = 0
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            if x + size.width > width, !(rows.last?.isEmpty ?? true) {
                rows.append([])
                x = 0
            }
            rows[rows.count - 1].append((index, size))
            x += size.width + spacing
        }
        return rows
    }
}

