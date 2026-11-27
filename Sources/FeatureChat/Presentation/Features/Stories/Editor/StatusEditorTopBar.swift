import SwiftUI
import WaanguCoreKit

// MARK: - StatusEditorTopBar.swift
struct StatusEditorTopBar: View {
    let dismiss: DismissAction?
    var onSend: () -> Void
    var openColorSelector:Bool = false
    var openTextStyleSelector : Bool = false
    @Binding var text: String
    let translationService: (any TranslationServiceProtocol)?
    
    // 👇 external functions (callbacks) you can pass in
    var onTextTapped: () -> Void
    var onAppearTab : () -> Void
    var onPaletteTapped: () -> Void
    
    init(
        dismiss: DismissAction?,
        onSend: @escaping () -> Void,
        openColorSelector: Bool = false,
        openTextStyleSelector: Bool = false,
        translationService: (any TranslationServiceProtocol)? = nil,
        text: Binding<String>,
        onTextTapped: @escaping () -> Void,
        onAppearTab: @escaping () -> Void,
        onPaletteTapped: @escaping () -> Void
    ) {
        self.dismiss = dismiss
        self.onSend = onSend
        self.openColorSelector = openColorSelector
        self.openTextStyleSelector = openTextStyleSelector
        self.translationService = translationService
        self._text = text
        self.onTextTapped = onTextTapped
        self.onAppearTab = onAppearTab
        self.onPaletteTapped = onPaletteTapped
    }
   
    
    var body: some View {
        HStack {
            // Done button
            Button(action: {    if openColorSelector {
                onPaletteTapped()
            } else if openTextStyleSelector {
                onTextTapped()
            } else {
                if text.isEmpty {
                    dismiss?()
                }else{
                    onSend()
//                    dismiss?()
                    onAppearTab()
                }
              
            } }) {
                // One liquid-glass capsule that stretches from a circle (X, to
                // leave) to a pill ("Done", to post): a 44 pt capsule is a
                // circle, so the glass morphs instead of being swapped, and the
                // two labels cross-fade inside it.
                // The outgoing label fades quickly, the incoming one a beat
                // later, and both are clipped to the glass so neither spills
                // out while the pill is still changing width.
                ZStack {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .semibold))
                        .opacity(text.isEmpty ? 1 : 0)
                        .scaleEffect(text.isEmpty ? 1 : 0.5)
                        .animation(text.isEmpty ? .easeOut(duration: 0.2).delay(0.1) : .easeIn(duration: 0.1),
                                   value: text.isEmpty)
                    Text(t(ChatTranslationKeys.STORIES_DONE))
                        .font(.system(size: 17, weight: .semibold))
                        .fixedSize()
                        .opacity(text.isEmpty ? 0 : 1)
                        .scaleEffect(text.isEmpty ? 0.7 : 1)
                        .animation(text.isEmpty ? .easeIn(duration: 0.1) : .easeOut(duration: 0.2).delay(0.1),
                                   value: text.isEmpty)
                }
                .foregroundStyle(.primary)
                .frame(width: text.isEmpty ? 44 : doneWidth, height: 44)
                .clipShape(Capsule())
                .editorGlass(in: Capsule())
                .contentShape(Capsule())
                .animation(.spring(response: 0.35, dampingFraction: 0.8), value: text.isEmpty)
            }
            .buttonStyle(.plain)
            
            Spacer()
            if !openTextStyleSelector {
                
                // "T" Button
                Button(action: { onTextTapped() }) {
                    Circle()
                        .fill(Color(red: 0.6, green: 0.3, blue: 0.3))
                        .frame(width: 44, height: 44)
                        .overlay(
                            Text("T")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(.white)
                        )
                }
            }
            if !openColorSelector{
                
                // Palette Button
                       Button(action: { onPaletteTapped() }) {
                           Circle()
                               .fill(Color(red: 0.6, green: 0.3, blue: 0.3))
                               .frame(width: 44, height: 44)
                               .overlay(
                                   Image(systemName: "paintpalette")
                                       .resizable()
                                       .scaledToFit()
                                       .frame(width: 24, height: 24)
                                       .foregroundColor(.white)
                               )
                       }
            }
       
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .ignoresSafeArea(.keyboard)
    }

    /// The pill's width for "Done": its label plus the side padding.
    private var doneWidth: CGFloat {
        let label = t(ChatTranslationKeys.STORIES_DONE) as NSString
        let width = label.size(withAttributes: [.font: UIFont.systemFont(ofSize: 17, weight: .semibold)]).width
        return ceil(width) + 40
    }

    private func t(_ key: String, args: [String] = []) -> String {
        translationService?.resolve(key: key, module: ChatTranslationKeys.MODULE, args: args).value ?? key
    }
}




private extension View {
    /// iOS 26 liquid glass; a material of the same shape before it.
    @ViewBuilder
    func editorGlass<S: Shape>(in shape: S) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.interactive(), in: shape)
        } else {
            self.background(.ultraThinMaterial, in: shape)
        }
    }
}
