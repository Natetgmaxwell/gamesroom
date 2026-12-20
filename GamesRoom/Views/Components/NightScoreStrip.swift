//
//  NightScoreStrip.swift
//  GamesRoom
//
//  NYE — the live night's score strip: the mock's three cells with a
//  hairline above and below. One glance at who's up, who's level and
//  what you're doing. Tappable through to the ledger.
//

import SwiftUI

struct NightScoreStrip: View {
    let score: TonightScore
    let currentUserId: UUID?
    let onTap: () -> Void

    /// Up to three people: the leader(s) first, then the rest, and the
    /// viewer last so "You" always reads on the right (the mock).
    private var cells: [TonightScore.Row] {
        let sorted = score.rows.sorted { a, b in
            let an = a.net ?? Int64.min
            let bn = b.net ?? Int64.min
            return an > bn
        }
        let others = sorted.filter { $0.memberId != currentUserId }
        let mine = sorted.filter { $0.memberId == currentUserId }
        return Array((others + mine).prefix(3))
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 0) {
                ForEach(Array(cells.enumerated()), id: \.element.id) { idx, row in
                    if idx > 0 {
                        Rectangle()
                            .fill(Theme.Palette.hairline)
                            .frame(width: 0.5)
                            .padding(.vertical, 8)
                    }
                    VStack(spacing: 5) {
                        Text(row.memberId == currentUserId ? "You" : row.name)
                            .font(Theme.Typography.footnote)
                            .foregroundStyle(Theme.Palette.secondaryText)
                            .lineLimit(1)
                        Text(valueText(row))
                            .font(Theme.Typography.monoSemibold)
                            .foregroundStyle((row.net ?? 0) > 0 ? Theme.Palette.accent : Theme.Palette.primaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .top) { Rectangle().fill(Theme.Palette.hairline).frame(height: 0.5) }
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.Palette.hairline).frame(height: 0.5) }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilityLine))
        .accessibilityAddTraits(.isButton)
    }

    private func valueText(_ row: TonightScore.Row) -> String {
        switch row.status {
        case .cashedOut(let net):
            return net > 0 ? "+\(net)" : net < 0 ? "−\(-net)" : "0"
        case .playing:
            return "—"
        case .noChips:
            return "—"
        }
    }

    private var accessibilityLine: String {
        cells.map { row in
            let who = row.memberId == currentUserId ? "You" : row.name
            switch row.status {
            case .cashedOut(let net):
                return "\(who) \(net >= 0 ? "up \(net)" : "down \(-net)")"
            case .playing:
                return "\(who) playing"
            case .noChips:
                return "\(who) no chips yet"
            }
        }.joined(separator: ", ")
    }
}
