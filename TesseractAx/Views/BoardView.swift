//
//  BoardView.swift
//  TesseractAx
//
//  "Lights" and "Path": games on the corners of the tesseract.
//

import SwiftUI

struct BoardView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var game: PuzzleGame
    @State private var model = TesseractModel(velocities: [0, 0.12, 0, 0, 0, 0])
    @State private var dragsInFourthDimension = false
    @State private var rejectedTaps = 0

    private let onSolved: (Int) -> Void
    private let onNext: (PuzzleLevel) -> Void

    init(level: PuzzleLevel, onSolved: @escaping (Int) -> Void, onNext: @escaping (PuzzleLevel) -> Void) {
        _game = State(initialValue: PuzzleGame(level: level))
        self.onSolved = onSolved
        self.onNext = onNext
    }

    var body: some View {
        VStack(spacing: 12) {
            Text(message)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            TesseractView(model: model, dragsInFourthDimension: dragsInFourthDimension, board: board)
                .frame(minHeight: 180)

            if game.isSolved {
                SolvedCard(title: "Solved!", text: "\(game.moves) moves, the minimum is \(game.best).",
                           stars: game.stars, next: game.level.next, onNext: onNext)
            } else {
                controls
            }
        }
        .padding()
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    model.isPlaying.toggle()
                } label: {
                    Label(model.isPlaying ? "Stop turning" : "Turn slowly",
                          systemImage: model.isPlaying ? "pause.fill" : "play.fill")
                }
            }
        }
        .onAppear {
            if reduceMotion { model.isPlaying = false }
        }
        .onChange(of: game.isSolved) { _, isSolved in
            guard isSolved else { return }
            onSolved(game.stars)
            // The reward: the finished tesseract turns inside out.
            if !reduceMotion {
                model.velocities = RotationPreset.insideOut.velocities
                model.isPlaying = true
            }
        }
        .sensoryFeedback(.selection, trigger: game.moves)
        .sensoryFeedback(.error, trigger: rejectedTaps)
        .sensoryFeedback(.success, trigger: game.isSolved)
    }

    private var controls: some View {
        VStack(spacing: 12) {
            Text("Moves: \(game.moves) · Minimum: \(game.best)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)

            Picker("Drag to turn in", selection: $dragsInFourthDimension) {
                Text("Drag in 3D").tag(false)
                Text("Drag in 4D").tag(true)
            }
            .pickerStyle(.segmented)

            HStack(spacing: 10) {
                button("Undo", "arrow.uturn.backward") { game.undo() }
                    .disabled(!game.canUndo)
                button("Restart", "arrow.counterclockwise") { game.restart() }
                button("Hint", "lightbulb") { game.showHint() }
            }
        }
    }

    private func button(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .labelStyle(.titleAndIcon)
                .font(.subheadline)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
    }

    private var message: String {
        switch game.hint {
        case .corner: return "Hint: tap the corner with the green ring."
        case .stepBack: return "Hint: this way is a dead end. Go back a step."
        case nil: return game.level.kind.goal
        }
    }

    private var board: TesseractView.Board {
        var hint: Int?
        if case .corner(let corner) = game.hint { hint = corner }
        return TesseractView.Board(marks: game.marks, walkedEdges: game.walkedEdges, hint: hint) { corner in
            if !game.isSolved && !game.tap(corner) { rejectedTaps += 1 }
        }
    }
}
