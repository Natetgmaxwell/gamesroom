//
//  RecapStandings.swift
//  GamesRoom
//
//  NYE — the recap's standings table, from the mock's `stand-row`:
//  rank, name, tonight's +/-, season points. The night's own result
//  is the gold number; the season is the quiet one beside it.
//
//  One table, four columns, hairline rows. The leader wears a gold
//  name; you wear gold too, so a glance finds you.
//

import SwiftUI

struct RecapStandings: View {
    /// Tonight's cashed-out rows, already in the board's order
    /// (highest net first).
    let rows: [TonightScore.Row]
    /// `memberId → season score`, from the leaderboard cache.
    let seasonPoints: [UUID: Int64]
    let currentUserId: UUID?
    /// `memberId → display name`, so a row reads "You" for the viewer.
    var isYouLabel: Bool = true

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                if index > 0 {
                    Rectangle()
                        .fill(Theme.Palette.hairline)
                        .frame(height: 0.5)
                }
                line(rank: index + 1, row: row)
            }
        }
    }

    private func line(rank: Int, row: TonightScore.Row) -> some View {
        let isYou = isYouLabel && row.memberId == currentUserId
        let lead = rank == 1 && (row.net ?? 0) > 0
        let net = row.net ?? 0
        return HStack(spacing: 12) {
            Text("\(rank)")
                .font(Theme.Typography.monoCaptionSemibold)
                .foregroundStyle(Theme.Palette.secondaryText)
                .frame(width: 22, alignment: .leading)
            Text(isYou ? "You" : firstName(row.name))
                .font(.system(size: 16, weight: isYou || lead ? .semibold : .regular))
                .foregroundStyle(isYou ? Theme.Palette.gold : Theme.Palette.primaryText)
                .lineLimit(1)
            Spacer(minLength: 8)
            Text(signed(net))
                .font(Theme.Typography.monoCaptionSemibold)
                .foregroundStyle(colour(for: net))
                .frame(width: 56, alignment: .trailing)
            Text("\(seasonPoints[row.memberId].map { Int($0) } ?? 0)")
                .font(Theme.Typography.monoCaptionSemibold)
                .foregroundStyle(Theme.Palette.secondaryText)
                .frame(width: 52, alignment: .trailing)
        }
        .padding(.vertical, 13)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("\(rank). \(row.name), \(spoken(net)) tonight, \(Int(seasonPoints[row.memberId] ?? 0)) this season"))
    }

    private func colour(for net: Int64) -> Color {
        if net > 0 { return Theme.Palette.gold }
        if net < 0 { return Theme.Palette.primaryText.opacity(0.7) }
        return Theme.Palette.secondaryText
    }

    private func signed(_ net: Int64) -> String {
        if net > 0 { return "+\(net)" }
        if net < 0 { return "−\(-net)" }
        return "0"
    }

    private func spoken(_ net: Int64) -> String {
        if net > 0 { return "up \(net)" }
        if net < 0 { return "down \(-net)" }
        return "even"
    }

    private func firstName(_ name: String) -> String {
        name.split(separator: " ").first.map(String.init) ?? name
    }
}
