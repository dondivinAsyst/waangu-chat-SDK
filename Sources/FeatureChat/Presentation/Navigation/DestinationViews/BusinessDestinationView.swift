//
//  BusinessDestinationView.swift
//  FeatureChat
//
//  Resolves a `BusinessRoute` to its screen: the one place that knows which screen is which.
//

import SwiftUI

struct BusinessDestinationView: View {

    let route: BusinessRoute
    let feature: ChatFeature
    let onNavigate: (BusinessRoute) -> Void
    let onBack: () -> Void
    /// Opens a conversation (writing to a business). Nil where the host cannot open one.
    var onOpenConversation: ((ConversationType) -> Void)?
    /// Opens a business's team inbox in the chats tab, where the chat list and the room live.
    var onOpenTeamInbox: ((BusinessSummary) -> Void)?

    var body: some View {
        switch route {
        case .myBusinesses:
            MyBusinessesView(
                viewModel: feature.makeMyBusinessesViewModel(),
                invitations: feature.makeReceivedInvitationsViewModel(),
                makeFormViewModel: { feature.makeBusinessFormViewModel(mode: .create) },
                onOpen: { onNavigate(.tools($0)) }
            )

        case .tools(let business):
            BusinessToolsView(
                viewModel: feature.makeBusinessToolsViewModel(business: business),
                visibility: feature.makeBusinessVisibilityViewModel(business: business),
                makeProfileViewModel: { feature.makeBusinessFormViewModel(mode: .edit(businessId: business.id)) },
                onNavigate: { route in
                    if case .teamInbox(let team) = route, let onOpenTeamInbox {
                        onOpenTeamInbox(team)
                    } else {
                        onNavigate(route)
                    }
                }
            )

        case .profile(let business):
            BusinessFormView(
                viewModel: feature.makeBusinessFormViewModel(mode: .edit(businessId: business.id)),
                onDone: onBack
            )

        case .locations(let business):
            BusinessLocationsView(
                viewModel: feature.makeBusinessLocationsViewModel(business: business),
                makeHoursViewModel: { feature.makeOpeningHoursViewModel(business: business, location: $0) }
            )

        case .hours(let business, let location):
            OpeningHoursView(viewModel: feature.makeOpeningHoursViewModel(business: business, location: location))

        case .team(let business):
            BusinessTeamView(viewModel: feature.makeBusinessTeamViewModel(business: business))

        case .receivedInvitations:
            ReceivedInvitationsView(viewModel: feature.makeReceivedInvitationsViewModel())

        case .visibility(let business):
            BusinessVisibilityView(viewModel: feature.makeBusinessVisibilityViewModel(business: business))

        case .directory:
            BusinessDirectoryView(
                viewModel: feature.makeBusinessDirectoryViewModel(),
                onOpen: { onNavigate(.storefront($0)) }
            )

        case .storefront(let business):
            StorefrontView(
                viewModel: feature.makeStorefrontViewModel(business: business),
                onOpenLocation: { onNavigate(.storefrontLocation(business, $0)) },
                onOpenConversation: onOpenConversation,
                makeCatalogViewModel: { feature.makeCatalogViewModel(business: business, location: $0) },
                onOpenProduct: { location, product, code in
                    onNavigate(.product(business, location, product, providerCode: code))
                },
                onOpenRequest: { conversationId, sharedMessageId, storefront in
                    onNavigate(.orderRequest(conversationId: conversationId, sharedMessageId: sharedMessageId,
                                             storefront: storefront, addProductRef: nil))
                }
            )

        case .storefrontLocation(let business, let location):
            StorefrontLocationView(
                viewModel: feature.makeStorefrontLocationViewModel(business: business, location: location),
                onOpenCatalog: { onNavigate(.catalog(business, location)) }
            )

        case .catalog(let business, let location):
            CatalogView(
                viewModel: feature.makeCatalogViewModel(business: business, location: location),
                onOpenProduct: { product, providerCode in
                    onNavigate(.product(business, location, product, providerCode: providerCode))
                }
            )

        case .sharedCatalog(let business, let location, let providerCode):
            CatalogView(
                viewModel: feature.makeCatalogViewModel(
                    business: business, location: location, provider: CommerceProvider(code: providerCode)),
                onOpenProduct: { product, code in
                    onNavigate(.product(business, location, product, providerCode: code))
                }
            )

        case .orderRequest(let conversationId, let sharedMessageId, let storefront, let addProductRef):
            OrderRequestView(
                viewModel: feature.makeOrderRequestViewModel(
                    conversationId: conversationId, sharedMessageId: sharedMessageId,
                    storefront: storefront, addProductRef: addProductRef),
                makeCatalogViewModel: {
                    feature.makeCatalogViewModel(
                        business: BusinessSummary(id: storefront.businessId, displayName: ""),
                        location: BusinessLocation(id: storefront.locationId, name: ""),
                        provider: CommerceProvider(code: storefront.provider))
                },
                onOpenCheckout: { onNavigate(.checkout(conversationId: conversationId, request: $0)) })

        case .merchantOrder(let conversationId, let requestId):
            // Tracking now shows inside the order screen once the request is confirmed.
            MerchantOrderView(
                viewModel: feature.makeMerchantOrderViewModel(conversationId: conversationId, requestId: requestId),
                onOpenOrders: { onNavigate(.requests(conversationId: conversationId, scope: $0)) })

        case .orderEvent(let conversationId, let requestId):
            OrderEventView(
                viewModel: feature.makeOrderEventViewModel(conversationId: conversationId, requestId: requestId),
                buyer: { request in
                    if request.status == .confirmed {
                        CheckoutView(viewModel: feature.makeCheckoutViewModel(conversationId: conversationId, request: request))
                    } else {
                        OrderRequestView(
                            viewModel: feature.makeOrderRequestViewModel(
                                conversationId: conversationId, sharedMessageId: request.sharedMessageId ?? "",
                                storefront: request.storefront ?? SharedStorefrontRef(
                                    businessId: "", locationId: "", productRef: nil, provider: ""),
                                addProductRef: nil, initialRequest: request),
                            // A sent request is not edited: the picker is never offered.
                            makeCatalogViewModel: {
                                feature.makeCatalogViewModel(
                                    business: BusinessSummary(id: request.storefront?.businessId ?? "", displayName: ""),
                                    location: BusinessLocation(id: request.storefront?.locationId ?? "", name: ""),
                                    provider: CommerceProvider(code: request.storefront?.provider ?? ""))
                            },
                            onOpenCheckout: { onNavigate(.checkout(conversationId: conversationId, request: $0)) })
                    }
                },
                merchant: {
                    MerchantOrderView(
                        viewModel: feature.makeMerchantOrderViewModel(conversationId: conversationId, requestId: requestId),
                        onOpenOrders: { onNavigate(.requests(conversationId: conversationId, scope: $0)) })
                })

        case .checkout(let conversationId, let request):
            CheckoutView(viewModel: feature.makeCheckoutViewModel(conversationId: conversationId, request: request))

        case .merchantTracking(let conversationId, let requestId):
            MerchantTrackingView(viewModel: feature.makeMerchantTrackingViewModel(
                conversationId: conversationId, requestId: requestId))

        case .sharedCard(let conversationId, let codeMessage, let receivedAt):
            SharedCardView(
                viewModel: feature.makeSharedCardViewModel(
                    conversationId: conversationId, codeMessage: codeMessage, receivedAt: receivedAt),
                onAddToCart: { storefront, productRef in
                    onNavigate(.orderRequest(conversationId: conversationId, sharedMessageId: codeMessage,
                                             storefront: storefront, addProductRef: productRef))
                },
                onOpenCatalog: { business, location, code in onNavigate(.sharedCatalog(business, location, providerCode: code)) },
                onOpenProduct: { business, location, product, code in
                    onNavigate(.product(business, location, product, providerCode: code))
                }
            )

        case .product(let business, let location, let product, let providerCode):
            ProductDetailView(
                viewModel: feature.makeProductDetailViewModel(
                    business: business, location: location, product: product, providerCode: providerCode),
                onOpenStorefront: { onNavigate(.storefront(business)) },
                onWrite: onOpenConversation.map { open in
                    {
                        // The same start as the storefront's « Écrire »: Core opens or finds the conversation.
                        Task { @MainActor in
                            if let type = await feature.makeStorefrontViewModel(business: business).startConversation() {
                                open(type)
                            }
                        }
                    }
                },
                onAddToRequest: onOpenConversation.map { open in
                    { quantity in
                        // The product becomes a line of the cart of the latest card the shop shared.
                        Task { @MainActor in
                            let storefront = feature.makeStorefrontViewModel(business: business)
                            switch await storefront.sendPicks([CartLineInput(productRef: product.productRef, quantity: quantity)],
                                                              location: location) {
                            case .request(let conversationId, let sharedMessageId, let ref):
                                onNavigate(.orderRequest(conversationId: conversationId, sharedMessageId: sharedMessageId,
                                                         storefront: ref, addProductRef: nil))
                            case .conversation(let type, _):
                                open(type)
                            case nil:
                                break
                            }
                        }
                    }
                })

        case .statistics(let business):
            CommerceStatisticsView(viewModel: feature.makeCommerceStatisticsViewModel(business: business))

        case .teamInbox:
            // Opened in the chats tab by `onOpenTeamInbox` (the hub intercepts the route).
            EmptyView()

        case .conversationBusinesses(let conversationId):
            ConversationBusinessesView(
                viewModel: feature.makeConversationBusinessesViewModel(conversationId: conversationId),
                onNavigate: onNavigate)

        case .requests(let conversationId, let scope):
            OrderRequestListView(
                viewModel: feature.makeOrderRequestListViewModel(conversationId: conversationId, scope: scope),
                onOpen: { request in
                    if scope.isMine {
                        onNavigate(.orderEvent(conversationId: conversationId, orderRequestId: request.id))
                    } else {
                        onNavigate(.merchantOrder(conversationId: conversationId, requestId: request.id))
                    }
                })

        case .connection(let business):
            CommerceConnectionView(viewModel: feature.makeCommerceConnectionViewModel(business: business))

        case .publications(let business):
            PublicationReviewView(viewModel: feature.makePublicationReviewViewModel(business: business))

        case .contactLink(let business):
            BusinessContactLinkView(viewModel: feature.makeContactLinkViewModel(business: business))

        // MARK: Design v5 screens

        case .verification(let business):
            VerificationView(business: business)

        case .autoMessages(let business):
            AutoMessagesView(viewModel: feature.makeAutoMessagesViewModel(business: business))

        case .replies(let business):
            RepliesView(viewModel: feature.makeRepliesViewModel(business: business))

        case .customers(let business):
            CustomersView(business: business)

        case .access(let business):
            AccessDevicesView(
                viewModel: feature.makeAccessViewModel(business: business),
                team: feature.makeBusinessTeamViewModel(business: business),
                onOpenTeam: { onNavigate(.team(business)) })

        case .assistant(let business):
            AssistantView(business: business)

        case .posts(let business):
            PostsView(business: business)

        case .inboxViews(let business):
            InboxViewsView(viewModel: feature.makeInboxViewsViewModel(business: business))

        case .share(let business):
            ShareToConversationView(
                viewModel: feature.makeShareToConversationViewModel(business: business),
                makeCatalogViewModel: { feature.makeCatalogViewModel(business: business, location: $0) })
        }
    }
}
