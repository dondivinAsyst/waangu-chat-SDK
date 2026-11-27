// FeatureChat/Data/Sync/GroupReadAggregate.swift
//
// When a message this account sent turns blue.
//
// MESSENGER-16.4: in a group the server status is READ as soon as one member
// has read the message; `readByAll` / `deliveredToAll` say whether every member
// has. Two blue ticks mean "everyone read it", as in WhatsApp — not "someone did".

import Foundation

enum GroupReadAggregate {

    // MARK: Live read receipt

    /// Who read the message: `readBy` on `MESSAGE_READ` (backend, 23 Nov 2026).
    /// `userId`, the delivery receipt's key, is accepted too.
    static func readerId(in payload: [String: Any]) -> String? {
        for key in ["readBy", "userId"] {
            if let value = (payload[key] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
               !value.isEmpty {
                return value
            }
        }
        return nil
    }

    // MARK: feed/sync

    /// The status a synced copy of a message this account sent stands for,
    /// or nil when the copy says nothing about it.
    ///
    /// Group: only the aggregate counts, never `status` (READ after one reader).
    /// Direct: the one recipient's `status`.
    static func syncedOwnStatus(
        isGroup: Bool,
        serverStatus: String?,
        readByAll: Bool?,
        deliveredToAll: Bool?
    ) -> MessageDeliveryStatusModel? {
        if isGroup {
            if readByAll == true { return .read }
            if deliveredToAll == true { return .delivered }
            if readByAll == false || deliveredToAll == false { return .sent }
            return nil
        }
        switch serverStatus?.uppercased() {
        case "READ":      return .read
        case "DELIVERED": return .delivered
        case "SENT":      return .sent
        default:          return nil
        }
    }

    /// The local status once a synced copy is taken into account.
    ///
    /// Never moves a message back, with one exception: a group message shown
    /// blue that the server says not everyone has read goes back to two grey
    /// ticks — the blue was set on one reader, before this rule.
    static func reconciled(
        local: MessageDeliveryStatusModel,
        synced: MessageDeliveryStatusModel?,
        isGroup: Bool,
        readByAll: Bool?
    ) -> MessageDeliveryStatusModel {
        if isGroup, local == .read, readByAll == false {
            return .delivered
        }
        guard let synced else { return local }
        return local.progressRank >= synced.progressRank ? local : synced
    }
}

extension MessageDeliveryStatusModel {
    /// The order ticks move in; a status never goes to a lower one.
    var progressRank: Int {
        switch self {
        case .failed:    return 0
        case .pending:   return 1
        case .sent:      return 2
        case .delivered: return 3
        case .read:      return 4
        }
    }
}
