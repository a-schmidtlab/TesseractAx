//
//  Components.swift
//  TesseractAx
//

import SwiftUI

/// Dark rounded card used on all screens.
struct Card<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.1), in: RoundedRectangle(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color.cyan.opacity(0.25), lineWidth: 1)
        }
    }
}

/// A card that becomes scrollable if there is not enough room, so that large text
/// on a small iPhone never squeezes out the tesseract.
struct ScrollingCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .vertical) {
            Card { content }
            ScrollView { Card { content } }
        }
    }
}

/// Explains the colours: position along the fourth axis.
struct WLegend: View {
    var body: some View {
        HStack(spacing: 8) {
            Text("far")
            Capsule()
                .fill(LinearGradient(colors: [color(-1), color(1)], startPoint: .leading, endPoint: .trailing))
                .frame(width: 90, height: 5)
            Text("near in the 4th dimension")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Colour shows the position in the fourth dimension: purple is far, cyan is near")
    }

    private func color(_ w: Double) -> Color {
        let rgb = SceneStyle.color(w: w)
        return Color(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }
}
