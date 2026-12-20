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
            VStack(spacing: 0) {
                if isLoadingBalance {
                    ProgressView()
                        .tint(Theme.Palette.accent)
                        .padding(.top, 60)
                } else {
                    VStack(spacing: 4) {
                        Text("Take chips")
                            .font(Theme.Typography.footnote.weight(.semibold))
                            .tracking(1.6)
                            .textCase(.uppercase)
                            .foregroundStyle(Theme.Palette.gold)
                        HStack(spacing: Theme.Layout.cardGroupGap) {
                            stepButton("minus", by: -10)
                            amountField
                            stepButton("plus", by: 10)
                        }
                        .padding(.top, 6)
                        Text("points in your hand")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Palette.secondaryText)
                    }
                    .padding(.top, 18)

                    // Quick picks. Tap one, or step by ten, or type it.
                    HStack(spacing: 10) {
                        ForEach(presets, id: \.self) { preset in
                            Button {
                                withAnimation(.snappy) { amount = preset }
                                Haptics.light()
                            } label: {
                                VStack(spacing: 0) {
                                    Text("\(preset)")
                                        .font(Theme.Typography.monoSemibold)
                                        .foregroundStyle(Theme.Palette.primaryText)
                                    Text(preset == (balance / 10) * 10 ? "ALL IN" : "pts")
                                        .font(.system(size: 9, weight: .semibold))
                                        .tracking(0.6)
                                        .foregroundStyle(Theme.Palette.gold)
                                }
                                .frame(width: 74, height: 74)
                                .background(
                                    Circle().fill(
                                        RadialGradient(colors: [Theme.Palette.accent.opacity(0.30), Theme.Palette.accent.opacity(0.08)],
                                                       center: .topLeading, startRadius: 6, endRadius: 60)
                                    )
                                )
                                .overlay(
                                    Circle().stroke(
                                        amount == preset ? Theme.Palette.goldHi : Theme.Palette.accent.opacity(0.6),
                                        lineWidth: amount == preset ? 1.5 : 0.5
                                    )
                                )
                                .offset(y: amount == preset ? -3 : 0)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 26)

                    // One plain sentence: what the number means.
                    (Text("\(amount)").font(Theme.Typography.monoSemibold)
                        .foregroundColor(Theme.Palette.primaryText)
                     + Text(" in your hand. ").font(Theme.Typography.body)
                        .foregroundColor(Theme.Palette.secondaryText.opacity(1))
                     + Text("\(max(0, balance - amount))").font(Theme.Typography.monoSemibold)
                        .foregroundColor(Theme.Palette.primaryText)
                     + Text(" stays in the bank.").font(Theme.Typography.body)
                        .foregroundColor(Theme.Palette.secondaryText))
                        .multilineTextAlignment(.center)
                        .padding(.top, 24)
                        .animation(.snappy, value: amount)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.scoreDown)
                        .multilineTextAlignment(.center)
                        .padding(.top, 14)
                }

                Spacer(minLength: 0)

                Button {
                    Task { await save() }
                } label: {
                    Text(isSaving ? "Taking…" : "Take \(amount)")
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(isSaving || isLoadingBalance || amount > balance || balance < 10)
                .accessibilityIdentifier("withdraw-confirm")

                Text("Nothing is spent. At the end, the camera counts what you bring back. You keep what you started with, plus what you won.")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 14)
            }
            .padding(.horizontal, Theme.Layout.edgePadding)
            .padding(.bottom, 20)
            .frame(maxHeight: .infinity, alignment: .top)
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

    /// NYE — the number is a field. Tap it to type any amount;
    /// the arrows step by ten.
    private var amountField: some View {
        TextField("0", value: $amount, format: .number)
            .font(.system(size: 76, weight: .semibold, design: .monospaced))
            .monospacedDigit()
            .foregroundStyle(Theme.Palette.primaryText)
            .multilineTextAlignment(.center)
            .keyboardType(.numberPad)
            .contentTransition(.numericText(value: Double(amount)))
            .frame(minWidth: 150)
            .accessibilityLabel(Text("\(amount) points in your hand"))
            .accessibilityIdentifier("withdraw-amount")
            .onChange(of: amount) { _, newValue in
                let capped = min(max(0, newValue), (balance / 10) * 10)
                if capped != newValue { amount = capped }
            }
    }

    private func stepButton(_ symbol: String, by delta: Int) -> some View {
        Button {
            withAnimation(.snappy) {
                amount = min(max(0, amount + delta), (balance / 10) * 10)
            }
            Haptics.light()
        } label: {
            Image(systemName: symbol)
                .font(Theme.Typography.body.weight(.semibold))
                .foregroundStyle(Theme.Palette.primaryText)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Theme.Palette.surface))
                .overlay(Circle().stroke(Theme.Palette.hairline, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(delta > 0 ? "Add \(delta)" : "Take off \(-delta)"))
    }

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