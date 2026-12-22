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

extension View {
    /// Moves `value` once from its current place to `end` at a constant speed while `isActive`.
    func sweep(_ value: Binding<Double>, isActive: Binding<Bool>, from start: Double, to end: Double) -> some View {
        task(id: isActive.wrappedValue) {
            guard isActive.wrappedValue else { return }
            if abs(value.wrappedValue - end) < 0.05 { value.wrappedValue = start }
            let first = value.wrappedValue
            let direction = end > first ? 1.0 : -1.0
            let clock = ContinuousClock()
            let begin = clock.now
            while !Task.isCancelled && value.wrappedValue != end {
                try? await Task.sleep(for: .milliseconds(16))
                if Task.isCancelled { return }
                let travelled = 0.5 * (begin.duration(to: clock.now) / .seconds(1))
                value.wrappedValue = travelled >= abs(end - first) ? end : first + direction * travelled
            }
            isActive.wrappedValue = false
        }
    }
}

/// One to three stars.
struct Stars: View {
    let count: Int
    var font = Font.caption2

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1..<4, id: \.self) { n in
                Image(systemName: n <= count ? "star.fill" : "star")
            }
        }
        .font(font)
        .foregroundStyle(count > 0 ? Color.yellow : Color.gray)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) of 3 stars")
    }
}

/// Shown when a level is solved.
struct SolvedCard: View {
    let title: String
    let text: String
    let stars: Int
    let next: PuzzleLevel?
    let onNext: (PuzzleLevel) -> Void

    var body: some View {
        Card {
            HStack {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.yellow)
                Spacer()
                Stars(count: stars, font: .title3)
            }
            Text(text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            if let next {
                Button {
                    onNext(next)
                } label: {
                    Text("Next level")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(.black)
            }
        }
    }
}
