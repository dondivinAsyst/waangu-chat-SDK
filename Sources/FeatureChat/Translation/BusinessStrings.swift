//
//  BusinessStrings.swift
//  FeatureChat
//
//  Every text the Business screens show, in one place. French is the fallback value,
//  as for finance (`FinanceStrings`); the TranslationKit module `business` carries the
//  translations. A screen never writes a display literal of its own.
//

import Foundation
import WaanguCoreKit

public enum BusinessTranslationKeys {
    public static let MODULE = "business"
}

/// Resolves a Business text through TranslationKit, with the fallback when the
/// catalog has no entry. Configured once, when the first Business screen is built.
enum BusinessLocalization {

    /// Written once at start-up, read afterwards: not concurrent state. An actor would make
    /// reading a label inside a view body asynchronous (same reasoning as `FinanceLocalization`).
    nonisolated(unsafe) private static var service: (any TranslationServiceProtocol)?

    static func configure(_ translationService: (any TranslationServiceProtocol)?) {
        service = translationService
    }

    static func string(_ key: String, fallback: String) -> String {
        guard let service else { return fallback }
        let value = service.resolve(key: key, module: BusinessTranslationKeys.MODULE, args: []).value
        return value == key ? fallback : value
    }
}

enum BusinessStrings {

    private static func t(_ key: String, _ fallback: String) -> String {
        BusinessLocalization.string(key, fallback: fallback)
    }

    // MARK: Common

    static var retry: String { t("common_retry", "Réessayer") }
    static var cancel: String { t("common_cancel", "Annuler") }
    static var close: String { t("common_close", "Fermer") }
    static var ok: String { t("common_ok", "OK") }
    static var save: String { t("common_save", "Enregistrer") }
    static var loading: String { t("common_loading", "Chargement…") }
    static var errorTitle: String { t("common_error_title", "Une erreur est survenue") }
    static var none: String { t("common_none", "Aucune") }

    // MARK: My businesses

    static var myBusinessesTitle: String { t("my_businesses_title", "Mes entreprises") }
    static var myBusinessesEmptyTitle: String { t("my_businesses_empty_title", "Aucune entreprise") }
    static var myBusinessesEmptyDetail: String {
        t("my_businesses_empty_detail", "Créez votre première entreprise pour présenter votre catalogue dans vos conversations.")
    }
    static var createBusiness: String { t("create_business", "Nouvelle entreprise") }
    static var merchantOnly: String {
        t("merchant_only", "Seul un compte marchand peut créer une entreprise.")
    }
    static var verified: String { t("verified", "Vérifiée") }

    static func role(_ role: BusinessRole) -> String {
        switch role {
        case .owner:          return t("role_owner", "Propriétaire")
        case .admin:          return t("role_admin", "Administrateur")
        case .staff:          return t("role_staff", "Équipe")
        case .other(let raw): return raw
        }
    }

    // MARK: Business tools

    static var toolsTitle: String { t("tools_title", "Outils Business") }
    static var toolsProfile: String { t("tools_profile", "Profil de l'entreprise") }
    static var toolsLocations: String { t("tools_locations", "Établissements et horaires") }
    static var pause: String { t("pause", "Mettre en pause") }
    static var resume: String { t("resume", "Réactiver") }
    static var pauseSection: String { t("pause_section", "Activité") }
    static var pausedBadge: String { t("paused_badge", "En pause") }

    // MARK: Accueil (v5)

    static var toDo: String { t("to_do", "À traiter") }
    static var sectionStorefront: String { t("section_storefront", "Vitrine") }
    static var sectionCustomerService: String { t("section_customer_service", "Service client") }
    static var sectionBusiness: String { t("section_business", "Entreprise") }
    static var sectionToAnswer: String { t("section_to_answer", "Pour répondre") }
    static var rowProfile: String { t("row_profile", "Profil") }
    static var rowLocationsHours: String { t("row_locations_hours", "Établissements et horaires") }
    static var inDirectory: String { t("in_directory", "Dans l'annuaire") }
    static var rowContactLink: String { t("row_contact_link", "Lien de contact et QR") }
    static var shareInConversation: String { t("share_in_conversation", "Partager dans une discussion") }
    static var autoMessagesTitle: String { t("auto_messages_title", "Messages automatiques") }
    static var repliesAndTags: String { t("replies_and_tags", "Réponses et étiquettes") }
    static var quickReplies: String { t("quick_replies", "Réponses rapides") }
    static var useOnly: String { t("use_only", "Utilisation seulement") }
    static var inboxViewsTitle: String { t("inbox_views_title", "Vues de la boîte de réception") }
    static var customersTitle: String { t("customers_title", "Fiches clients") }
    static var assistantTitle: String { t("assistant_title", "Assistant") }
    static var verificationTitle: String { t("verification_title", "Vérification") }
    static var accessDevicesTitle: String { t("access_devices_title", "Accès et appareils") }
    static var postsTitle: String { t("posts_title", "Publications") }
    static var postsValue: String { t("posts_value", "Statuts, chaîne") }
    static var published: String { t("published", "Publiée") }
    static var notPublished: String { t("not_published", "Non publiée") }
    static var staffNote: String {
        t("staff_note", "Avec le rôle Employé, vous répondez aux clients et traitez les demandes de votre établissement. Vitrine, équipe et réglages sont gérés par le propriétaire et les administrateurs.")
    }
    static var pauseSheetDetail: String {
        t("pause_sheet_detail", "En pause, la vitrine et le bouton « Écrire à cette entreprise » sont indisponibles pour les acheteurs. Réservé au propriétaire.")
    }
    static var moreActions: String { t("more_actions", "Plus d'actions") }
    static var vitrineTile: String { t("vitrine_tile", "Vitrine") }
    static var teamTile: String { t("team_tile", "Équipe") }
    static func discussionCount(_ count: Int) -> String {
        String(format: t("discussion_count", "%d discussion(s)"), count)
    }
    static func pauseConfirm(_ name: String) -> String { String(format: t("pause_confirm", "Mettre « %@ » en pause ?"), name) }
    static var paused: String { t("paused_done", "L'entreprise est en pause.") }
    static var resumed: String { t("resumed_done", "L'entreprise est réactivée.") }
    static var pausedBanner: String { t("paused_banner", "L'entreprise est en pause.") }
    static var suspendedBanner: String { t("suspended_banner", "Cette entreprise est suspendue par la plateforme.") }
    static var pausedEditsBlocked: String {
        t("paused_edits_blocked", "L'entreprise est en pause : réactivez-la pour modifier son profil.")
    }

    // MARK: Profile form

    static var profileTitle: String { t("profile_title", "Profil") }
    static var fieldDisplayName: String { t("field_display_name", "Nom affiché") }
    static var fieldLegalName: String { t("field_legal_name", "Raison sociale") }
    static var fieldCountry: String { t("field_country", "Pays (code à 2 lettres)") }
    static var fieldCategory: String { t("field_category", "Catégorie") }
    static var fieldDescription: String { t("field_description", "Description") }
    static var fieldPhone: String { t("field_phone", "Téléphone") }
    static var fieldEmail: String { t("field_email", "E-mail") }
    static var fieldWebsite: String { t("field_website", "Site web") }
    static var fieldInstagram: String { t("field_instagram", "Instagram") }
    static var showMore: String { t("show_more", "Afficher plus") }
    static var showLess: String { t("show_less", "Afficher moins") }
    static var profileVisible: String { t("profile_visible", "Visible sur la vitrine") }
    static var profileEditing: String { t("profile_editing", "Modification") }
    static var editAction: String { t("common_edit", "Modifier") }
    static var businessNameRequired: String { t("business_name_required", "Le nom de l'entreprise est obligatoire.") }
    static var profileSaved: String { t("profile_saved", "Profil enregistré. La vitrine est à jour.") }
    static var imagesSection: String { t("images_section", "Logo et couverture") }
    static var fieldLogo: String { t("field_logo", "Logo") }
    static var fieldCover: String { t("field_cover", "Couverture") }
    static var addImage: String { t("image_add", "Ajouter") }
    static var changeImage: String { t("image_change", "Changer") }
    static var imagesFooter: String { t("images_footer", "Le logo s'affiche en rond, la couverture en haut de la vitrine.") }
    static var imageUploadFailed: String { t("image_upload_failed", "L'image n'a pas pu être envoyée. Réessayez.") }
    static var create: String { t("create", "Créer") }

    // MARK: Locations and hours

    static var locationsTitle: String { t("locations_title", "Établissements") }
    static var locationsEmpty: String { t("locations_empty", "Aucun établissement") }
    static var locationsEmptyDetail: String {
        t("locations_empty_detail", "Ajoutez un établissement pour définir son adresse et ses horaires.")
    }
    static var addLocation: String { t("add_location", "Ajouter un établissement") }
    static func pointsOfSale(_ count: Int) -> String { String(format: t("points_of_sale", "Points de vente · %d"), count) }
    static var locationsNote: String {
        t("locations_note", "Les horaires s'affichent sur la vitrine. Les membres peuvent être invités pour un seul établissement.")
    }
    static var openingHours: String { t("opening_hours", "Horaires d'ouverture") }
    static var nameAndAddress: String { t("name_and_address", "Nom et adresse") }
    static var closedToday: String { t("closed_today", "Fermé") }
    static var closedThisDay: String { t("closed_this_day", "Fermé ce jour.") }
    static var addRange: String { t("add_range", "Ajouter une plage") }
    static var rangeTo: String { t("range_to", "à") }
    static var nameLabel: String { t("name_label", "Nom") }
    static var locationNamePlaceholder: String { t("location_name_placeholder", "Ex. : Boutique Rohero") }
    static var addressPlaceholder: String { t("address_placeholder", "Rue, quartier, ville") }
    static func todayHours(_ text: String) -> String { String(format: t("today_hours", "Aujourd'hui : %@"), text) }
    static var editLocation: String { t("edit_location", "Modifier l'établissement") }
    static var fieldLocationName: String { t("field_location_name", "Nom") }
    static var fieldAddress: String { t("field_address", "Adresse") }
    static var fieldCity: String { t("field_city", "Ville") }
    static var fieldPostalCode: String { t("field_postal_code", "Code postal") }
    static var fieldTimezone: String { t("field_timezone", "Fuseau horaire") }
    static var fieldActive: String { t("field_active", "Actif") }
    static var inactive: String { t("inactive", "Inactif") }
    static var hoursTitle: String { t("hours_title", "Horaires") }
    static var hoursClosed: String { t("hours_closed", "Fermé") }
    static var hoursAddSlot: String { t("hours_add_slot", "Ajouter un créneau") }
    static var hoursOpens: String { t("hours_opens", "Ouvre") }
    static var hoursCloses: String { t("hours_closes", "Ferme") }
    static var hoursHint: String {
        t("hours_hint", "Un créneau qui passe minuit se coupe en deux : jusqu'à 23:59, puis dès 00:00 le jour suivant.")
    }
    static var hoursStatus: String { t("hours_status", "État actuel") }

    static func day(_ day: Int) -> String {
        switch day {
        case 1: return t("day_1", "Lundi")
        case 2: return t("day_2", "Mardi")
        case 3: return t("day_3", "Mercredi")
        case 4: return t("day_4", "Jeudi")
        case 5: return t("day_5", "Vendredi")
        case 6: return t("day_6", "Samedi")
        default: return t("day_7", "Dimanche")
        }
    }

    // MARK: Team and invitations

    static var membersSection: String { t("members_section", "Membres") }
    static var noMembers: String { t("no_members", "Aucun membre à afficher") }
    static var you: String { t("you", "Vous") }
    static func unnamedMember(_ role: String) -> String { String(format: t("unnamed_member", "Membre (%@)"), role) }
    static var changeRole: String { t("change_role", "Changer le rôle") }
    static var removeMember: String { t("remove_member", "Retirer de l'équipe") }
    static var removeMemberConfirm: String { t("remove_member_confirm", "Retirer ce membre de l'équipe ?") }
    static var toolsTeam: String { t("tools_team", "Équipe et invitations") }
    static var teamTitle: String { t("team_title", "Équipe") }
    static var invitationPendingBadge: String { t("invitation_pending_badge", "En attente") }
    static var newRole: String { t("new_role", "Nouveau rôle") }
    static var back: String { t("back", "Retour") }
    static var noAccess: String { t("no_access", "Aucun outil") }
    static var sentInvitations: String { t("sent_invitations", "Invitations envoyées") }
    static var noSentInvitations: String { t("no_sent_invitations", "Aucune invitation en attente") }
    static var invite: String { t("invite", "Inviter") }
    static func teamNote(_ business: String) -> String {
        String(format: t("team_note", "Chaque membre répond aux clients au nom de %@. Seul le propriétaire peut mettre l'entreprise en pause."), business)
    }
    static var adminHint: String { t("admin_hint", "Invite des membres, gère la vitrine et les établissements") }
    static var staffHint: String { t("staff_hint", "Répond aux clients au nom de l'entreprise et traite les demandes") }
    static var inviteReceivesNote: String { t("invite_receives_note", "La personne reçoit l'invitation dans Waangu.") }
    static var contactNameOrNumber: String { t("contact_name_or_number", "Contact (nom ou numéro)") }
    static var sendInvitation: String { t("send_invitation", "Envoyer l'invitation") }
    static var inviteTitle: String { t("invite_title", "Inviter un membre") }
    static var chooseContact: String { t("choose_contact", "Choisir un contact") }
    static var noContacts: String { t("no_contacts", "Aucun contact disponible") }
    static var fieldRole: String { t("field_role", "Rôle") }
    static var fieldLocation: String { t("field_location", "Établissement") }
    static var allLocations: String { t("all_locations", "Toute l'entreprise") }
    static var cancelInvitation: String { t("cancel_invitation", "Annuler l'invitation") }
    static var invitationsRow: String { t("invitations_row", "Invitations Business") }
    /// The Settings card for a person's businesses.
    static var businessSection: String { t("business_section", "Business") }
    static func spacesCount(_ count: Int, more: Bool) -> String {
        more ? String(format: t("spaces_count_more", "%d+ espaces"), count)
             : String(format: t("spaces_count", "%d espace(s)"), count)
    }
    static func invitationsPending(_ count: Int) -> String {
        String(format: t("invitations_pending", "%d invitation(s) en attente"), count)
    }
    static var openSpace: String { t("open_space", "Ouvrir l'espace") }

    // MARK: Mes entreprises (v5): create, invitation, personal account

    static var newBusiness: String { t("new_business", "Nouvelle entreprise") }
    static var newBusinessDetail: String {
        t("new_business_detail", "Réservé aux comptes marchands. Vous en serez propriétaire ; la vitrine reste privée jusqu'à sa publication.")
    }
    static var businessNameLabel: String { t("business_name_label", "Nom de l'entreprise") }
    static var businessNamePlaceholder: String { t("business_name_placeholder", "Ex. : Boulangerie du Lac") }
    static var createTheBusiness: String { t("create_the_business", "Créer l'entreprise") }
    static var joinTeamTitle: String { t("join_team_title", "Invitation à rejoindre une équipe") }
    static var joinTeamRow: String { t("join_team_row", "Rejoindre l'équipe d'une entreprise") }
    static func proposedRole(_ role: String, location: String?) -> String {
        guard let location, !location.isEmpty else { return String(format: t("proposed_role", "Rôle proposé : %@"), role) }
        return String(format: t("proposed_role_at", "Rôle proposé : %@ · établissement de %@"), role, location)
    }
    static var inviteAddsTitle: String { t("invite_adds_title", "S'ajoute à vos espaces") }
    static var inviteAddsDetail: String { t("invite_adds_detail", "L'entreprise apparaît dans « Mes entreprises ».") }
    static func inviteLimitedTitle(_ role: String) -> String {
        String(format: t("invite_limited_title", "Accès limité au rôle %@"), role)
    }
    static var inviteLimitedDetail: String {
        t("invite_limited_detail", "Vous répondez aux clients au nom de l'entreprise et traitez les demandes de cet établissement.")
    }
    static var inviteFreeTitle: String { t("invite_free_title", "Libre de partir") }
    static var inviteFreeDetail: String { t("invite_free_detail", "Vous pouvez quitter l'équipe à tout moment.") }
    static var noBusinessYet: String { t("no_business_yet", "Aucune entreprise pour l'instant") }
    static var noBusinessYetDetail: String {
        t("no_business_yet_detail", "Rejoignez l'équipe d'une entreprise qui vous invite, ou créez la vôtre avec un compte marchand.")
    }
    static func invitationsCount(_ count: Int) -> String { String(format: t("invitations_count", "Invitations · %d"), count) }
    static func invitesYouAs(_ role: String, location: String?) -> String {
        guard let location, !location.isEmpty else { return String(format: t("invites_you_as", "Vous invite comme %@"), role) }
        return String(format: t("invites_you_as_at", "Vous invite comme %@ · %@"), role, location)
    }
    static var yourAccount: String { t("your_account", "Votre compte") }
    static var accountType: String { t("account_type", "Type de compte") }
    static var accountPersonal: String { t("account_personal", "Personnel") }
    static var accountMerchant: String { t("account_merchant", "Marchand") }
    static var accountTypeNote: String {
        t("account_type_note", "Le type de compte (personnel, marchand) est attribué par Waangu ; il ne se change pas depuis l'application.")
    }
    static var merchantNeeded: String { t("merchant_needed", "Compte marchand nécessaire") }
    static var merchantNeededDetail: String {
        t("merchant_needed_detail", "Seul un compte marchand peut créer une entreprise. Ce type de compte est attribué par Waangu après vérification.")
    }
    static var understood: String { t("understood", "Compris") }
    /// Mes entreprises card: what the role gives access to.
    static var yourAccess: String { t("your_access", "Votre accès") }
    static var accessRequests: String { t("access_requests", "Demandes") }
    static var accessPause: String { t("access_pause", "Pause") }
    static func allBusinesses(_ count: String) -> String {
        String(format: t("all_businesses", "Toutes vos entreprises · %@"), count)
    }
    static var searchMyBusinesses: String { t("search_my_businesses", "Rechercher dans vos entreprises") }
    static var noMatchingBusiness: String { t("no_matching_business", "Aucune entreprise ne correspond.") }
    static var directorySubtitle: String { t("directory_subtitle", "Trouver une boutique et commander") }
    static var invitationsTitle: String { t("invitations_title", "Invitations") }
    static var invitationsEmpty: String { t("invitations_empty", "Aucune invitation en attente") }
    static var accept: String { t("accept", "Accepter") }
    static var decline: String { t("decline", "Refuser") }
    static var accepted: String { t("invitation_accepted", "Invitation acceptée.") }
    static var declined: String { t("invitation_declined", "Invitation refusée.") }
    static func invitedAs(_ role: String) -> String { String(format: t("invited_as", "Rôle : %@"), role) }
    static func invitedAt(_ location: String) -> String { String(format: t("invited_at", "Établissement : %@"), location) }

    // MARK: Storefront, directory, contact link

    static var toolsVisibility: String { t("tools_visibility", "Vitrine et annuaire") }
    static var toolsContactLink: String { t("tools_contact_link", "Lien de contact et QR") }
    static var toolsPreview: String { t("tools_preview", "Aperçu de la vitrine") }
    static var visibilityTitle: String { t("visibility_title", "Vitrine et annuaire") }
    static var storefrontSection: String { t("storefront_section", "Vitrine") }
    static var storefrontFooter: String {
        t("storefront_footer", "Une vitrine publiée est visible des clients de votre espace.")
    }
    static var directorySection: String { t("directory_section", "Annuaire") }
    static var directoryFooter: String {
        t("directory_footer", "Dans l'annuaire, les clients peuvent vous trouver par recherche.")
    }
    static var publish: String { t("publish", "Publier la vitrine") }
    static var unpublish: String { t("unpublish", "Retirer la vitrine") }
    static var listInDirectory: String { t("list_in_directory", "Inscrire dans l'annuaire") }
    static var unlistFromDirectory: String { t("unlist_from_directory", "Retirer de l'annuaire") }
    static var stateUnknown: String { t("state_unknown", "État inconnu : choisissez une action.") }
    static var storefrontPublished: String { t("storefront_published", "Vitrine publiée") }
    static var storefrontHidden: String { t("storefront_hidden", "Vitrine retirée") }
    static var directoryListed: String { t("directory_listed", "Inscrit dans l'annuaire") }
    static var directoryUnlisted: String { t("directory_unlisted", "Retiré de l'annuaire") }
    static var contactLinkTitle: String { t("contact_link_title", "Lien de contact") }
    static var linkTarget: String { t("link_target", "Ouvre") }
    static var targetChat: String { t("target_chat", "Chat Waangu") }
    static var targetWhatsApp: String { t("target_whatsapp", "WhatsApp") }
    static var prefilledMessage: String { t("prefilled_message", "Message prérempli") }
    static var prefilledHint: String {
        t("prefilled_hint", "Le client voit ce texte avant de l'envoyer. 200 caractères au plus.")
    }
    static func characterCount(_ count: Int) -> String { "\(count)/\(businessContactLinkMaxTextLength)" }
    static var generateLink: String { t("generate_link", "Générer le lien") }
    static var shareLink: String { t("share_link", "Partager le lien") }
    static var copyLink: String { t("copy_link", "Copier le lien") }
    static func contactLinkDetail(_ business: String) -> String {
        String(format: t("contact_link_detail", "Les clients scannent ce code pour écrire directement à %@."), business)
    }
    static var prefilledOptional: String { t("prefilled_optional", "Message pré-rempli (facultatif)") }
    static var prefilledPlaceholder: String { t("prefilled_placeholder", "Ex. : Bonjour, je voudrais commander") }
    static var share: String { t("share", "Partager") }
    // MARK: Réponses, étiquettes, vues, accès (v5 · S2, S7, S4)

    static var tagsTab: String { t("tags_tab", "Étiquettes") }
    static func repliesCount(_ n: Int) -> String { String(format: t("replies_count", "Réponses · %d"), n) }
    static func tagsCount(_ n: Int) -> String { String(format: t("tags_count", "Étiquettes · %d"), n) }
    static var repliesNote: String {
        t("replies_note", "Dans une discussion, tapez « / » puis le raccourci. Les employés les utilisent ; les administrateurs les modifient.")
    }
    static var tagsNote: String {
        t("tags_note", "Les étiquettes classent les discussions : on les pose depuis la discussion, et la boîte de réception filtre par étiquette.")
    }
    static var newReply: String { t("new_reply", "Nouvelle réponse") }
    static var newTag: String { t("new_tag", "Nouvelle étiquette") }
    static var replyTitle: String { t("reply_title", "Titre") }
    static var replyShortcut: String { t("reply_shortcut", "Raccourci") }
    static var replyText: String { t("reply_text", "Texte, avec des {variables}") }
    static var previewReply: String { t("preview_reply", "Aperçu") }
    static func missingVariables(_ names: String) -> String { String(format: t("missing_variables", "Variables manquantes : %@"), names) }
    static var tagName: String { t("tag_name", "Nom") }
    static var tagDescription: String { t("tag_description", "Description") }
    static var delete: String { t("delete", "Supprimer") }
    static var noReplies: String { t("no_replies", "Aucune réponse rapide.") }
    static var noTags: String { t("no_tags", "Aucune étiquette.") }
    static var viewsTitle: String { t("views_title", "Vues") }
    static var readyViews: String { t("ready_views", "Vues prêtes") }
    static func myViewsCount(_ n: Int) -> String { String(format: t("my_views_count", "Mes vues · %d"), n) }
    static var noPersonalView: String { t("no_personal_view", "Aucune vue personnelle.") }
    static var viewsNote: String {
        t("views_note", "Les vues apparaissent comme filtres en haut de la boîte de réception. Les vues prêtes ne se modifient pas.")
    }
    static var newView: String { t("new_view", "Nouvelle vue") }
    static var viewBucket: String { t("view_bucket", "Groupe") }
    static var viewStatus: String { t("view_status", "Statut") }
    static var viewPriority: String { t("view_priority", "Priorité") }
    static func answerOnBehalf(_ business: String, _ n: Int) -> String {
        String(format: t("answer_on_behalf", "Répondent au nom de %@ · %d"), business, n)
    }
    static var manageInTeam: String { t("manage_in_team", "Gérer dans Équipe") }
    static var accessNote: String {
        t("access_note", "Le client voit le nom de l'entreprise. Un membre retiré de l'équipe perd l'accès tout de suite.")
    }
    static func myDevicesCount(_ n: Int) -> String { String(format: t("my_devices_count", "Mes appareils · %d"), n) }
    static var devicesNote: String {
        t("devices_note", "Pour ajouter un appareil, connectez-vous dessus avec votre compte : on ne peut pas enregistrer un appareil pour quelqu'un d'autre.")
    }
    static var deviceBlocked: String { t("device_blocked", "Bloqué") }

    // MARK: Vérification, fiches clients, assistant, publications (v5 · M3a, S3, S5, S6)

    static var badgeGranted: String { t("badge_granted", "Badge vérifié accordé") }
    static var badgeGrantedDetail: String { t("badge_granted_detail", "Vos clients le voient sur la vitrine et dans l'annuaire.") }
    static var verificationIntro: String {
        t("verification_intro", "Envoyez vos pièces : Waangu les examine et accorde le badge vérifié, visible par tous vos clients.")
    }
    static var verificationNote: String {
        t("verification_note", "Seul Waangu accorde ou retire le badge. Il ne peut pas être ajouté en modifiant le profil.")
    }
    static var verificationOwnerNote: String {
        t("verification_owner_note", "Réservé au propriétaire. Une seule demande peut être en cours à la fois.")
    }
    static var sendDocuments: String { t("send_documents", "Envoyer les pièces") }
    static var noCustomerMatches: String { t("no_customer_matches", "Aucun client ne correspond.") }
    static var customersNote: String {
        t("customers_note", "Visible par l'équipe de l'entreprise, jamais par le client. Chaque modification est gardée dans l'historique de la fiche.")
    }
    static var newCustomerFile: String { t("new_customer_file", "Nouvelle fiche") }
    static var searchCustomers: String { t("search_customers", "Rechercher un client") }
    static var businessAssistant: String { t("business_assistant", "Assistant de l'entreprise") }
    static var assistantPresentation: String { t("assistant_presentation", "Présentation") }
    static var assistantFirstMessage: String { t("assistant_first_message", "Premier message") }
    static var assistantTopics: String { t("assistant_topics", "Questions auxquelles il répond") }
    static var assistantHandoff: String { t("assistant_handoff", "Passage à un humain") }
    static var assistantOfferTeam: String { t("assistant_offer_team", "Proposer « Parler à l'équipe »") }
    static var assistantOfferTeamSub: String { t("assistant_offer_team_sub", "La discussion passe à un membre de l'équipe") }
    static var assistantHandoffNote: String {
        t("assistant_handoff_note", "Si le client le demande, la discussion arrive dans la boîte de réception avec l'historique de l'assistant.")
    }
    static var statusesTab: String { t("statuses_tab", "Statuts") }
    static var channelTab: String { t("channel_tab", "Chaîne") }
    static func statusNote(_ business: String) -> String {
        String(format: t("status_note", "Un statut reste 24 h. Seuls vos contacts le voient, comme un statut personnel, mais au nom de %@."), business)
    }
    static var channelNote: String { t("channel_note", "Seule l'entreprise publie dans sa chaîne ; les abonnés lisent.") }
    static var newStatus: String { t("new_status", "Nouveau statut") }
    static var newChannelPost: String { t("new_channel_post", "Nouvelle publication") }

    // MARK: Messages automatiques (v5 · S1)

    static var serviceHoursSection: String { t("service_hours_section", "Horaires de service") }
    static var hoursActive: String { t("hours_active", "Horaires actifs") }
    static var hoursOff: String { t("hours_off", "Désactivés : aucun message automatique") }
    static var hoursOn: String { t("hours_on", "Activés") }
    static var workingDays: String { t("working_days", "Jours ouvrés") }
    static var holidaysTitle: String { t("holidays_title", "Jours fériés") }
    static var holidaysSub: String { t("holidays_sub", "Le message d'absence part ces jours-là") }
    static func timezoneNote(_ zone: String) -> String {
        String(format: t("timezone_note", "Fuseau : %@. Ces horaires décident quel message part automatiquement."), zone)
    }
    static var welcomeSection: String { t("welcome_section", "Message d'accueil") }
    static var welcomeSub: String { t("welcome_sub", "Envoyé au premier message d'un client, pendant les horaires") }
    static var awaySection: String { t("away_section", "Message d'absence") }
    static var awaySub: String { t("away_sub", "Envoyé hors des horaires et les jours fériés") }
    static var ifCustomerWritesNow: String { t("if_customer_writes_now", "Si un client écrit maintenant") }
    static var momentWorkingDay: String { t("moment_working_day", "Jour ouvré") }
    static var momentDayOff: String { t("moment_day_off", "Jour fermé") }
    static var momentHoliday: String { t("moment_holiday", "Jour férié") }
    static var adminsOnlyNote: String { t("admins_only_note", "Réservé aux administrateurs. Les clients ne voient jamais ces réglages.") }
    static var notSet: String { t("not_set", "Non défini") }
    static var addHoliday: String { t("add_holiday", "Ajouter un jour férié") }
    static var holidayName: String { t("holiday_name", "Nom du jour férié") }
    static var noHolidays: String { t("no_holidays", "Aucun jour férié") }
    static var defaultAway: String { t("default_away", "Nous sommes fermés pour le moment. Nous vous répondrons dès notre retour.") }
    static var saved: String { t("saved", "Enregistré.") }
    static func dayShort(_ code: String) -> String {
        guard let index = AutoMessagesViewModel.dayCodes.firstIndex(of: code) else { return code }
        return day(index + 1)
    }

    static var shareWhat: String { t("share_what", "Quoi") }
    static var shareToWhom: String { t("share_to_whom", "À qui") }
    static var theStorefront: String { t("the_storefront", "La vitrine") }
    static var theWholeShop: String { t("the_whole_shop", "Toute la boutique") }
    static var shareNote: String {
        t("share_note", "Le client reçoit une carte qu'il peut ouvrir. On ne partage que dans une discussion dont l'entreprise fait partie.")
    }
    static var pickConversation: String { t("pick_conversation", "Choisissez une discussion") }
    static func sendTo(_ name: String) -> String { String(format: t("send_to", "Envoyer à %@"), name) }
    static var sharedInConversation: String { t("shared_in_conversation", "Partagé dans la discussion.") }
    static var noBusinessConversations: String {
        t("no_business_conversations", "Aucune discussion avec cette entreprise pour l'instant.")
    }
    static func storefrontShareText(_ business: String) -> String {
        String(format: t("storefront_share_text", "Découvrez la vitrine de %@"), business)
    }
    static var ordersTitle: String { t("orders_title", "Commandes") }
    static var conversationOrdersEyebrow: String { t("conversation_orders_eyebrow", "Discussion") }
    static func ordersCount(_ count: Int) -> String { String(format: t("orders_count", "Commandes · %d"), count) }
    static var ordersNote: String {
        t("orders_note", "Une discussion peut contenir plusieurs commandes ; chaque commande garde son propre suivi.")
    }
    static var linkCopied: String { t("link_copied", "Lien copié.") }
    static var noLinkForTarget: String { t("no_link_for_target", "Aucun lien n'est disponible pour cette destination.") }

    // MARK: Publication review

    static var toolsReview: String { t("tools_review", "Revue des publications") }
    static var reviewTitle: String { t("review_title", "Publications") }
    static var reviewEmpty: String { t("review_empty", "Aucune publication") }
    static var reviewFooter: String {
        t("review_footer", "Un produit masqué disparaît des nouvelles lectures de la vitrine.")
    }
    static var reviewUnavailable: String {
        t("review_unavailable", "La revue des publications n'est pas disponible pour le moment.")
    }
    static var visible: String { t("visible", "Visible") }
    static var hidden: String { t("hidden", "Masqué") }

    // MARK: Directory and storefront (buyer)

    static var directoryRow: String { t("directory_row", "Annuaire des entreprises") }
    static var directoryTitle: String { t("directory_title", "Annuaire") }
    static var searchPrompt: String { t("search_prompt", "Rechercher une entreprise") }
    static var allCategories: String { t("all_categories", "Toutes les catégories") }
    static var directoryEmpty: String { t("directory_empty", "Aucune entreprise trouvée") }
    static var directoryEmptyHint: String {
        t("directory_empty_hint", "Essayez un autre nom ou une autre catégorie.")
    }
    static var storefrontTitle: String { t("storefront_title", "Entreprise") }
    static var about: String { t("about", "À propos") }
    static var contact: String { t("contact", "Contact") }
    static var places: String { t("places", "Établissements") }
    static var noPlaces: String { t("no_places", "Aucun établissement") }
    static var openNow: String { t("open_now", "Ouvert") }
    static var closedNow: String { t("closed_now", "Fermé") }
    static var weeklyHours: String { t("weekly_hours", "Horaires de la semaine") }
    static var checkedAt: String { t("checked_at", "Vérifié à") }
    static var website: String { t("website", "Site web") }
    static var instagram: String { t("instagram", "Instagram") }
    static var phone: String { t("phone", "Téléphone") }
    static var email: String { t("email", "E-mail") }

    /// The server's `status` of the opening hours, said in words when it is one this client
    /// knows (`OPEN`, `CLOSED`); anything else is shown as received.
    static func hoursStatus(_ status: String) -> String {
        switch status.uppercased() {
        case "OPEN":    return openNow
        case "CLOSED":  return closedNow
        case "UNKNOWN": return statusUnknown
        default:        return status
        }
    }
    static var statusUnknown: String { t("hours_status_unknown", "Statut inconnu") }

    // MARK: Catalog and offers (buyer)

    static var catalogTitle: String { t("catalog_title", "Catalogue") }
    static var viewCatalog: String { t("view_catalog", "Voir le catalogue") }
    static var catalogEmpty: String { t("catalog_empty", "Aucun produit") }
    static var catalogUnavailable: String {
        t("catalog_unavailable", "Le catalogue n'est pas disponible pour le moment.")
    }
    static var productTitle: String { t("product_title", "Produit") }
    static var indicativePrice: String { t("indicative_price", "Prix indicatif") }
    static var indicativeFooter: String {
        t("indicative_footer", "Les prix et la disponibilité sont indicatifs. Le montant à payer est celui de la commande.")
    }
    static var priceNotProvided: String { t("price_not_provided", "Prix non communiqué") }
    static var referencePrice: String { t("reference_price", "Prix de référence") }
    static var stockInStock: String { t("stock_in_stock", "En stock") }
    static var stockOut: String { t("stock_out", "Rupture de stock") }
    static var stockUnknown: String { t("stock_unknown", "Disponibilité inconnue") }
    static func stockQuantity(_ quantity: Int) -> String { String(format: t("stock_quantity", "%d disponibles"), quantity) }
    static var sku: String { t("sku", "Référence") }
    static var videos: String { t("videos", "Vidéos") }
    static var watchVideo: String { t("watch_video", "Voir la vidéo") }

    // MARK: Sharing and shared cards

    static var shareTab: String { t("share_tab", "Business") }
    static var shareTitle: String { t("share_title", "Partager") }
    static var chooseBusiness: String { t("choose_business", "Choisir une entreprise") }
    static var chooseLocation: String { t("choose_location", "Choisir un établissement") }
    static var noBusinessToShare: String {
        t("no_business_to_share", "Aucune entreprise ne peut partager son catalogue ici.")
    }
    static var sharedProductLabel: String { t("shared_product_label", "Produit partagé") }
    static var sharedCatalogLabel: String { t("shared_catalog_label", "Catalogue partagé") }
    static var seeCard: String { t("see_card", "Voir") }
    static var shareProduct: String { t("share_product", "Partager ce produit") }
    static var shareCatalog: String { t("share_catalog", "Partager tout le catalogue") }
    static var shareCatalogText: String { t("share_catalog_text", "Message") }
    static var defaultCatalogText: String { t("default_catalog_text", "Découvrez notre catalogue") }
    static var shared: String { t("shared", "Partagé dans la conversation.") }
    static var cardTitle: String { t("card_title", "Partage") }
    static var cardRetryLater: String {
        t("card_retry_later", "Ce partage n'est pas encore disponible. Réessayez dans un instant.")
    }
    static var cardUnavailable: String { t("card_unavailable", "Ce partage n'est plus disponible.") }
    static var cardOpenCatalog: String { t("card_open_catalog", "Voir le catalogue") }
    static var cardOpenProduct: String { t("card_open_product", "Voir le produit") }

    // MARK: Cart and order request

    static var cartTitle: String { t("cart_title", "Panier") }
    static var cartEmpty: String { t("cart_empty", "Votre panier est vide") }
    static var cartEmptyDetail: String { t("cart_empty_detail", "Ajoutez des produits du catalogue.") }
    static var addToCart: String { t("add_to_cart", "Ajouter au panier") }
    static var addProduct: String { t("add_product", "Ajouter un produit") }
    static var sendToBusiness: String { t("send_to_business", "Envoyer à l'entreprise") }
    static var requestSent: String { t("request_sent", "Demande envoyée à l'entreprise.") }
    static var requestTitle: String { t("request_title", "Demande") }
    static var requestStateSection: String { t("request_state_section", "État de la demande") }
    static var statusDraft: String { t("status_draft", "Brouillon") }
    static var statusSubmitted: String { t("status_submitted", "Envoyée, en attente de réponse") }
    static var statusConfirmed: String { t("status_confirmed", "Confirmée par l'entreprise") }
    static var statusCancelled: String { t("status_cancelled", "Annulée") }
    static var cartLimitHint: String {
        t("cart_limit_hint", "Jusqu'à 20 produits différents, de 1 à 999 unités chacun.")
    }
    static var remove: String { t("remove", "Retirer") }
    static var merchantOrderTitle: String { t("merchant_order_title", "Demande reçue") }
    static var confirmRequest: String { t("confirm_request", "Confirmer") }
    static var cancelRequest: String { t("cancel_request", "Refuser") }
    /// The buyer's order track, one label per step.
    static var buyerJourney: [String] {
        [t("journey_request", "Demande"), t("journey_answer", "Réponse"),
         t("journey_payment", "Paiement"), t("journey_pickup", "Retrait")]
    }
    /// The merchant's order track, one label per step.
    static var merchantJourney: [String] {
        [t("journey_received", "Reçue"), t("journey_confirmed", "Confirmée"),
         t("journey_paid", "Payée"), t("journey_picked_up", "Retirée")]
    }
    static var pickupCodeNeverShown: String {
        t("pickup_code_never_shown", "L'étape suit le suivi de la commande. Le code de retrait de l'acheteur n'est jamais affiché ici.")
    }
    static var statusRefused: String { t("status_refused", "Refusée") }
    static var statusConfirmedShort: String { t("status_confirmed_short", "Confirmée") }
    static var statusPaid: String { t("status_paid", "Payée") }
    static var hintDecide: String { t("hint_decide", "Confirmez ou refusez la demande.") }
    static var hintRefuseConfirm: String { t("hint_refuse_confirm", "Refuser ? L'acheteur est prévenu dans la discussion.") }
    static var hintAwaitPayment: String { t("hint_await_payment", "En attente du paiement de l'acheteur.") }
    static var hintPrepare: String { t("hint_prepare", "Préparez les articles ; l'acheteur montre son code au comptoir.") }
    static var hintDone: String { t("hint_done", "Commande terminée.") }
    static var hintRefused: String { t("hint_refused", "L'acheteur est prévenu dans la discussion.") }
    static var keep: String { t("keep", "Garder") }
    static var refuseRequest: String { t("refuse_request", "Refuser la demande") }
    static var backToConversation: String { t("back_to_conversation", "Retour à la discussion") }
    static var allOrdersInConversation: String { t("all_orders_in_conversation", "Toutes les commandes de cette discussion") }
    static var sentIsFinal: String {
        t("sent_is_final", "Envoyée dans votre discussion avec la boutique, puis non modifiable.")
    }
    static var yourRequest: String { t("your_request", "Votre demande") }

    // MARK: Ma commande (v5)

    static var stagePayment: String { t("stage_payment", "Paiement") }
    static var stageMyOrder: String { t("stage_my_order", "Ma commande") }
    static var mobileMoneyLabel: String { t("mobile_money_label", "Mobile Money") }
    static var mobileMoneyHint: String { t("mobile_money_hint", "Payer maintenant depuis votre téléphone") }
    static var cashAtPickupLabel: String { t("cash_at_pickup_label", "Espèces au retrait") }
    static var cashAtPickupHint: String { t("cash_at_pickup_hint", "Payer à la boutique avec votre code") }
    static var acceptedCap: String { t("accepted_cap", "Plafond accepté") }
    static var acceptedCapHint: String { t("accepted_cap_hint", "Au-delà, la commande est refusée") }
    static var createOrder: String { t("create_order", "Créer la commande") }
    static func pickupCodeFor(_ number: String) -> String {
        String(format: t("pickup_code_for", "Code de retrait · commande %@"), number)
    }
    static var orderCreated: String { t("order_created", "Commande créée") }
    static var paymentLineCash: String { t("payment_line_cash", "Paiement : espèces au retrait") }
    static var paymentLineMomo: String { t("payment_line_momo", "Paiement : Mobile Money") }
    static var payAtPickup: String { t("pay_at_pickup", "À régler au retrait") }
    static var finalTotal: String { t("final_total", "Total final") }

    // MARK: Fiche produit, vitrine en pause, lien de contact (v5 · R4, R6, R3)

    static var quantity: String { t("quantity", "Quantité") }
    static var productNote: String {
        t("product_note", "La boutique confirme le prix et la disponibilité en répondant à votre demande.")
    }
    static var addToRequest: String { t("add_to_request", "Ajouter à la demande") }
    static var picksNeedSharedCard: String {
        t("picks_need_shared_card", "La boutique n'a pas encore partagé sa vitrine dans cette discussion : demandez-la ici, puis ajoutez vos produits depuis la carte.")
    }
    static func pickupAt(_ place: String) -> String { String(format: t("pickup_at", "Retrait à %@"), place) }
    static var storeClosedDetail: String {
        t("store_closed_detail", "La boutique a mis son activité en pause. Sa vitrine et les nouvelles demandes sont indisponibles pour le moment.")
    }
    static var meanwhile: String { t("meanwhile", "En attendant") }
    static var yourConversationWithShop: String { t("your_conversation_with_shop", "Votre discussion avec la boutique") }
    static var yourConversationWithShopDetail: String {
        t("your_conversation_with_shop_detail", "Vos messages et commandes en cours restent accessibles")
    }
    static var followChannel: String { t("follow_channel", "Suivre la chaîne") }
    static var followChannelDetail: String { t("follow_channel_detail", "Pour savoir quand elle rouvre") }
    static var backToDirectory: String { t("back_to_directory", "Retour à l'annuaire") }
    static var yourFirstMessage: String { t("your_first_message", "Votre premier message") }
    static var firstMessageNote: String {
        t("first_message_note", "Message proposé par la boutique : vous pouvez le modifier. Rien n'est envoyé avant que vous touchiez « Écrire ».")
    }
    static var writeToShop: String { t("write_to_shop", "Écrire à la boutique") }
    static var cartPricesNote: String {
        t("cart_prices_note", "Prix indicatifs : le total final vient de la boutique.")
    }
    static func indicativeTotal(_ count: Int) -> String {
        String(format: t("indicative_total", "Total indicatif · %d article(s)"), count)
    }
    static func itemCount(_ count: Int) -> String { String(format: t("item_count", "%d article(s)"), count) }
    static var decreaseQuantity: String { t("decrease_quantity", "Retirer un") }
    static var increaseQuantity: String { t("increase_quantity", "Ajouter un") }
    static func quantityLabel(_ quantity: Int) -> String { String(format: t("quantity_label", "Quantité : %d"), quantity) }

    static func status(_ status: OrderRequestStatus) -> String {
        switch status {
        case .draft:          return statusDraft
        case .submitted:      return statusSubmitted
        case .confirmed:      return statusConfirmed
        case .cancelled:      return statusCancelled
        case .other(let raw): return raw
        }
    }

    // MARK: Checkout, payment, tracking

    static var checkoutTitle: String { t("checkout_title", "Commande") }
    static var placeOrder: String { t("place_order", "Passer la commande") }
    static var openTracking: String { t("open_tracking", "Voir le suivi") }
    static var checkoutCapSection: String { t("checkout_cap_section", "Plafond de dépense") }
    static var checkoutCapFooter: String {
        t("checkout_cap_footer", "Indiquez le montant maximum que vous acceptez. Le total réel est calculé par l'entreprise, pas par l'application.")
    }
    static var fieldMaxTotal: String { t("field_max_total", "Montant maximum") }
    static var fieldCurrency: String { t("field_currency", "Devise (ex. BIF)") }
    static var orderSection: String { t("order_section", "Commande") }
    static var orderNumber: String { t("order_number", "Numéro de commande") }
    static var orderState: String { t("order_state", "État de la commande") }
    static var paymentState: String { t("payment_state", "État du paiement") }
    static var deliveryState: String { t("delivery_state", "Livraison ou retrait") }
    static var totalAmount: String { t("total_amount", "Total") }
    static var subtotal: String { t("subtotal", "Sous-total") }
    static var discount: String { t("discount", "Remise") }
    static var tax: String { t("tax", "Taxes") }
    static var fulfillment: String { t("fulfillment", "Mode de remise") }
    static var readyForPickup: String { t("ready_for_pickup", "Prête au retrait") }
    static var pickedUp: String { t("picked_up", "Retirée") }
    static var cancelledOn: String { t("cancelled_on", "Annulée") }
    static var pickupCode: String { t("pickup_code", "Code de retrait") }
    static var pickupCodeHint: String {
        t("pickup_code_hint", "À présenter au retrait. Ne le partagez pas.")
    }
    static var receipt: String { t("receipt", "Reçu") }
    static var refunds: String { t("refunds", "Remboursements") }
    static var linesFinal: String { t("lines_final", "Articles au prix final") }
    static var choosePayment: String { t("choose_payment", "Mode de paiement") }
    static var payMobileMoney: String { t("pay_mobile_money", "Mobile Money") }
    static var payCash: String { t("pay_cash", "Espèces au retrait") }
    static var paymentIntent: String { t("payment_intent", "Paiement") }
    static var intentNumber: String { t("intent_number", "Référence") }
    static var intentStatus: String { t("intent_status", "Statut") }
    static var intentExpires: String { t("intent_expires", "Expire le") }
    static var intentAmount: String { t("intent_amount", "Montant") }
    static var refreshTracking: String { t("refresh_tracking", "Actualiser") }
    static var trackingTitle: String { t("tracking_title", "Suivi") }
    static var chatRequestState: String { t("chat_request_state", "Demande") }

    /// A payment status said in words when it is one the backend named; anything else is shown
    /// as received (the list comes from Ecommerce Lite and PHARE and is not final).
    static func paymentStatusLabel(_ raw: String) -> String {
        switch raw.uppercased() {
        case "UNPAID":             return t("pay_status_unpaid", "Non payée")
        case "AUTHORIZED":         return t("pay_status_authorized", "Paiement autorisé")
        case "CAPTURED":           return t("pay_status_captured", "Paiement reçu")
        case "PAID":               return t("pay_status_paid", "Payée")
        case "PARTIALLY_REFUNDED": return t("pay_status_partially_refunded", "Partiellement remboursée")
        case "REFUNDED":           return t("pay_status_refunded", "Remboursée")
        default:                   return raw
        }
    }

    static func intentStatusLabel(_ raw: String) -> String {
        switch raw.uppercased() {
        case "PENDING":               return t("intent_status_pending", "En attente")
        case "CONFIRMED_BY_CUSTOMER": return t("intent_status_confirmed", "Confirmé par le client")
        default:                      return raw
        }
    }

    // MARK: Commerce statistics

    static var toolsStatistics: String { t("tools_statistics", "Statistiques") }
    static var conversationBusinessTitle: String { t("conversation_business_title", "Entreprises de cette conversation") }
    static var writeToBusiness: String { t("write_to_business", "Écrire à cette entreprise") }
    /// Short labels under the round contact buttons of the storefront.
    static var writeShort: String { t("write_short", "Écrire") }
    static var call: String { t("call", "Appeler") }
    static var channelShort: String { t("channel_short", "Chaîne") }
    static var productsSection: String { t("products_section", "Produits") }
    static var indicativePrices: String { t("indicative_prices", "Prix indicatifs") }
    static var seeRequest: String { t("see_request", "Voir la demande") }
    static var address: String { t("address", "Adresse") }
    static var directions: String { t("directions", "Itinéraire") }
    static func addOne(_ name: String) -> String { String(format: t("add_one", "Ajouter %@"), name) }
    static var myRequestsTitle: String { t("my_requests_title", "Mes demandes") }
    static var receivedRequestsTitle: String { t("received_requests_title", "Demandes reçues") }
    static var noRequests: String { t("no_requests", "Aucune demande dans cette conversation.") }
    static func requestSummary(lines: Int) -> String {
        String(format: t("request_summary", "%d article(s)"), lines)
    }
    static var teamTextOnly: String { t("team_text_only", "La boîte de réception de l'équipe accepte uniquement les réponses texte.") }
    static var viewRequest: String { t("view_request", "Voir la demande") }
    static var teamInboxTitle: String { t("team_inbox_title", "Boîte de réception") }
    static var noTeamConversations: String { t("no_team_conversations", "Aucune conversation pour le moment.") }
    static var unnamedBuyer: String { t("unnamed_buyer", "Client") }
    static var teamAccessEnded: String { t("team_access_ended", "Vous n'avez plus accès à cette boîte de réception.") }
    static var teamReplyPlaceholder: String { t("team_reply_placeholder", "Répondre au nom de l'entreprise") }
    static var teamSend: String { t("team_send", "Envoyer") }
    static var teamSendFailed: String { t("team_send_failed", "Non envoyé. Toucher pour réessayer") }
    static func answeringFor(_ business: String) -> String {
        String(format: t("answering_for", "Au nom de %@"), business)
    }
    static func attachment(_ type: String) -> String {
        switch type {
        case "image":     return t("attachment_image", "Photo")
        case "video", "videoNote": return t("attachment_video", "Vidéo")
        case "voice", "audio":     return t("attachment_audio", "Message vocal")
        case "document":  return t("attachment_document", "Document")
        default:          return t("attachment_other", "Pièce jointe")
        }
    }
    static var toolsConnection: String { t("tools_connection", "Connexion commerce") }
    static var connectionTitle: String { t("connection_title", "Connexion commerce") }
    static var connectionStatusLabel: String { t("connection_status_label", "État") }
    static var connectionNone: String { t("connection_none", "Aucun fournisseur disponible.") }
    static var connectionToRecheck: String { t("connection_to_recheck", "À revérifier") }
    static var connectionFooter: String {
        t("connection_footer", "La connexion est configurée par l'équipe Waangu. Ici, vous ne pouvez que la consulter.")
    }
    static func connectionStatus(_ status: CommerceConnection.Status?) -> String {
        switch status {
        case nil:                 return t("connection_not_connected", "Non connecté")
        case .pendingAccess:      return t("connection_pending", "En attente d'accès")
        case .ready:              return t("connection_ready", "Prête")
        case .disabled:           return t("connection_disabled", "Désactivée")
        case .other(let raw):     return raw
        }
    }
    static var statisticsTitle: String { t("statistics_title", "Statistiques de vente") }
    static var rangeToday: String { t("range_today", "Aujourd'hui") }
    static var range7Days: String { t("range_7_days", "7 jours") }
    static var range30Days: String { t("range_30_days", "30 jours") }
    static var statsShares: String { t("stats_shares", "Produits partagés") }
    static var statsCarts: String { t("stats_carts", "Paniers") }
    static var statsOrders: String { t("stats_orders", "Commandes") }
    static var statsRequests: String { t("stats_requests", "Demandes par état") }
    static var statsRate: String { t("stats_rate", "Paniers devenus commandes") }
    static var statsRateUnavailable: String { t("stats_rate_unavailable", "Non disponible") }
    static var statsNoData: String { t("stats_no_data", "Aucune donnée sur cette période") }

    static func range(_ range: StatisticsRange) -> String {
        switch range {
        case .today:      return rangeToday
        case .last7Days:  return range7Days
        case .last30Days: return range30Days
        }
    }

    // MARK: Errors

    /// What the user reads for a failure. The server's own text is shown as it came;
    /// nothing here decides anything from it.
    static func message(for error: BusinessError) -> String {
        switch error {
        case .sessionExpired:
            return t("error_session_expired", "Votre session a expiré. Reconnectez-vous.")
        case .forbidden:
            return t("error_forbidden", "Vous n'avez pas le droit d'effectuer cette action.")
        case .unavailable:
            return t("error_unavailable", "Ce contenu n'est pas disponible.")
        case .versionConflict:
            return t("error_conflict", "Ces données ont changé entre-temps. Rechargez puis réessayez.")
        // The server's `error.message` is a technical English label, not text for the user
        // (backend answer C3): only its `code` is read, and the text is ours.
        case .refused(let code, _):
            if code == BusinessErrorMapper.refusalCode {
                return t("error_refused_commerce",
                         "Le panier, le stock, la devise ou le plafond n'est pas accepté. Vérifiez votre demande puis réessayez.")
            }
            return t("error_refused", "L'opération a été refusée.")
        case .temporarilyUnavailable:
            return t("error_unavailable_service", "Service momentanément indisponible. Réessayez dans un instant.")
        case .network(let maybeDelivered):
            return maybeDelivered
                ? t("error_network_uncertain", "La connexion a été interrompue. Vérifiez l'état avant de recommencer.")
                : t("error_network", "Connexion impossible. Vérifiez votre réseau.")
        case .invalidInput(let field):
            return invalidInput(field)
        case .contractMismatch:
            return t("error_unexpected", "Réponse inattendue du serveur.")
        case .server:
            return t("error_server", "Erreur du serveur.")
        }
    }

    private static func invalidInput(_ field: String) -> String {
        switch field {
        case "displayName", "name":
            return t("invalid_name", "Le nom est obligatoire.")
        case "countryCode":
            return t("invalid_country", "Le pays doit être un code à 2 lettres, par exemple BI.")
        case "text":
            return t("invalid_text", "Le message prérempli ne peut pas dépasser 200 caractères.")
        case "currency":
            return t("invalid_currency", "La devise doit être un code à 3 lettres, par exemple BIF.")
        case "maxTotal":
            return t("invalid_max_total", "Saisissez un montant maximum supérieur à zéro, avec des chiffres et un point décimal seulement.")
        case "cartItems":
            return t("invalid_cart_items", "Le panier accepte jusqu'à 20 produits différents, de 1 à 999 unités chacun.")
        case "cartState", "requestState":
            return t("invalid_cart_state", "Cette demande ne peut plus être modifiée.")
        case "shareText":
            return t("invalid_share_text", "Écrivez un message pour accompagner le catalogue.")
        case "memberRole":
            return t("invalid_member_role", "Ce rôle ne peut pas être attribué.")
        case "invitation":
            return t("invalid_invitation", "Choisissez un contact et un rôle.")
        case "hours":
            return t("invalid_hours",
                     "Horaires invalides : chaque créneau doit finir après son début, sans en chevaucher un autre.")
        default:
            return t("invalid_generic", "Vérifiez les champs saisis.")
        }
    }

    /// Any error a screen caught, as text. A `BusinessError` is read as such; anything
    /// else is a defect and reads as a server error.
    static func message(for error: Error) -> String {
        message(for: (error as? BusinessError) ?? .server(code: nil, message: nil))
    }
}
