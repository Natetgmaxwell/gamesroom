//
//  TableLayout.swift
//  GamesRoom
//
//  NYE 10x — the pure geometry of the table round the night card.
//  Foundation only, so the test runner can pin it.
//

import Foundation
import CoreGraphics

/// One seat round the table.
struct TableSeat: Identifiable {
    let id: Int
    /// `nil` = open chair.
    let rsvp: EventRSVP?
    /// Normalised position on the ring, in points (0…1 of the width).
    let position: CGPoint
}

enum TableLayout {
    /// The table's seat count for a night: maxSeats clamped to 4…8.
    static func seatCount(maxSeats: Int) -> Int {
        min(8, max(4, maxSeats))
    }

    /// Seats in clockwise order from the top. Seats sit on an ellipse
    /// of radius (0.38w, 0.335h) round the table centre.
    static func seats(maxSeats: Int, rsvps: [EventRSVP]) -> [TableSeat] {
        let n = seatCount(maxSeats: maxSeats)
        let claimed = rsvps.filter { $0.state == .claimed }
        let leading = Array(claimed.prefix(n))
        return (0..<n).map { i in
            let angle = -Double.pi / 2 + (2 * Double.pi * Double(i) / Double(n))
            let point = CGPoint(x: 0.5 + 0.38 * cos(angle), y: 0.5 + 0.335 * sin(angle))
            return TableSeat(id: i, rsvp: i < leading.count ? leading[i] : nil, position: point)
        }
    }
}
