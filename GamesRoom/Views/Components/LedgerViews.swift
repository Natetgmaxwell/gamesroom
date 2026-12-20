//
//  LedgerViews.swift
//  GamesRoom
//
//  NYE redesign — the ledger's two halves:
//
//    SeasonLedgerRow   the season's score by name (the club's record)
//    SatWithGrid       one row per member: a dot per night you were
//                      both there, then their season points and the
//                      gap to yours in plain words ("120 ahead").
//
//  The grid is private to the viewer. It replaces the sentence rows
//  ("Alex · 6 nights · Alex leads 4–2") that read as a puzzle.
//

import SwiftUI

// MARK: - Season ledger row

struct SeasonLedgerRow: View {
    let rank: Int
    let name: String
    let points: Int
    let isYou: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(rank == 0 ? "" : "\(rank)")
                .font(Theme.Typography.monoCaptionSemibold)
                .foregroundStyle(Theme.Palette.tertiaryText)
                .frame(width: 18, alignment: .leading)
            Text(name)
                .font(Theme.Typography.body)
                .foregroundStyle(isYou ? Theme.Palette.gold : Theme.Palette.primaryText)
                .lineLimit(1)
            Spacer(minLength: 8)
            Text("\(points)")
                .font(Theme.Typography.monoSemibold)
                .foregroundStyle(Theme.Palette.primaryText)
        }
        .padding(.vertical, 13)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("\(name), \(points) points\(isYou ? ", you" : "")"))
    }
}

// MARK: - Who you've sat with

/// One member's row in the grid: how many nights of the season you
/// shared, and their standing against you.
struct SatWithRow: Identifiable {
    let id: UUID
    let name: String
    /// One bool per season night, oldest first: true = you were both there.
    let together: [Bool]
    /// Their season points.
    let points: Int
    /// Points difference from you (positive = they are ahead).
    let aheadBy: Int
    /// True when the caller has never shared a night with them.
    let neverSat: Bool

    var standing: String {
        if neverSat { return "first night Friday" }
        if aheadBy > 0 { return "\(aheadBy) ahead" }
        if aheadBy < 0 { return "\(-aheadBy) behind" }
        return "level"
    }
}

struct SatWithGrid: View {
    let rows: [SatWithRow]
    let yourPoints: Int
    let nightCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // header: night ticks + "Points"
            HStack(spacing: 6) {
                Spacer().frame(width: 58)
                ForEach(0..<nightCount, id: \.self) { i in
                    Text("N\(i + 1)")
                        .font(Theme.Typography.monoFootnote)
                        .foregroundStyle(Theme.Palette.tertiaryText)
                        .frame(maxWidth: .infinity)
                }
                Text("Points")
                    .font(Theme.Typography.monoFootnote)
                    .foregroundStyle(Theme.Palette.tertiaryText)
                    .frame(width: 84, alignment: .trailing)
            }
            .padding(.bottom, 6)

            ForEach(rows) { row in
                Divider().overlay(Theme.Palette.goldLine)
                HStack(spacing: 6) {
                    Text(row.name)
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Palette.primaryText)
                        .lineLimit(1)
                        .frame(width: 58, alignment: .leading)
                    ForEach(0..<nightCount, id: \.self) { i in
                        dot(together: i < row.together.count && row.together[i],
                            isNext: i == nightCount - 1 && row.neverSat)
                            .frame(maxWidth: .infinity)
                    }
                    VStack(alignment: .trailing, spacing: 1) {
                        Text("\(row.points)")
                            .font(Theme.Typography.monoSemibold)
                            .foregroundStyle(Theme.Palette.primaryText)
                        Text(row.standing)
                            .font(Theme.Typography.footnote)
                            .foregroundStyle(row.aheadBy > 0 ? Theme.Palette.gold : Theme.Palette.secondaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(width: 84, alignment: .trailing)
                }
                .padding(.vertical, 8)
            }
        }
    }

    @ViewBuilder
    private func dot(together: Bool, isNext: Bool) -> some View {
        if isNext {
            Image(systemName: "plus")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.Palette.gold)
                .frame(width: 18, height: 18)
                .overlay(
                    Circle().stroke(Theme.Palette.gold, style: StrokeStyle(lineWidth: 0.75, dash: [2.5, 2.5]))
                )
                .accessibilityLabel(Text("first night coming up"))
        } else {
            Circle()
                .fill(together ? Theme.Palette.gold : Color.clear)
                .frame(width: 16, height: 16)
                .overlay(
                    Circle().stroke(together ? Color.clear : Theme.Palette.hairline, lineWidth: 0.5)
                )
                .accessibilityLabel(Text(together ? "you were both there" : "one of you was away"))
        }
    }
}

// MARK: - Stats for nerds

/// Your own numbers, only yours: the cumulative line, then each night
/// as a bar (gains gold, losses quiet), then the plain totals.
struct NerdsView: View {
    let grid: SeasonGrid
    let yourId: UUID
    let yourName: String

    private var nights: [(id: UUID, points: Int)] {
        grid.nights.compactMap { n in
            guard let p = grid.points(night: n.id, member: yourId) else { return nil }
            return (n.id, Int(p))
        }
    }

    private var cumulative: [Int] {
        var running = 0
        return nights.map { running += $0.points; return running }
    }

    private var total: Int { cumulative.last ?? 0 }
    private var best: Int { nights.map(\.points).max() ?? 0 }
    private var worst: Int { nights.map(\.points).min() ?? 0 }
    private var evenOrUp: Int { nights.filter { $0.points >= 0 }.count }
    private var average: Int {
        nights.isEmpty ? 0 : Int((Double(nights.map(\.points).reduce(0, +)) / Double(nights.count)).rounded())
    }
    private var longestWinRun: Int {
        var best = 0, run = 0
        for n in nights { if n.points > 0 { run += 1; best = max(best, run) } else { run = 0 } }
        return best
    }
    private var biggestStack: Int { nights.map(\.points).max() ?? 0 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Your numbers only · this season")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Palette.secondaryText)
                    .padding(.top, 4)

                Text("\(total)")
                    .font(.system(size: 64, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Theme.Palette.primaryText)
                    .padding(.top, 10)
                Text("points")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Palette.secondaryText)

                // cumulative line
                if cumulative.count >= 2 {
                    CumulativeLine(values: cumulative)
                        .frame(height: 140)
                        .padding(.top, 22)
                    HStack {
                        Text("N1 · \(cumulative.first ?? 0)")
                        Spacer()
                        Text("N\(cumulative.count) · \(cumulative.last ?? 0)")
                    }
                    .font(Theme.Typography.monoFootnote)
                    .foregroundStyle(Theme.Palette.tertiaryText)
                    .padding(.top, 4)
                }

                Text("Each night")
                    .font(Theme.Typography.footnote.weight(.semibold))
                    .foregroundStyle(Theme.Palette.secondaryText)
                    .padding(.top, 26)
                    .padding(.bottom, 8)

                NightBars(points: nights.map(\.points))

                Text("The shape of your game")
                    .font(Theme.Typography.footnote.weight(.semibold))
                    .foregroundStyle(Theme.Palette.secondaryText)
                    .padding(.top, 26)
                    .padding(.bottom, 6)

                statRow("Nights played", "\(nights.count)")
                statRow("Best night", signed(best))
                statRow("Worst night", signed(worst))
                statRow("Won or broke even", "\(evenOrUp) of \(nights.count)")
                statRow("Longest run of winning nights", "\(longestWinRun)")
                statRow("Biggest stack cashed out", "\(biggestStack)")
                statRow("Average night", signed(average))

                Text("Chips never lie. Nobody else sees this page.")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Palette.tertiaryText)
                    .padding(.top, 18)
            }
            .padding(.horizontal, Theme.Layout.edgePadding)
            .padding(.bottom, 40)
        }
        .background(Theme.Palette.ink.ignoresSafeArea())
        .navigationTitle("Stats for nerds")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func statRow(_ label: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            Divider().overlay(Theme.Palette.goldLine)
            HStack {
                Text(label)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Palette.secondaryText)
                Spacer()
                Text(value)
                    .font(Theme.Typography.monoSemibold)
                    .foregroundStyle(Theme.Palette.primaryText)
            }
            .padding(.vertical, 12)
        }
    }

    private func signed(_ n: Int) -> String {
        n > 0 ? "+\(n)" : (n < 0 ? "−\(-n)" : "0")
    }
}

private struct CumulativeLine: View {
    let values: [Int]

    var body: some View {
        GeometryReader { geo in
            let lo = min(values.min() ?? 0, 0)
            let hi = max(values.max() ?? 1, 1)
            let span = Double(hi - lo)
            let xs: [CGFloat] = values.indices.map { i in
                let t = values.count == 1 ? 0.0 : Double(i) / Double(values.count - 1)
                return CGFloat(t) * geo.size.width
            }
            let ys: [CGFloat] = values.map { v in
                let t = span == 0 ? 0.5 : Double(v - lo) / span
                return geo.size.height - CGFloat(t) * geo.size.height
            }
            ZStack {
                Path { p in
                    p.move(to: CGPoint(x: xs[0], y: ys[0]))
                    for i in 1..<xs.count { p.addLine(to: CGPoint(x: xs[i], y: ys[i])) }
                }
                .stroke(Theme.Palette.goldHi, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))

                ForEach(Array(xs.enumerated()), id: \.offset) { i, x in
                    Circle()
                        .fill(i == xs.count - 1 ? Theme.Palette.goldHi : Theme.Palette.ink)
                        .frame(width: 8, height: 8)
                        .overlay(Circle().stroke(Theme.Palette.goldHi, lineWidth: 1.4))
                        .position(x: x, y: ys[i])
                }
            }
        }
    }
}

private struct NightBars: View {
    let points: [Int]

    var body: some View {
        let peak = max(points.map { abs($0) }.max() ?? 1, 1)
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(Array(points.enumerated()), id: \.offset) { _, p in
                VStack(spacing: 5) {
                    Spacer(minLength: 0)
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(p >= 0
                              ? AnyShapeStyle(LinearGradient(colors: [Theme.Palette.goldHi, Theme.Palette.gold], startPoint: .top, endPoint: .bottom))
                              : AnyShapeStyle(Theme.Palette.secondaryText.opacity(0.5)))
                        .frame(height: max(4, CGFloat(abs(p)) / CGFloat(peak) * 70))
                    Text(p > 0 ? "+\(p)" : (p < 0 ? "−\(-p)" : "0"))
                        .font(Theme.Typography.monoFootnote)
                        .foregroundStyle(Theme.Palette.tertiaryText)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 96, alignment: .bottom)
    }
}


// MARK: - Ledger section (the room page's one ledger)

/// The room page's ledger: the season's scores by name, then the
/// viewer's private "who you've sat with" grid, then a Stats row.
/// NYE — the two compact rows the night page ends with, the mock's
/// "Season" and "Coming". Both open the ledger screen; the ledger
/// itself is not dumped under the night.
struct NightGlance: View {
    let seasonLine: String
    let comingLine: String?
    let onOpenLedger: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onOpenLedger) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("Season")
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Palette.secondaryText)
                        .frame(width: 74, alignment: .leading)
                    Text(seasonLine)
                        .font(Theme.Typography.mono)
                        .foregroundStyle(Theme.Palette.primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(Theme.Typography.footnote.weight(.semibold))
                        .foregroundStyle(Theme.Palette.tertiaryText)
                }
                .padding(.vertical, 13)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Divider().overlay(Theme.Palette.goldLine)
            if let comingLine {
                Button(action: onOpenLedger) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("Coming")
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Palette.secondaryText)
                            .frame(width: 74, alignment: .leading)
                        Text(comingLine)
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Palette.primaryText)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(Theme.Typography.footnote.weight(.semibold))
                            .foregroundStyle(Theme.Palette.tertiaryText)
                    }
                    .padding(.vertical, 13)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The ledger screen (the mock's `ledger`): large title, the season's
/// scores by name, the private who-you've-sat-with grid, the Stats row.
struct LedgerScreen: View {
    let entries: [LeaderboardEntry]
    let currentUserId: UUID?
    let grid: SeasonGrid?
    let seasonSubtitle: String?
    let onOpenNerds: () -> Void

    private var nightCount: Int { grid?.nights.count ?? 0 }
    private var rows: [SatWithRow] {
        guard let grid, let me = currentUserId else { return [] }
        return SatWith.rows(grid: grid, viewerId: me).map { m in
            SatWithRow(id: m.id, name: m.name, together: m.together, points: m.points,
                       aheadBy: m.aheadBy, neverSat: m.neverSat)
        }
    }
    private var yourPoints: Int {
        guard let me = currentUserId else { return 0 }
        return Int(entries.first(where: { $0.userId == me })?.seasonScore ?? 0)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // NYE — the mock's ledger: serif title + season line.
                Text("The ledger")
                    .font(Theme.Typography.display)
                    .foregroundStyle(Theme.Palette.primaryText)
                if let seasonSubtitle {
                    Text(seasonSubtitle)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                        .padding(.top, 2)
                }
                Text(" ")
                    .font(Theme.Typography.footnote)
                ForEach(Array(entries.enumerated()), id: \.element.id) { idx, e in
                    if idx > 0 { Divider().overlay(Theme.Palette.goldLine) }
                    SeasonLedgerRow(
                        rank: idx + 1,
                        name: e.displayName,
                        points: Int(e.seasonScore),
                        isYou: e.userId == currentUserId
                    )
                }

                if !rows.isEmpty, nightCount > 0 {
                    Text("Who you've sat with · only you see this")
                        .font(Theme.Typography.footnote.weight(.semibold))
                        .foregroundStyle(Theme.Palette.secondaryText)
                        .padding(.top, 26)
                        .padding(.bottom, 8)
                    SatWithGrid(rows: rows, yourPoints: yourPoints, nightCount: nightCount)
                    Text("A filled dot is a night you were both there. Points are season chips; you have \(yourPoints).")
                        .font(Theme.Typography.footnote)
                        .foregroundStyle(Theme.Palette.tertiaryText)
                        .padding(.top, 10)
                }

                Divider().overlay(Theme.Palette.goldLine).padding(.top, 20)

                Button(action: onOpenNerds) {
                    HStack(spacing: 12) {
                        Text("Stats")
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Palette.secondaryText)
                            .frame(width: 74, alignment: .leading)
                        Text("Your numbers, night by night")
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Palette.primaryText)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 6)
                        Image(systemName: "chevron.right")
                            .font(Theme.Typography.footnote.weight(.semibold))
                            .foregroundStyle(Theme.Palette.tertiaryText)
                    }
                    .padding(.vertical, 15)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Stats for nerds"))
            }
            .padding(.horizontal, Theme.Layout.edgePadding)
            .padding(.vertical, 12)
        }
        .background(Theme.Palette.ink.ignoresSafeArea())
        .navigationTitle("The ledger")
        .navigationBarTitleDisplayMode(.inline)
    }
}
