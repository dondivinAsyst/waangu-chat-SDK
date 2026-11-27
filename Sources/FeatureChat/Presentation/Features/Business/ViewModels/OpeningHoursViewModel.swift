//
//  OpeningHoursViewModel.swift
//  FeatureChat
//
//  The weekly schedule of one location. Slots are edited as minutes since midnight and
//  sent as `HH:mm`.
//

import Foundation

@MainActor
final class OpeningHoursViewModel: ObservableObject {

    /// One editable slot.
    struct Slot: Identifiable, Equatable {
        let id = UUID()
        var day: Int
        var opensAt: Date
        var closesAt: Date
    }

    let business: BusinessSummary
    let location: BusinessLocation

    @Published var timezone: String
    @Published var slots: [Slot] = []
    /// What the server said about now (`status`), as read.
    @Published private(set) var status: String?
    @Published private(set) var isLoading = false
    @Published private(set) var isSaving = false
    @Published var errorMessage: String?
    @Published private(set) var didSave = false

    private let useCases: any BusinessSpacesUseCasesProtocol
    private let calendar = Calendar(identifier: .gregorian)

    init(business: BusinessSummary, location: BusinessLocation, useCases: any BusinessSpacesUseCasesProtocol) {
        self.business = business
        self.location = location
        self.useCases = useCases
        self.timezone = location.timezone ?? TimeZone.current.identifier
    }

    func slots(on day: Int) -> [Slot] {
        slots.filter { $0.day == day }.sorted { $0.opensAt < $1.opensAt }
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let hours = try await useCases.hours(businessId: business.id, locationId: location.id)
            timezone = hours.timezone
            status = hours.status
            slots = hours.intervals.compactMap(makeSlot)
            errorMessage = nil
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    /// A new slot on `day`, 08:00 to 17:00 to start from.
    func addSlot(on day: Int) {
        slots.append(Slot(day: day, opensAt: time(hour: 8), closesAt: time(hour: 17)))
    }

    func removeSlot(_ slot: Slot) {
        slots.removeAll { $0.id == slot.id }
    }

    func save() async {
        guard !isSaving else { return }
        isSaving = true
        defer { isSaving = false }
        let intervals = slots.map {
            OpeningInterval(day: $0.day, opensAt: text(from: $0.opensAt), closesAt: text(from: $0.closesAt))
        }
        do {
            try await useCases.setHours(
                businessId: business.id, locationId: location.id,
                hours: OpeningHours(timezone: timezone, intervals: intervals))
            errorMessage = nil
            didSave = true
        } catch {
            errorMessage = BusinessStrings.message(for: error)
        }
    }

    func dismissError() { errorMessage = nil }

    // MARK: - Time of day

    private func makeSlot(_ interval: OpeningInterval) -> Slot? {
        guard let open = OpeningHoursValidator.minutes(interval.opensAt),
              let close = OpeningHoursValidator.minutes(interval.closesAt) else { return nil }
        return Slot(day: interval.day, opensAt: time(minutes: open), closesAt: time(minutes: close))
    }

    private func time(hour: Int) -> Date { time(minutes: hour * 60) }

    private func time(minutes: Int) -> Date {
        let start = calendar.startOfDay(for: Date())
        return calendar.date(byAdding: .minute, value: minutes, to: start) ?? start
    }

    /// `HH:mm`, zero-padded as the contract writes it.
    private func text(from date: Date) -> String {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
    }
}
