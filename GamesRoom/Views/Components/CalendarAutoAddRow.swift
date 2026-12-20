//
//  CalendarAutoAddRow.swift
//  GamesRoom
//
//  NYE — "Add nights to my calendar" as one row with one toggle, in
//  the room settings hub (it used to be a link to a sheet with three
//  sections of explanation). The toggle is per member; the first
//  switch-on asks iOS for calendar access. Denied: one line says
//  where to turn it on.
//

import EventKit
import SwiftUI

enum CalendarPrompt {
    static func hasSeenVoiceLine() -> Bool {
        UserDefaults.standard.bool(forKey: "calendarPromptSeen.v0.86")
    }
    static func markVoiceLineSeen() {
        UserDefaults.standard.set(true, forKey: "calendarPromptSeen.v0.86")
    }
}

struct CalendarAutoAddRow: View {
    let room: Room

    @EnvironmentObject private var roomService: RoomService

    @State private var isSaving = false
    @State private var errorMessage: String?

    private var liveRoom: Room {
        roomService.rooms.first(where: { $0.id == room.id }) ?? room
    }

    var body: some View {
        Toggle(isOn: Binding(
            get: { liveRoom.calendarAutoAdd },
            set: { newValue in Task { await toggle(newValue) } }
        )) {
            VStack(alignment: .leading, spacing: Theme.Layout.cardLineGap) {
                Text("Add nights to my calendar")
                    .font(Theme.Typography.body.weight(.semibold))
                    .foregroundStyle(Theme.Palette.primaryText)
                if let errorMessage {
                    Text(errorMessage)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.loss)
                } else {
                    Text("Nights go on your calendar. iOS asks the first time.")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                }
            }
        }
        .tint(Theme.Palette.accent)
        .disabled(isSaving)
        .padding(.vertical, 4)
    }

    private func toggle(_ newValue: Bool) async {
        guard !isSaving else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        if newValue {
            let granted = await CalendarService.shared.requestAccess()
            CalendarPrompt.markVoiceLineSeen()
            if !granted {
                errorMessage = "iOS said no. Settings → Games Room → Calendars, then switch this on again."
                return
            }
        }

        do {
            try await roomService.setMemberCalendarAutoAdd(enabled: newValue)
        } catch {
            errorMessage = (error as NSError).localizedDescription
        }
    }
}
