//
//  AppState.swift
//  FeatureChat
//
//  Moved out of VoipManager.swift unchanged.
//

import Foundation
import Combine

// MARK: - App State
class AppState: ObservableObject {
    static let shared = AppState()
    
    @Published var currentScreen: AppScreen = .main
    @Published var pendingCall: PendingCall?
    
    enum AppScreen {
        case main
        case callScreen
    }
    
    struct PendingCall {
        let handle: String
        let uuid: UUID
        let isIncoming: Bool
    }
    
    private init() {}
    
    func handleCallKitActivation(handle: String, uuid: UUID, isIncoming: Bool) {
        DispatchQueue.main.async {
            self.pendingCall = PendingCall(handle: handle, uuid: uuid, isIncoming: isIncoming)
            self.currentScreen = .callScreen
        }
    }
    
    func reset() {
        pendingCall = nil
        currentScreen = .main
    }
}
