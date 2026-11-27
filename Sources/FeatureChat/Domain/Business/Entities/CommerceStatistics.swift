//
//  CommerceStatistics.swift
//  FeatureChat
//
//  Commerce statistics of a place — INTEGRATION-MOBILE-WEB-BUSINESS-3.md §6, §8.10.
//

import Foundation

public struct CommerceStatistics: Equatable, Sendable {
    public let from: String?
    public let to: String?
    public let productShares: Int?
    public let carts: Int?
    /// Requests by Chat state (`DRAFT`, `SUBMITTED`, `CONFIRMED`, `CANCELLED`), as counted by the server.
    public let requestsByStatus: [String: Int]
    public let commerceOrders: Int?
    /// A ratio (`0.4` = 40 %). Absent means no ratio can be computed.
    public let cartToOrderRate: Double?

    public init(from: String? = nil, to: String? = nil, productShares: Int? = nil, carts: Int? = nil,
                requestsByStatus: [String: Int] = [:], commerceOrders: Int? = nil, cartToOrderRate: Double? = nil) {
        self.from = from
        self.to = to
        self.productShares = productShares
        self.carts = carts
        self.requestsByStatus = requestsByStatus
        self.commerceOrders = commerceOrders
        self.cartToOrderRate = cartToOrderRate
    }

    /// The rate as a percentage for display, e.g. `0.4` → `40`. Nil when it is absent.
    public var cartToOrderPercent: Double? { cartToOrderRate.map { $0 * 100 } }
}

/// The period asked for. Dates go out as ISO 8601 in UTC (§6).
public enum StatisticsRange: CaseIterable, Sendable {
    case today
    case last7Days
    case last30Days

    /// `from` (inclusive) and `to` (exclusive end of the period), as UTC ISO 8601 texts like
    /// `2026-11-06T00:00:00Z`. `today` is the current UTC day.
    public func interval(now: Date = Date()) -> (from: String, to: String) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        let startOfToday = calendar.startOfDay(for: now)
        let startOfTomorrow = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? now
        let start: Date
        switch self {
        case .today:      start = startOfToday
        case .last7Days:  start = calendar.date(byAdding: .day, value: -6, to: startOfToday) ?? startOfToday
        case .last30Days: start = calendar.date(byAdding: .day, value: -29, to: startOfToday) ?? startOfToday
        }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = calendar.timeZone
        return (formatter.string(from: start), formatter.string(from: startOfTomorrow))
    }
}
