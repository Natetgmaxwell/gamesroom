//
//  User.swift
//  GamesRoom
//
//  Tracks B model layer. Pure data type. Foundation only.
//

import Foundation

/// A Supabase-authenticated user. Mirrors `auth.users` joined to
/// `public.users` in the V0.8 backend. Carries only the fields the
/// room/membership/leaderboard surface needs — no email, no avatar,
/// no metadata.
struct User: Identifiable, Codable, Hashable {
    /// `auth.uid()` for the user. Stable across rooms.
    let id: UUID

    /// User-facing name shown across rooms, leaderboards, and
    /// RSVP rows. Not unique.
    let displayName: String
    /// NYE — the four links on the profile (migration 122).
    var links: SocialLinks

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case xURL = "x_url"
        case linkedinURL = "linkedin_url"
        case instagramURL = "instagram_url"
        case websiteURL = "website_url"
    }

    init(id: UUID, displayName: String, links: SocialLinks = SocialLinks()) {
        self.id = id
        self.displayName = displayName
        self.links = links
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        displayName = try c.decodeIfPresent(String.self, forKey: .displayName) ?? "Member"
        links = SocialLinks(
            x: try c.decodeIfPresent(String.self, forKey: .xURL),
            linkedIn: try c.decodeIfPresent(String.self, forKey: .linkedinURL),
            instagram: try c.decodeIfPresent(String.self, forKey: .instagramURL),
            website: try c.decodeIfPresent(String.self, forKey: .websiteURL)
        )
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(displayName, forKey: .displayName)
        try c.encodeIfPresent(links.x, forKey: .xURL)
        try c.encodeIfPresent(links.linkedIn, forKey: .linkedinURL)
        try c.encodeIfPresent(links.instagram, forKey: .instagramURL)
        try c.encodeIfPresent(links.website, forKey: .websiteURL)
    }
}
