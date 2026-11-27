//
//  ReportMessageSheet.swift
//  FeatureChat
//
//  MESSENGER-22.1 — report a message to the platform's moderation, with one of
//  the reasons the server knows and an optional comment.
//

import SwiftUI
import WaanguSharedUI

struct ReportMessageSheet: View {
    let t: (String) -> String
    let onReport: (MessageReportReason, String?) -> Void
    let onCancel: () -> Void

    // UI-only state: the choice being made in this sheet.
    @State private var reason: MessageReportReason?
    @State private var comment = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(MessageReportReason.allCases) { candidate in
                        Button {
                            reason = candidate
                        } label: {
                            HStack {
                                Text(label(candidate))
                                    .foregroundStyle(.primary)
                                Spacer()
                                if reason == candidate {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(ChatColors.primary)
                                }
                            }
                        }
                    }
                } footer: {
                    Text(t(ChatTranslationKeys.REPORT_SUBTITLE))
                }

                Section {
                    TextField(t(ChatTranslationKeys.REPORT_COMMENT), text: $comment, axis: .vertical)
                        .lineLimit(1...4)
                }
            }
            .navigationTitle(t(ChatTranslationKeys.REPORT_TITLE))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(t(ChatTranslationKeys.CHAT_CANCEL), action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(t(ChatTranslationKeys.MENU_REPORT)) {
                        if let reason { onReport(reason, comment) }
                    }
                    .disabled(reason == nil)
                    .tint(.red)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func label(_ reason: MessageReportReason) -> String {
        switch reason {
        case .spam:          return t(ChatTranslationKeys.REPORT_REASON_SPAM)
        case .abuse:         return t(ChatTranslationKeys.REPORT_REASON_ABUSE)
        case .harassment:    return t(ChatTranslationKeys.REPORT_REASON_HARASSMENT)
        case .inappropriate: return t(ChatTranslationKeys.REPORT_REASON_INAPPROPRIATE)
        case .violence:      return t(ChatTranslationKeys.REPORT_REASON_VIOLENCE)
        case .falseInfo:     return t(ChatTranslationKeys.REPORT_REASON_FALSE_INFO)
        case .hateSpeech:    return t(ChatTranslationKeys.REPORT_REASON_HATE_SPEECH)
        case .scam:          return t(ChatTranslationKeys.REPORT_REASON_SCAM)
        case .other:         return t(ChatTranslationKeys.REPORT_REASON_OTHER)
        }
    }
}
