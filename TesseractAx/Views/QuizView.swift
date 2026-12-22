//
//  QuizView.swift
//  TesseractAx
//

import SwiftUI

struct QuizView: View {
    @AppStorage("bestQuizScore") private var bestScore = 0
    @State private var index = 0
    @State private var score = 0
    @State private var chosen: Int?

    private let questions = QuizQuestion.all

    var body: some View {
        // Shown inside the navigation of the Learn tab.
        Group {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if index < questions.count {
                        questionView(questions[index])
                    } else {
                        resultView
                    }
                }
                .padding()
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Quiz")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    @ViewBuilder
    private func questionView(_ question: QuizQuestion) -> some View {
        ProgressView(value: Double(index), total: Double(questions.count)) {
            Text("Question \(index + 1) of \(questions.count)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }

        Text(question.text)
            .font(.title3.bold())

        ForEach(question.answers.indices, id: \.self) { answer in
            Button {
                choose(answer, in: question)
            } label: {
                HStack {
                    Text(question.answers[answer])
                        .multilineTextAlignment(.leading)
                    Spacer()
                    if let symbol = symbol(for: answer, in: question) {
                        Image(systemName: symbol)
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .tint(buttonColor(for: answer, in: question))
            .allowsHitTesting(chosen == nil)
            .accessibilityValue(spokenResult(for: answer, in: question))
        }

        if let chosen {
            Card {
                Text(chosen == question.correct ? "Correct!" : "Not quite")
                    .font(.headline)
                    .foregroundStyle(chosen == question.correct ? Color.green : Color.orange)
                Text(question.explanation)
            }

            Button {
                next()
            } label: {
                Text(index + 1 < questions.count ? "Next question" : "Show result")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(.black)
            .controlSize(.large)
        }
    }

    private var resultView: some View {
        VStack(spacing: 20) {
            Image(systemName: "cube.transparent")
                .font(.system(size: 72))
                .foregroundStyle(.cyan)
                .accessibilityHidden(true)
            Text("\(score) of \(questions.count) correct")
                .font(.title.bold())
            Text("Best result: \(bestScore)")
                .foregroundStyle(.secondary)
            Button {
                index = 0
                score = 0
                chosen = nil
            } label: {
                Text("Play again")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(.black)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    private func choose(_ answer: Int, in question: QuizQuestion) {
        guard chosen == nil else { return }
        chosen = answer
        if answer == question.correct { score += 1 }
    }

    private func next() {
        chosen = nil
        index += 1
        if index == questions.count { bestScore = max(bestScore, score) }
    }

    private func symbol(for answer: Int, in question: QuizQuestion) -> String? {
        guard let chosen else { return nil }
        if answer == question.correct { return "checkmark.circle.fill" }
        return answer == chosen ? "xmark.circle.fill" : nil
    }

    private func buttonColor(for answer: Int, in question: QuizQuestion) -> Color {
        guard let chosen else { return .cyan }
        if answer == question.correct { return .green }
        return answer == chosen ? .orange : .gray
    }

    private func spokenResult(for answer: Int, in question: QuizQuestion) -> String {
        guard let chosen else { return "" }
        if answer == question.correct { return "Correct answer" }
        return answer == chosen ? "Your answer, wrong" : ""
    }
}

#Preview {
    QuizView()
}
