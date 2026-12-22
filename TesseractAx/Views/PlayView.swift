//
//  PlayView.swift
//  TesseractAx
//
//  Start screen: daily puzzle and level selection.
//

import SwiftUI

struct PlayView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model = TesseractModel()
    @State private var progress = PuzzleProgress()
    @State private var today = PuzzleLevel.dayNumber(Date())
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    TesseractView(model: model)
                        .frame(height: 230)
                        .allowsHitTesting(false)

                    dailyCard

                    ForEach(PuzzleKind.allCases) { kind in
                        levelCard(kind)
                    }
                }
                .padding()
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Play")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: PuzzleLevel.self) { level in
                GameView(level: level, progress: progress, today: today)
            }
        }
        .onAppear {
            if reduceMotion { model.isPlaying = false }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { today = PuzzleLevel.dayNumber(Date()) }
        }
    }

    private var dailyCard: some View {
        let level = PuzzleLevel.daily(day: today)
        let isSolved = progress.isSolved(day: today)
        let streak = progress.streak(today: today)
        return Card {
            HStack {
                Text("Daily puzzle")
                    .font(.headline)
                    .foregroundStyle(.cyan)
                Spacer()
                if streak > 0 {
                    Label("\(streak)", systemImage: "flame.fill")
                        .foregroundStyle(.orange)
                        .accessibilityLabel("\(streak) days in a row")
                }
            }
            NavigationLink(value: level) {
                Label(isSolved ? "Solved – play again" : "Play today's \(level.kind.title)",
                      systemImage: isSolved ? "checkmark.circle.fill" : "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(.black)
            .controlSize(.large)
        }
    }

    private func levelCard(_ kind: PuzzleKind) -> some View {
        Card {
            HStack {
                Text(kind.title)
                    .font(.headline)
                    .foregroundStyle(.cyan)
                Spacer()
                Label("\(progress.totalStars(kind))/\(3 * PuzzleLevel.count(kind))", systemImage: "star.fill")
                    .font(.subheadline)
                    .foregroundStyle(.yellow)
            }
            Text(kind.goal)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 56), spacing: 10)], spacing: 10) {
                ForEach(1...PuzzleLevel.count(kind), id: \.self) { number in
                    levelButton(kind, number)
                }
            }
        }
    }

    private func levelButton(_ kind: PuzzleKind, _ number: Int) -> some View {
        let level = PuzzleLevel.numbered(kind, number)
        let isUnlocked = progress.isUnlocked(kind, number)
        return NavigationLink(value: level) {
            VStack(spacing: 4) {
                if isUnlocked {
                    Text("\(number)")
                        .font(.headline)
                    Stars(count: progress.stars(level))
                } else {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(.gray)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Color(white: isUnlocked ? 0.2 : 0.13), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(isUnlocked ? "\(level.title), \(progress.stars(level)) stars" : "\(level.title), locked")
        .accessibilityIdentifier("\(kind.rawValue)-\(number)")
    }
}

/// Shows the right game and moves on to the next level.
struct GameView: View {
    @State private var level: PuzzleLevel
    private let progress: PuzzleProgress
    private let today: Int

    init(level: PuzzleLevel, progress: PuzzleProgress, today: Int) {
        _level = State(initialValue: level)
        self.progress = progress
        self.today = today
    }

    var body: some View {
        Group {
            if level.kind == .visitors {
                VisitorView(level: level, onSolved: record, onNext: { level = $0 })
            } else {
                BoardView(level: level, onSolved: record, onNext: { level = $0 })
            }
        }
        // A new level is a new game.
        .id(level)
        .navigationTitle(level.title)
        .navigationBarTitleDisplayMode(.inline)
        .background(Color.black.ignoresSafeArea())
    }

    private func record(stars: Int) {
        progress.record(level, stars: stars, today: today)
    }
}

#Preview {
    PlayView()
}
