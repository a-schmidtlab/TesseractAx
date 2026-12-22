//
//  Quiz.swift
//  TesseractAx
//

import Foundation

struct QuizQuestion {
    let text: String
    let answers: [String]
    let correct: Int
    let explanation: String

    static let all: [QuizQuestion] = [
        QuizQuestion(
            text: "How many corners does a tesseract have?",
            answers: ["8", "12", "16", "24"], correct: 2,
            explanation: "Every new dimension doubles the corners: 1, 2, 4, 8, 16. In general an n-dimensional cube has 2ⁿ corners."),
        QuizQuestion(
            text: "What are the 3D “sides” of a tesseract?",
            answers: ["6 squares", "8 cubes", "16 cubes", "24 pyramids"], correct: 1,
            explanation: "A square is bounded by 4 lines, a cube by 6 squares and a tesseract by 8 cubes – two for each of its four directions."),
        QuizQuestion(
            text: "How many edges meet in each corner of a tesseract?",
            answers: ["2", "3", "4", "6"], correct: 2,
            explanation: "One for each dimension. That is why there are 16 · 4 / 2 = 32 edges – each edge has two ends."),
        QuizQuestion(
            text: "In how many independent planes can you rotate in 4D space?",
            answers: ["6", "3", "4", "8"], correct: 0,
            explanation: "One for each pair of axes: XY, XZ, YZ, XW, YW and ZW. In 3D there are three pairs, which is why we can get away with speaking of three axes."),
        QuizQuestion(
            text: "In the perspective view one cube looks smaller. Why?",
            answers: ["It really is smaller", "It is a slice of the big one", "It is moving faster", "It is farther away in the fourth direction"], correct: 3,
            explanation: "All eight cubes have the same size. As with a distant house, things farther away along w are drawn smaller."),
        QuizQuestion(
            text: "What does an XW rotation leave unchanged?",
            answers: ["The X and W coordinates", "The Y and Z coordinates", "Only the W coordinate", "Nothing"], correct: 1,
            explanation: "X and W trade places, Y and Z stay as they are. In 4D a simple rotation keeps a whole plane fixed, not just an axis."),
        QuizQuestion(
            text: "A tesseract passes through our space corner first. What do we see first?",
            answers: ["A small cube", "A small octahedron", "A small tetrahedron", "A flat square"], correct: 2,
            explanation: "Four edges leave the corner, so the first slice has four corners: a tetrahedron. Try it in the Slices tab."),
        QuizQuestion(
            text: "And exactly half-way through, still corner first?",
            answers: ["A regular octahedron", "A cube", "A sphere", "A tetrahedron"], correct: 0,
            explanation: "The slice through the centre meets six corners of the tesseract at once. They form a regular octahedron."),
        QuizQuestion(
            text: "How many square faces does a tesseract have?",
            answers: ["6", "12", "16", "24"], correct: 3,
            explanation: "Eight cubes with six squares each give 48, but every square is shared by two cubes: 48 / 2 = 24."),
        QuizQuestion(
            text: "What does a parallel projection preserve?",
            answers: ["All lengths", "All angles", "Parallel edges stay parallel", "The size of every cube"], correct: 2,
            explanation: "Lengths and angles are distorted, but parallel lines remain parallel. In perspective they run towards a vanishing point."),
    ]
}
