//
//  TableCardView.swift
//  GamesRoom
//
//  NYE — the table card: the Question Box reader as a card the table
//  passes around. One phone face up in the middle — brass edge, the
//  mark top-left, who asked top-right, the question in Fraunces at
//  30pt, "phones face down" at the foot. Extracted from
//  QuestionBoxViews so that file stays under the token cap.
//

import SwiftUI

struct QuestionReaderCard: View {
    let turn: QuestionTurn
    let onDone: () -> Void
    let onPass: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @State private var light = SpeakingLightController(torch: AVTorch())

    var body: some View {
        // The table card: one phone face up in the middle of the table.
        // A dealt card — brass edge, the mark top-left, who asked
        // top-right, the question in display serif, "phones face down"
        // at the foot. Keeps the identifiers the acceptance tests pin.
        ZStack {
            Theme.Palette.ink.ignoresSafeArea()
            RadialGradient(colors: [Theme.Palette.gold.opacity(0.10), .clear],
                           center: .top, startRadius: 0, endRadius: 420).ignoresSafeArea()

            VStack(spacing: 0) {
                card
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                VStack(spacing: Theme.Layout.cardGroupGap) {
                    Button(action: close(onDone, haptic: Haptics.success)) {
                        Text("Deal the next")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .accessibilityIdentifier("reader-card-done")

                    SecondaryTextAction(title: "Done", action: close(onPass, haptic: Haptics.light))
                        .accessibilityIdentifier("reader-card-pass")
                }
                .padding(.top, 16)
                .padding(.bottom, 26)
            }
            .padding(.horizontal, 16)
        }
        .onAppear { light.cardOpened(settingEnabled: turn.speakingLight) }
        .onDisappear { light.cardClosed() }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { light.cardClosed() }
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Games Room")
                    .font(.caption.weight(.semibold))
                    .tracking(1.4)
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.Palette.gold)
                    .accessibilityIdentifier("reader-card-title")
                Spacer()
                Text(turn.askedBy.map { "from \($0)" } ?? "from the box")
                    .font(.caption)
                    .foregroundStyle(Theme.Palette.secondaryText)
            }

            Spacer(minLength: 0)

            // The ritual line stays (the acceptance tests pin it);
            // it now sits as a quiet eyebrow above the question.
            Text(QuestionTurn.ritualLine)
                .font(Theme.Typography.footnote.weight(.semibold))
                .textCase(.uppercase)
                .tracking(1.2)
                .foregroundStyle(Theme.Palette.secondaryText)
                .padding(.bottom, 10)

            Text(turn.questionText)
                .font(SerifDisplay.font(30, weight: 560))
                .lineSpacing(4)
                .foregroundStyle(Theme.Palette.primaryText)
                .minimumScaleFactor(0.5)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("reader-card-question")

            if let line = turn.answerFirstLine {
                Text(line)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.secondaryText)
                    .padding(.top, 14)
            }

            Spacer(minLength: 0)

            HStack {
                Text("Phones face down")
                Spacer()
                Text("this one's the table's")
            }
            .font(Theme.Typography.footnote)
            .foregroundStyle(Theme.Palette.tertiaryText)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    LinearGradient(colors: [
                        Color(red: 0.106, green: 0.090, blue: 0.063),
                        Color(red: 0.055, green: 0.049, blue: 0.043)
                    ], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(Theme.Palette.gold.opacity(0.55), lineWidth: 0.5)
                )
                .shadow(color: .black.opacity(0.6), radius: 24, y: 12)
        )
        .padding(.top, 14)
    }

    private func close(_ action: @escaping () -> Void, haptic: @escaping () -> Void) -> () -> Void {
        { light.cardClosed(); haptic(); action() }
    }
}

