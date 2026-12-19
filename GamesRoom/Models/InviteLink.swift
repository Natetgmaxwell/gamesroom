//
//  InviteLink.swift
//  GamesRoom
//
//  NYE — one link in. An invite is a link, not a code to retype.
//
//  The host shares `https://gamesroom.nateterrence.net/j/ABC234`. On a
//  phone with the app, the page hands off to `gamesroom://join/ABC234`;
//  the app opens the join sheet with the code filled and joins on its
//  own. Without the app, the same page shows the code and the App Store
//  badge, so nobody is stranded. The six characters still work typed or
//  pasted (a whole message pasted in is fine: the code is found in it).
//
//  Foundation only, so the unit runner pins every parse rule.
//

import Foundation

enum InviteLink {
    static let webHost = "gamesroom.nateterrence.net"
    static let scheme = "gamesroom"

    /// The shareable link. Opens the app when it is installed.
    static func webURL(code: String) -> URL {
        URL(string: "https://\(webHost)/j/\(code)")!
    }

    /// The in-app link the web page hands off to.
    static func appURL(code: String) -> URL {
        URL(string: "\(scheme)://join/\(code)")!
    }

    /// The words that ride with the link in a text message.
    static func message(code: String, roomName: String?) -> String {
        let room = roomName.map { "\($0) on Games Room" } ?? "my Games Room"
        return "Come play at \(room). Tap to join: \(webURL(code: code).absoluteString) (code \(code))"
    }

    /// A code is six letters and digits. Lower case and spaces are
    /// forgiven; anything else is not a code.
    static func normalise(_ raw: String) -> String? {
        let cleaned = raw.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }
        return cleaned.count == 6 ? cleaned : nil
    }

    /// The code an opened URL carries, from either the app link
    /// (`gamesroom://join/CODE`) or the web link (`…/j/CODE`).
    static func code(from url: URL) -> String? {
        if url.scheme?.lowercased() == scheme {
            // gamesroom://join/CODE parses host = "join", path = "/CODE".
            guard url.host?.lowercased() == "join" else { return nil }
            return normalise(url.path.replacingOccurrences(of: "/", with: ""))
        }
        guard url.host?.lowercased() == webHost else { return nil }
        let parts = url.pathComponents.filter { $0 != "/" }
        guard parts.count == 2, parts[0] == "j" else { return nil }
        return normalise(parts[1])
    }

    /// The code inside whatever was pasted: a bare code, a link, or a
    /// whole invite message.
    static func code(in text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let direct = normalise(trimmed) { return direct }
        for token in trimmed.split(whereSeparator: { $0.isWhitespace || $0 == "(" || $0 == ")" }) {
            let word = String(token)
            if let url = URL(string: word), url.scheme != nil, let code = code(from: url) { return code }
        }
        for token in trimmed.split(whereSeparator: { !($0.isLetter || $0.isNumber) }) {
            let word = String(token)
            // A standalone six-character token with at least one digit:
            // words like "Friday" are never mistaken for a code.
            if word.count == 6, word.contains(where: { $0.isNumber }), let code = normalise(word) {
                return code
            }
        }
        return nil
    }
}
