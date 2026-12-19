//
//  ScanViewfinder.swift
//  GamesRoom
//
//  NYE — the gold viewfinder over the cash-out camera: four gold
//  corner brackets, a dim veil outside the frame and a soft scan
//  line. Extracted from ChipScanSheet so that file stays under the
//  token cap.
//

import SwiftUI

// MARK: - The gold viewfinder

/// Four gold corner brackets, a dim outer veil and a soft scan line:
/// the viewfinder that frames the stack the camera is about to count.
struct ScanViewfinder: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sweep = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                // dim outside the frame
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Color.black, lineWidth: 400)
                    .shadow(color: .black.opacity(0.55), radius: 1, x: 0, y: 0)
                    .mask(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(Color.black)
                            .overlay(
                                RoundedRectangle(cornerRadius: 26, style: .continuous)
                                    .fill(Color.black)
                                    .blendMode(.destinationOut)
                            )
                    )
                    .compositingGroup()

                // corners
                ForEach(0..<4, id: \.self) { i in
                    CornerBracket()
                        .stroke(Theme.Palette.goldHi, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .frame(width: 26, height: 26)
                        .rotationEffect(.degrees(Double(i * 90)))
                        .position(
                            x: i == 0 || i == 3 ? 14 : w - 14,
                            y: i < 2 ? 14 : h - 14
                        )
                }

                // scan line
                if !reduceMotion {
                    LinearGradient(colors: [.clear, Theme.Palette.goldHi, .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(height: 2)
                        .shadow(color: Theme.Palette.goldHi.opacity(0.6), radius: 8)
                        .offset(y: sweep ? h / 2 - 20 : -h / 2 + 20)
                        .animation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true), value: sweep)
                        .onAppear { sweep = true }
                }
            }
        }
    }
}

private struct CornerBracket: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return p
    }
}
