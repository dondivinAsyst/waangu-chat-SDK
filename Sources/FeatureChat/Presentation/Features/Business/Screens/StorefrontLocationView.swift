//
//  StorefrontLocationView.swift
//  FeatureChat
//
//  The address and weekly hours of one place, with the server's open / closed state.
//

import SwiftUI
import WaanguSharedUI

struct StorefrontLocationView: View {

    @StateObject private var viewModel: StorefrontLocationViewModel
    private let onOpenCatalog: () -> Void

    init(viewModel: StorefrontLocationViewModel, onOpenCatalog: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onOpenCatalog = onOpenCatalog
    }

    var body: some View {
        let location = viewModel.location
        List {
            Section {
                Text(location.name).font(.title3.weight(.semibold))
                if !location.addressLine.isEmpty {
                    Text(location.addressLine).foregroundStyle(.secondary)
                }
            }

            Section {
                Button { onOpenCatalog() } label: {
                    HStack {
                        Label(BusinessStrings.viewCatalog, systemImage: "square.grid.2x2")
                        Spacer()
                        Image(systemName: "chevron.right").font(.footnote).foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            if let hours = location.hours {
                Section(BusinessStrings.weeklyHours) {
                    if let status = hours.status {
                        LabeledContent(BusinessStrings.hoursStatus, value: BusinessStrings.hoursStatus(status))
                    }
                    LabeledContent(BusinessStrings.fieldTimezone, value: hours.timezone)
                    ForEach(1...7, id: \.self) { day in
                        let slots = hours.intervals.filter { $0.day == day }.sorted { $0.opensAt < $1.opensAt }
                        LabeledContent(
                            BusinessStrings.day(day),
                            value: slots.isEmpty
                                ? BusinessStrings.hoursClosed
                                : slots.map { "\($0.opensAt)–\($0.closesAt)" }.joined(separator: ", ")
                        )
                    }
                    if let checkedAt = hours.checkedAt {
                        Text("\(BusinessStrings.checkedAt) \(checkedAt)").font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle(location.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .alert(BusinessStrings.errorTitle, isPresented: Binding(
            get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
        ) {
            Button(BusinessStrings.ok) { viewModel.dismissError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .tint(ChatColors.primary)
    }
}
