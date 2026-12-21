//
//  InviteSheet.swift
//  GamesRoom
//
//  NYE vitality — the invite path, as one sheet.
//
//  An open chair is an invitation; a code is how it travels. The sheet
//  answers one question — "who can I ask?" — with two lanes that share
//  one chrome:
//
//    1. Send a code      any member can mint one (quota-limited).
//    2. Ask someone      a person from your other rooms; the code only
//                        works for them (the invite-chain bridge).
//
//  The code is the entry: whoever redeems it is in, and the host's say
//  is silent curation (remove from the people list). The sheet says so
//  in one line so nobody waits for an approval that never comes.
//

import SwiftUI

struct InviteSheet: View {
    let room: Room
    /// Seats taken / total, from the night on screen. `nil` when no
    /// night is set — the sheet then talks about the room, not a seat.
    let taken: Int?
    let total: Int

    @EnvironmentObject private var roomService: RoomService
    @EnvironmentObject private var authService: AuthService
    @Environment(\.dismiss) private var dismiss

    @State private var code: InviteCodePhase = .idle
    /// `nil` = the whole-room code; a user id = a code scoped to that
    /// person from the caller's other rooms.
    @State private var scopedTo: UUID?
    @State private var scopedName: String?
    @State private var errorMessage: String?
    @State private var showQR = false

    private var quota: Int { room.memberInviteQuota }
    /// Codes the member has left (unredeemed ones they minted). nil
    /// until the server answers, or on failure — never a guess.
    @State private var quotaLeft: Int?

    /// People the caller shares another room with — the invite-chain
    /// bridge. Deduped; never the caller.
    private var people: [(id: UUID, name: String, room: String)] {
        guard let me = authService.currentUser?.id else { return [] }
        var seen = Set<UUID>()
        var out: [(UUID, String, String)] = []
        for other in roomService.rooms where other.id != room.id {
            for m in roomService.cachedMembers(roomId: other.id) where m.userId != me {
                if seen.insert(m.userId).inserted {
                    out.append((m.userId, m.displayName, other.name))
                }
            }
        }
        return out
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header

                    codeLane
                    if !people.isEmpty { peopleLane }
                }
                // NYE — full width from the first frame. Without this
                // the column is only as wide as its widest line while
                // the code loads, then stretches when Share/Copy land:
                // the opening morph Nathan saw.
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Theme.Layout.edgePadding)
                .padding(.top, 4)
                .padding(.bottom, 28)
            }
            .scrollIndicators(.hidden)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .sheet(isPresented: $showQR) {
                if let c = code.code {
                    InviteQRSheet(code: c, roomName: room.name)
                }
            }
            .background(Theme.Palette.background)
            .navigationTitle("Invite")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Theme.Palette.labelText)
                }
            }
        }
        .task { await mintIfNeeded() }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let taken {
                let open = max(0, total - taken)
                Text(open > 0
                     ? "\(taken) of \(total) in · \(open) \(open == 1 ? "seat" : "seats") open"
                     : "\(taken) of \(total) in · full")
                    .font(Theme.Typography.caption.weight(.semibold))
                    .foregroundStyle(Theme.Palette.gold)
            }
            Text(room.name)
                .font(SerifDisplay.font(26, weight: 560))
                .foregroundStyle(Theme.Palette.primaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
        .padding(.bottom, 18)
    }

    // MARK: - Lane 1: a code to share

    private var codeLane: some View {
        VStack(alignment: .leading, spacing: 0) {
            laneTitle("Send a code", sub: quotaLine)

            // NYE — the block has its final size from the first frame,
            // so nothing reflows when the code lands; it fades in.
            ZStack {
            if let c = code.code {
              VStack(spacing: 10) {
                if let scopedName {
                    Text("This code only works for \(scopedName).")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 2)
                }
                Text(c)
                    .font(Theme.Typography.monoSemiboldTitle)
                    .tracking(4)
                    .foregroundStyle(Theme.Palette.goldHi)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .accessibilityIdentifier("invite-code")

                HStack(spacing: 10) {
                    ShareLink(item: InviteLink.webURL(code: c),
                              subject: Text("Join \(room.name)"),
                              message: Text(InviteLink.message(code: c, roomName: room.name))) {
                        Text("Share")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GhostButtonStyle())
                    .accessibilityIdentifier("invite-share-code")
                    Button {
                        UIPasteboard.general.string = c
                    } label: {
                        Text("Copy")
                    }
                    .buttonStyle(GhostButtonStyle())
                    .accessibilityIdentifier("invite-copy-code")
                }
                // NYE — at the party, hold the phone up instead.
                Button { showQR = true } label: {
                    Text("Show a QR code")
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Palette.labelText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("invite-show-qr")
              }
              } else if let msg = errorMessage ?? code.errorMessage {
                Text(msg)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(.red.opacity(0.85))
                    .padding(.vertical, 8)
            } else {
                HStack(spacing: 8) {
                    ProgressView().tint(Theme.Palette.secondaryText)
                    Text("Making a code…")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                }
                .padding(.vertical, 10)
            }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 196)
            .animation(.easeOut(duration: 0.22), value: code)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 16)
        .overlay(alignment: .top) { hairline }
        .overlay(alignment: .bottom) { hairline }
    }

    private var quotaLine: String {
        if quota <= 0 { return "The host has turned invites off for members." }
        guard let left = quotaLeft else { return " " }
        if left <= 0 { return "No codes left. Ask the host to invite more." }
        return "\(left) of \(quota) \(quota == 1 ? "code" : "codes") left."
    }

    // MARK: - Lane 2: someone from your other rooms

    private var peopleLane: some View {
        VStack(alignment: .leading, spacing: 0) {
            laneTitle("Ask someone you know",
                      sub: "The code only works for them.")

            VStack(spacing: 0) {
                ForEach(people, id: \.id) { person in
                    Button {
                        Task { await ask(person) }
                    } label: {
                        HStack(spacing: 12) {
                            Text(initials(person.name))
                                .font(Theme.Typography.caption.weight(.semibold))
                                .foregroundStyle(Theme.Palette.accent)
                                .frame(width: 34, height: 34)
                                .background(Circle().fill(Theme.Palette.accent.opacity(0.18)))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(person.name)
                                    .font(Theme.Typography.body)
                                    .foregroundStyle(Theme.Palette.primaryText)
                                Text("In \(person.room)")
                                    .font(Theme.Typography.caption)
                                    .foregroundStyle(Theme.Palette.secondaryText)
                            }
                            Spacer(minLength: 8)
                            if scopedTo == person.id, code.code != nil {
                                Image(systemName: "checkmark")
                                    .font(Theme.Typography.caption.weight(.semibold))
                                    .foregroundStyle(Theme.Palette.accent)
                            }
                        }
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("invite-person-\(person.name)")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 16)
        .overlay(alignment: .bottom) { hairline }
    }

    // MARK: - Pieces

    private func laneTitle(_ title: String, sub: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(Theme.Typography.body.weight(.semibold))
                .foregroundStyle(Theme.Palette.primaryText)
            Text(sub)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
        .padding(.bottom, 12)
    }

    private var hairline: some View {
        Rectangle()
            .fill(Theme.Palette.hairline)
            .frame(height: 0.5)
    }

    private func initials(_ name: String) -> String {
        let parts = name.split(separator: " ")
        return parts.prefix(2).compactMap { $0.first.map(String.init) }.joined().uppercased()
    }

    // MARK: - Actions

    private func mintIfNeeded() async {
        guard code.code == nil, !code.isMinting else { return }
        code = .minting
        quotaLeft = await roomService.inviteQuotaLeft(roomId: room.id)
        do {
            let c = try await roomService.generateInviteCode(roomId: room.id, inviteeUserId: nil)
            code = .ready(c)
            if let left = quotaLeft, left > 0 { quotaLeft = left - 1 }
        } catch {
            // The server refuses when the quota is spent.
            code = .failed("No codes left this season. Ask the host to invite more.")
        }
    }

    private func ask(_ person: (id: UUID, name: String, room: String)) async {
        code = .minting
        errorMessage = nil
        do {
            let fresh = try await roomService.generateInviteCode(roomId: room.id, inviteeUserId: person.id)
            scopedTo = person.id
            scopedName = person.name
            code = .ready(fresh)
            Haptics.success()
        } catch {
            code = .failed(InviteCodePhase.failureMessage)
            errorMessage = "Couldn't make a code for \(person.name). Try again."
        }
    }
}

/// A quiet brass-outline button, the invite sheet's secondary action.
struct GhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.Typography.body.weight(.semibold))
            .foregroundStyle(Theme.Palette.goldHi)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.Palette.accent.opacity(0.10))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Theme.Palette.gold.opacity(0.5), lineWidth: 0.5)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}
