//
//  RoomRecapSlots.swift
//  GamesRoom
//
//  NYE — the recap family, lifted out of RoomDetailView.
//

import SwiftUI

struct CeremonialCard: View {
    let event: Event
    let chapterLine: ChapterLine?
    /// V0.84 C2 — Tonight's Star card for this event (host pick or
    /// chip-swing fallback). `nil` when no winner either way —
    /// the section is hidden in that case (matches the 067 empty
    /// case).
    let tonightStarCard: TonightStarCard?
    /// V0.84 C2 — host-only. Members of the room the host can pick
    /// from. Empty array means the host can't open the picker
    /// (the parent gates on `isHost && !members.isEmpty`).
    let hostPickMembers: [Member]
    let isHost: Bool
    /// V0.84 C5 — whether the next-morning drop window is open for
    /// this event. Per the locked spec the drop arrives the next
    /// morning with the recap, NOT on the post-session screen, so
    /// the prompt stays hidden during the 12h cool-down after
    /// settle. Combined with `memberNotePromptVisible` to decide
    /// whether the prompt renders.
    let memberNoteWindowOpen: Bool
    /// V0.84 C5 — whether the current member has already submitted
    /// or dismissed the one-line drop for this event. Drives
    /// whether the prompt renders below the star section (gated
    /// further by `memberNoteWindowOpen` — the drop only arrives
    /// the next morning, not the post-session screen).
    let memberNotePromptVisible: Bool
    /// V0.84 C2 + C5 — host-only actions for the picker.
    let onTonightStarPick: ((UUID, TonightStarOverrideCategory, String?) -> Void)?
    /// V0.84 C5 — member submit/skip for the one-line drop.
    let onSubmitMemberNote: ((String) -> Void)?
    let onSkipMemberNote: (() -> Void)?
    var currentUserId: UUID? = nil
    /// "Hosted by Nathan".
    var hostedBy: String? = nil
    /// How the night went, once anyone cashed out. nil hides it.
    var results: TonightScore? = nil
    /// `memberId → season score` for the standings table's last column.
    var seasonPoints: [UUID: Int64] = [:]
    /// 1.2.5 — how the recap ends: the next night, the host's
    /// "Same time next Tuesday?", or "Plan the next night".
    var closing: RecapClosing = .none
    /// A failed booking's one line, shown over the prompt (the retry).
    var closingNote: String? = nil
    var onBookSameTime: ((NextNightOffer) -> Void)? = nil
    var onPickAnotherTime: ((NextNightOffer) -> Void)? = nil
    var onPlanNextNight: (() -> Void)? = nil
    var onClaimNextSeat: (() -> Void)? = nil

    /// V0.84 C2 — host-only. Presents `TonightStarCallSheet`.
    @State private var showingCallSheet = false

    /// V0.84 C5 — local UI state for the one-line drop text field.
    @State private var memberNoteDraft: String = ""

    /// V0.84 C2 — host-only. `nil` unless the host actually has a
    /// pick to make; drives whether "Make a call" renders at all.
    private var canMakeACall: Bool {
        isHost && onTonightStarPick != nil && !hostPickMembers.isEmpty
    }

    /// V0.84 C2 — host-only caption-size action that opens
    /// `TonightStarCallSheet`. Rendered inside `TonightStarSection`'s
    /// label row when there is a star, on its own trailing row when
    /// there isn't. No chrome of its own — same type scale, same grey.
    ///
    /// v1.2.4 S4.3 — the trailing chevron is gone and the action is
    /// the app's one secondary style: a centred grey caption, no
    /// chrome. The `make-a-call` identifier stays for the UI sweep.
    private var makeACallAction: (() -> Void)? {
        guard canMakeACall else { return nil }
        return { showingCallSheet = true }
    }

    /// No star yet: the block's own header row (eyebrow + trailing
    /// action), so the call has a home instead of floating as a
    /// centred caption between two sections.
    private var makeACallButton: some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle()
                .fill(Theme.Palette.hairline)
                .frame(height: 0.5)
                .padding(.bottom, 14)
            HStack(alignment: .firstTextBaseline) {
                Text("TONIGHT'S STAR")
                    .font(Theme.Typography.footnote.weight(.semibold))
                    .tracking(1.6)
                    .foregroundStyle(Theme.Palette.gold)
                    .accessibilityLabel(Text("Tonight's Star"))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 12)
                InlineAction(title: "Make a call", identifier: "make-a-call") { showingCallSheet = true }
            }
        }
    }

    /// V0.84 C5 — the one-line drop renders for a member once the
    /// next-morning window is open and they have not answered it.
    /// "Friday night, in the books" — the mock's memory title. A
    /// host-written chapter title wins; an auto date-stamp name is
    /// turned into a memory instead of being read back.
    private var heroTitle: String {
        if let title = chapterLine?.title, !title.isEmpty { return title }
        if EventDefaultName.isStamp(event.name, for: event.playedAt) {
            let weekday = event.playedAt.formatted(.dateTime.weekday(.wide))
            return "\(weekday) night, in the books"
        }
        return event.name
    }

    /// "Last night · 5 at the table · Hosted by you" — one line, the
    /// when in gold so the eye reads title → accent → facts.
    private var heroMeta: AttributedString {
        let when = NightWhen.label(playedAt: event.playedAt, now: Date())
            ?? event.playedAt.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        var rest: [String] = []
        let atTable = results?.inTheGame.count ?? 0
        if atTable > 0 { rest.append("\(atTable) at the table") }
        if let hostedBy { rest.append("Hosted by \(hostedBy)") }

        var line = AttributedString(when)
        line.font = Theme.Typography.caption.weight(.semibold)
        line.foregroundColor = Theme.Palette.gold
        var tail = AttributedString(rest.isEmpty ? "" : " · " + rest.joined(separator: " · "))
        tail.font = Theme.Typography.caption
        tail.foregroundColor = Theme.Palette.secondaryText
        line += tail
        return line
    }

    private var showsMemberNote: Bool {
        !isHost && memberNoteWindowOpen && memberNotePromptVisible
            && onSubmitMemberNote != nil && onSkipMemberNote != nil
    }

    /// 1.2.5 — the recap's blocks, in order.
    private var sections: [RecapSection] {
        RecapLayout.placingGlad(in: RecapLayout.sections(
            star: RecapLayout.star(for: tonightStarCard),
            canMakeACall: canMakeACall,
            hasResults: !(results?.cashedOut.isEmpty ?? true),
            showsMemberNote: showsMemberNote,
            closing: closing
        ))
    }

    @ViewBuilder
    private func sectionView(_ section: RecapSection) -> some View {
        switch section {
        case .star:
            // Tonight's Star: the host's pick (or the chip-swing
            // winner) and their line. The host's "Make a call" rides
            // the label row so the quote gets the full card width.
            if let card = tonightStarCard {
                VStack(alignment: .leading, spacing: Theme.Layout.cardGroupGap) {
                    TonightStarSection(card: card, onMakeACall: makeACallAction)
                    // S3 T3 — the foot line only earns its place when
                    // it says something the name above it doesn't.
                    if !card.heroFootLine.contains(card.memberDisplayName) {
                        Text(card.heroFootLine)
                            .font(Theme.Typography.caption.italic())
                            .foregroundStyle(Theme.Palette.secondaryText)
                    }
                }
            }
        case .makeACall:
            // v1.2.4 S4.3 — with no star to sit beside, the action is
            // the app's one secondary style on its own row.
            makeACallButton
        case .glad:
            // 1.2.5 Task 4: "Glad you came", under Tonight's Star.
            GladYouCameSection(event: event, viewerId: currentUserId)
        case .results:
            if let results, !results.cashedOut.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: "How the night went")
                    RecapStandings(
                        rows: results.cashedOut,
                        seasonPoints: seasonPoints,
                        currentUserId: currentUserId
                    )
                }
            }
        case .memberNote:
            // V0.84 C5 — member-only, next-morning window (≥12h after
            // settle), not yet answered. A self-contained subview.
            if let onSubmitMemberNote, let onSkipMemberNote {
                MemberNotePromptSection(
                    draft: $memberNoteDraft,
                    onSubmit: {
                        let text = memberNoteDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !text.isEmpty else { return }
                        onSubmitMemberNote(text)
                        memberNoteDraft = ""
                    },
                    onSkip: {
                        onSkipMemberNote()
                        memberNoteDraft = ""
                    }
                )
            }
        case .closing:
            closingView
        }
    }

    /// 1.2.5 — the recap's last line. One primary at most, and at most
    /// one grey caption under it.
    @ViewBuilder
    private var closingView: some View {
        switch closing {
        case .nextNight(let line, let claim):
            VStack(spacing: Theme.Layout.cardLineGap) {
                Text(line)
                    .font(Theme.Typography.body.weight(.semibold))
                    .foregroundStyle(Theme.Palette.primaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("recap-next-night")
                if claim, let onClaimNextSeat {
                    SecondaryTextAction(title: RecapClosing.claimYourSeat, action: onClaimNextSeat)
                        .accessibilityIdentifier("recap-claim-seat")
                }
            }
        case .bookSameTime(let offer):
            VStack(spacing: Theme.Layout.cardLineGap) {
                if let closingNote {
                    Text(closingNote)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Button { onBookSameTime?(offer) } label: {
                    Text(offer.prompt)
                }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("same-time-next-week")
                SecondaryTextAction(title: NextNightOffer.pickAnotherTime) {
                    onPickAnotherTime?(offer)
                }
                .accessibilityIdentifier("pick-another-time")
            }
        case .planNextNight:
            Button { onPlanNextNight?() } label: {
                Text(RecapClosing.planNextNightTitle)
            }
            .buttonStyle(PrimaryButtonStyle())
        case .none:
            EmptyView()
        }
    }

    var body: some View {
        // Card rhythm: groups sit `cardGroupGap` apart; lines that
        // belong together sit `cardLineGap` apart.
        VStack(alignment: .leading, spacing: Theme.Layout.cardGroupGap) {
            // (1) header — the night named as a memory.
            // NYE — the mock's recap hero: the night named as a memory,
            // then one line of facts (when, how many, who hosted).
            VStack(alignment: .leading, spacing: 8) {
                // A warm halo, not an outline: lifts the serif off the
                // black the way a lit page sits on a dark table.
                Text(heroTitle)
                    .font(Theme.Typography.displayLarge)
                    .foregroundStyle(Theme.Palette.primaryText)
                    .shadow(color: Theme.Palette.gold.opacity(0.18), radius: 14, y: 1)
                    .fixedSize(horizontal: false, vertical: true)

                Text(heroMeta)
                    .lineLimit(2)

                if let teaser = chapterLine?.nextEpisodeTeaser, !teaser.isEmpty {
                    Text("Next: \(teaser)")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.tertiaryText)
                }
            }
            .accessibilityElement(children: .combine)

            // 1.2.5 — the recap's order is `RecapLayout` (peak-end):
            // the host's Tonight's Star first, the cash-out results as
            // they are (loss stays real), and the next night last, so
            // the night is remembered by a person and by what comes
            // next rather than by a number.
            // Keyed by section, not position: the Glad section holds a
            // live Undo and must survive results arriving above it.
            ForEach(sections, id: \.self) { section in
                sectionView(section)
            }
        }
        .sheet(isPresented: $showingCallSheet) {
            if let onTonightStarPick {
                TonightStarCallSheet(
                    members: hostPickMembers,
                    currentCard: tonightStarCard,
                    onSave: onTonightStarPick
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // NYE — the recap is the page, not a card on it.

    }
}



struct TonightStarSection: View {
    let card: TonightStarCard
    /// V0.84 C2 — host-only. When non-nil, "Make a call" rides
    /// trailing on the label row so the quote below keeps the full
    /// card width. `nil` for members and for a host with nobody to
    /// pick.
    var onMakeACall: (() -> Void)?

    var body: some View {
        // NYE — the mock's star block: gold eyebrow, the name in
        // serif (a person, not a row), the quote under it. Hairline on
        // top separates it from the hero.
        VStack(alignment: .leading, spacing: 0) {
            Rectangle()
                .fill(Theme.Palette.hairline)
                .frame(height: 0.5)
                .padding(.bottom, 18)

            HStack(alignment: .firstTextBaseline) {
                // The visible caps are the mock's; the label stays
                // "Tonight's Star" for VoiceOver and the sweep.
                Text("TONIGHT'S STAR")
                    .font(Theme.Typography.footnote.weight(.semibold))
                    .tracking(1.6)
                    .foregroundStyle(Theme.Palette.gold)
                    .accessibilityLabel(Text("Tonight's Star"))
                    .accessibilityAddTraits(.isHeader)
                if let onMakeACall {
                    Spacer(minLength: 12)
                    InlineAction(title: "Make a call", identifier: "make-a-call", action: onMakeACall)
                }
            }

            HStack(spacing: 10) {
                Image(systemName: "star.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.Palette.gold)
                    .accessibilityHidden(true)
                Text(card.memberDisplayName)
                    .font(Theme.Typography.display)
                    .foregroundStyle(Theme.Palette.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.top, 8)
            .accessibilityElement(children: .combine)

            if let custom = card.customText, !custom.isEmpty {
                Text("“\(custom)”")
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.Palette.bodyMuted)
                    .lineLimit(3)
                    .padding(.top, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .accessibilityElement(children: .contain)
    }
}



extension TonightStarCard {
    var heroFootLine: String {
        if let category = overrideCategory {
            return category.mascotLine(winnerName: memberDisplayName)
        }
        return "The night's biggest swing."
    }
}



struct MemberNotePromptSection: View {
    @Binding var draft: String
    let onSubmit: () -> Void
    let onSkip: () -> Void

    var body: some View {
        // v1.2.4 S4.6 — the prompt's groups sit `cardGroupGap` apart,
        // the field takes the app's `fieldInset`, and Send is the
        // app's one primary button with Skip as the grey caption
        // under it.
        VStack(alignment: .leading, spacing: Theme.Layout.cardGroupGap) {
            Text("Anything you want the room to know next time?")
                .font(Theme.Typography.body.italic())
                .foregroundStyle(Theme.Palette.labelText)
            TextField(
                "",
                text: $draft,
                prompt: Text("One line for the host")
                    .foregroundStyle(Theme.Palette.secondaryText)
            )
            .textFieldStyle(.plain)
            .font(Theme.Typography.caption)
            .foregroundStyle(Theme.Palette.primaryText)
            .padding(Theme.Layout.fieldInset)
            .overlay(RoundedRectangle(cornerRadius: Theme.Layout.smallRadius).stroke(Theme.Palette.hairline, lineWidth: 0.5))
            VStack(spacing: 0) {
                Button(action: onSubmit) {
                    Text("Send")
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                // v1.2.4 S4.3 — the skip wears the app's one secondary
                // look: a grey caption, no chrome.
                // v1.2.4 S4.6 — it now sits under the primary button,
                // which is where the app's one secondary-action shape
                // lives.
                SecondaryTextAction(title: "Skip", action: onSkip)
            }
        }
    }
}



