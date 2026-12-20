//
//  SignInView.swift
//  GamesRoom
//
//  NYE — the welcome screen (the mock's join screen). One invite, one
//  tap. A tapped invite link leaves its code in `PendingJoin`, so this
//  screen shows the code in slots and says the one thing that matters:
//  your code is already filled in.
//
//  Apple Sign-In → Supabase id-token exchange → `loadCurrentUser()`.
//  On success the sheet closes and the join sheet opens itself with
//  the code (RoomPage.offerPendingJoin).
//
//  ponytail: nonce intentionally omitted (Supabase hex/base64url
//  mismatch — see https://github.com/supabase/auth/issues/2378).
//

import AuthenticationServices
import Foundation
import Supabase
import SwiftUI

struct SignInView: View {
    @ObservedObject var authService: AuthService
    /// A waiting invite code from a tapped link, if any.
    var inviteCode: String? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            Theme.Palette.ink.ignoresSafeArea()
            RadialGradient(
                colors: [Theme.Palette.gold.opacity(0.12), .clear],
                center: .top, startRadius: 0, endRadius: 460
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                TableMark()
                    .frame(width: 72, height: 72)
                    .padding(.bottom, 26)

                Text(inviteCode == nil
                     ? "A games room for people you actually know"
                     : "You're invited to a games night")
                    .font(.system(size: 32, weight: .regular, design: .serif))
                    .foregroundStyle(Theme.Palette.primaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)

                if let code = inviteCode {
                    codeSlots(code)
                        .padding(.top, 20)
                    Text("Your code is already filled in. One tap and you're at the table.")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .padding(.top, 14)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(Theme.Typography.footnote)
                        .foregroundStyle(Theme.Palette.loss.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                        .padding(.top, 14)
                }

                Spacer()

                SignInWithAppleButton { request in
                    request.requestedScopes = [.fullName, .email]
                } onCompletion: { result in
                    Task { await complete(result) }
                }
                .signInWithAppleButtonStyle(.white)
                .frame(height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
    }

    /// Six slots holding the code the link carried (the mock's invite row).
    private func codeSlots(_ code: String) -> some View {
        let chars = Array(code)
        return HStack(spacing: 8) {
            ForEach(0..<6, id: \.self) { i in
                Text(i < chars.count ? String(chars[i]) : "")
                    .font(Theme.Typography.titleMono)
                    .foregroundStyle(Theme.Palette.primaryText)
                    .frame(width: 44, height: 56)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Theme.Palette.surface)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Theme.Palette.gold.opacity(0.7), lineWidth: 0.75)
                    )
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Invite code \(code)"))
    }

    private func complete(_ result: Result<ASAuthorization, Error>) async {
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
                errorMessage = "Authorization credential was not an Apple ID credential."
                return
            }
            guard let tokenData = credential.identityToken,
                  let tokenString = String(data: tokenData, encoding: .utf8) else {
                errorMessage = "Could not read Apple identity token."
                return
            }
            do {
                try await SupabaseClientProvider.shared.auth.signInWithIdToken(
                    credentials: .init(provider: .apple, idToken: tokenString)
                )
                await authService.loadCurrentUser()
                dismiss()
            } catch {
                errorMessage = "Sign-in failed: \((error as NSError).localizedDescription)"
            }
        case .failure(let error):
            // Backing out of the Apple sheet is not an error.
            if (error as NSError).code != ASAuthorizationError.canceled.rawValue {
                errorMessage = "Apple sign-in failed: \((error as NSError).localizedDescription)"
            }
        }
    }
}

/// The app's mark: a brass table seen from above with four seats round it.
private struct TableMark: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Theme.Palette.goldHi, Theme.Palette.accent],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color(red: 0.08, green: 0.06, blue: 0.03).opacity(0.88))
                .frame(width: 28, height: 28)
            Circle()
                .fill(Color(red: 0.95, green: 0.90, blue: 0.81))
                .frame(width: 7, height: 7)
                .offset(y: -19)
            Circle()
                .fill(Color(red: 0.95, green: 0.90, blue: 0.81))
                .frame(width: 7, height: 7)
                .offset(y: 19)
            Circle()
                .fill(Color(red: 0.95, green: 0.90, blue: 0.81))
                .frame(width: 7, height: 7)
                .offset(x: -19)
            Circle()
                .fill(Color(red: 0.95, green: 0.90, blue: 0.81))
                .frame(width: 7, height: 7)
                .offset(x: 19)
        }
        .accessibilityHidden(true)
    }
}
