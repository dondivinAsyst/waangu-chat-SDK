//
//  AutoMessagesViewModel.swift
//  FeatureChat
//
//  « Messages automatiques » (design v5 · S1, BUSINESS-08/09): the service-hours policy (on/off,
//  working days, holidays) and the welcome and away messages sent on those hours. Saving a
//  message without an active policy is refused by the server; the refusal is shown as received.
//

import Foundation

@MainActor
final class AutoMessagesViewModel: ObservableObject {

    let business: BusinessSummary

    @Published private(set) var policy: ServiceHours?
    @Published private(set) var config = AutoMessagesConfig()
    @Published private(set) var holidays: [ServiceHoliday] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isSaving = false
    @Published var notice: String?

    private let useCases: any BusinessServiceDeskUseCasesProtocol

    /// The server's day names, Monday first.
    static let dayCodes = ["MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY", "SUNDAY"]

    init(business: BusinessSummary, useCases: any BusinessServiceDeskUseCasesProtocol) {
        self.business = business
        self.useCases = useCases
    }

    var isActive: Bool { policy?.active ?? false }
    var workingDays: [String] { policy?.workingDays ?? [] }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            config = try await useCases.autoMessages()
            let policies = try await useCases.serviceHours()
            policy = policies.first { $0.id == config.businessHoursPolicyId } ?? policies.first { $0.active } ?? policies.first
            if let policy { holidays = try await useCases.holidays(serviceHoursId: policy.id) }
        } catch {
            notice = BusinessStrings.message(for: error)
        }
    }

    func setActive(_ active: Bool) async { await savePolicy { $0.active = active } }

    func setWorkingDays(_ days: [String]) async {
        await savePolicy { $0.workingDays = Self.dayCodes.filter(days.contains) }
    }

    /// Edits the policy, creating it on first use (named after the business).
    private func savePolicy(_ change: (inout ServiceHours) -> Void) async {
        guard !isSaving else { return }
        isSaving = true
        defer { isSaving = false }
        let isNew = policy == nil
        var draft = policy ?? ServiceHours(id: "", name: business.displayName, timezone: TimeZone.current.identifier,
                                           absenceMessage: config.awayMessage.isEmpty ? BusinessStrings.defaultAway : config.awayMessage,
                                           active: false, workingDays: Array(Self.dayCodes.prefix(5)))
        change(&draft)
        do {
            policy = try await useCases.saveServiceHours(draft, isNew: isNew)
        } catch {
            notice = BusinessStrings.message(for: error)
        }
    }

    func saveWelcome(_ text: String) async { await saveConfig { $0.welcomeMessage = text } }
    func saveAway(_ text: String) async { await saveConfig { $0.awayMessage = text } }

    private func saveConfig(_ change: (inout AutoMessagesConfig) -> Void) async {
        guard !isSaving else { return }
        isSaving = true
        defer { isSaving = false }
        var draft = config
        change(&draft)
        draft.enabled = true
        draft.businessHoursPolicyId = policy?.id
        do {
            config = try await useCases.saveAutoMessages(draft)
            notice = BusinessStrings.saved
        } catch {
            notice = BusinessStrings.message(for: error)
        }
    }

    func addHoliday(date: Date, name: String) async {
        guard let policy, !isSaving else { return }
        isSaving = true
        defer { isSaving = false }
        do {
            let day = date.formatted(.iso8601.year().month().day())
            let added = try await useCases.addHoliday(serviceHoursId: policy.id, date: day, name: name)
            holidays.append(added)
            holidays.sort { $0.date < $1.date }
        } catch {
            notice = BusinessStrings.message(for: error)
        }
    }

    func deleteHoliday(_ holiday: ServiceHoliday) async {
        do {
            try await useCases.deleteHoliday(id: holiday.id)
            holidays.removeAll { $0.id == holiday.id }
        } catch {
            notice = BusinessStrings.message(for: error)
        }
    }

    /// Which message would go out to a customer writing at that moment.
    enum Moment: CaseIterable { case workingDay, dayOff, holiday }

    func preview(_ moment: Moment) -> (isWelcome: Bool, text: String) {
        let open = isActive && moment == .workingDay
        return open ? (true, config.welcomeMessage) : (false, config.awayMessage)
    }
}
