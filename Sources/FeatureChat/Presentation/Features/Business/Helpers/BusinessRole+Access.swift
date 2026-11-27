//
//  BusinessRole+Access.swift
//  FeatureChat
//
//  What a role gives access to, in words: read from `BusinessRole.allows(_:)` (contract §2), the
//  same rules the business's space applies to hide its tools.
//

import Foundation

extension BusinessRole {

    /// The tools this role opens, in the order the space shows them. Unknown roles open none.
    var accessLabels: [String] {
        let tools: [(BusinessAction, String)] = [
            (.useTeamInbox, BusinessStrings.teamInboxTitle),
            (.decideOrderRequests, BusinessStrings.accessRequests),
            (.publishStorefront, BusinessStrings.vitrineTile),
            (.reviewPublications, BusinessStrings.toolsReview),
            (.viewCommerceStatistics, BusinessStrings.toolsStatistics),
            (.manageInvitations, BusinessStrings.invitationsTitle),
            (.viewConnectionStatus, BusinessStrings.toolsConnection),
            (.pauseBusiness, BusinessStrings.accessPause),
        ]
        return tools.filter { allows($0.0) }.map(\.1)
    }
}
