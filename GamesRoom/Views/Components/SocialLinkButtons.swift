//
//  SocialLinkButtons.swift
//  GamesRoom
//
//  NYE — a person's links as quiet capsules: "X @sam", "in/sam",
//  "sam.co". Tap one and it opens. Nothing renders for a link that
//  is blank. Shared by the seat popover on the room page and the
//  member card in Seats & people.
//

import SwiftUI

struct SocialLinkButtons: View {
    let links: SocialLinks

    @Environment(\.openURL) private var openURL

    var body: some View {
        if !links.isEmpty {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { chips }
                VStack(alignment: .leading, spacing: 8) { chips }
            }
        }
    }

    @ViewBuilder
    private var chips: some View {
        ForEach(links.entries, id: \.network) { entry in
            Button {
                if let url = entry.network.url(from: entry.value) {
                    openURL(url)
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: entry.network.symbol)
                        .font(Theme.Typography.footnote.weight(.semibold))
                    Text(entry.network.display(entry.value) ?? entry.network.title)
                        .font(Theme.Typography.footnote.weight(.semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(Theme.Palette.goldHi)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(Theme.Palette.accent.opacity(0.12)))
                .overlay(Capsule().stroke(Theme.Palette.goldLine, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("\(entry.network.title): \(entry.network.display(entry.value) ?? "")"))
            .accessibilityIdentifier("social-\(entry.network.rawValue)")
        }
    }
}

/// The card that opens from a seat or a roster row: who they are,
/// how they got here, and where to find them.
struct MemberProfileSheet: View {
    let member: Member
    /// "Brought by Sam" when someone invited them.
    var broughtBy: String? = nil

    @Environment(\.dismiss) private var dismiss

    private var initial: String {
        member.displayName.split(separator: " ").first.map(String.init) ?? member.displayName
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Text(String(initial.prefix(1)).uppercased())
                    .font(Theme.Typography.display)
                    .foregroundStyle(Theme.Palette.gold)
                    .frame(width: 84, height: 84)
                    .background(Circle().fill(Theme.Palette.accent.opacity(0.14)))
                    .overlay(Circle().stroke(Theme.Palette.goldLine, lineWidth: 1))
                    .padding(.top, 36)

                Text(member.displayName)
                    .font(Theme.Typography.display)
                    .foregroundStyle(Theme.Palette.primaryText)
                    .padding(.top, 14)

                Text(roleLine)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.secondaryText)
                    .padding(.top, 2)

                VStack(spacing: 10) {
                    SocialLinkButtons(links: member.links)
                }
                .padding(.top, 22)

                if member.links.isEmpty {
                    Text("No links yet. Ask them.")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                        .padding(.top, 8)
                }

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, Theme.Layout.edgePadding)
            .padding(.bottom, 20)
            .background(
                ZStack(alignment: .top) {
                    Theme.Palette.ink
                    RadialGradient(colors: [Theme.Palette.gold.opacity(0.10), .clear],
                                   center: .top, startRadius: 0, endRadius: 320)
                }
                .ignoresSafeArea()
            )
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Theme.Palette.primaryText)
                }
            }
        }
        .tint(Theme.Palette.accent)
        .presentationDetents([.medium, .large])
    }

    private var roleLine: String {
        let role = member.role == .host ? "Host" : "Member"
        if let broughtBy { return "\(role) · brought by \(broughtBy)" }
        return role
    }
}
