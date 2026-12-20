//
//  InviteQRSheet.swift
//  GamesRoom
//
//  NYE — the in-person invite. At a party the fastest invite is a
//  phone held up: a guest points their camera at the code, the link
//  opens, they are in the room. The screen goes to full brightness
//  while the code is up and back when it closes.
//

import SwiftUI
import CoreImage.CIFilterBuiltins

struct InviteQRSheet: View {
    let code: String
    let roomName: String

    @Environment(\.dismiss) private var dismiss
    @State private var priorBrightness: CGFloat?

    var body: some View {
        NavigationStack {
            VStack(spacing: Theme.Layout.cardGroupGap * 1.5) {
                Text("Point a camera here to join \(roomName)")
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Palette.primaryText)
                    .multilineTextAlignment(.center)
                    .padding(.top, Theme.Layout.cardGroupGap)

                if let image = Self.qrImage(for: InviteLink.webURL(code: code).absoluteString) {
                    Image(uiImage: image)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .padding(18)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .frame(maxWidth: 300)
                        .accessibilityLabel(Text("Invite QR code"))
                        .accessibilityIdentifier("invite-qr")
                }

                VStack(spacing: Theme.Layout.cardLineGap) {
                    Text("or enter")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                    Text(code)
                        .font(Theme.Typography.titleMono)
                        .tracking(6)
                        .foregroundStyle(Theme.Palette.accent)
                        .textSelection(.enabled)
                }

                ShareLink(
                    item: InviteLink.webURL(code: code),
                    subject: Text("Join \(roomName)"),
                    message: Text(InviteLink.message(code: code, roomName: roomName))
                ) {
                    Label("Send the link instead", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(PrimaryButtonStyle())

                Text("Each code lets one person in.")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Palette.secondaryText)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Theme.Layout.edgePadding)
            .frame(maxWidth: .infinity)
            .background(Theme.Palette.background.ignoresSafeArea())
            .navigationTitle("Invite")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(Theme.Palette.accent)
        .onAppear {
            let screen = UIScreen.main
            priorBrightness = screen.brightness
            screen.brightness = 1
        }
        .onDisappear {
            if let priorBrightness { UIScreen.main.brightness = priorBrightness }
        }
    }

    static func qrImage(for string: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 12, y: 12))
        guard let cg = CIContext().createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}
