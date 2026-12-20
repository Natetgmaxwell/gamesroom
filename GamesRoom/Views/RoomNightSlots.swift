//
//  RoomNightSlots.swift
//  GamesRoom
//
//  NYE — lifted out of RoomDetailView (exact symbol span) so the
//  page file stays under the token cap.
//

import SwiftUI

struct V0StateReEntryPills: View {
    let onReAccept: () -> Void
    let onReDecline: () -> Void

    var body: some View {
        // v1.2 S2 — one primary per card state: Re-accept carries
        // the fill; Re-decline is the trailing text secondary.
        // v1.2.4 S4.6 — the declined state's groups sit
        // `cardGroupGap` apart (the ad-hoc 8 was neither step).
        VStack(alignment: .leading, spacing: Theme.Layout.cardGroupGap) {
            Text("You said you can\'t make it.")
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Palette.secondaryText)
            Button(action: onReAccept) {
                Text("Re-accept")
            }
            .buttonStyle(PrimaryButtonStyle())
            TrailingTextAction(title: "Re-decline", action: onReDecline)
        }
    }
}


struct TrailingTextAction: View {
    let title: String
    let action: () -> Void

    var body: some View {
        SecondaryTextAction(title: title, action: action)
    }
}


struct TonightBoard: View {
    let score: TonightScore
    let currentUserId: UUID?
    /// The recap's version: "How the night went", cashed-out rows only.
    var isFinal: Bool = false

    private var rows: [TonightScore.Row] {
        isFinal ? score.cashedOut : score.rows
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Layout.cardLineGap) {
            // NYE — the live page's eyebrow already says TONIGHT; the
            // board does not say it again. The recap keeps its heading.
            if isFinal || score.progressCaption != nil {
                HStack(alignment: .firstTextBaseline) {
                    if isFinal { SectionTitle(text: "How the night went") }
                    Spacer()
                    if !isFinal, let progress = score.progressCaption {
                        Text(progress)
                            .font(Theme.Typography.footnote)
                            .foregroundStyle(Theme.Palette.secondaryText)
                    }
                }
            }
            if !score.headline.isEmpty {
                HStack(spacing: Theme.Layout.cardLineGap) {
                    if !score.leaders.isEmpty {
                        Image(systemName: Theme.Icon.crownFill)
                            .accessibilityHidden(true)
                    }
                    Text(score.headline)
                }
                .font(Theme.Typography.body.weight(.semibold))
                .foregroundStyle(score.leaders.isEmpty ? Theme.Palette.primaryText : Theme.Palette.accent)
                .contentTransition(.opacity)
            }
            if !rows.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        if index > 0 { Divider().overlay(Theme.Palette.hairline) }
                        boardRow(row)
                    }
                }
            }
        }
        .animation(Theme.Motion.fade, value: score)
    }

    private func boardRow(_ row: TonightScore.Row) -> some View {
        let isLeader = score.leaders.contains(row)
        return HStack(spacing: Theme.Layout.cardInset) {
            Text(row.name)
                .font(Theme.Typography.body.weight(isLeader ? .semibold : .regular))
                .foregroundStyle(Theme.Palette.primaryText)
                .lineLimit(1)
            if row.memberId == currentUserId {
                Text("you")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Palette.accent)
            }
            // NYE — a typed count is labelled, for everyone at the table.
            if row.typed {
                Text("typed")
                    .font(Theme.Typography.footnote.weight(.semibold))
                    .foregroundStyle(Theme.Palette.secondaryText)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().stroke(Theme.Palette.hairline, lineWidth: 0.5))
            }
            Spacer()
            switch row.status {
            case .cashedOut(let net):
                Text(net > 0 ? "+\(net)" : net < 0 ? "−\(-net)" : "0")
                    .font(Theme.Typography.mono)
                    .foregroundStyle(net > 0 ? Theme.Palette.scoreUp : net < 0 ? Theme.Palette.scoreDown : Theme.Palette.secondaryText)
                    .contentTransition(.numericText())
            case .playing:
                Text("Playing")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.secondaryText)
            case .noChips:
                Text("No chips yet")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.secondaryText)
            }
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilityText(row, isLeader: isLeader)))
    }

    private func accessibilityText(_ row: TonightScore.Row, isLeader: Bool) -> String {
        switch row.status {
        case .cashedOut(let net):
            let amount = net >= 0 ? "up \(net)" : "down \(-net)"
            return "\(row.name), cashed out, \(amount) tonight\(isLeader ? ", leading" : "")"
        case .playing:
            return "\(row.name), still playing"
        case .noChips:
            return "\(row.name), no chips yet"
        }
    }
}

