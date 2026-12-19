//
//  JoinRoomSheet.swift
//  GamesRoom
//
//  NYE redesign. Joining is one motion: the code arrives filled (from
//  an invite link) or is pasted or typed, and the sixth character
//  joins. No form, no Join button to hunt for — six large slots, the
//  code in them, and the room opens.
//
//  Redemption goes through `RoomService.redeemJoinCode(code:)`
//  (idempotent server-side: re-joining a room you are in succeeds).
//

import SwiftUI

struct JoinRoomSheet: View {

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var roomService: RoomService

    /// A code from an invite link. Present = join straight away.
    var initialCode: String? = nil
    /// Called with the joined room's id so the parent opens it.
    var onJoined: ((UUID) -> Void)?

    @State private var code: String = ""
    @State private var isRedeeming = false
    @State private var errorMessage: String?
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: Theme.Layout.cardGroupGap * 2) {
                VStack(spacing: Theme.Layout.cardLineGap * 2) {
                    Text(isRedeeming ? "Opening the room…" : "Your invite code")
                        .font(Theme.Typography.title)
                        .foregroundStyle(Theme.Palette.primaryText)
                    Text("Six characters from the person who invited you.")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, Theme.Layout.cardGroupGap * 2)

                slots
                    .onTapGesture { focused = true }

                if let errorMessage {
                    Text(errorMessage)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.scoreDown)
                        .multilineTextAlignment(.center)
                        .transition(.opacity)
                }

                PasteButton(payloadType: String.self) { strings in
                    guard let pasted = strings.first.flatMap(InviteLink.code(in:)) else {
                        errorMessage = "That paste has no six-character code in it."
                        return
                    }
                    code = pasted
                }
                .labelStyle(.titleAndIcon)
                .buttonBorderShape(.capsule)
                .tint(Theme.Palette.accent)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, Theme.Layout.edgePadding)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
            .background(Theme.Palette.background.ignoresSafeArea())
            .navigationTitle("Join a room")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.Palette.primaryText)
                }
            }
        }
        .tint(Theme.Palette.accent)
        .onAppear {
            if let initialCode, let normalised = InviteLink.normalise(initialCode) {
                code = normalised
            } else {
                focused = true
            }
        }
        .onChange(of: code) { _, newValue in
            let cleaned = String(newValue.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.prefix(6))
            if cleaned != newValue { code = cleaned; return }
            if cleaned.count < 6 { errorMessage = nil }
            if cleaned.count == 6 { Task { await redeem(cleaned) } }
        }
    }

    // MARK: - Six slots over one hidden field

    private var slots: some View {
        let chars = Array(code)
        return ZStack {
            TextField("", text: $code)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled(true)
                .keyboardType(.asciiCapable)
                .textContentType(.oneTimeCode)
                .focused($focused)
                .foregroundStyle(.clear)
                .tint(.clear)
                .accessibilityLabel(Text("Join code"))
                .accessibilityIdentifier("join-code-field")
            HStack(spacing: 8) {
                ForEach(0..<6, id: \.self) { index in
                    let filled = index < chars.count
                    let isCursor = focused && index == chars.count
                    Text(filled ? String(chars[index]) : "")
                        .font(Theme.Typography.titleMono)
                        .foregroundStyle(Theme.Palette.primaryText)
                        .frame(maxWidth: .infinity)
                        .frame(height: 58)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.Layout.cardRadius)
                                .fill(Theme.Palette.surface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.Layout.cardRadius)
                                .stroke(isCursor || filled ? Theme.Palette.accent : Theme.Palette.hairline,
                                        lineWidth: isCursor ? 1.5 : 0.5)
                        )
                        .animation(.snappy(duration: 0.15), value: filled)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .opacity(isRedeeming ? 0.5 : 1)
    }

    // MARK: - Redeem

    private func redeem(_ resolved: String) async {
        guard !isRedeeming else { return }
        isRedeeming = true
        errorMessage = nil
        defer { isRedeeming = false }
        do {
            let redeemed = try await roomService.redeemJoinCode(code: resolved)
            Haptics.success()
            dismiss()
            // The sheet closes first; a push while it is still on
            // screen is swallowed by the dismissal.
            try? await Task.sleep(nanoseconds: 400_000_000)
            onJoined?(redeemed.roomId)
        } catch {
            Haptics.light()
            let text = (error as NSError).localizedDescription.lowercased()
            if text.contains("not found") || text.contains("redeemed") {
                errorMessage = "That code has been used or doesn't exist. Ask for a fresh invite."
            } else {
                errorMessage = "Couldn't join right now. Check your connection and try again."
            }
            code = ""
            focused = true
        }
    }
}
