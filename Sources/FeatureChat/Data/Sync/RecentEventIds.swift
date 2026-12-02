import Foundation

/// The last `eventId`s seen on the inbox, oldest dropped first.
///
/// Bounded: a redelivery comes within seconds or minutes, not after hundreds
/// of other events, and the inbox stream lives as long as the session.
struct RecentEventIds {
    private var order: [String] = []
    private var members: Set<String> = []
    private let capacity: Int

    init(capacity: Int) {
        self.capacity = max(capacity, 1)
    }

    /// - Returns: false when the id was already there (a duplicate).
    mutating func insert(_ id: String) -> Bool {
        guard members.insert(id).inserted else { return false }
        order.append(id)
        if order.count > capacity {
            members.remove(order.removeFirst())
        }
        return true
    }
}
