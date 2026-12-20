//
//  StatsSheet.swift
//  GamesRoom
//
//  NYE — the Stats for nerds sheet. Self-loading: it fetches the
//  season grid itself (the room page's cache may be cold when the
//  sheet opens, which is why this used to open blank), shows a
//  spinner while it loads, then either the numbers or one honest
//  line — never an empty sheet.
//

import SwiftUI

struct StatsSheet: View {
    let roomId: UUID
    let currentUserId: UUID?
    let onDone: () -> Void
    var onOpenLedger: () -> Void = {}

    @EnvironmentObject private var roomService: RoomService

    @State private var grid: SeasonGrid?
    @State private var isLoading = true

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Palette.ink.ignoresSafeArea()
                if isLoading {
                    ProgressView()
                        .tint(Theme.Palette.accent)
                } else if let grid, let me = currentUserId {
                    NerdsView(
                        grid: grid,
                        yourId: me,
                        yourName: ""
                    )
                } else {
                    emptyState
                }
            }
            .navigationTitle("Stats for nerds")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { onDone() }
                }
            }
        }
        .tint(Theme.Palette.accent)
        .task { await load() }
    }

    /// One plain line, not a blank sheet. A new room has no nights
    /// yet — say so, and point at the ledger.
    private var emptyState: some View {
        VStack(spacing: 14) {
            Text("No nights played yet")
                .font(Theme.Typography.display)
                .foregroundStyle(Theme.Palette.primaryText)
            Text("Your numbers appear here after your first night, once everyone's cashed out.")
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Palette.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
            Button(action: onOpenLedger) {
                Text("Back to the ledger")
                    .font(Theme.Typography.body.weight(.semibold))
                    .foregroundStyle(Theme.Palette.accent)
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
        }
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        grid = await roomService.loadSeasonGrid(roomId: roomId, seasonId: nil, force: true)
    }
}
