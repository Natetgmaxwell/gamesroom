//
//  PrimaryButtonStyle.swift
//  GamesRoom
//
//  NYE — the app's one primary action: the mock's lit brass button
//  (gradient, gold keyline, soft shadow, press scale).
//

import SwiftUI

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.Typography.body.weight(.semibold))
            .foregroundStyle(Theme.Palette.background)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Layout.buttonVertical)
            // NYE — the mock's brass button: a lit gradient, an inner
            // top highlight, a soft drop shadow and a 0.5pt gold keyline.
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.835, green: 0.690, blue: 0.478),
                                Theme.Palette.accent,
                                Color(red: 0.620, green: 0.494, blue: 0.298)
                            ],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Theme.Palette.goldHi.opacity(0.45), lineWidth: 0.5)
                    )
                    .shadow(color: .black.opacity(0.45), radius: 12, y: 6)
            )
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
            .opacity(isEnabled ? 1 : 0.4)
    }
}

