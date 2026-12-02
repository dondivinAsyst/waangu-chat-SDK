//
//  CallStateTypes.swift
//  FeatureChat
//
//  Call phase, status and end-reason types, moved out of VoipManager.swift unchanged.
//

import Foundation
import WaanguCoreKit

enum CallPhase: Equatable {
    case idle
    case incomingRinging(handle: String, isVideo: Bool)
    case outgoingRinging(handle: String, isVideo: Bool)
    case connecting
    case connected(isVideo: Bool)
    case ended
    
    var isActive: Bool {
        switch self {
        case .idle, .ended: return false
        default: return true
        }
    }

    /// Ringing, connecting, or connected — excludes ended/idle.
    var isLiveCall: Bool { isActive }

    /// Live call chrome (full screen or banner) — excludes the brief ended state.
    var showsLiveCallChrome: Bool {
        switch self {
        case .incomingRinging, .outgoingRinging, .connecting, .connected:
            return true
        case .idle, .ended:
            return false
        }
    }

    /// Phases where a minimised call has something to put in a floating window.
    ///
    /// An incoming ring is excluded: it is a decision to make, not a call to
    /// carry around, and there is no media behind it yet.
    var supportsPictureInPicture: Bool {
        switch self {
        case .outgoingRinging, .connecting, .connected:
            return true
        case .incomingRinging, .idle, .ended:
            return false
        }
    }
}

/// AppTarget asks this before suspending MQTT. FeatureChat owns call state;
/// the app must not reach into `VoipManager` directly.
@MainActor
public enum ChatCallLifecycle {
    /// Ringing or connected — keep realtime up so CallKit Accept can publish `call-join`.
    public static var shouldRetainRealtimeConnection: Bool {
        VoipManager.shared.callPhase.isActive
    }
}

/// What the call screen says is happening, right now.
///
/// Separate from `CallPhase`, which drives *which* screen shows. This is the one
/// line of text under the name, and it is the thing a user actually reads to
/// know whether the far end is ringing, busy, or gone.
enum CallStatus: Equatable {
    case connecting
    /// Offer accepted by the broker; the far end is not known to be alerting yet.
    case calling
    /// The callee's device is ringing.
    case ringing
    case connected
    case reconnecting
    /// The far end is already on another call.
    case busy
    case declined
    case noAnswer
    case failed
    case ended

    /// Translation key for the text shown under the caller's name.
    var translationKey: String {
        switch self {
        case .connecting:   return ChatTranslationKeys.CALLS_CONNECTING
        case .calling:      return ChatTranslationKeys.CALLS_CALLING
        case .ringing:      return ChatTranslationKeys.CALLS_RINGING
        case .connected:    return ChatTranslationKeys.CALLS_CONNECTED
        case .reconnecting: return ChatTranslationKeys.CALLS_RECONNECTING
        case .busy:         return ChatTranslationKeys.CALLS_BUSY
        case .declined:     return ChatTranslationKeys.CALLS_DECLINED
        case .noAnswer:     return ChatTranslationKeys.CALLS_NO_ANSWER
        case .failed:       return ChatTranslationKeys.CALLS_FAILED
        case .ended:        return ChatTranslationKeys.CALLS_ENDED
        }
    }
}

/// Whether a multi-device handoff concerns this device.
enum CallDeviceTransferOutcome: Equatable {
    /// This device keeps the call — either it is the one that answered, or there
    /// is not enough information to say it is not.
    case keepCall
    /// Another device took the call; this one should let go.
    case releaseCall
}

/// MQTT command to publish when *this* device ends a call the server has not
/// already closed. Without it the far end keeps ringing after CallKit or a
/// local timeout tears the UI down.
enum CallLocalEndSignal: Equatable {
    /// Incoming still ringing — refuse so the caller gets `CALL_REJECTED`.
    case reject(reason: String)
    /// Outgoing cancel, or hang up after the call was answered.
    case disconnect
}

/// Why a call finished, when the end screen should say more than "Call ended".
enum CallEndReason: Equatable {
    /// The normal case — either side hung up.
    case hungUp
    /// The server could not carry the call.
    case failed
    /// Nobody picked up.
    case noAnswer
    /// The far end declined.
    case declined
    /// The far end was already on a call.
    case busy
}

/// Someone pulled into a running call. A presentation-level shape rather than a
/// contact entity, so the call manager stays independent of the contacts domain.
struct CallInvitee: Hashable {
    let userId: String
    let name: String
    let phone: String
}
