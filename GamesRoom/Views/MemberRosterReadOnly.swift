//
//  MemberRosterReadOnly.swift
//  GamesRoom
//
//  The roster + invite block (lifted out of RoomDetailView).
//

import SwiftUI

struct MemberRosterReadOnly: View {
    let room: Room
    /// NYE — the Members sheet already lists people with their role
    /// menu, so it asks for the invite block alone and hides the
    /// second copy of the roster.
    var showsRoster: Bool = true
    /// The cached roster for this room (host first, then
    /// alphabetical per `get_room_members`). Falls back to "Loading…"
    /// when the cache is empty — `RoomDetailView.refresh()` is
    /// responsible for populating the cache on first appear.
    @EnvironmentObject private var roomService: RoomService
    @EnvironmentObject private var authService: AuthService

    /// V0.55 — the freshly-minted invite code.
    @Binding var inviteCode: String?
    /// V0.55 — the invitee picked for a tier-3 scoped code. `nil`
    /// until the member picks a co-member from their other rooms.
    @State private var inviteeUserId: UUID?
    /// V0.55 — transient error surface for the invite actions.
    @State private var inviteError: String?
    @State private var showInviteError: Bool = false
    /// V0.76 — the caller's invite rewards (friends joined + points
    /// earned). Loaded on appear; drives the reward banner.
    @State private var inviteRewards: InviteRewards?
    /// V0.76 — true once the reward banner has fired its success
    /// haptic, so the "paid off" moment lands exactly once.
    @State private var rewardHapticFired = false
    /// NYE — the code whose QR is on screen, if any.
    @State private var qrCode: String?

    private var isHost: Bool {
        guard let uid = authService.currentUser?.id else { return false }
        return room.userRole == .host || room.createdBy == uid
    }

    var body: some View {
        // NYE — nothing at all when there is nothing to say: an empty
        // VStack in a Form renders as a grey box.
        if hasInviteContent || showsRoster {
        VStack(alignment: .leading, spacing: 0) {
            if hasInviteContent {
                inviteSection
                Divider().overlay(Theme.Palette.hairline)
            }
            let members = showsRoster ? roomService.cachedMembers(roomId: room.id) : []
            if !showsRoster {
                EmptyView()
            } else if members.isEmpty {
                Text("No members yet. Share your join code to get the table set.")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.secondaryText)
                    .padding(.vertical, Theme.Layout.roomRowInset)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(members.enumerated()), id: \.element.id) { idx, member in
                        memberRow(member)
                        if idx != members.count - 1 {
                            Divider().overlay(Theme.Palette.hairline)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .alert("Invite failed", isPresented: $showInviteError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(inviteError ?? "")
        }
        .task {
            // V0.76 — load the caller's invite rewards so the banner
            // can show when a friend's join has paid off. Best-effort;
            // a failure just leaves the banner hidden.
            if let rewards = try? await roomService.fetchMyInviteRewards(roomId: room.id) {
                inviteRewards = rewards
            }
        }
        .sheet(item: Binding(
            get: { qrCode.map(QRPayload.init) },
            set: { qrCode = $0?.code }
        )) { payload in
            InviteQRSheet(code: payload.code, roomName: room.name)
        }
        }

    }

    /// Whether anything sits above the roster: a reward, a minted
    /// code, the host's tier-2 queue or the member's tier-3 field.
    private var hasInviteContent: Bool {
        if let rewards = inviteRewards, rewards.friendsJoined > 0 { return true }
        if inviteCode != nil { return true }
        if isHost {
            return roomService.cachedMembers(roomId: room.id).contains { $0.inviteTier == 2 }
        }
        return !otherRoomMembers().isEmpty
    }

    /// V0.55 — the invite affordance on the roster. The mint itself
    /// is the Members header plus (v1.2.1). Host sees the tier-2
    /// approval queue (one-tap remove); member sees a tier-3
    /// invitee-scoped code field.
    @ViewBuilder
    private var inviteSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            // V0.76 — reward banner. Shows when a friend has joined
            // via the caller's code and the +50 has landed. The
            // success haptic fires once (rewardHapticFired) so the
            // "paid off" moment is felt, not just seen.
            if let rewards = inviteRewards, rewards.friendsJoined > 0 {
                rewardBanner(rewards)
                    .onAppear {
                        if !rewardHapticFired {
                            Haptics.success()
                            rewardHapticFired = true
                        }
                    }
            }

            if let code = inviteCode {
                HStack(spacing: Theme.Layout.gutter) {
                    Text(code)
                        .font(Theme.Typography.monoSemibold)
                        .foregroundStyle(Theme.Palette.accent)
                    Spacer()
                    // V0.76 — native share sheet with a prefilled
                    // message, so inviting is one tap (not copy-paste).
                    ShareLink(
                        item: InviteLink.webURL(code: code),
                        subject: Text("Join \(room.name)"),
                        message: Text(InviteLink.message(code: code, roomName: room.name))
                    ) {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundStyle(Theme.Palette.accent)
                    }
                    .accessibilityLabel(Text("Share invite code"))
                    // NYE — the in-person invite.
                    Button {
                        qrCode = code
                    } label: {
                        Image(systemName: "qrcode")
                            .foregroundStyle(Theme.Palette.accent)
                    }
                    .accessibilityLabel(Text("Show invite QR code"))
                    Button {
                        UIPasteboard.general.string = code
                        Haptics.light()
                    } label: {
                        // S3.6 — this button copies, so it wears the
                        // copy mark. It used to wear a plus circle,
                        // which read as "mint another code".
                        Image(systemName: "doc.on.doc")
                            .foregroundStyle(Theme.Palette.accent)
                    }
                    .accessibilityLabel(Text("Copy invite code"))
                }
                .padding(.vertical, 12)
            }

            if isHost {
                tierTwoApprovalQueue
            } else {
                tierThreeInviteField
            }
        }
    }

    /// V0.76 — the reward banner. A compact, celebratory card that
    /// shows how many friends joined via the caller's codes and the
    /// points earned. Uses the accent palette so it reads as a win,
    /// not a system notice.
    private func rewardBanner(_ rewards: InviteRewards) -> some View {
        HStack(spacing: Theme.Layout.gutter) {
            Image(systemName: Theme.Icon.person2Fill)
                .foregroundStyle(Theme.Palette.accent)
            VStack(alignment: .leading, spacing: Theme.Layout.cardLineGap) {
                Text("Your invite paid off")
                    .font(Theme.Typography.body.weight(.semibold))
                    .foregroundStyle(Theme.Palette.primaryText)
                Text(rewards.friendsJoined == 1
                     ? "1 friend joined, +\(rewards.totalReward) pts"
                     : "\(rewards.friendsJoined) friends joined, +\(rewards.totalReward) pts")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.secondaryText)
            }
            Spacer()
        }
        .padding(.vertical, 12)
    }

    /// V0.55 — host tier-2 approval queue. Lists recent tier-2
    /// joins (from the roster where `inviteTier == 2`), each with a
    /// one-tap remove. Tier-2 joins are live immediately; this is the
    /// host's gate.
    @ViewBuilder
    private var tierTwoApprovalQueue: some View {
        let tierTwo = roomService.cachedMembers(roomId: room.id)
            .filter { $0.inviteTier == 2 }
        if !tierTwo.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text("Pending invites")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Palette.secondaryText)
                ForEach(tierTwo) { member in
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(member.displayName)
                                .font(Theme.Typography.body)
                                .foregroundStyle(Theme.Palette.primaryText)
                            // V0.107 — "via Alex" under the name, so
                            // the host can place a newcomer before
                            // they say anything (spec §2, A6). The
                            // same grey as the briefing caption, and
                            // gone with the room switch (A7). nil
                            // when nobody brought them.
                            if let via = BroughtBy.viaLabel(
                                anchorName: roomService.anchorName(for: member, roomId: room.id),
                                enabled: roomService.cachedShowBroughtBy(roomId: room.id)
                            ) {
                                Text(via)
                                    .font(Theme.Typography.caption)
                                    .foregroundStyle(Theme.Palette.secondaryText)
                            }
                        }
                        Spacer()
                        Button {
                            Task {
                                do {
                                    try await roomService.approveTierTwoJoin(roomId: room.id, userId: member.userId, remove: true)
                                } catch {
                                    inviteError = error.localizedDescription
                                    showInviteError = true
                                }
                            }
                        } label: {
                            Text("Remove")
                                .font(Theme.Typography.caption.weight(.semibold))
                                .foregroundStyle(Theme.Palette.labelText)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 6)
                }
            }
            .padding(.vertical, 12)
        }
    }

    /// V0.55 — member tier-3 invitee-scoped code field. Picks a
    /// co-member from the caller's other rooms and scopes the code to
    /// that invitee. The invitee must be a member of one of the
    /// caller's other rooms (the invite-chain bridge).
    @ViewBuilder
    private var tierThreeInviteField: some View {
        let candidates = otherRoomMembers()
        if !candidates.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Layout.cardInset) {
                Text("Send a code to someone in your other rooms")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.secondaryText)
                Menu {
                    ForEach(candidates) { member in
                        Button(member.displayName) {
                            inviteeUserId = member.userId
                        }
                    }
                } label: {
                    HStack {
                        Text(inviteeName ?? "Choose a friend")
                            .font(Theme.Typography.body)
                            .foregroundStyle(inviteeUserId == nil ? Theme.Palette.secondaryText : Theme.Palette.primaryText)
                        Spacer()
                        Image(systemName: Theme.Icon.chevronDown)
                            .accessibilityHidden(true)
                            .font(Theme.Typography.footnote)
                            .foregroundStyle(Theme.Palette.tertiaryText)
                    }
                    .padding(.vertical, 12)
                }
                if let inviteeUserId {
                    Button {
                        Task {
                            do {
                                inviteCode = try await roomService.generateInviteCode(roomId: room.id, inviteeUserId: inviteeUserId)
                            } catch {
                                inviteError = error.localizedDescription
                                showInviteError = true
                            }
                        }
                    } label: {
                        Text("Generate scoped code")
                            .font(Theme.Typography.body.weight(.semibold))
                            .foregroundStyle(Theme.Palette.background)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Theme.Palette.accent)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Layout.buttonRadius))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    /// V0.55 — co-members of the caller's OTHER rooms (the invite-chain
    /// bridge). Deduped by user id; excludes the caller and members
    /// already in this room.
    private func otherRoomMembers() -> [Member] {
        guard let me = authService.currentUser?.id else { return [] }
        var seen = Set<UUID>()
        var result: [Member] = []
        for otherRoom in roomService.rooms where otherRoom.id != room.id {
            for member in roomService.cachedMembers(roomId: otherRoom.id) {
                guard member.userId != me, seen.insert(member.userId).inserted else { continue }
                result.append(member)
            }
        }
        return result
    }

    private var inviteeName: String? {
        guard let inviteeUserId else { return nil }
        return otherRoomMembers().first(where: { $0.userId == inviteeUserId })?.displayName
    }

    private func memberRow(_ member: Member) -> some View {
        HStack(spacing: Theme.Layout.cardInset) {
            // Avatar placeholder — the V0.8 brief deliberately
            // surfaces a monogram (initials) rather than a photo so
            // the roster renders without a media dependency.
            Circle()
                .fill(Theme.Palette.accent.opacity(0.18))
                .frame(width: Theme.Layout.rowIconWidth, height: Theme.Layout.rowIconWidth)
                .overlay(
                    Text(initials(for: member.displayName))
                        .font(Theme.Typography.caption.weight(.semibold))
                        .foregroundStyle(Theme.Palette.accent)
                )
            VStack(alignment: .leading, spacing: Theme.Layout.cardLineGap) {
                Text(member.displayName)
                    .font(Theme.Typography.body.weight(.semibold))
                    .foregroundStyle(Theme.Palette.primaryText)
                // The host is the one role worth a line; "Member" on
                // every other row said nothing.
                if member.role == .host {
                    Text("Host")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                }
            }
            Spacer(minLength: 8)
        }
        .padding(.vertical, Theme.Layout.roomRowInset)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("\(member.displayName), \(member.role == .host ? "host" : "member")"))
    }

    private func initials(for name: String) -> String {
        let parts = name.split(separator: " ").prefix(2)
        return parts.compactMap { $0.first.map(String.init) }.joined().uppercased()
    }
}



struct QRPayload: Identifiable {
    let code: String
    var id: String { code }
}

