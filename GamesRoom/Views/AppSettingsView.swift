//
//  AppSettingsView.swift
//  GamesRoom
//
//  NYE — "You": your name, where people can find you, and the two
//  ways out.
//
//  The links (X, LinkedIn, Instagram, website) are the point of the
//  page now. You sit next to someone at a games night, you tap their
//  seat, you find them after. Only people who share a room with you
//  see them (migration 122 rides the roster RPC). A blank link is
//  private.
//
//  Everything saves on its own, 800ms after the last keystroke.
//  Sign-out and account deletion stay: App Review 5.1.1(v) requires
//  the in-app deletion path (V0.99), with its two-stage confirm.
//

import SwiftUI

struct AppSettingsView: View {
    @EnvironmentObject private var authService: AuthService
    @Environment(\.dismiss) private var dismiss
    @State private var name: String = ""
    @State private var links: SocialLinks = SocialLinks()
    @State private var writeState: WriteState = .idle
    @State private var gate = WriteGate()
    @State private var showLogoutConfirm = false
    @State private var showDeleteConfirm = false
    @State private var isDeleting = false
    @State private var deleteError: String?

    /// What is on disk at the moment, so "changed?" is one compare.
    @State private var savedLinks: SocialLinks = SocialLinks()
    @State private var savedName: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Your name", text: $name)
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Palette.primaryText)
                        .submitLabel(.done)
                        .onSubmit { Task { await saveName() } }
                        .accessibilityIdentifier("settings-name")
                } header: {
                    Text("Your name")
                } footer: {
                    Text(footerText)
                }

                Section {
                    ForEach(SocialNetwork.allCases) { network in
                        linkRow(network)
                    }
                } header: {
                    Text("Where people can find you")
                } footer: {
                    Text("Only people in your rooms see these. Leave one blank to keep it private.")
                }

                Section {
                    Button(role: .destructive) {
                        showLogoutConfirm = true
                    } label: {
                        Text("Sign out")
                            .font(Theme.Typography.body.weight(.semibold))
                    }
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Text(isDeleting ? "Deleting…" : "Delete account")
                            .font(Theme.Typography.body.weight(.semibold))
                    }
                    .disabled(isDeleting)
                    if let deleteError {
                        Text(deleteError)
                            .font(Theme.Typography.footnote)
                            .foregroundStyle(.red)
                    }
                } footer: {
                    Text("Deleting removes your account and every room, chip and score tied to it. It cannot be undone.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.Palette.background)
            .navigationTitle("You")
            .navigationBarTitleDisplayMode(.large)
            .tint(Theme.Palette.accent)
            .task(id: name) {
                writeState = writeState.reduce(.edited)
                try? await Task.sleep(for: .milliseconds(800))
                guard !Task.isCancelled else { return }
                await saveName()
            }
            .task(id: links) {
                guard links != savedLinks else { return }
                writeState = writeState.reduce(.edited)
                try? await Task.sleep(for: .milliseconds(800))
                guard !Task.isCancelled else { return }
                await saveLinks()
            }
            .task {
                name = authService.currentUser?.displayName ?? ""
                savedName = name
                links = authService.currentUser?.links ?? SocialLinks()
                savedLinks = links
                #if DEBUG
                if CommandLine.arguments.contains("-screenshots-show-delete-confirm") {
                    try? await Task.sleep(nanoseconds: 200_000_000)
                    showDeleteConfirm = true
                }
                #endif
            }
            .confirmationDialog("Log out?", isPresented: $showLogoutConfirm, titleVisibility: .visible) {
                Button("Sign out", role: .destructive) { Task { await logout() } }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("You'll sign in again next time.")
            }
            .alert("Delete account?", isPresented: $showDeleteConfirm, presenting: authService.currentUser) { _ in
                Button("Delete permanently", role: .destructive) { Task { await deleteAccount() } }
                Button("Cancel", role: .cancel) { }
            } message: { _ in
                Text("This removes your rooms, chips, scores and nights. We cannot bring them back.")
            }
        }
    }

    /// The mock's row: the network, the field, nothing else.
    private func linkRow(_ network: SocialNetwork) -> some View {
        HStack(spacing: Theme.Layout.cardInset) {
            Image(systemName: network.symbol)
                .accessibilityHidden(true)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Palette.accent)
                .frame(width: Theme.Layout.rowIconWidth)
            Text(network.title)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Palette.primaryText)
            TextField(network.title, text: Binding(
                get: { links[network] ?? "" },
                set: { links[network] = $0 }
            ), prompt: Text(network.hint).foregroundStyle(Theme.Palette.labelText))
            .font(Theme.Typography.body)
            .foregroundStyle(Theme.Palette.primaryText)
            .keyboardType(.URL)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .multilineTextAlignment(.trailing)
            .accessibilityLabel(Text(network.title))
            .accessibilityIdentifier("settings-link-\(network.rawValue)")
        }
        .padding(.vertical, 2)
    }

    private var footerText: String {
        switch writeState {
        case .saving: return "Saving…"
        case .saved: return "Saved"
        case .failed(_, let message): return message
        case .idle: return "This is the name the table sees."
        }
    }

    // MARK: - Saves

    private func saveName() async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != savedName, !gate.isWriting else { return }
        guard gate.begin() else { return }
        defer { if gate.end() { Task { await saveName() } } }
        writeState = writeState.reduce(.begin(.displayName))
        do {
            try await authService.updateDisplayName(trimmed)
            savedName = trimmed
            writeState = writeState.reduce(.succeed(at: Date()))
        } catch {
            writeState = writeState.reduce(.fail(.displayName, error.localizedDescription))
        }
    }

    private func saveLinks() async {
        let trimmed = links.trimmed
        guard trimmed != savedLinks, !gate.isWriting else { return }
        guard gate.begin() else { return }
        defer { if gate.end() { Task { await saveLinks() } } }
        writeState = writeState.reduce(.begin(.displayName))
        do {
            try await authService.updateLinks(trimmed)
            savedLinks = trimmed
            links = trimmed
            writeState = writeState.reduce(.succeed(at: Date()))
        } catch {
            writeState = writeState.reduce(.fail(.displayName, error.localizedDescription))
        }
    }

    private func logout() async {
        UserDefaults.standard.removeObject(forKey: StorageKeys.lastViewedRoomId)
        await authService.signOut()
        await MainActor.run { dismiss() }
    }

    private func deleteAccount() async {
        deleteError = nil
        isDeleting = true
        defer { isDeleting = false }
        do {
            try await authService.deleteAccount()
            await MainActor.run { dismiss() }
        } catch {
            deleteError = error.localizedDescription
        }
    }
}
