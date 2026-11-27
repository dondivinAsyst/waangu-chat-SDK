//
//  OpeningHoursView.swift
//  FeatureChat
//
//  The weekly schedule of one location. Monday is day 1; a slot that would cross
//  midnight is cut in two by the person editing, and the form says so.
//

import SwiftUI
import WaanguSharedUI

struct OpeningHoursView: View {

    @StateObject private var viewModel: OpeningHoursViewModel

    init(viewModel: OpeningHoursViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        Form {
            Section {
                LabeledContent(BusinessStrings.fieldTimezone, value: viewModel.timezone)
                if let status = viewModel.status {
                    LabeledContent(BusinessStrings.hoursStatus, value: status)
                }
            } footer: {
                Text(BusinessStrings.hoursHint)
            }

            ForEach(1...7, id: \.self) { day in
                Section(BusinessStrings.day(day)) {
                    let slots = viewModel.slots(on: day)
                    if slots.isEmpty {
                        Text(BusinessStrings.hoursClosed).foregroundStyle(.secondary)
                    }
                    ForEach(slots) { slot in
                        slotRow(slot)
                    }
                    Button(BusinessStrings.hoursAddSlot) { viewModel.addSlot(on: day) }
                }
            }
        }
        .navigationTitle("\(BusinessStrings.hoursTitle) · \(viewModel.location.name)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(BusinessStrings.save) { Task { await viewModel.save() } }
                    .disabled(viewModel.isSaving || viewModel.isLoading)
            }
        }
        .overlay { if viewModel.isLoading { BusinessSkeletonPage(kind: .list(rows: 7), showsHeader: false) } else if viewModel.isSaving { ProgressView() } }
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

    private func slotRow(_ slot: OpeningHoursViewModel.Slot) -> some View {
        HStack {
            DatePicker(BusinessStrings.hoursOpens, selection: binding(slot, \.opensAt), displayedComponents: .hourAndMinute)
            DatePicker(BusinessStrings.hoursCloses, selection: binding(slot, \.closesAt), displayedComponents: .hourAndMinute)
        }
        .swipeActions {
            Button(role: .destructive) { viewModel.removeSlot(slot) } label: { Image(systemName: "trash") }
        }
    }

    /// A binding into one slot of the view model, found by its id (the array reorders).
    private func binding(_ slot: OpeningHoursViewModel.Slot, _ keyPath: WritableKeyPath<OpeningHoursViewModel.Slot, Date>) -> Binding<Date> {
        Binding(
            get: { viewModel.slots.first { $0.id == slot.id }?[keyPath: keyPath] ?? slot[keyPath: keyPath] },
            set: { newValue in
                guard let index = viewModel.slots.firstIndex(where: { $0.id == slot.id }) else { return }
                viewModel.slots[index][keyPath: keyPath] = newValue
            }
        )
    }
}
