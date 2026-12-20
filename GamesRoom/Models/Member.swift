//
//  Member.swift
//  GamesRoom
//
//  Tracks B model layer. Pure data type. Foundation only.
//

import Foundation

/// A user's row inside one room. Mirrors `public.members`.
/// Carries everything needed to identify membership and surface the
/// V0.8 MemberNotes social-preferences card (L3, KEEP & PROMOTE).
struct Member: Identifiable, Codable, Hashable {
    /// Composite `roomId:userId` exposed to UI lists; falls back to
    /// `userId.uuidString` alone when the payload omits `room_id`.
    /// Synthesised in `init(from:)`, stable.
    let id: String

    /// The remote `get_room_members` RPC does not return `room_id`
    /// in its legacy shape (migration 049 truncated the column list);
    /// `nil` when the server omits it.
    let roomId: UUID?

    let userId: UUID

    /// Role at the time the row was fetched; promoted via a separate
    /// mutation when the host hands over the room.
    let role: RoomRole

    /// When the user joined this room. UTC. Falls back to
    /// `.distantPast` when the server omits `joined_at` so an
    /// unknown join time is deterministic, not "now".
    let joinedAt: Date

    /// Last time the user opened this room's page. Used to drive the
    /// "still here?" amber wash on quiet state.
    let lastSeenAt: Date?

    /// Display name as of the last fetch. Cached so the leaderboard
    /// can render without a join to `public.users`.
    let displayName: String

    /// Host-visible social text + room-wide conversation prompt.
    /// Defaults to empty when the member hasn't set one yet — the
    /// UI surfaces the default value at write time, not at read.
    let socialPreference: SocialPreference

    /// Host-assigned team label for the season (F-MVP-05 V2-full,
    /// migration 049). `nil` = unassigned.
    let team: String?
    /// V0.54 — per-member opt-in for pre-play logistics pushes for
    /// THIS room. Surface via `get_room_members` (migration 066);
    /// drives the roster filter the cadence fan-out applies before
    /// scheduling on-create / T-48h / morning-of pushes. Default false.
    let notificationsEnabled: Bool

    /// V0.55 — the tier that admitted this member: 1 host direct,
    /// 2 member + referral proof, 3 open code by invitee. Surfaced
    /// via `get_room_members` (migration 068) so the roster can
    /// show the host's tier-2 approval queue. Defaults to 3 on
    /// legacy rows.
    let inviteTier: Int

    /// V0.55 — the member who vouched for this user (the referrer).
    /// `nil` for the host and for anyone admitted by a host code.
    /// Surfaced via `get_room_members` (migration 068) so the roster
    /// can show who vouched for whom.
    let invitedBy: UUID?
    /// NYE — X, LinkedIn, Instagram, website (migration 122). Blank
    /// means not shared; only room-mates see them.
    let links: SocialLinks

    enum CodingKeys: String, CodingKey {
        case id
        case roomId = "room_id"
        case userId = "user_id"
        case role
        case joinedAt = "joined_at"
        case lastSeenAt = "last_seen_at"
        case displayName = "display_name"
        case socialPreference = "social_preference"
        case team
        case notificationsEnabled = "notifications_enabled"
        case inviteTier = "invite_tier"
        case invitedBy = "invited_by"
        case xURL = "x_url"
        case linkedinURL = "linkedin_url"
        case instagramURL = "instagram_url"
        case websiteURL = "website_url"
    }

    init(
        id: String,
        roomId: UUID? = nil,
        userId: UUID,
        role: RoomRole,
        joinedAt: Date,
        lastSeenAt: Date? = nil,
        displayName: String,
        socialPreference: SocialPreference = .empty,
        team: String? = nil,
        notificationsEnabled: Bool = false,
        inviteTier: Int = 3,
        invitedBy: UUID? = nil,
        links: SocialLinks = SocialLinks()
    ) {
        self.id = id
        self.roomId = roomId
        self.userId = userId
        self.role = role
        self.joinedAt = joinedAt
        self.lastSeenAt = lastSeenAt
        self.displayName = displayName
        self.socialPreference = socialPreference
        self.team = team
        self.notificationsEnabled = notificationsEnabled
        self.inviteTier = inviteTier
        self.invitedBy = invitedBy
        self.links = links
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        userId = try c.decode(UUID.self, forKey: .userId)
        let decodedRoomId = try c.decodeIfPresent(UUID.self, forKey: .roomId)
        roomId = decodedRoomId
        if let decodedRoomId {
            id = "\(decodedRoomId.uuidString):\(userId.uuidString)"
        } else {
            id = userId.uuidString
        }
        role = try c.decode(RoomRole.self, forKey: .role)
        joinedAt = try c.decodeIfPresent(Date.self, forKey: .joinedAt) ?? .distantPast
        lastSeenAt = try c.decodeIfPresent(Date.self, forKey: .lastSeenAt)
        displayName = try c.decodeIfPresent(String.self, forKey: .displayName) ?? "Member"
        socialPreference = try c.decodeIfPresent(SocialPreference.self, forKey: .socialPreference) ?? .empty
        team = try c.decodeIfPresent(String.self, forKey: .team)
        notificationsEnabled = try c.decodeIfPresent(Bool.self, forKey: .notificationsEnabled) ?? false
        inviteTier = try c.decodeIfPresent(Int.self, forKey: .inviteTier) ?? 3
        invitedBy = try c.decodeIfPresent(UUID.self, forKey: .invitedBy)
        links = SocialLinks(
            x: try c.decodeIfPresent(String.self, forKey: .xURL),
            linkedIn: try c.decodeIfPresent(String.self, forKey: .linkedinURL),
            instagram: try c.decodeIfPresent(String.self, forKey: .instagramURL),
            website: try c.decodeIfPresent(String.self, forKey: .websiteURL)
        )
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(userId, forKey: .userId)
        try c.encodeIfPresent(roomId, forKey: .roomId)
        try c.encode(role, forKey: .role)
        try c.encode(joinedAt, forKey: .joinedAt)
        try c.encodeIfPresent(lastSeenAt, forKey: .lastSeenAt)
        try c.encode(displayName, forKey: .displayName)
        try c.encode(socialPreference, forKey: .socialPreference)
        try c.encodeIfPresent(team, forKey: .team)
        try c.encode(notificationsEnabled, forKey: .notificationsEnabled)
        try c.encode(inviteTier, forKey: .inviteTier)
        try c.encodeIfPresent(invitedBy, forKey: .invitedBy)
        try c.encodeIfPresent(links.x, forKey: .xURL)
        try c.encodeIfPresent(links.linkedIn, forKey: .linkedinURL)
        try c.encodeIfPresent(links.instagram, forKey: .instagramURL)
        try c.encodeIfPresent(links.website, forKey: .websiteURL)
    }
}
