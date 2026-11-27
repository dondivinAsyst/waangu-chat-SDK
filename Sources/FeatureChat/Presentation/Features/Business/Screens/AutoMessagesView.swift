//
//  AutoMessagesView.swift
//  FeatureChat
//
//  « Messages automatiques » (design v5 · S1): service hours (on/off, working days, holidays),
//  the welcome and the away message, and which one would go out if a customer wrote now.
//

import SwiftUI
import WaanguSharedUI

struct AutoMessagesView: View {

    @StateObject private var viewModel: AutoMessagesViewModel
    @State private var sheet: Sheet?
    @State private var moment: AutoMessagesViewModel.Moment = .workingDay

    private enum Sheet: String, Identifiable { case days, holidays, welcome, away; var id: String { rawValue } }

    init(viewModel: AutoMessagesViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BusinessScreenHeader(eyebrow: viewModel.business.displayName, title: BusinessStrings.autoMessagesTitle)
                    .padding(.bottom, -10)
                    .businessRise(0)

                BusinessSectionTitle(title: BusinessStrings.serviceHoursSection).businessRise(1)
                BusinessRowsCard {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(BusinessStrings.hoursActive).font(.system(size: 16)).foregroundStyle(ChatColors.primaryText)
                            Text(viewModel.isActive ? BusinessStrings.hoursOn : BusinessStrings.hoursOff)
                                .font(.system(size: 13)).foregroundStyle(ChatColors.secondaryText)
                                .contentTransition(.opacity)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(get: { viewModel.isActive }, set: { on in Task { await viewModel.setActive(on) } }))
                            .labelsHidden()
                            .tint(ChatColors.primary)
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 56)
                    BusinessDivider()
                    BusinessRowButton(title: BusinessStrings.workingDays,
                                      subtitle: viewModel.workingDays.isEmpty ? BusinessStrings.notSet
                                                : viewModel.workingDays.map(BusinessStrings.dayShort).joined(separator: ", ")) {
                        sheet = .days
                    }
                    BusinessDivider()
                    BusinessRowButton(title: BusinessStrings.holidaysTitle, subtitle: BusinessStrings.holidaysSub,
                                      value: "\(viewModel.holidays.count)") { sheet = .holidays }
                        .disabled(viewModel.policy == nil)
                }
                .disabled(viewModel.isSaving)
                .businessRise(1)
                BusinessNote(text: BusinessStrings.timezoneNote(viewModel.policy?.timezone ?? TimeZone.current.identifier))
                    .businessRise(1)

                BusinessSectionTitle(title: BusinessStrings.welcomeSection).businessRise(2)
                BusinessRowsCard {
                    BusinessRowButton(title: viewModel.config.welcomeMessage.isEmpty ? BusinessStrings.notSet : viewModel.config.welcomeMessage,
                                      subtitle: BusinessStrings.welcomeSub) { sheet = .welcome }
                }
                .businessRise(2)

                BusinessSectionTitle(title: BusinessStrings.awaySection).businessRise(3)
                BusinessRowsCard {
                    BusinessRowButton(title: viewModel.config.awayMessage.isEmpty ? BusinessStrings.notSet : viewModel.config.awayMessage,
                                      subtitle: BusinessStrings.awaySub) { sheet = .away }
                }
                .businessRise(3)

                BusinessSectionTitle(title: BusinessStrings.ifCustomerWritesNow).businessRise(3)
                simulator.businessRise(3)
                BusinessNote(text: BusinessStrings.adminsOnlyNote)
            }
            .padding(.bottom, 40)
            .animation(.businessEase(0.34), value: viewModel.isActive)
        }
        .businessPage()
        .overlay { if viewModel.isLoading && viewModel.policy == nil { BusinessSkeletonPage(kind: .list(rows: 4)) } }
        .businessNavigationBar()
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .sheet(item: $sheet) { which in
            switch which {
            case .days:
                DaysSheet(selected: viewModel.workingDays) { days in
                    sheet = nil
                    Task { await viewModel.setWorkingDays(days) }
                }
                .businessSheetStyle([.height(420)])
            case .holidays:
                HolidaysSheet(viewModel: viewModel).businessSheetStyle([.large])
            case .welcome:
                MessageSheet(title: BusinessStrings.welcomeSection, text: viewModel.config.welcomeMessage) { text in
                    sheet = nil
                    Task { await viewModel.saveWelcome(text) }
                }
                .businessSheetStyle([.medium])
            case .away:
                MessageSheet(title: BusinessStrings.awaySection, text: viewModel.config.awayMessage) { text in
                    sheet = nil
                    Task { await viewModel.saveAway(text) }
                }
                .businessSheetStyle([.medium])
            }
        }
        .businessToast($viewModel.notice)
        .tint(ChatColors.primary)
    }

    /// Chips for a moment, then the message that would go out (it swaps with a 14 pt rise).
    private var simulator: some View {
        let result = viewModel.preview(moment)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                BusinessChip(title: BusinessStrings.momentWorkingDay, isOn: moment == .workingDay) { moment = .workingDay }
                BusinessChip(title: BusinessStrings.momentDayOff, isOn: moment == .dayOff) { moment = .dayOff }
                BusinessChip(title: BusinessStrings.momentHoliday, isOn: moment == .holiday) { moment = .holiday }
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Circle().fill(result.isWelcome ? ChatColors.primary : AppColors.statusWarning).frame(width: 8, height: 8)
                    Text(result.isWelcome ? BusinessStrings.welcomeSection : BusinessStrings.awaySection)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(result.isWelcome ? ChatColors.primary : AppColors.statusWarning)
                }
                Text(result.text.isEmpty ? BusinessStrings.notSet : result.text)
                    .font(.system(size: 15))
                    .foregroundStyle(ChatColors.primaryText.opacity(0.8))
            }
            .id("\(moment)")
            .transition(.opacity.combined(with: .offset(y: 14)))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 16)
        .animation(.businessEase(0.38), value: moment)
    }
}

/// Seven day chips; « Enregistrer ».
private struct DaysSheet: View {
    @State var selected: [String]
    let onSave: ([String]) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(BusinessStrings.workingDays).font(.system(size: 20, weight: .semibold)).padding(.horizontal, 4).padding(.bottom, 14)
            BusinessWrapLayout(spacing: 8) {
                ForEach(AutoMessagesViewModel.dayCodes, id: \.self) { code in
                    BusinessChip(title: BusinessStrings.dayShort(code), isOn: selected.contains(code)) {
                        if let index = selected.firstIndex(of: code) { selected.remove(at: index) } else { selected.append(code) }
                    }
                }
            }
            BusinessPrimaryButton(title: BusinessStrings.save, icon: "checkmark") { onSave(selected) }
                .padding(.top, 20)
        }
        .padding(.horizontal, 16)
        .padding(.top, 28)
    }
}

/// The holidays, each with a bin; a date and a name to add one.
private struct HolidaysSheet: View {
    @ObservedObject var viewModel: AutoMessagesViewModel
    @State private var date = Date()
    @State private var name = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(BusinessStrings.holidaysTitle).font(.system(size: 20, weight: .semibold)).padding(.horizontal, 4).padding(.bottom, 14)
                VStack(spacing: 0) {
                    if viewModel.holidays.isEmpty { BusinessEmptyText(text: BusinessStrings.noHolidays) }
                    ForEach(Array(viewModel.holidays.enumerated()), id: \.element.id) { index, holiday in
                        if index > 0 { BusinessDivider() }
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(holiday.name).font(.system(size: 16)).foregroundStyle(ChatColors.primaryText)
                                Text(holiday.date).font(.system(size: 13).monospacedDigit()).foregroundStyle(ChatColors.secondaryText)
                            }
                            Spacer()
                            Button { Task { await viewModel.deleteHoliday(holiday) } } label: {
                                Image(systemName: "trash").foregroundStyle(ChatColors.secondaryText).frame(width: 44, height: 44)
                            }
                            .buttonStyle(ScaleButtonStyle())
                            .accessibilityLabel(BusinessStrings.remove)
                        }
                        .padding(.leading, 16)
                        .padding(.trailing, 6)
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    }
                }
                .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .animation(.businessEase(0.35), value: viewModel.holidays.map(\.id))

                BusinessFieldLabel(text: BusinessStrings.addHoliday)
                DatePicker("", selection: $date, displayedComponents: .date)
                    .labelsHidden()
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: 50)
                    .background(ChatColors.cardBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                BusinessTextField(placeholder: BusinessStrings.holidayName, text: $name).padding(.top, 8)
                BusinessPrimaryButton(title: BusinessStrings.addHoliday, icon: "plus", isWorking: viewModel.isSaving) {
                    Task {
                        await viewModel.addHoliday(date: date, name: name)
                        name = ""
                    }
                }
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                .padding(.top, 14)
            }
            .padding(.horizontal, 16)
            .padding(.top, 28)
            .padding(.bottom, 30)
        }
    }
}

/// A message to write (`.inp` multi-line) and « Enregistrer ».
struct MessageSheet: View {
    let title: String
    @State var text: String
    let onSave: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.system(size: 20, weight: .semibold)).padding(.horizontal, 4).padding(.bottom, 14)
            BusinessTextField(placeholder: title, text: $text, multiline: true)
            BusinessPrimaryButton(title: BusinessStrings.save, icon: "checkmark") { onSave(text) }
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .padding(.top, 16)
        }
        .padding(.horizontal, 16)
        .padding(.top, 28)
    }
}
