//
//  SettingsPage.swift
//  GamesRoom
//
//  NYE — the Settings tab is the You screen, full width.
//  AppSettingsView is its own NavigationStack + Form; the Form
//  already insets itself, so an outer gutter squeezed it into a
//  narrow column (the "squished" page).
//

import SwiftUI

struct SettingsPage: View {
    var body: some View {
        AppSettingsView()
    }
}
