//
//  BusinessAccessPolicyTests.swift
//  FeatureChatTests
//
//  Who sees the Business layer, who may create a business, and what each role may do
//  (backend answers of 11 Nov 2026). Unit level: says nothing about what the server accepts.
//

import XCTest
@testable import WaanguFeatureChat

final class BusinessAccessPolicyTests: XCTestCase {

    private let on: Set<ChatModule> = [.business]
    private let off: Set<ChatModule> = []

    /// The debug bypass would make every account a merchant: these tests check the real rule.
    private var bypassWas = false
    override func setUp() {
        super.setUp()
        #if DEBUG
        bypassWas = BusinessAccessPolicy.debugMerchantBypass
        BusinessAccessPolicy.debugMerchantBypass = false
        #endif
    }
    override func tearDown() {
        #if DEBUG
        BusinessAccessPolicy.debugMerchantBypass = bypassWas
        #endif
        super.tearDown()
    }

    // MARK: - typeUser

    func test_merchant_isRecognisedIgnoringCase() {
        XCTAssertTrue(BusinessAccessPolicy.isMerchant("WAANGU_MERCHANT"))
        XCTAssertTrue(BusinessAccessPolicy.isMerchant("waangu_merchant"))
        XCTAssertTrue(BusinessAccessPolicy.isMerchant("Merchant"))
    }

    func test_otherTypes_andMissingValue_areNotMerchants() {
        for type in ["WAANGU_USER", "WAANGU_AGENT", "WAANGU_ADMIN", "", nil] {
            XCTAssertFalse(BusinessAccessPolicy.isMerchant(type), "\(type ?? "nil")")
        }
    }

    // MARK: - Merchant layer

    func test_merchantAccount_seesTheMerchantLayer() {
        let account = BusinessAccessPolicy.Account(typeUser: "WAANGU_MERCHANT")
        XCTAssertTrue(BusinessAccessPolicy.canManageBusinesses(account, hostModules: on))
    }

    func test_regularUser_withoutMembership_doesNot() {
        let account = BusinessAccessPolicy.Account(typeUser: "WAANGU_USER")
        XCTAssertFalse(BusinessAccessPolicy.canManageBusinesses(account, hostModules: on))
    }

    func test_regularUser_whoIsAMember_does() {
        let account = BusinessAccessPolicy.Account(typeUser: "WAANGU_USER", isBusinessMember: true)
        XCTAssertTrue(BusinessAccessPolicy.canManageBusinesses(account, hostModules: on))
    }

    func test_hostSwitchedOff_hidesEverything() {
        let merchant = BusinessAccessPolicy.Account(typeUser: "WAANGU_MERCHANT", isBusinessMember: true)
        XCTAssertFalse(BusinessAccessPolicy.canManageBusinesses(merchant, hostModules: off))
        XCTAssertFalse(BusinessAccessPolicy.canCreateBusiness(merchant, hostModules: off))
        XCTAssertFalse(BusinessAccessPolicy.canShowBuyerLayer(contactTypeUser: "WAANGU_MERCHANT", hostModules: off))
        XCTAssertFalse(BusinessAccessPolicy.canSeeReceivedInvitations(hostModules: off))
    }

    // MARK: - Creating a business

    func test_onlyAMerchantAccount_createsABusiness() {
        XCTAssertTrue(BusinessAccessPolicy.canCreateBusiness(.init(typeUser: "WAANGU_MERCHANT"), hostModules: on))
        // A member who is not a merchant works in a business, but does not create one.
        XCTAssertFalse(BusinessAccessPolicy.canCreateBusiness(
            .init(typeUser: "WAANGU_USER", isBusinessMember: true), hostModules: on))
    }

    // MARK: - Buyer layer

    func test_buyerLayer_followsTheOtherContactOrTheConversation() {
        XCTAssertTrue(BusinessAccessPolicy.canShowBuyerLayer(contactTypeUser: "WAANGU_MERCHANT", hostModules: on))
        XCTAssertTrue(BusinessAccessPolicy.canShowBuyerLayer(
            contactTypeUser: "WAANGU_USER", conversationHasBusinesses: true, hostModules: on))
        // Two regular users: nothing.
        XCTAssertFalse(BusinessAccessPolicy.canShowBuyerLayer(contactTypeUser: "WAANGU_USER", hostModules: on))
        XCTAssertFalse(BusinessAccessPolicy.canShowBuyerLayer(contactTypeUser: nil, hostModules: on))
    }

    func test_receivedInvitations_areOpenToAnyAccount() {
        XCTAssertTrue(BusinessAccessPolicy.canSeeReceivedInvitations(hostModules: on))
    }

    // MARK: - Roles

    func test_inviting_isForOwnerAndAdminOnly() {
        XCTAssertTrue(BusinessRole.owner.allows(.manageInvitations))
        XCTAssertTrue(BusinessRole.admin.allows(.manageInvitations))
        XCTAssertFalse(BusinessRole.staff.allows(.manageInvitations))
        XCTAssertFalse(BusinessRole(rawValue: "CATALOG_MANAGER").allows(.manageInvitations))
    }

    func test_invitableRoles_dependOnTheInviter() {
        XCTAssertEqual(BusinessRole.invitable(by: .owner), [.admin, .staff])
        // An admin cannot give the admin role, and nobody is offered `OWNER`.
        XCTAssertEqual(BusinessRole.invitable(by: .admin), [.staff])
        XCTAssertEqual(BusinessRole.invitable(by: .staff), [])
        XCTAssertEqual(BusinessRole.invitable(by: nil), [])
    }

    func test_teamInbox_isForOwnerAdminAndStaff_notCatalogManager() {
        XCTAssertTrue(BusinessRole.owner.allows(.useTeamInbox))
        XCTAssertTrue(BusinessRole.admin.allows(.useTeamInbox))
        XCTAssertTrue(BusinessRole.staff.allows(.useTeamInbox))
        XCTAssertFalse(BusinessRole(rawValue: "CATALOG_MANAGER").allows(.useTeamInbox))
        XCTAssertFalse(BusinessRole.other("VIEWER").allows(.useTeamInbox))
    }

    func test_connectionStatus_isForOwnerAndAdmin() {
        XCTAssertTrue(BusinessRole.owner.allows(.viewConnectionStatus))
        XCTAssertTrue(BusinessRole.admin.allows(.viewConnectionStatus))
        XCTAssertFalse(BusinessRole.staff.allows(.viewConnectionStatus))
    }

    func test_anUnknownRole_allowsNothing() {
        let unknown = BusinessRole(rawValue: "SOMETHING_NEW")
        XCTAssertEqual(unknown, .other("SOMETHING_NEW"))
        for action: BusinessAction in [.publishStorefront, .readCatalogAndShare, .reviewPublications,
                                       .decideOrderRequests, .pauseBusiness, .viewCommerceStatistics,
                                       .manageInvitations, .viewConnectionStatus, .useTeamInbox] {
            XCTAssertFalse(unknown.allows(action))
        }
    }

    func test_managingMembers_followsTheOwnerAdminOrder() {
        XCTAssertTrue(BusinessRole.owner.canManageMember(holding: .admin))
        XCTAssertFalse(BusinessRole.owner.canManageMember(holding: .owner))
        XCTAssertTrue(BusinessRole.admin.canManageMember(holding: .staff))
        XCTAssertFalse(BusinessRole.admin.canManageMember(holding: .admin))
        XCTAssertFalse(BusinessRole.staff.canManageMember(holding: .staff))
    }
}
