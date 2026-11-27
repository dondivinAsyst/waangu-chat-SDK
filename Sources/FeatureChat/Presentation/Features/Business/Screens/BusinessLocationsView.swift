//
//  BusinessLocationsView.swift
//  FeatureChat
//
//  Établissements et horaires (design v5 · M3b). The places, each with today's hours and its
//  status; a sheet walks from the week to one day's ranges (overlaps are refused by the
//  server, « Hours cannot overlap ») and to the name and address.
//

import SwiftUI
import WaanguSharedUI

struct BusinessLocationsView: View {

    @StateObject private var viewModel: BusinessLocationsViewModel
    private let makeHoursViewModel: (BusinessLocation) -> OpeningHoursViewModel

    /// The place whose sheet is open; `.new` adds one.
    @State private var sheet: SheetTarget?

    init(viewModel: BusinessLocationsViewModel,
         makeHoursViewModel: @escaping (BusinessLocation) -> OpeningHoursViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.makeHoursViewModel = makeHoursViewModel
    }

    fileprivate enum SheetTarget: Identifiable {
        case location(BusinessLocation)
        case new
        var id: String {
            switch self {
            case .location(let location): return location.id
            case .new: return "new"
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BusinessScreenHeader(eyebrow: viewModel.business.displayName, title: BusinessStrings.locationsTitle)
                    .padding(.bottom, -10)
                    .businessRise(0)
                BusinessSectionTitle(title: BusinessStrings.pointsOfSale(viewModel.locations.count))
                    .businessRise(1)
                BusinessRowsCard {
                    if viewModel.locations.isEmpty && !viewModel.isLoading {
                        BusinessEmptyText(text: BusinessStrings.noPlaces)
                    }
                    ForEach(Array(viewModel.locations.enumerated()), id: \.element.id) { index, location in
                        if index > 0 { BusinessDivider() }
                        Button { sheet = .location(location) } label: { row(location) }
                            .buttonStyle(ScaleButtonStyle())
                    }
                }
                .animation(.businessEase(0.4), value: viewModel.locations.map(\.id))
                .businessRise(1)
                BusinessNote(text: BusinessStrings.locationsNote).businessRise(2)
            }
            .padding(.bottom, 110)
        }
        .businessPage()
        .safeAreaInset(edge: .bottom) {
            BusinessPrimaryButton(title: BusinessStrings.addLocation, icon: "plus") { sheet = .new }
                .shadow(color: ChatColors.primary.opacity(0.28), radius: 8, y: 6)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .businessRise(3)
        }
        .overlay { if viewModel.isLoading && viewModel.locations.isEmpty { BusinessSkeletonPage(kind: .list(rows: 3)) } }
        .businessNavigationBar()
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .sheet(item: $sheet) { target in
            switch target {
            case .location(let location):
                LocationSheet(location: location, hours: makeHoursViewModel(location), locations: viewModel) {
                    sheet = nil
                    Task { await viewModel.load() }
                }
                .businessSheetStyle([.large])
            case .new:
                LocationForm(location: nil, locations: viewModel, onCancel: { sheet = nil }, onSaved: { sheet = nil })
                    .padding(.horizontal, 16)
                    .padding(.top, 28)
                    .businessSheetStyle([.height(340)])
            }
        }
        .tint(ChatColors.primary)
    }

    /// Name (600), address, today's hours; the status pill on the right.
    private func row(_ location: BusinessLocation) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(location.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(ChatColors.primaryText)
                if !location.addressLine.isEmpty {
                    Text(location.addressLine)
                        .font(.system(size: 13))
                        .foregroundStyle(ChatColors.secondaryText)
                }
                Text(BusinessStrings.todayHours(HoursText.today(location.hours)))
                    .font(.system(size: 13).monospacedDigit())
                    .foregroundStyle(ChatColors.primaryText.opacity(0.8))
                    .padding(.top, 4)
            }
            Spacer(minLength: 8)
            if let status = location.hours?.status {
                let open = status.uppercased() == "OPEN"
                HStack(spacing: 6) {
                    Circle().fill(open ? ChatColors.primary : ChatColors.secondaryText).frame(width: 8, height: 8)
                    Text(BusinessStrings.hoursStatus(status))
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(open ? ChatColors.primary : ChatColors.secondaryText)
                .padding(.top, 2)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.tertiary)
                .padding(.top, 4)
        }
        .multilineTextAlignment(.leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }
}

/// Opening hours as text: « 08:00 – 17:00 », ranges joined with « · », or « Fermé ».
enum HoursText {
    static func ranges(_ intervals: [OpeningInterval]) -> String {
        guard !intervals.isEmpty else { return BusinessStrings.closedToday }
        return intervals.map { "\($0.opensAt) – \($0.closesAt)" }.joined(separator: " · ")
    }

    /// Monday is day 1, as the server numbers them.
    static func today(_ hours: OpeningHours?) -> String {
        let weekday = Calendar(identifier: .gregorian).component(.weekday, from: Date())
        let day = weekday == 1 ? 7 : weekday - 1
        return ranges(hours?.intervals.filter { $0.day == day } ?? [])
    }
}

// MARK: - Sheet

/// Week → day → name and address, in one sheet whose steps slide.
private struct LocationSheet: View {
    let location: BusinessLocation
    @StateObject private var hours: OpeningHoursViewModel
    @ObservedObject var locations: BusinessLocationsViewModel
    let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step: Step = .week

    enum Step: Equatable { case week, day(Int), edit }

    init(location: BusinessLocation, hours: OpeningHoursViewModel, locations: BusinessLocationsViewModel,
         onClose: @escaping () -> Void) {
        self.location = location
        _hours = StateObject(wrappedValue: hours)
        self.locations = locations
        self.onClose = onClose
    }

    var body: some View {
        ScrollView {
            Group {
                switch step {
                case .week: week
                case .day(let day): dayEditor(day)
                case .edit:
                    LocationForm(location: location, locations: locations,
                                 onCancel: { step = .week }, onSaved: onClose)
                }
            }
            .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 14)))
            .padding(.horizontal, 16)
            .padding(.top, 28)
            .padding(.bottom, 30)
        }
        .animation(.businessEase(0.38), value: step)
        .task { await hours.load() }
    }

    private var week: some View {
        VStack(alignment: .leading, spacing: 0) {
            title(location.name, location.addressLine)
            Text(BusinessStrings.openingHours)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ChatColors.secondaryText)
                .padding(.horizontal, 4)
                .padding(.bottom, 8)
            VStack(spacing: 0) {
                ForEach(1...7, id: \.self) { day in
                    if day > 1 { BusinessDivider() }
                    Button { step = .day(day) } label: {
                        HStack(spacing: 12) {
                            Text(BusinessStrings.day(day))
                                .foregroundStyle(ChatColors.primaryText)
                                .frame(width: 92, alignment: .leading)
                            let slots = hours.slots(on: day)
                            Text(slots.isEmpty ? BusinessStrings.closedToday
                                               : slots.map { "\(time($0.opensAt)) – \(time($0.closesAt))" }.joined(separator: " · "))
                                .foregroundStyle(slots.isEmpty ? ChatColors.secondaryText : ChatColors.primaryText)
                                .monospacedDigit()
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .font(.system(size: 16))
                        .padding(.horizontal, 16)
                        .frame(height: 48)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(ScaleButtonStyle())
                }
            }
            .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            BusinessButtonPair(
                secondary: BusinessSecondaryButton(title: BusinessStrings.close, action: onClose),
                primary: BusinessPrimaryButton(title: BusinessStrings.nameAndAddress, icon: "pencil") { step = .edit })
                .padding(.top, 14)
        }
    }

    /// One day's ranges: two times per row and a bin; « Ajouter une plage »; the server's
    /// refusal (overlap) in red under the card.
    private func dayEditor(_ day: Int) -> some View {
        let slots = hours.slots(on: day)
        return VStack(alignment: .leading, spacing: 0) {
            title(BusinessStrings.day(day), location.name)
            VStack(spacing: 0) {
                ForEach(slots) { slot in
                    HStack(spacing: 8) {
                        timeField(slot, opens: true)
                        Text(BusinessStrings.rangeTo).foregroundStyle(ChatColors.secondaryText)
                        timeField(slot, opens: false)
                        Button { hours.removeSlot(slot) } label: {
                            Image(systemName: "trash")
                                .foregroundStyle(ChatColors.secondaryText)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(ScaleButtonStyle())
                        .accessibilityLabel(BusinessStrings.remove)
                    }
                    .padding(.leading, 16)
                    .padding(.trailing, 8)
                    .padding(.vertical, 8)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
                if slots.isEmpty {
                    Text(BusinessStrings.closedThisDay)
                        .font(.system(size: 15))
                        .foregroundStyle(ChatColors.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                }
                BusinessDivider()
                Button { hours.addSlot(on: day) } label: {
                    Label(BusinessStrings.addRange, systemImage: "plus")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(ChatColors.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .frame(height: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(ScaleButtonStyle())
            }
            .padding(.vertical, 4)
            .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .animation(.businessEase(0.35), value: slots.map(\.id))
            if let message = hours.errorMessage {
                Label(message, systemImage: "exclamationmark.circle")
                    .font(.system(size: 14))
                    .foregroundStyle(AppColors.statusDanger)
                    .padding(.horizontal, 4)
                    .padding(.top, 10)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            BusinessButtonPair(
                secondary: BusinessSecondaryButton(title: BusinessStrings.back) {
                    hours.dismissError()
                    step = .week
                },
                primary: BusinessPrimaryButton(title: BusinessStrings.save, icon: "checkmark", isWorking: hours.isSaving) {
                    Task {
                        await hours.save()
                        if hours.errorMessage == nil { step = .week }
                    }
                })
                .padding(.top, 14)
        }
        .animation(.businessEase(0.35), value: hours.errorMessage)
    }

    /// `.tm`: a grey 44 pt field holding the time.
    private func timeField(_ slot: OpeningHoursViewModel.Slot, opens: Bool) -> some View {
        DatePicker("", selection: Binding(
            get: { opens ? slot.opensAt : slot.closesAt },
            set: { value in
                guard let index = hours.slots.firstIndex(where: { $0.id == slot.id }) else { return }
                if opens { hours.slots[index].opensAt = value } else { hours.slots[index].closesAt = value }
                hours.dismissError()
            }), displayedComponents: .hourAndMinute)
            .labelsHidden()
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(Color(.systemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func title(_ title: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.system(size: 20, weight: .semibold)).foregroundStyle(ChatColors.primaryText)
            if !subtitle.isEmpty {
                Text(subtitle).font(.system(size: 14)).foregroundStyle(ChatColors.secondaryText)
            }
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 12)
    }

    private func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
    }
}

/// « Nom » and « Adresse », then « Annuler » and « Enregistrer » (or « Ajouter » for a new place).
private struct LocationForm: View {
    let location: BusinessLocation?
    @ObservedObject var locations: BusinessLocationsViewModel
    let onCancel: () -> Void
    let onSaved: () -> Void

    @State private var name = ""
    @State private var address = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(location == nil ? BusinessStrings.addLocation : BusinessStrings.editLocation)
                .font(.system(size: 20, weight: .semibold))
                .padding(.horizontal, 4)
            BusinessFieldLabel(text: BusinessStrings.nameLabel)
            BusinessTextField(placeholder: BusinessStrings.locationNamePlaceholder, text: $name)
            BusinessFieldLabel(text: BusinessStrings.address)
            BusinessTextField(placeholder: BusinessStrings.addressPlaceholder, text: $address)
            if let message = locations.errorMessage {
                Text(message)
                    .font(.system(size: 14))
                    .foregroundStyle(AppColors.statusDanger)
                    .padding(.horizontal, 4)
                    .padding(.top, 10)
            }
            BusinessButtonPair(
                secondary: BusinessSecondaryButton(title: BusinessStrings.cancel) {
                    locations.dismissError()
                    onCancel()
                },
                primary: BusinessPrimaryButton(title: location == nil ? BusinessStrings.create : BusinessStrings.save,
                                               icon: "checkmark", isWorking: locations.isSaving) { save() })
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                .padding(.top, 16)
        }
        .onAppear {
            name = location?.name ?? ""
            address = location?.addressLine1 ?? ""
        }
    }

    private func save() {
        var draft = location.map {
            LocationDraft(name: $0.name, countryCode: $0.countryCode ?? "", addressLine1: $0.addressLine1,
                          city: $0.city, postalCode: $0.postalCode, timezone: $0.timezone, isActive: $0.isActive)
        } ?? locations.newDraft()
        draft.name = name.trimmingCharacters(in: .whitespaces)
        draft.addressLine1 = address.trimmingCharacters(in: .whitespaces)
        Task { if await locations.save(draft, editing: location) { onSaved() } }
    }
}
