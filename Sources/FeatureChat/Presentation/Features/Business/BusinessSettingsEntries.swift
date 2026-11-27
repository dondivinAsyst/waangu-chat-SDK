//
//  BusinessSettingsEntries.swift
//  FeatureChat
//
//  Which Business rows Settings shows for this account, and the little it says about them.
//

import Foundation

struct BusinessSettingsEntries: Equatable {
    /// "Mes entreprises": `BusinessAccessPolicy.canManageBusinesses`.
    var manage = false
    /// Waiting invitations. The invitation row shows only while one waits, so a regular user
    /// who was never invited sees nothing.
    var invitationCount = 0
    /// "Annuaire des entreprises": open to any account when the host enabled `.business`.
    var showsDirectory = false
    /// Businesses read on the first page of "Mes entreprises" (only when `manage`).
    var businessCount = 0
    /// More businesses exist beyond that first page.
    var hasMoreBusinesses = false
    /// Logos of the first businesses, for the stacked avatars of the card.
    var businessLogoURLs: [String?] = []

    var hasInvitations: Bool { invitationCount > 0 }
}
