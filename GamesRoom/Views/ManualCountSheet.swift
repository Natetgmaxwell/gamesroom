//
//  ManualCountSheet.swift
//  GamesRoom
//
//  NYE — the way out when the camera can't read a stack.
//
//  The hosted vision count is the authority (V0.72). When it can't
//  read the table — bad light, a glare, the model down — the night
//  used to stop there. The server keeps one carve-out for exactly
//  this (migration 070): the HOST types a count by hand, recorded
//  with `source = manual` so the ledger says so. This sheet is that
//  carve-out.
//
//  Who opens it:
//    - the host, from "Waiting on Sam to cash out" → "Type a count"
//      (picks who, then the number)
//    - the host, from their own scan sheet when it fails twice
//      (already knows who: themselves)
//  A member never types their own count; their scan sheet says to
//  hand the phone to the host.
//

import SwiftUI

struct ManualCountSheet: View {

    let event: Event
    /// The night's players who took chips and haven't cashed out.
    /// One entry, or a picker when there are several.
    let players: [TonightScore.Row]
    /// Preselected when the caller already knows who.
    var preselected: UUID? = nil
    var onDone: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var casinoService: CasinoService

    @State private var memberId: UUID?
    @State private var amount: Int = 100
    @State private var isSaving = false
    @State private var errorMessage: String?

    private var selected: TonightScore.Row? {
        players.first(where: { $0.memberId == memberId })
    }

    private var choices: [TonightScore.Row] {
        players.filter { $0.status == .playing }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(spacing: 4) {
                    Text(selected.map { "\($0.name)'s chips" } ?? "Who?")
                        .font(Theme.Typography.footnote.weight(.semibold))
                        .tracking(1.6)
                        .textCase(.uppercase)
                        .foregroundStyle(Theme.Palette.gold)
                    Text("\(amount)")
                        .font(.system(size: 76, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(Theme.Palette.primaryText)
                        .contentTransition(.numericText(value: Double(amount)))
                        .accessibilityLabel(Text("\(amount) points in \(selected.map { $0.name } ?? "their") hand"))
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
                    HStack(spacing: 10) {
                        ForEach(choices) { row in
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
                                    .overlay(
                                        Capsule().stroke(Theme.Palette.hairline, lineWidth: 0.5)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 26)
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
                    Task { await save() }
                } label: {
                    Text(isSaving ? "Recording…" : "Record \(amount)")
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(isSaving || memberId == nil)

                Text("The ledger marks this count as typed by the host. The camera stays the default; this is for when it can't see.")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Palette.tertiaryText)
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
        .onAppear {
            if memberId == nil {
                memberId = preselected ?? choices.first?.memberId
            }
        }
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

    private func firstName(_ name: String) -> String {
        name.split(separator: " ").first.map(String.init) ?? name
    }

    // MARK: - Async

    private func save() async {
        guard let selected, !isSaving else { return }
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
