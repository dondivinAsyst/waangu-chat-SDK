//
//  AccessDevicesViewModel.swift
//  FeatureChat
//
//  « Accès et appareils » (design v5 · S4, BUSINESS-19.3): my devices. There is no route to
//  remove one; a new device is added by signing in on it.
//

import Foundation

@MainActor
final class AccessDevicesViewModel: ObservableObject {

    let business: BusinessSummary

    @Published private(set) var devices: [UserDevice] = []
    @Published private(set) var isLoading = false
    @Published var notice: String?

    private let useCases: any BusinessServiceDeskUseCasesProtocol

    init(business: BusinessSummary, useCases: any BusinessServiceDeskUseCasesProtocol) {
        self.business = business
        self.useCases = useCases
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            devices = try await useCases.myDevices()
        } catch {
            notice = BusinessStrings.message(for: error)
        }
    }
}
