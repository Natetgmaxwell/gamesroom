//
//  SocialLinks.swift
//  GamesRoom
//
//  NYE — where people can find you after a games night.
//
//  Four optional links on a profile: X, LinkedIn, Instagram, a
//  website. Stored on `users` (migration 122); shared with a room
//  through `get_room_members`, so only people you sit with see them.
//  A blank link is "not shared" — nothing renders for it.
//

import Foundation

enum SocialNetwork: String, CaseIterable, Identifiable, Codable {
    case x
    case linkedin
    case instagram
    case website

    var id: String { rawValue }

    /// The row's label in settings.
    var title: String {
        switch self {
        case .x: return "X"
        case .linkedin: return "LinkedIn"
        case .instagram: return "Instagram"
        case .website: return "Website"
        }
    }

    /// What the field expects, in one line.
    var hint: String {
        switch self {
        case .x: return "@handle"
        case .linkedin: return "linkedin.com/in/you"
        case .instagram: return "@handle"
        case .website: return "https://"
        }
    }

    var symbol: String {
        switch self {
        case .x: return "at"
        case .linkedin: return "link"
        case .instagram: return "camera"
        case .website: return "globe"
        }
    }

    /// Builds the URL to open from whatever the person typed: a bare
    /// handle for X and Instagram, a path or a full URL for the rest.
    func url(from raw: String?) -> URL? {
        guard var text = raw?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else { return nil }
        if text.hasPrefix("@") { text = String(text.dropFirst()) }
        switch self {
        case .x:
            if text.contains("/") { return https(text) }
            return URL(string: "https://x.com/\(text)")
        case .instagram:
            if text.contains("/") { return https(text) }
            return URL(string: "https://instagram.com/\(text)")
        case .linkedin:
            if text.contains("linkedin.com") { return https(text) }
            if text.contains("/") { return https(text) }
            return URL(string: "https://linkedin.com/in/\(text)")
        case .website:
            return https(text)
        }
    }

    /// The short line under a name: the handle, or the domain.
    func display(_ raw: String?) -> String? {
        guard let text = raw?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else { return nil }
        switch self {
        case .x, .instagram:
            return text.hasPrefix("@") ? text : "@\(text)"
        case .linkedin:
            return text
                .replacingOccurrences(of: "https://", with: "")
                .replacingOccurrences(of: "http://", with: "")
                .replacingOccurrences(of: "www.", with: "")
                .replacingOccurrences(of: "linkedin.com/in/", with: "in/")
        case .website:
            return text
                .replacingOccurrences(of: "https://", with: "")
                .replacingOccurrences(of: "http://", with: "")
                .replacingOccurrences(of: "www.", with: "")
                .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        }
    }

    private func https(_ text: String) -> URL? {
        if text.hasPrefix("http://") || text.hasPrefix("https://") {
            return URL(string: text)
        }
        return URL(string: "https://\(text)")
    }
}

struct SocialLinks: Equatable, Codable, Hashable {
    var x: String?
    var linkedIn: String?
    var instagram: String?
    var website: String?

    enum CodingKeys: String, CodingKey {
        case x
        case linkedIn = "linkedin"
        case instagram
        case website
    }

    init(x: String? = nil, linkedIn: String? = nil, instagram: String? = nil, website: String? = nil) {
        self.x = x
        self.linkedIn = linkedIn
        self.instagram = instagram
        self.website = website
    }

    /// The links that are set, in display order.
    var entries: [(network: SocialNetwork, value: String)] {
        SocialNetwork.allCases.compactMap { network in
            let value = self[network]
            guard let value, !value.isEmpty else { return nil }
            return (network, value)
        }
    }

    var isEmpty: Bool { entries.isEmpty }

    subscript(network: SocialNetwork) -> String? {
        get {
            switch network {
            case .x: return x
            case .linkedin: return linkedIn
            case .instagram: return instagram
            case .website: return website
            }
        }
        set {
            switch network {
            case .x: x = newValue
            case .linkedin: linkedIn = newValue
            case .instagram: instagram = newValue
            case .website: website = newValue
            }
        }
    }

    /// Blank strings become nil before they're saved.
    var trimmed: SocialLinks {
        var copy = self
        for network in SocialNetwork.allCases {
            let value = copy[network]?.trimmingCharacters(in: .whitespacesAndNewlines)
            copy[network] = (value?.isEmpty ?? true) ? nil : value
        }
        return copy
    }
}
