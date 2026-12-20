//
//  RoomBriefingSlot.swift
//  GamesRoom
//
//  NYE — lifted out of RoomDetailView (exact symbol span) so the
//  page file stays under the token cap.
//

import SwiftUI

struct BriefingSlot: View {
    let event: Event
    let briefing: BriefingSummary?
    let myRSVP: MemberRSVPState
    let onClaim: () -> Void
    let onDecline: () -> Void
    /// V0.84 C5 — the room the briefing belongs to. Read for the
    /// seat grid's room id and the deposit trigger. The host's
    /// "Notes for next time" section, which also used to read the
    /// mascot name off this, is a page section now (S6 T5).
    let room: Room
    /// V0.9 Wave 1 Slice 1.2 - when the member has already declined,
    /// the briefing slot surfaces a "Re-accept / Re-decline" pill so
    /// the user can change their mind before the event. Wired up
    /// only when the parent passes non-nil callbacks.
    let onReAccept: (() -> Void)?
    let onReDecline: (() -> Void)?
    /// 2026-08-10 feedback round - when the member has claimed a
    /// seat, this releases it (flips the RSVP back to `.unclaimed`).
    /// Wired up only when the parent passes a non-nil callback.
    let onRelease: (() -> Void)?
    /// Per-member RSVP rows for the event, driving the seat grid.
    /// Empty until the parent's load resolves.
    let rsvps: [EventRSVP]
    /// The current user's id, so the grid can mark their seat.
    let currentUserId: UUID?
    /// Decline visibility (V0.9): only the host sees who declined.
    let isHost: Bool
    let isHero: Bool
    /// W2.4 — member-side event edit. Wired up only when the
    /// parent passes a non-nil callback.
    let onEdit: (() -> Void)?
    /// V0.85 — the caller's seat deposit for the event, or nil.
    /// A held deposit renders the "I'm here" reclaim button on
    /// the chair card; nil keeps the claimed state as it was.
    let heldDeposit: SeatDeposit?
    /// V0.85 — the "I'm here" tap. Returns the held deposit
    /// instantly; the reclaim IS the check-in. Wired up only
    /// when the parent passes a non-nil callback.
    let onCheckIn: (() -> Void)?
    /// "Hosted by Nathan": the night has a person behind it.
    let hostedBy: String?
    // V0.79 — notification toggle params removed. Preferences moved
    // to the one-time RoomNotifPromptCard (main room page) and
    // RoomSettingsSheet's "My notifications" section.
    /// v1.2.2 S6 T3 — the event's Currently Into rows, for the
    /// brought-by caption under a claimed seat (S6 T4). Read from
    /// the root `environmentObject`, as `ClaimedCardAskField` does.
    @EnvironmentObject private var questionBox: QuestionBoxService
    /// 1.2.5 Task 3 — the room's board, for `newcomerLines`.
    @EnvironmentObject private var roomService: RoomService

    init(
        event: Event,
        briefing: BriefingSummary?,
        myRSVP: MemberRSVPState,
        onClaim: @escaping () -> Void,
        onDecline: @escaping () -> Void,
        onReAccept: (() -> Void)? = nil,
        onReDecline: (() -> Void)? = nil,
        onRelease: (() -> Void)? = nil,
        rsvps: [EventRSVP] = [],
        currentUserId: UUID? = nil,
        isHost: Bool,
        isHero: Bool,
        onEdit: (() -> Void)? = nil,
        room: Room,
        heldDeposit: SeatDeposit? = nil,
        onCheckIn: (() -> Void)? = nil,
        hostedBy: String? = nil
    ) {
        self.hostedBy = hostedBy
        self.event = event
        self.briefing = briefing
        self.myRSVP = myRSVP
        self.onClaim = onClaim
        self.onDecline = onDecline
        self.onReAccept = onReAccept
        self.onReDecline = onReDecline
        self.onRelease = onRelease
        self.rsvps = rsvps
        self.currentUserId = currentUserId
        self.isHost = isHost
        self.isHero = isHero
        self.onEdit = onEdit
        self.room = room
        self.heldDeposit = heldDeposit
        self.onCheckIn = onCheckIn
    }

    /// The night's phase, read from the room's own auto-close window.
    private var nightPhase: NightPhase {
        NightPhaseResolver.phase(for: event, autoCloseHours: room.autoCloseHours)
    }

    /// The night's games, as a member reads them: "Casino · Monopoly
    /// Deal". Casino leads it — every night is a casino night — and
    /// the pack names come from the registry, so a retired pack is
    /// dropped. The rule lives in `NightPackOrder` so the picker,
    /// the one-tap booking and this line cannot disagree.
    private var nightPackCaption: String {
        NightPackOrder.caption(for: event.packSlugs)
    }

    /// This member's chair, from the three facts the server keeps.
    private var seatPhase: SeatPhase {
        SeatPhase.phase(
            rsvp: myRSVP,
            deposit: heldDeposit,
            mode: room.depositMode
        )
    }

    /// S3.3 — a table has a fixed number of chairs. The count comes from
    /// the server's briefing summary; the seat-grid rows are the
    /// fallback while the summary is still loading.
    ///
    /// C3 (audit 03 D1) — this is derived, never latched. A `night_full`
    /// refusal reloads the briefing, so the moment a chair frees up the
    /// Claim button comes back without the page being recreated.
    private var seatAvailability: SeatAvailability {
        SeatAvailability.compute(
            rsvp: myRSVP,
            seatsClaimed: max(
                briefing?.seatsClaimed ?? 0,
                rsvps.filter { $0.state == .claimed }.count
            ),
            maxSeats: event.maxSeats
        )
    }

    private var isNightFull: Bool { seatAvailability == .full }

    /// 1.2.5 Task 3 — "Sam's first night. Give them a job: ...". Host
    /// only, before the night only, at most two. `NewcomerJob` owns
    /// every rule; this only hands it the facts.
    private var newcomerLines: [String] {
        let board = roomService.cachedLeaderboard(roomId: room.id)
        return NewcomerJob.lines(
            isHost: isHost,
            viewerId: currentUserId,
            phase: nightPhase,
            seats: rsvps.map {
                NewcomerJob.Seat(memberId: $0.memberId, displayName: $0.displayName,
                                 state: $0.state, claimedAt: $0.claimedAt)
            },
            isFirstNight: { BroughtBy.isFirstNight($0, board: board) }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Layout.cardGroupGap) {
            // (1) header block — title, date, place. These lines
            // belong together, so they sit `cardLineGap` apart.
            VStack(alignment: .leading, spacing: Theme.Layout.cardLineGap) {
                Text(event.name)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(Theme.Palette.primaryText)

                // v1.2 S2 — seat count lives in the tile grid below.
                // "Tonight", "Tomorrow", "In 3 days" in front of the
                // date, so nobody has to work out how far away it is.
                HStack(spacing: Theme.Layout.cardLineGap) {
                    if let when = NightWhen.label(playedAt: event.playedAt, now: Date()) {
                        Text(when)
                            .font(Theme.Typography.caption.weight(.semibold))
                            .foregroundStyle(Theme.Palette.gold)
                        Text("·")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Palette.secondaryText)
                            .accessibilityHidden(true)
                    }
                    Text("\(event.playedAt, format: .dateTime.weekday().day().month().hour().minute())")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                }
                .accessibilityElement(children: .combine)

                if let venue = event.venue, !venue.isEmpty {
                    Text(venue)
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Palette.labelText)
                }
                if !nightPackCaption.isEmpty {
                    Text(nightPackCaption)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                }
                if let hostedBy {
                    Text("Hosted by \(hostedBy)")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                }
            }

            // (2) description — what the host wants said about the night.
            if let hostNote = event.hostNote, !hostNote.isEmpty {
                Text(hostNote)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Palette.bodyMuted)
            }

            // (3) "Edit details" — W2.4 member-side event edit.
            // Host-only: the parent passes `onEdit` for the host
            // and nil for everyone else. The affordance sits with
            // the briefing content, not in a settings tab.
            if let onEdit {
                Button(action: onEdit) {
                    HStack(spacing: Theme.Layout.cardLineGap) {
                        Image(systemName: Theme.Icon.infoCircle)
                            .accessibilityHidden(true)
                        Text("Edit details")
                    }
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.accent)
                }
                .buttonStyle(.plain)
            }

            // 2026-08-10 feedback round — the seat grid is the
            // "chairs coloured in" visual indicator: claimed seats
            // render filled with the member's initial, open seats
            // render as outline chairs, the current user's seat is
            // highlighted. Renders whenever the event has a
            // maxSeats count, even before the per-member RSVP rows
            // load (the grid then shows all-open seats).
            if event.maxSeats > 0 {
                // (4) the seat grid. V0.107 — the room id rides in so a
                // claimed seat's VoiceOver label can name who brought the
                // member (spec §2, A8).
                //
                // v1.2 S2 — aggregate claimant caption deleted; the
                // Who's-coming list below names every claimant.
                TableAroundView(maxSeats: event.maxSeats, roomId: room.id,
                                rsvps: rsvps, currentUserId: currentUserId)
                    .padding(.vertical, Theme.Layout.cardLineGap)
            }

            // (4b) 1.2.5 Task 3 — the host's newcomer job lines. Plain
            // grey text, no card, no button; empty for everyone else.
            let newcomers = newcomerLines
            if !newcomers.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Layout.cardLineGap) {
                    ForEach(newcomers, id: \.self) { line in
                        Text(line)
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("newcomer-job")
            }

            // (5) actions — one group per RSVP state. v1.2 S2 — one
            // primary per card state; the decline is a plain-text
            // secondary, never an outlined peer.
            switch myRSVP {
            case .unclaimed:
                VStack(alignment: .leading, spacing: Theme.Layout.cardGroupGap) {
                    // S3.3 — a full night says so. The claim
                    // button is gone (there is no chair to take)
                    // and a plain grey line takes its place. The
                    // decline below stays: saying "I can't make it"
                    // is still the right answer on a full table.
                    if isNightFull {
                        Text("All \(event.maxSeats) seats are taken.")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Palette.secondaryText)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                    } else {
                        Button(action: onClaim) {
                            Text("I'm in")
                                .font(Theme.Typography.body.weight(.semibold))
                                .foregroundStyle(Theme.Palette.background)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Theme.Palette.accent)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .pressScale()
                    }
                    // v1.2.2 S6 T2 — the decline is a caption-grey
                    // text button centred under the full-width
                    // primary, same action and same accessibility
                    // label as before. It used to be a
                    // `TrailingTextAction`, which right-aligned it
                    // with a chevron while everything else on the
                    // card was left-aligned. That component stays
                    // untouched — the other card states still use
                    // it.
                    Button(action: onDecline) {
                        Text("Can't make it")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Palette.secondaryText)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Can't make it"))
                }

            case .claimed:
                VStack(alignment: .leading, spacing: Theme.Layout.cardGroupGap) {
                    // v1.2.2 S6 T2 — icon and its own label belong together,
                    // so they sit `cardLineGap` apart (was an ad-hoc 6).
                    HStack(spacing: Theme.Layout.cardLineGap) {
                        Image(systemName: Theme.Icon.checkmarkCircleFill)
                            .foregroundStyle(Theme.Palette.accent)
                        Text("You're in.")
                            .font(Theme.Typography.body.weight(.semibold))
                            .foregroundStyle(Theme.Palette.accent)
                    }
                    // V0.106 — the one optional ask (spec §3): Currently
                    // Into when stale/empty, else the Question Box field.
                    // Inline after the claim; claiming never waits on it.
                    if event.playedAt > Date() {
                        ClaimedCardAskField(roomId: room.id, eventId: event.id)
                    }
                    // V0.85 — the reclaim. A held deposit renders
                    // the "I'm here" button: one tap returns the
                    // deposit and records attendance itself. The
                    // member wants their chips back, so no nagging
                    // is ever needed.
                    //
                    // V0.91 amend — gate on `seatDepositTrigger ==
                    // .escrow` as well. When the host flips
                    // deposits off mid-event, an existing held row
                    // stays in `seat_deposits.status = 'held'` (we
                    // never auto-return on a toggle), but the
                    // reclaim UI must disappear — the room is no
                    // longer running the escrow, the "I'm here" tap
                    // has nothing to return, and a stuck button on
                    // a claimed seat is naked debt.
                    // 2026-09-02 fix — check-in is a PHYSICAL arrival action:
                    // the button exists only once the event has actually
                    // started (playedAt <= now). Before that a claimed seat
                    // shows only "Release my seat" — you can't walk in two
                    // days early.
                       if case .held(let deposit) = seatPhase,
                       nightPhase == .live,
                       let onCheckIn {
                        // v1.2.4 S4.6 — the explainer and the button it
                        // explains are one group, so they sit
                        // `cardLineGap` apart instead of a full
                        // `cardGroupGap` away from each other.
                        VStack(alignment: .leading, spacing: Theme.Layout.cardLineGap) {
                            Text("Tap when you walk in and your deposit comes straight back.")
                                .font(Theme.Typography.caption)
                                .foregroundStyle(Theme.Palette.secondaryText)
                            Button(action: onCheckIn) {
                                Text("I'm here. Reclaim \(deposit.amount) pts")
                            }
                            .buttonStyle(PrimaryButtonStyle())
                            .accessibilityLabel(Text("Check in and reclaim the \(deposit.amount) pts seat deposit"))
                        }
                    }
                    // 2026-08-10 feedback round — a claimed seat is
                    // not terminal: the member can release it and
                    // the seat returns to the open pool.
                    // v1.2 S2 — plain-text secondary; the reclaim
                    // above is this state's only primary.
                    if let onRelease {
                        TrailingTextAction(title: "Release my seat", action: onRelease)
                    }
                }

            case .declined:
                V0StateReEntryPills(
                    onReAccept: onReAccept ?? {},
                    onReDecline: onReDecline ?? {}
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // NYE — the night is the page: no card chrome around it.
        .appearTransition()
        // v1.2.2 S6 T3 — the "Who's coming" list that used to sit
        // here also owned the load of the event's Currently Into
        // rows. The rows still drive the brought-by caption, which
        // S6 T4 moves into the seat popover, so the load moves up
        // onto the card that owns the event: `currentlyIntoLine`
        // then reads the cached dictionary, exactly as before.
        .task(id: event.id) { await questionBox.loadEventCurrentlyInto(eventId: event.id) }
    }

}

