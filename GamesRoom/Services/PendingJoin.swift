//
//  PendingJoin.swift
//  GamesRoom
//
//  NYE — the invite a tapped link carried, held until the rooms page
//  can act on it. A link can land before sign-in has finished (a
//  brand-new guest), so the code waits here and the join sheet opens
//  the moment someone is signed in.
//

import Foundation
import Combine

@MainActor
final class PendingJoin: ObservableObject {
    static let shared = PendingJoin()
    @Published var code: String?
    private init() {}

    /// Takes the waiting code once; a code is only ever offered once.
    func take() -> String? {
        defer { code = nil }
        return code
    }
}
