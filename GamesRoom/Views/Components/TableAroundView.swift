//
//  TableAroundView.swift
//  GamesRoom
//
//  NYE 10x — the table, seen from above.
//
//  The app icon is a brass table with seats around it. Until now the
//  room page never showed a table: seats were a square grid of
//  circles, which reads as a contact list. This draws the thing the
//  room actually is — a table with people round it — so the card
//  says "who is sitting with me" before a word is read.
//
//  The table seats 4, 6 or 8 (fewer at a small table, more at a big
//  one): same count as the event's maxSeats, capped at 8 and floored
//  at 4. Seats sit on the ring, starting at the top and going
//  clockwise. A claimed seat is a face + first name; an open seat is
//  an empty chair outline; your own seat is brass.
//
//  Seats are tappable for the same popover the grid opened, so the
//  brought-by caption survives.
//

import SwiftUI

struct TableAroundView: View {
    let maxSeats: Int
    let roomId: UUID
    let rsvps: [EventRSVP]
    let currentUserId: UUID?
    /// The claim took just now — put the confetti on my seat.
    var justClaimed: Bool = false

    @EnvironmentObject private var roomService: RoomService
    @EnvironmentObject private var questionBox: QuestionBoxService
    @EnvironmentObject private var authService: AuthService
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var popoverMemberId: UUID?

    private var seats: [TableSeat] {
        TableLayout.seats(maxSeats: maxSeats, rsvps: rsvps)
    }

    /// The viewer's own open chair: the first free seat when they
    /// haven't claimed one yet.
    private var myOpenSeatId: Int? {
        guard let me = currentUserId else { return nil }
        if rsvps.contains(where: { $0.memberId == me && $0.state == .claimed }) { return nil }
        return seats.first(where: { $0.rsvp == nil })?.id
    }

    private func isYourSeat(_ seat: TableSeat) -> Bool {
        seat.rsvp == nil && seat.id == myOpenSeatId
    }

    /// First letter of the viewer's display name, for that chair.
    private var currentUserName: String? {
        guard let me = currentUserId else { return nil }
        return rsvps.first(where: { $0.memberId == me })?.displayName ?? authService.currentUser?.displayName
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                // The table itself: a lit brass slab, the mock's table.
                // Warm fill, a soft gold ring and a top-down sheen so it
                // reads as the thing the people are sitting round.
                RoundedRectangle(cornerRadius: min(w, h) * 0.373 * 0.268, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [
                                Theme.Palette.goldHi.opacity(0.26),
                                Theme.Palette.accent.opacity(0.10),
                                Theme.Palette.accent.opacity(0.04)
                            ],
                            center: .init(x: 0.3, y: 0.2),
                            startRadius: 0, endRadius: 140
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: min(w, h) * 0.373 * 0.268, style: .continuous)
                            .stroke(Theme.Palette.gold.opacity(0.55), lineWidth: 1)
                    )
                    .shadow(color: Theme.Palette.gold.opacity(0.18), radius: 18, y: 6)
                    .frame(width: w * 0.373, height: h * 0.373)
                    .accessibilityHidden(true)

                ForEach(seats) { seat in
                    seatView(seat)
                        .frame(width: w * 0.233)
                        .position(x: seat.position.x * w, y: seat.position.y * h)
                }
            }
        }
        .aspectRatio(1.0, contentMode: .fit)
        .frame(maxWidth: 300)
        .frame(maxWidth: .infinity)
        .animation(reduceMotion ? nil : Theme.Motion.fade, value: rsvps)
    }

    @ViewBuilder
    private func seatView(_ seat: TableSeat) -> some View {
        if let rsvp = seat.rsvp {
            let isYours = rsvp.memberId == currentUserId
            Button {
                Haptics.light()
                popoverMemberId = rsvp.memberId
            } label: {
                VStack(spacing: Theme.Layout.cardLineGap) {
                    Text(initial(for: rsvp.displayName))
                        .font(Theme.Typography.body.weight(.semibold))
                        .foregroundStyle(isYours ? Theme.Palette.background : Theme.Palette.primaryText)
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(isYours ? Theme.Palette.accent : Theme.Palette.surface))
                        .overlay(Circle().stroke(Theme.Palette.accent.opacity(isYours ? 0 : 0.55), lineWidth: 0.5))
                        .accessibilityHidden(true)
                    Text(isYours ? "You" : firstName(rsvp.displayName))
                        .font(Theme.Typography.footnote)
                        .foregroundStyle(isYours ? Theme.Palette.accent : Theme.Palette.labelText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .overlay {
                    if isYours && justClaimed {
                        ConfettiBurst()
                    }
                }
                .animation(reduceMotion ? nil : Theme.Motion.popIn, value: isYours)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(accessibilityLabel(for: rsvp)))
            .accessibilityIdentifier("seat-\(rsvp.displayName)")
            .popover(
                isPresented: Binding(
                    get: { popoverMemberId == rsvp.memberId },
                    set: { if !$0 { popoverMemberId = nil } }
                )
            ) {
                seatPopover(for: rsvp)
                    .presentationCompactAdaptation(.popover)
            }
        } else if isYourSeat(seat) {
            // NYE — the mock's "Your seat": one open chair is yours,
            // ringed in dashed gold, until you take it.
            VStack(spacing: Theme.Layout.cardLineGap) {
                Text(initial(for: currentUserName ?? "You"))
                    .font(Theme.Typography.body.weight(.semibold))
                    .foregroundStyle(Theme.Palette.gold)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(Theme.Palette.accent.opacity(0.14)))
                    .overlay(
                        Circle().stroke(
                            Theme.Palette.gold,
                            style: StrokeStyle(lineWidth: 1, dash: [3, 3])
                        )
                    )
                    .accessibilityHidden(true)
                Text("Your seat")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Palette.gold)
            }
            .accessibilityElement()
            .accessibilityLabel(Text("your seat, open"))
        } else {
            VStack(spacing: Theme.Layout.cardLineGap) {
                Image(systemName: Theme.Icon.chair)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Palette.tertiaryText)
                    .frame(width: 42, height: 42)
                    .background(Circle().stroke(Theme.Palette.hairline, lineWidth: 0.5))
                    .accessibilityHidden(true)
                Text("Open")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Palette.tertiaryText)
            }
            .accessibilityElement()
            .accessibilityLabel(Text("open seat"))
        }
    }

    private func seatPopover(for rsvp: EventRSVP) -> some View {
        VStack(alignment: .leading, spacing: Theme.Layout.cardGroupGap) {
            VStack(alignment: .leading, spacing: Theme.Layout.cardLineGap) {
                Text(rsvp.displayName)
                    .font(Theme.Typography.body.weight(.semibold))
                    .foregroundStyle(Theme.Palette.primaryText)
                if let line = caption(for: rsvp) {
                    Text(line)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                        .accessibilityIdentifier("seat-popover-\(rsvp.displayName)")
                }
            }
            // NYE — the week after: where to find the person in this seat.
            SocialLinkButtons(links: links(for: rsvp))
        }
        .padding(Theme.Layout.cardInset)
    }

    private func links(for rsvp: EventRSVP) -> SocialLinks {
        roomService.cachedMembers(roomId: roomId)
            .first(where: { $0.userId == rsvp.memberId })?.links ?? SocialLinks()
    }

    private func caption(for rsvp: EventRSVP) -> String? {
        BroughtBy.caption(
            anchorName: roomService.anchorName(forUserId: rsvp.memberId, roomId: roomId),
            firstNight: isFirstNight(rsvp.memberId),
            currentlyInto: questionBox.currentlyIntoLine(eventId: rsvp.eventId, memberId: rsvp.memberId),
            enabled: roomService.cachedShowBroughtBy(roomId: roomId)
        )
    }

    private func isFirstNight(_ userId: UUID) -> Bool {
        BroughtBy.isFirstNight(userId, board: roomService.cachedLeaderboard(roomId: roomId))
    }

    private func firstName(_ name: String) -> String {
        name.split(separator: " ").first.map(String.init) ?? name
    }

    private func initial(for name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return "·" }
        return String(first).uppercased()
    }

    private func accessibilityLabel(for rsvp: EventRSVP) -> String {
        let isYours = rsvp.memberId == currentUserId
        let owner = isYours ? "your seat" : "\(rsvp.displayName)'s seat"
        let seat = BroughtBy.seatLabel(
            name: owner,
            anchorName: roomService.anchorName(forUserId: rsvp.memberId, roomId: roomId),
            enabled: roomService.cachedShowBroughtBy(roomId: roomId)
        )
        return "\(seat), claimed"
    }
}

#if DEBUG
#Preview("Table around") {
    TableAroundView(maxSeats: 6, roomId: UUID(), rsvps: [], currentUserId: nil)
        .background(Theme.Palette.background)
        .preferredColorScheme(.dark)
}
#endif
