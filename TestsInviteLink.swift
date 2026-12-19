//
//  TestsInviteLink.swift
//  NYE — invite links and chip presets, pinned.
//

import Foundation

func runInviteLinkTests(_ runner: TestRunner) {
    runner.run("InviteLink: the web link carries the code") {
        runner.assertEqual(InviteLink.webURL(code: "ABC234").absoluteString, "https://gamesroom.nateterrence.net/j/ABC234")
    }
    runner.run("InviteLink: app and web links both parse back to the code") {
        runner.assertEqual(InviteLink.code(from: URL(string: "gamesroom://join/abc234")!), "ABC234")
        runner.assertEqual(InviteLink.code(from: URL(string: "https://gamesroom.nateterrence.net/j/ABC234")!), "ABC234")
        runner.assertEqual(InviteLink.code(from: InviteLink.appURL(code: "XY23ZZ")), "XY23ZZ")
    }
    runner.run("InviteLink: foreign hosts, wrong paths and short codes are refused") {
        runner.assertEqual(InviteLink.code(from: URL(string: "https://evil.example/j/ABC234")!), nil)
        runner.assertEqual(InviteLink.code(from: URL(string: "gamesroom://room/ABC234")!), nil)
        runner.assertEqual(InviteLink.code(from: URL(string: "https://gamesroom.nateterrence.net/j/ABC23")!), nil)
        runner.assertEqual(InviteLink.code(from: URL(string: "https://gamesroom.nateterrence.net/privacy")!), nil)
    }
    runner.run("InviteLink: a code is found in a pasted bare code, link or whole message") {
        runner.assertEqual(InviteLink.code(in: " abc234 "), "ABC234")
        runner.assertEqual(InviteLink.code(in: "https://gamesroom.nateterrence.net/j/QW8RT5"), "QW8RT5")
        runner.assertEqual(InviteLink.code(in: InviteLink.message(code: "HJ7K2M", roomName: "Felt Faction")), "HJ7K2M")
        runner.assertEqual(InviteLink.code(in: "use code PQ9RS2 tonight"), "PQ9RS2")
    }
    runner.run("InviteLink: ordinary six-letter words are not codes") {
        runner.assertEqual(InviteLink.code(in: "see you Friday at eight"), nil)
    }
    runner.run("ChipPresets: ascending, capped, All last") {
        runner.assertEqual(ChipPresets.amounts(balance: 1000), [50, 100, 200, 1000])
        runner.assertEqual(ChipPresets.amounts(balance: 200), [50, 100, 200])
        runner.assertEqual(ChipPresets.amounts(balance: 75), [50, 70])
        runner.assertEqual(ChipPresets.amounts(balance: 5), [])
    }
    runner.run("ChipPresets: opens on 100, or everything when there is less") {
        runner.assertEqual(ChipPresets.defaultAmount(balance: 1000), 100)
        runner.assertEqual(ChipPresets.defaultAmount(balance: 64), 60)
        runner.assertEqual(ChipPresets.defaultAmount(balance: 0), 10)
    }

    runTableLayoutTests(runner)
}
