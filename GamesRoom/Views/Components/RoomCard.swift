//
//  RoomCard.swift
//  GamesRoom
//
//  NYE — one room on the Rooms page: the name in serif, when the
//  night is, and the table made small. One dot per seat; a filled
//  dot is someone sitting in. Live now is the only gold.
//

import SwiftUI

struct RoomCard: View {
    let room: Room
    /// "Live now", "Fri 7:30pm", or nil when nothing is booked.
    let when: String?
    /// One entry per seat; true = taken.
    let seats: [Bool]

    private var isLive: Bool { when == "Live now" }

    private var taken: Int { seats.filter { $0 }.count }

    var body: some View {
        HStack(alignment: .center, spacing: Theme.Layout.cardInset) {
            VStack(alignment: .leading, spacing: Theme.Layout.cardLineGap) {
                Text(room.name)
                    .font(Theme.Typography.serifTitle)
                    .foregroundStyle(Theme.Palette.primaryText)
                    .lineLimit(2)
                HStack(spacing: 6) {
                    if isLive {
                        Circle()
                            .fill(Theme.Palette.gold)
                            .frame(width: 6, height: 6)
                    }
                    Text(when ?? "No night booked yet")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(isLive ? Theme.Palette.gold : Theme.Palette.secondaryText)
                }
                if !seats.isEmpty {
                    HStack(spacing: 8) {
                        seatDots
                        Text(seatLine)
                            .font(Theme.Typography.footnote)
                            .foregroundStyle(Theme.Palette.tertiaryText)
                    }
                    .padding(.top, 2)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: Theme.Icon.chevronRight)
                .accessibilityHidden(true)
                .font(Theme.Typography.caption.weight(.semibold))
                .foregroundStyle(Theme.Palette.tertiaryText)
        }
        .padding(.horizontal, Theme.Layout.cardInset)
        .padding(.vertical, Theme.Layout.cardGroupGap)
        .background(
            RoundedRectangle(cornerRadius: Theme.Layout.cardRadius, style: .continuous)
                .fill(Theme.Palette.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Layout.cardRadius, style: .continuous)
                .stroke(isLive ? Theme.Palette.goldLine : Theme.Palette.hairline.opacity(0.6), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Opens the room"))
    }

    /// The table, made small: up to ten dots.
    private var seatDots: some View {
        HStack(spacing: 4) {
            ForEach(Array(seats.prefix(10).enumerated()), id: \.offset) { _, taken in
                Circle()
                    .fill(taken ? Theme.Palette.accent : Theme.Palette.hairline.opacity(0.6))
                    .frame(width: 7, height: 7)
            }
        }
        .accessibilityHidden(true)
    }

    /// "4 of 6 sitting in" — or just "4 sitting in" when the night
    /// has more people than seats booked.
    private var seatLine: String {
        let total = seats.count
        guard total > 0 else { return "" }
        if total == taken {
            return taken == 1 ? "1 seat, taken" : "Full · \\(taken) sitting in"
        }
        return "\\(taken) of \\(total) sitting in"
    }
}
