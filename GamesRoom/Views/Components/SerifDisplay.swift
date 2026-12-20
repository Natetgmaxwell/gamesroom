//
//  SerifDisplay.swift
//  GamesRoom
//
//  NYE — Fraunces, pinned to a readable instance.
//
//  The static Fraunces-Regular the app shipped is the family's display
//  end: hairline strokes that vanish on black at 30pt+. The mock uses
//  the variable face at weight 600 with the browser's automatic optical
//  sizing (the opsz axis follows the point size, so strokes stay sturdy).
//  This is the same choice, made explicit through CoreText: the bundled
//  `FrauncesDisplay.ttf` is that variable face under its own family
//  name, instanced per call.
//

import SwiftUI
import UIKit
import CoreText

enum SerifDisplay {
    private static let postScript = "FrauncesDisplay-Regular"

    /// A serif at reading weight. `weight` is the wght axis (600 reads
    /// as the mock's semibold); `soft` rounds the terminals.
    static func font(_ size: CGFloat, weight: CGFloat = 600, soft: CGFloat = 50) -> Font {
        // Optical size follows the point size, capped at 48 so titles
        // never reach the hairline display end.
        let opsz = min(max(size, 9), 48)
        let axes: [(String, CGFloat)] = [("opsz", opsz), ("wght", weight), ("SOFT", soft), ("WONK", 1)]
        let variations = Dictionary(uniqueKeysWithValues: axes.map { (UIFontDescriptor.VariationKey($0.0), NSNumber(value: Double($0.1))) })
        let descriptor = UIFontDescriptor(fontAttributes: [
            .name: postScript,
            .variation: variations
        ])
        return Font(UIFont(descriptor: descriptor, size: size))
    }
}
