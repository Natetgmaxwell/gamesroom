//
//  ManualCountSheet.swift
//  GamesRoom
//
//  NYE — the way out when the camera can't read a stack, without
//  opening the door to cheating.
//
//  The hosted vision count is the authority (V0.72). When it can't
//  read the table, the server keeps one carve-out (migration 070):
//  the HOST types a count, recorded with `source = manual` so the
//  ledger says so. Two rules keep it honest (migration 121 enforces
//  the first on the server too):
//
//    1. A host never types a host's count — not their own, not
//       another host's. Hosts cash out on camera like everyone else.
//    2. The player confirms the number on the phone before it
//       records. The host enters who and how much; the phone goes
//       to that player; they tap "That's my stack".
//
//  The board then labels the row "typed", so the table can see it.
//

import SwiftUI

struct ManualCountSheet: View {

    let event: Event
    /// The night's players who took chips and haven't cashed out.
    let players: [TonightScore.Row]
    /// Hosts are never on the picker.
    let hostIds: Set<UUID>
    var onDone: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var casinoService: CasinoService

    @State private var memberId: UUID?
    @State private var amount: Int = 100
    /// false = the host is entering; true = the phone is with the player.
    @State private var confirming = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    /// Only members. A host's count has to come from the camera.
    private var choices: [TonightScore.Row] {
        players.filter { $0.status == .playing && !hostIds.contains($0.memberId) }
    }

    private var selected: TonightScore.Row? {
        players.first(where: { $0.memberId == memberId })
    }

    var body: some View {
        NavigationStack {
            Group {
                if confirming, let selected {
                    confirmStep(selected)
                } else {
                    hostStep
                }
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
        .onAppear {
            if memberId == nil { memberId = choices.first?.memberId }
        }
    }

    // MARK: - Step 1: the host

    private var hostStep: some View {
        VStack(spacing: 0) {
            if choices.isEmpty {
                Text("No one to type for. Hosts cash out on camera.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.top, 60)
                Spacer(minLength: 0)
            } else {
                VStack(spacing: 4) {
                    Text(selected.map { "\($0.name)'s stack" } ?? "Whose stack?")
                        .font(Theme.Typography.footnote.weight(.semibold))
                        .tracking(1.6)
                        .textCase(.uppercase)
                        .foregroundStyle(Theme.Palette.gold)
                    Text("\(amount)")
                        .font(.system(size: 76, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(Theme.Palette.primaryText)
                        .contentTransition(.numericText(value: Double(amount)))
                        .accessibilityLabel(Text("\(amount) points"))
                        .padding(.top, 6)
                    Text("points in the stack")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                }
                .padding(.top, 22)

                HStack(spacing: Theme.Layout.cardGroupGap) {
                    stepButton("minus", by: -50)
                    stepButton("minus", by: -10)
                    stepButton("plus", by: 10)
                    stepButton("plus", by: 50)
                }
                .padding(.top, 22)

                if choices.count > 1 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(choices) { row in
                                pickButton(row)
                            }
                        }
                        .padding(.horizontal, Theme.Layout.edgePadding)
                        .padding(.vertical, 6)
                    }
                    .padding(.top, 22)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.loss)
                        .multilineTextAlignment(.center)
                        .padding(.top, 14)
                }

                Spacer(minLength: 0)

                Button {
                    Haptics.light()
                    confirming = true
                } label: {
                    Text(selected.map { "Hand the phone to \(firstName($0.name))" } ?? "Pick someone")
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(selected == nil)

                Text("They check the number and tap once. Then it goes in the book.")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.top, 14)
            }
        }
    }

    private func pickButton(_ row: TonightScore.Row) -> some View {
        Button {
            memberId = row.memberId
            Haptics.light()
        } label: {
            Text(firstName(row.name))
                .font(Theme.Typography.footnote.weight(.semibold))
                .foregroundStyle(row.memberId == memberId ? Theme.Palette.ink : Theme.Palette.primaryText)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule().fill(row.memberId == memberId ? Theme.Palette.gold : Theme.Palette.surface)
                )
                .overlay(Capsule().stroke(Theme.Palette.hairline, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(row.name))
        .accessibilityAddTraits(row.memberId == memberId ? .isSelected : [])
    }

    private func stepButton(_ symbol: String, by delta: Int) -> some View {
        Button {
            amount = max(0, amount + delta)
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

    // MARK: - Step 2: the player

    private func confirmStep(_ selected: TonightScore.Row) -> some View {
        VStack(spacing: 0) {
            Text("\(firstName(selected.name)), is this your stack?")
                .font(Theme.Typography.display)
                .foregroundStyle(Theme.Palette.primaryText)
                .multilineTextAlignment(.center)
                .padding(.top, 48)

            Text("\(amount)")
                .font(.system(size: 96, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(Theme.Palette.goldHi)
                .padding(.top, 18)
                .accessibilityLabel(Text("\(amount) points"))

            Text("points")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Palette.secondaryText)

            if let errorMessage {
                Text(errorMessage)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.loss)
                    .multilineTextAlignment(.center)
                    .padding(.top, 18)
            }

            Spacer(minLength: 0)

            Button {
                Task { await save(selected) }
            } label: {
                Text(isSaving ? "Recording…" : "That's my stack")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(isSaving)

            Button("Not right") {
                confirming = false
                errorMessage = nil
            }
            .font(Theme.Typography.caption)
            .foregroundStyle(Theme.Palette.secondaryText)
            .padding(.top, 14)

            Text("The host typed this count because the camera could not read it. The book marks it as typed.")
                .font(Theme.Typography.footnote)
                .foregroundStyle(Theme.Palette.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.top, 14)
        }
    }

    private func firstName(_ name: String) -> String {
        name.split(separator: " ").first.map(String.init) ?? name
    }

    // MARK: - Async

    private func save(_ selected: TonightScore.Row) async {
        guard !isSaving else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            let snapshot = VisionSnapshot(
                stacks: [], totalValue: amount, confidenceAvg: 0, discarded: false
            )
            _ = try await casinoService.submitMemberScan(
                eventId: event.id,
                visionAmount: Int64(amount),
                visionSnapshot: snapshot,
                confidence: nil,
                source: .manual,
                memberId: selected.memberId
            )
            Haptics.success()
            dismiss()
            onDone()
        } catch {
            errorMessage = (error as NSError).localizedDescription
        }
    }
}
