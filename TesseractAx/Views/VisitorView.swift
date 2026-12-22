//
//  VisitorView.swift
//  TesseractAx
//
//  "Visitors": recognise a body from a higher dimension by its slices.
//

import SwiftUI

struct VisitorView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var game: VisitorGame
    @State private var isSweeping = false

    private let onSolved: (Int) -> Void
    private let onNext: (PuzzleLevel) -> Void

    init(level: PuzzleLevel, onSolved: @escaping (Int) -> Void, onNext: @escaping (PuzzleLevel) -> Void) {
        _game = State(initialValue: VisitorGame(level: level))
        self.onSolved = onSolved
        self.onNext = onNext
    }

    var body: some View {
        VStack(spacing: 12) {
            Text(story)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            VisitorCanvas(game: game)
                .frame(minHeight: 130)

            HStack(spacing: 12) {
                Button {
                    isSweeping.toggle()
                } label: {
                    Image(systemName: isSweeping ? "stop.fill" : "play.fill")
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(.black)
                .accessibilityLabel(isSweeping ? "Stop" : "Let it pass through")

                Slider(value: $game.position, in: VisitorGame.range) {
                    Text("Time")
                } onEditingChanged: { isEditing in
                    if isEditing { isSweeping = false }
                }
            }

            if game.isSolved {
                ScrollingCard {
                    SolvedContent(game: game)
                }
                if let next = game.level.next {
                    Button {
                        onNext(next)
                    } label: {
                        Text("Next level")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(.black)
                    .controlSize(.large)
                }
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                    ForEach(game.choices) { choice in
                        choiceButton(choice)
                    }
                }
            }
        }
        .padding()
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .sweep($game.position, isActive: $isSweeping, from: VisitorGame.range.lowerBound, to: VisitorGame.range.upperBound)
        .onAppear { game.turns = !reduceMotion }
        .onDisappear { isSweeping = false }
        .onChange(of: game.isSolved) { _, isSolved in
            guard isSolved else { return }
            onSolved(game.stars)
            isSweeping = false
            // Show the whole visitor cut in the middle.
            game.position = 0.2
        }
        .sensoryFeedback(.success, trigger: game.isSolved)
        .sensoryFeedback(.error, trigger: game.wrongGuesses.count)
    }

    private func choiceButton(_ choice: VisitorShape) -> some View {
        let isWrong = game.wrongGuesses.contains(choice)
        return Button {
            game.guess(choice)
        } label: {
            Label(choice.name, systemImage: isWrong ? "xmark" : "questionmark")
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .disabled(isWrong)
        .accessibilityIdentifier("choice-\(choice.rawValue)")
    }

    private var story: String {
        if game.isSolved {
            return game.isFlatland
                ? "Lifted out of Flatland, you see your visitor. The orange part lies in your old world."
                : "The shadow of your visitor. The orange part lies in our space."
        }
        return game.isFlatland
            ? "You are a Square and live in flat Flatland. Something appears out of nowhere, changes and vanishes. Who is it?"
            : "Back in our space, something appears out of nowhere. It comes from the fourth dimension. Who is it?"
    }
}

private struct SolvedContent: View {
    let game: VisitorGame

    var body: some View {
        HStack {
            Text(game.shape.name)
                .font(.headline)
                .foregroundStyle(.yellow)
            Spacer()
            Stars(count: game.stars, font: .title3)
        }
        Text(game.shape.explanation)
            .font(.subheadline)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// The world of the player, seen from outside.
private struct VisitorCanvas: View {
    let game: VisitorGame
    @State private var isVisible = false
    @State private var lastTranslation = CGSize.zero
    @GestureState private var isDragActive = false

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.animation(paused: !isVisible)) { timeline in
                VisitorFrame(game: game, date: timeline.date)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 1)
                    .updating($isDragActive) { _, state, _ in state = true }
                    .onChanged { value in
                        let side = max(Double(min(geometry.size.width, geometry.size.height)), 1)
                        game.drag(dx: Double(value.translation.width - lastTranslation.width) / side,
                                  dy: Double(value.translation.height - lastTranslation.height) / side)
                        lastTranslation = value.translation
                    }
                    .onEnded { _ in lastTranslation = .zero }
            )
        }
        .background(Color(white: 0.06), in: RoundedRectangle(cornerRadius: 14))
        .overlay(alignment: .topLeading) {
            Text(game.isFlatland ? "Flatland" : "Our space")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(8)
        }
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
        .onChange(of: isDragActive) { _, isActive in
            if !isActive { lastTranslation = .zero }
        }
        .accessibilityElement()
        .accessibilityLabel(spokenSlice)
    }

    private var spokenSlice: String {
        if game.shape.isRound {
            let radius = VisitorGame.roundSliceRadius(at: game.position)
            if radius == 0 { return "Nothing to see" }
            return (game.isFlatland ? "Circle" : "Ball") + ", radius \(radius.formatted(.number.precision(.fractionLength(1))))"
        }
        let slice = game.slice(at: game.position)
        if slice.isEmpty { return "Nothing to see" }
        if game.isFlatland {
            return slice.points.count > 12 ? "Curved shape" : "Shape with \(slice.points.count) sides"
        }
        return "Solid with \(slice.points.count) corners and \(slice.faces.count) faces"
    }
}

private struct VisitorFrame: View {
    let game: VisitorGame
    let date: Date

    var body: some View {
        let scene = game.scene(at: date)
        Canvas { context, size in
            SceneRenderer(size: size, zoom: 1.25).draw(scene, in: context)
        }
    }
}
