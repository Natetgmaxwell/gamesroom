//
//  TestsTableLayout.swift
//  games-room
//
//  NYE 10x — the table round the night card: seat count, clockwise
//  order, who lands where.
//

import Foundation

func runTableLayoutTests(_ runner: TestRunner) {
    runner.run("Table: seat count clamps to 4...8") {
        runner.assertEqual(TableLayout.seatCount(maxSeats: 0), 4)
        runner.assertEqual(TableLayout.seatCount(maxSeats: 2), 4)
        runner.assertEqual(TableLayout.seatCount(maxSeats: 6), 6)
        runner.assertEqual(TableLayout.seatCount(maxSeats: 8), 8)
        runner.assertEqual(TableLayout.seatCount(maxSeats: 12), 8)
    }

    runner.run("Table: claimed seats fill the ring in order, the rest are open") {
        let eventId = UUID()
        let a = EventRSVP(eventId: eventId, memberId: UUID(), displayName: "Alex", state: .claimed, notificationsMuted: false, claimedAt: nil)
        let b = EventRSVP(eventId: eventId, memberId: UUID(), displayName: "Sam", state: .claimed, notificationsMuted: false, claimedAt: nil)
        let c = EventRSVP(eventId: eventId, memberId: UUID(), displayName: "Jo", state: .declined, notificationsMuted: false, claimedAt: nil)
        let seats = TableLayout.seats(maxSeats: 6, rsvps: [a, b, c])
        runner.assertEqual(seats.count, 6)
        runner.assertEqual(seats[0].rsvp?.displayName, "Alex")
        runner.assertEqual(seats[1].rsvp?.displayName, "Sam")
        runner.assertTrue(seats[2].rsvp == nil, "a declined member must leave an open chair")
        runner.assertEqual(seats.filter { $0.rsvp == nil }.count, 4)
    }

    runner.run("Table: the first seat is at the top and seats go clockwise") {
        let seats = TableLayout.seats(maxSeats: 4, rsvps: [])
        runner.assertEqual(seats.count, 4)
        // top, right, bottom, left
        runner.assertTrue(abs(seats[0].position.x - 0.5) < 0.001 && seats[0].position.y < 0.5, "seat 0 should be top centre")
        runner.assertTrue(seats[1].position.x > 0.5, "seat 1 should be on the right")
        runner.assertTrue(abs(seats[2].position.x - 0.5) < 0.001 && seats[2].position.y > 0.5, "seat 2 should be bottom centre")
        runner.assertTrue(seats[3].position.x < 0.5, "seat 3 should be on the left")
    }

    runner.run("Table: extras over the seat count are dropped, never crash") {
        let eventId = UUID()
        let rows = (0..<12).map { i in
            EventRSVP(eventId: eventId, memberId: UUID(), displayName: "P\(i)", state: .claimed, notificationsMuted: false, claimedAt: nil)
        }
        let seats = TableLayout.seats(maxSeats: 6, rsvps: rows)
        runner.assertEqual(seats.count, 6)
        runner.assertTrue(seats.allSatisfy { $0.rsvp != nil })
    }

    runner.run("SatWith: one row per other member, ordered by points, neverSat on no shared nights") {
        let me = UUID(), a = UUID(), b = UUID(), c = UUID()
        let n1 = UUID(), n2 = UUID()
        let rows = [
            SeasonGridRow(sessionId: n1, playedAt: Date(timeIntervalSince1970: 100), memberId: me, displayName: "You", points: 20),
            SeasonGridRow(sessionId: n1, playedAt: Date(timeIntervalSince1970: 100), memberId: a, displayName: "Alex", points: 40),
            SeasonGridRow(sessionId: n2, playedAt: Date(timeIntervalSince1970: 200), memberId: me, displayName: "You", points: -10),
            SeasonGridRow(sessionId: n2, playedAt: Date(timeIntervalSince1970: 200), memberId: b, displayName: "Sam", points: 5),
            SeasonGridRow(sessionId: n1, playedAt: Date(timeIntervalSince1970: 100), memberId: c, displayName: "Mike", points: 0)
        ]
        let grid = SeasonGrid(rows: rows)
        let out = SatWith.rows(grid: grid, viewerId: me)
        runner.assertEqual(out.map(\.name), ["Alex", "Sam", "Mike"])
        runner.assertEqual(out[0].together, [true, false])
        runner.assertEqual(out[0].aheadBy, 30)        // 40 vs my 10
        runner.assertTrue(out[0].aheadBy > 0)
        runner.assertEqual(out[1].together, [false, true])
        runner.assertEqual(out[1].aheadBy, -5)        // 5 vs my 10
        runner.assertEqual(out[2].together, [true, false])   // Mike played n1 only
        runner.assertEqual(out[2].aheadBy, -10)               // 0 vs my 10
        runner.assertFalse(out[2].neverSat)
    }
}
