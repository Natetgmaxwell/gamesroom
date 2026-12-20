//
//  RoomAwardsSlots.swift
//  GamesRoom
//
//  NYE — the recap family, lifted out of RoomDetailView.
//

import SwiftUI
import UIKit

struct ShareableImage: Transferable {
    let image: UIImage

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in
            item.image.pngData() ?? Data()
        }
    }
}

struct TonightStarCallSheet: View {
    let members: [Member]
    let onSave: (UUID, TonightStarOverrideCategory, String?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var memberId: UUID?
    @State private var category: TonightStarOverrideCategory
    @State private var customText: String

    init(members: [Member], currentCard: TonightStarCard?, onSave: @escaping (UUID, TonightStarOverrideCategory, String?) -> Void) {
        self.members = members
        self.onSave = onSave
        let current = members.first { $0.userId == currentCard?.memberId }
            ?? members.first { $0.displayName == currentCard?.memberDisplayName }
        _memberId = State(initialValue: current?.userId)
        _category = State(initialValue: currentCard?.overrideCategory ?? .bestPlay)
        _customText = State(initialValue: currentCard?.customText ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Member") {
                    Picker("Member", selection: $memberId) {
                        ForEach(members, id: \.userId) { member in
                            Text(member.displayName).tag(Optional(member.userId))
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section("Reason") {
                    Picker("Reason", selection: $category) {
                        ForEach(TonightStarOverrideCategory.allCases, id: \.self) { cat in
                            Text(cat.shortLabel).tag(cat)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                    if category == .custom {
                        TextField("Custom line", text: $customText)
                    }
                }
            }
            .textCase(nil)
            .scrollContentBackground(.hidden)
            .background(Theme.Palette.background)
            .navigationTitle("Tonight's Star")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.Palette.primaryText)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let memberId else { return }
                        onSave(memberId, category, category == .custom ? trimmedCustomText : nil)
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
        .tint(Theme.Palette.accent)
    }

    private var trimmedCustomText: String {
        customText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        memberId != nil && (category != .custom || !trimmedCustomText.isEmpty)
    }
}





struct AwardsCard: View {
    let season: Season
    let awards: [SeasonAward]
    let currentUserId: UUID?
    let isHost: Bool
    let currentUserOptedIn: Bool
    /// V0.53 — the current user's shareable stat card, or `nil` when
    /// they have no season record. When present, a share action is
    /// offered on the card.
    let statCard: SeasonStatCard?
    let onToggleDrowningOptIn: (Bool) -> Void

    /// V0.53 — the rendered stat card PNG, produced lazily on first
    /// share. `ImageRenderer` is not exercised by the parse-only gate,
    /// so this is a manual-pass surface on an Xcode host.
    @State private var shareImage: UIImage?

    /// D2 — reduced motion turns the rows' entrance off entirely:
    /// the rows are simply there, no fade, no stagger.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Stable display order: phoenix, veteran, whale, drowning,
    /// ironMann, comebackKid, goodSport. `AwardType.CaseIterable`
    /// defines the order; we sort by it.
    private var sortedAwards: [SeasonAward] {
        awards.sorted { lhs, rhs in
            let lhsIdx = AwardType.allCases.firstIndex(of: lhs.awardType) ?? 0
            let rhsIdx = AwardType.allCases.firstIndex(of: rhs.awardType) ?? 0
            return lhsIdx < rhsIdx
        }
    }

    var body: some View {
        // v1.2.4 S4.6 — the card's rhythm. Groups sit `cardGroupGap`
        // apart (the card's own inset token, `cardInset`, was being
        // used as a gap and made them 20 apart), the header's two
        // lines sit `cardLineGap` apart, and the four ad-hoc 4pt
        // bumps are gone: the stack's spacing owns the rhythm now.
        VStack(alignment: .leading, spacing: Theme.Layout.cardGroupGap) {
            VStack(alignment: .leading, spacing: Theme.Layout.cardLineGap) {
                Text("Season \(season.ordinal) is closed")
                    .font(Theme.Typography.title.weight(.semibold))
                    .foregroundStyle(Theme.Palette.primaryText)
                if !season.subtitle.isEmpty {
                    Text(season.subtitle)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                }
            }

            // D2 — the awards list. The container is rendered even
            // while there is nothing to show, so it is already in the
            // hierarchy when the awards land: its `.animation(value:)`
            // then turns the rows' insertion into a fade instead of a
            // pop. Each row carries its own delay (see
            // `StaggeredAwardRow`), so the rows still cascade in —
            // declaratively, with no "has this row appeared" flag.
            VStack(spacing: 0) {
                if sortedAwards.isEmpty {
                    Text("Awards haven't been declared yet.")
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Palette.secondaryText)
                }
                ForEach(Array(sortedAwards.enumerated()), id: \.element.id) { idx, award in
                    awardView(for: award, at: idx)
                    if idx != sortedAwards.count - 1 {
                        Divider()
                            .overlay(Theme.Palette.hairline)
                            // Start the hairline under the row
                            // text, past the icon column, so the
                            // award names and the rule share a
                            // left edge.
                            .padding(.leading, Theme.Layout.rowIconWidth + Theme.Layout.cardInset)
                    }
                }
            }
            .animation(reduceMotion ? nil : Theme.Motion.fade, value: sortedAwards)

            // V0.53 — share the member's own stat card. The card is
            // generated on the member's device and shared through the
            // system share sheet; the app never broadcasts it.
            if let statCard {
                let cardImage = renderImage(for: statCard)
                ShareLink(
                    item: ShareableImage(image: cardImage),
                    preview: SharePreview(
                        "\(statCard.memberName), Season \(statCard.seasonOrdinal)",
                        image: Image(uiImage: cardImage)
                    )
                ) {
                    Label("Share my season card", systemImage: "square.and.arrow.up")
                        .font(Theme.Typography.body.weight(.semibold))
                        .foregroundStyle(Theme.Palette.accent)
                }
            }

            if let endedAt = season.endedAt {
                Text("Closed \(endedAt, format: .relative(presentation: .named))")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // NYE — the awards are the page, not a card on it.
    }

    /// Renders the stat card to a PNG via `ImageRenderer`. Cached in
    /// `shareImage` so repeated shares don't re-render.
    private func renderImage(for card: SeasonStatCard) -> UIImage {
        if let shareImage { return shareImage }
        let renderer = ImageRenderer(
            content: SeasonStatCardView(card: card)
        )
        renderer.scale = 2.0
        let image = renderer.uiImage ?? UIImage()
        shareImage = image
        return image
    }

    /// D2 — one award row. The row's *content* says how it enters
    /// (a fade from 6pt below — the same subtle distance the old
    /// stagger used: no scale, no spring); the wrapper says *when*
    /// (one delay per row). The delay lives in the row's transaction
    /// instead of in a timer the view owns, so nothing about the
    /// entrance is stored.
    private func awardView(for award: SeasonAward, at idx: Int) -> some View {
        StaggeredAwardRow(index: idx, reduceMotion: reduceMotion) {
            if award.awardType == .drowning {
                DrowningBadge(
                    award: award,
                    isRecipient: award.recipientUserId == currentUserId,
                    isOptedIn: currentUserOptedIn,
                    onToggleOptIn: onToggleDrowningOptIn
                )
            } else {
                AwardRow(award: award)
            }
        }
    }
}



struct StaggeredAwardRow<Content: View>: View {
    let index: Int
    let reduceMotion: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        Group {
            content()
                .transition(.opacity.combined(with: .offset(y: 6)))
        }
        .transaction { transaction in
            if reduceMotion {
                transaction.animation = nil
            } else {
                transaction.animation = Theme.Motion.fade.delay(Double(index) * 0.05)
            }
        }
    }
}



struct AwardRow: View {
    let award: SeasonAward

    var body: some View {
        HStack(spacing: Theme.Layout.cardInset) {
            Image(systemName: symbol)
                .font(Theme.Typography.body)
                .foregroundStyle(award.awardType.isPrivate
                    ? Theme.Palette.secondaryText
                    : Theme.Palette.accent)
                .frame(width: Theme.Layout.rowIconWidth)
            VStack(alignment: .leading, spacing: Theme.Layout.cardLineGap) {
                HStack(spacing: Theme.Layout.cardLineGap) {
                    Text(award.recipientDisplayName)
                        .font(Theme.Typography.body.weight(.semibold))
                        .foregroundStyle(Theme.Palette.primaryText)
                    Text("·")
                        .foregroundStyle(Theme.Palette.tertiaryText)
                    Text(award.awardType.displayName)
                        .font(Theme.Typography.caption.weight(.semibold))
                        .foregroundStyle(award.awardType.isPrivate
                            ? Theme.Palette.secondaryText
                            : Theme.Palette.accent)
                }
                if let caption = award.caption, !caption.isEmpty {
                    Text(caption)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                }
            }
            Spacer()
        }
        // v1.2.4 S4.6 — the award row takes the page's row inset
        // (`roomRowInset`), the same as every other list row.
        .padding(.vertical, Theme.Layout.roomRowInset)
    }

    private var symbol: String {
        switch award.awardType {
        case .phoenix:     return "flame.fill"
        case .veteran:     return "checkmark.seal.fill"
        case .whale:       return "circle.hexagongrid.fill"
        case .drowning:    return "drop.fill"
        case .ironMann:    return "figure.run"
        case .comebackKid: return "arrow.uturn.up.circle.fill"
        case .goodSport:   return "hand.thumbsup.fill"
        case .tonightStar: return "star.fill"
        }
    }
}

