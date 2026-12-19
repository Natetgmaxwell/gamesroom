//
//  ChipPresets.swift
//  GamesRoom
//
//  NYE — the take-your-chips presets. Taking chips is one tap: the
//  amounts people take, capped by what they have, with "All" last.
//

import Foundation

enum ChipPresets {
    /// Up to four amounts, ascending, all multiples of ten, never more
    /// than the balance. The balance itself (rounded down to ten) is
    /// always the last option so "All" is one tap.
    static func amounts(balance: Int) -> [Int] {
        let all = (balance / 10) * 10
        guard all >= 10 else { return [] }
        let fixed = [50, 100, 200].filter { $0 < all }
        return Array((fixed + [all]).suffix(4))
    }

    /// What the sheet opens on: 100, or everything when there is less.
    static func defaultAmount(balance: Int) -> Int {
        let all = (balance / 10) * 10
        return max(10, min(100, all))
    }
}
