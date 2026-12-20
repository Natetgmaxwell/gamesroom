import SwiftUI

/// NYE — the two compact rows the night page ends with, the mock's
/// "Season" and "Coming". Both open the ledger screen; the ledger
/// itself is not dumped under the night.
struct NightGlance: View {
    let seasonLine: String
    let comingLine: String?
    let onOpenLedger: () -> Void
    /// NYE vitality — the invite row: shown when a seat is open and the
    /// viewer may invite (a member with quota left, or the host).
    var inviteLine: String? = nil
    var onInvite: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onOpenLedger) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("Season")
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Palette.secondaryText)
                        .frame(width: 74, alignment: .leading)
                    Text(seasonLine)
                        .font(Theme.Typography.mono)
                        .foregroundStyle(Theme.Palette.primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(Theme.Typography.footnote.weight(.semibold))
                        .foregroundStyle(Theme.Palette.tertiaryText)
                }
                .padding(.vertical, 13)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Divider().overlay(Theme.Palette.goldLine)
            if let comingLine {
                Button(action: onOpenLedger) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("Coming")
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Palette.secondaryText)
                            .frame(width: 74, alignment: .leading)
                        Text(comingLine)
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Palette.primaryText)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(Theme.Typography.footnote.weight(.semibold))
                            .foregroundStyle(Theme.Palette.tertiaryText)
                    }
                    .padding(.vertical, 13)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            if let inviteLine, let onInvite {
                Divider().overlay(Theme.Palette.goldLine)
                Button(action: onInvite) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("Invite")
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Palette.secondaryText)
                            .frame(width: 74, alignment: .leading)
                        Text(inviteLine)
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Palette.primaryText)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(Theme.Typography.footnote.weight(.semibold))
                            .foregroundStyle(Theme.Palette.tertiaryText)
                    }
                    .padding(.vertical, 13)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("night-invite-row")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
