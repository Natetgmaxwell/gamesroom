//
//  WithdrawChipsSheet.swift
//  GamesRoom
//
//  Track P0.5 — virtual-only Casino withdraw sheet.
//
//  Member-facing surface for entering a chip withdrawal amount.
//  Loads the member's current `points_balance` via
//  `CasinoService.loadWithdrawalBalance(eventId:userId:)` and
//  pins the slider/stepper to that bound so the host never sees
//  an "insufficient balance" rejection for a value the slider
//  couldn't have produced.
//
//  Save calls `CasinoService.withdraw(eventId:roomId:amount:)`,
//  which routes through the existing migration 025 RPC
//  (`withdraw_casino_chips`). On success the sheet dismisses;
//  the parent view's refresh cycle reads the new balance + the
//  upcoming settle flow.
//
//  Why a stepper instead of a slider
//  ---------------------------------
//  Slider UX gets weird at table-distance touch targets. A stepper
//  in 10-pt increments (matching `withdraw_default`) keeps the
//  intent obvious and gives the member a clear "10 / 20 / 30…"
//  rhythm. The slider vs. stepper decision was an open question
//  in the V0.7.1 brief — the stepper is the explicit choice for
//  the P0.5 virtual-only path.
//

import SwiftUI

struct WithdrawChipsSheet: View {

    let eventId: UUID
    let roomId: UUID
    /// v1.1 — the member's room balance from the leaderboard cache.
    /// When present the sheet opens on it and refreshes quietly.
    var cachedBalance: Int? = nil
    var onDone: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var casinoService: CasinoService
    @EnvironmentObject private var authService: AuthService

    @State private var balance: Int = 0
    @State private var amount: Int = 10
    @State private var isLoadingBalance: Bool = true
    @State private var isSaving: Bool = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: Theme.Layout.cardGroupGap * 1.5) {
                if isLoadingBalance {
                    ProgressView()
                        .tint(Theme.Palette.accent)
                        .padding(.top, Theme.Layout.cardGroupGap * 2)
                } else {
                    // The one number that matters, large.
                    VStack(spacing: Theme.Layout.cardLineGap) {
                        Text("\(amount)")
                            .font(.system(size: 56, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Theme.Palette.primaryText)
                            .contentTransition(.numericText(value: Double(amount)))
                            .accessibilityLabel(Text("\(amount) points"))
                        Text("pts of chips to the table · \(balance) available")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Palette.secondaryText)
                    }
                    .padding(.top, Theme.Layout.cardGroupGap)

                    // NYE — one tap, not fifteen. The presets are the
                    // amounts people actually take; Adjust is still there.
                    HStack(spacing: 8) {
                        ForEach(presets, id: \.self) { preset in
                            Button {
                                withAnimation(.snappy) { amount = preset }
                                Haptics.light()
                            } label: {
                                Text(preset == (balance / 10) * 10 ? "All" : "\(preset)")
                                    .font(Theme.Typography.body.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .foregroundStyle(amount == preset ? Theme.Palette.background : Theme.Palette.primaryText)
                                    .background(
                                        Capsule().fill(amount == preset ? Theme.Palette.accent : Theme.Palette.surface)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Stepper("Adjust", value: $amount, in: 10...max(10, balance), step: 10)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)

                    Text("When you're done, scan what's in front of you. Wins are added, losses come off.")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.tertiaryText)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.scoreDown)
                        .multilineTextAlignment(.center)
                }

                Spacer(minLength: 0)

                Button {
                    Task { await save() }
                } label: {
                    Text(isSaving ? "Taking…" : "Take \(amount) pts")
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(isSaving || isLoadingBalance || amount > balance || balance < 10)
                .accessibilityIdentifier("withdraw-confirm")
            }
            .padding(Theme.Layout.edgePadding)
            .background(Theme.Palette.background.ignoresSafeArea())
            .navigationTitle("Withdraw chips")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.Palette.primaryText)
                }
            }
        }
        .tint(Theme.Palette.accent)
        .presentationDetents([.large])
        .task {
            if let cachedBalance, isLoadingBalance {
                balance = cachedBalance
                isLoadingBalance = false
                amount = ChipPresets.defaultAmount(balance: balance)
            }
            await loadBalance()
            // Open on the usual take, never more than they hold.
            amount = ChipPresets.defaultAmount(balance: balance)
        }
    }

    private var presets: [Int] { ChipPresets.amounts(balance: balance) }

    // MARK: - Async

    private func loadBalance() async {
        defer { isLoadingBalance = false }
        guard let userId = authService.currentUserId else {
            // No session — collapse balance to 0 so the slider
            // renders as disabled. The parent view will dismiss
            // the sheet on the next auth state change.
            balance = 0
            return
        }
        let fetched = await casinoService.fetchWithdrawalBalance(
            eventId: eventId,
            userId: userId
        )
        if let fetched {
            balance = fetched
        } else if cachedBalance == nil {
            balance = 0
        }
    }

    private func save() async {
        guard !isSaving else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            _ = try await casinoService.withdraw(
                eventId: eventId,
                roomId: roomId,
                amount: amount
            )
            Haptics.success()
            dismiss()
            onDone?()
        } catch {
            errorMessage = (error as NSError).localizedDescription
        }
    }
}