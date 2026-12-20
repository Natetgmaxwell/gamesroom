//
//  RoomWitnessSlot.swift
//  GamesRoom
//
//  NYE — lifted out of RoomDetailView (exact symbol span) so the
//  page file stays under the token cap.
//

import SwiftUI

struct WitnessSlot: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// M1.1 — header title differentiates `.tonightEvent`
    /// ("The night has started") from `.inPlay`
    /// ("The game is on"). The same `WitnessSlot`
    /// component renders both — only the title changes.
    enum HeaderMode { case inPlay, tonightEvent }

    /// S1.4 — one line of the night plan. The primary renders as the
    /// full-width accent button (or a grey caption when it is a
    /// state, not an action); secondaries render as grey caption
    /// text centred under it, the same styling as "Can't make it".
    struct Line {
        enum Style: Equatable { case button, caption }
        let title: String
        let style: Style
        /// Grey caption directly above the primary (the check-in
        /// explainer). Ignored on secondaries.
        var lead: String? = nil
        var action: () -> Void = {}
        /// fx30 — the VoiceOver label when it differs from the title
        /// (the host's "Score a round" reads "(host)" so the sweep and
        /// VoiceOver can tell it apart).
        var a11yLabel: String? = nil
    }

    let event: Event
    let attestations: [OpenAttestationSummary]
    /// S1.4 — the one thing to do next. `nil` renders no action.
    let primary: Line?
    /// S1.4 — every other action, grey and quiet.
    let secondaries: [Line]
    let isHero: Bool
    var headerMode: HeaderMode = .inPlay
    /// V0.46 — working hand (withdrawn chips) surfaced in the
    /// hero badge. nil = don't render (CAH / not-yet-withdrawn).
    var workingHand: Int? = nil
    /// V0.72 (072) — the current member has already scanned their
    /// chips this session.
    var hasScanned: Bool = false
    /// V0.72 (072) — the member's latest scanned value, when known.
    var scannedValue: Int? = nil
    /// S1.5 — grey caption under the primary ("Couldn't settle.
    /// Try again.").
    var note: String? = nil
    /// P2 (audit 03 C2) — when set, the note is the retry: the same
    /// grey line, tappable. nil keeps it plain text.
    var noteAction: (() -> Void)? = nil
    /// Tonight's chip board. nil hides the block.
    var tonight: TonightScore? = nil
    var currentUserId: UUID? = nil

    var body: some View {
        // v1.2.2 S6 T7 — same rule `BriefingSlot` follows (S6 T2):
        // the card body is ONE stack on two spacing steps and
        // nothing else. Groups (header, working-hand badge, the
        // attestation rows, the primary CTA, each secondary CTA)
        // sit `cardGroupGap` apart; lines that belong together
        // inside a group sit `cardLineGap`. The ad-hoc
        // `.padding(.top, N)` nudges that used to sit at those
        // group boundaries are gone — this stack's spacing is the
        // only gap a group boundary gets.
        //
        // The header is ONE line today ("The night has started",
        // "The game is on", "Count what's on the table"), so it has
        // no `cardLineGap` step to show. It rides the full card
        // width, leading-aligned, exactly where a multi-line
        // header block would start.
        VStack(alignment: .leading, spacing: Theme.Layout.cardGroupGap) {
            // NYE — the mock's live hero: an eyebrow, then the night
            // itself as the title, so the page says WHAT is on rather
            // than announcing a state.
            VStack(alignment: .leading, spacing: Theme.Layout.cardLineGap) {
                Text(headerMode == .tonightEvent ? "TONIGHT" : "IN PLAY")
                    .font(Theme.Typography.footnote.weight(.semibold))
                    .tracking(1.6)
                    .foregroundStyle(Theme.Palette.gold)
                Text(event.name)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Theme.Palette.primaryText)
                if let venue = event.venue, !venue.isEmpty {
                    Text(venue)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // V0.46 — working-hand badge. Renders only when the
            // member has chips withdrawn (casino, post-withdraw);
            // CAH and not-yet-withdrawn states pass nil. V0.70
            // pops the badge in via the parent's popIn animation
            // when `workingHand` flips from nil/0 to a positive
            // value (the withdraw lands, state moves to .inPlay).
            // V0.74 — the badge state derives from E vs the last
            // scan: `workingHand` is now the TRUE table stack (last
            // scan + withdrawals after it), so counted ⟺
            // scannedValue == workingHand. A fresh withdrawal flips
            // the badge back to pending — those chips haven't been
            // counted, and the next scan settles the whole delta.
            if let workingHand, workingHand > 0 {
                // v1.2.4 S4.7 — the pill is gone. The live card carries
                // no chips: the state is a plain accent caption, so its
                // text starts on the card's leading edge like every
                // other line in the card.
                if hasScanned, let scannedValue, scannedValue == workingHand {
                    // icon and its own label belong together, so
                    // they sit `cardLineGap` apart (was an ad-hoc 6).
                    HStack(spacing: Theme.Layout.cardLineGap) {
                        Image(systemName: Theme.Icon.checkmarkCircleFill)
                        Text("Cashed out: \(scannedValue) in chips")
                    }
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.accent)
                    .accessibilityLabel(Text("Cashed out with \(scannedValue) in chips"))
                    .transition(.scale(scale: 0.85).combined(with: .opacity))
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(workingHand)")
                            .font(.system(size: 54, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(Theme.Palette.primaryText)
                        Text("in your hand")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Palette.secondaryText)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(Text("Chips in hand: \(workingHand)"))
                    .transition(.scale(scale: 0.85).combined(with: .opacity))
                }
            }

            // NYE — the board appears once someone is actually in the
            // game. Before any chips are taken it was a second heading
            // ("Tonight / Everyone takes chips to start") above the
            // one thing to do.
            if let tonight, !tonight.inTheGame.isEmpty {
                TonightBoard(score: tonight, currentUserId: currentUserId)
            }

            if !attestations.isEmpty {
                // v1.2.4 S4.7 — the readings are list rows, the same
                // shape as the system banner: each one takes the
                // page's `roomRowInset`, a hairline separates two of
                // them, and the stack's own spacing is 0 so the
                // hairline touches neither row.
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(attestations) { s in
                        HStack(spacing: Theme.Layout.cardLineGap) {
                            Text(s.contextLabel)
                                .font(Theme.Typography.body)
                                .foregroundStyle(Theme.Palette.primaryText)
                            Spacer()
                            Text(s.visionAmountPoints >= 0 ? "+\(s.visionAmountPoints)" : "\(s.visionAmountPoints)")
                                .font(Theme.Typography.mono)
                                .foregroundStyle(s.visionAmountPoints >= 0 ? Theme.Palette.accent : Theme.Palette.secondaryText)
                        }
                        .padding(.vertical, Theme.Layout.roomRowInset)
                        if s.id != attestations.last?.id {
                            Divider().overlay(Theme.Palette.hairline)
                        }
                    }
                }
            }

            if let primary {
                VStack(spacing: Theme.Layout.cardLineGap) {
                    if let lead = primary.lead {
                        Text(lead)
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Palette.secondaryText)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                    }
                    switch primary.style {
                    case .button:
                        Button(action: primary.action) {
                            Text(primary.title)
                                .font(Theme.Typography.body.weight(.semibold))
                                .foregroundStyle(Theme.Palette.background)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Theme.Palette.accent)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .contentTransition(.opacity)
                                .animation(Theme.Motion.fade, value: primary.title)
                        }
                        .pressScale()
                        // fx30 — the primary keeps the line's own
                        // VoiceOver label (the host's "(host)").
                        .accessibilityLabel(Text(primary.a11yLabel ?? primary.title))
                    case .caption:
                        Text(primary.title)
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Palette.secondaryText)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .accessibilityLabel(Text(primary.title))
                    }
                }
            }

            if let note {
                if let noteAction {
                    // P2 — a failed settle's line is the retry, so it is
                    // a button that looks exactly like the caption.
                    Button(action: noteAction) {
                        Text(note)
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Palette.secondaryText)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                } else {
                    Text(note)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
            }

            // S1.4 — secondaries: grey caption text centred under
            // the primary, never a second tinted button (02-workflows
            // #19).
            if !secondaries.isEmpty {
                VStack(spacing: Theme.Layout.cardLineGap) {
                    ForEach(secondaries.indices, id: \.self) { i in
                        let line = secondaries[i]
                        Button(action: line.action) {
                            Text(line.title)
                                .font(Theme.Typography.caption)
                                .foregroundStyle(Theme.Palette.secondaryText)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                        .disabled(line.style == .caption)
                        // fx30 — a line may carry its own VoiceOver
                        // label (the host's "Score a round (host)").
                        .accessibilityLabel(Text(line.a11yLabel ?? line.title))
                    }
                }
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // NYE — the night is the page: no card chrome around the live card.
        .appearTransition()
        // V0.70 — drive the working-hand badge pop-in and the
        // secondary CTAs' fade-in from one place. Closures aren't
        // Equatable, so the secondary CTAs track the Bool of the
        // optional, not the closure itself.
        .animation(reduceMotion ? Theme.Motion.fade : Theme.Motion.popIn, value: workingHand)
        .animation(Theme.Motion.fade, value: secondaries.map(\.title))
    }

}

