//
//  Puzzle.swift
//  TesseractAx
//
//  Two games played on the corners and edges of the tesseract. No SwiftUI.
//

import Foundation
import Observation

/// Small deterministic random generator, so that a level looks the same on every device.
struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    /// SplitMix64
    mutating func next(below bound: Int) -> Int {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return Int((z ^ (z >> 31)) % UInt64(bound))
    }

    mutating func shuffled(_ items: [Int]) -> [Int] {
        var result = items
        for i in stride(from: result.count - 1, to: 0, by: -1) { result.swapAt(i, next(below: i + 1)) }
        return result
    }
}

extension Tesseract {
    /// The four corners joined to `vertex` by an edge: flip one coordinate each.
    static func neighbours(of vertex: Int) -> [Int] { (0..<4).map { vertex ^ (1 << $0) } }

    static func edgeIndex(_ p: Int, _ q: Int) -> Int? {
        edges.firstIndex { $0.a == min(p, q) && $0.b == max(p, q) }
    }
}

enum PuzzleKind: String, CaseIterable, Identifiable {
    case visitors, lights, path

    var id: String { rawValue }

    var title: String {
        switch self {
        case .visitors: return "Visitors"
        case .lights: return "Lights"
        case .path: return "Path"
        }
    }

    var goal: String {
        switch self {
        case .visitors: return "Something from a higher dimension passes through your world. You only see slices. Who is it?"
        case .lights: return "Light up all 16 corners. A tap switches a corner and its four neighbours."
        case .path: return "Visit every bright corner exactly once. You can only walk along edges."
        }
    }

    /// Visitors: chapter and difficulty. Lights: taps needed. Path: corners to visit.
    fileprivate var sizes: [Int] {
        switch self {
        case .visitors: return Array(1...24)
        case .lights: return [1, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 7, 7, 7, 8, 8, 9, 9, 10, 10]
        case .path: return [4, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13, 14, 14, 15, 15, 16, 16]
        }
    }
}

struct PuzzleLevel: Hashable {
    let kind: PuzzleKind
    /// 1, 2, 3 … or nil for a daily puzzle.
    let number: Int?
    let seed: UInt64
    let size: Int
    let title: String

    static func numbered(_ kind: PuzzleKind, _ number: Int) -> PuzzleLevel {
        PuzzleLevel(kind: kind, number: number,
                    seed: UInt64(number) * 1_000 + UInt64(PuzzleKind.allCases.firstIndex(of: kind)!),
                    size: kind.sizes[number - 1], title: "\(kind.title) \(number)")
    }

    static func count(_ kind: PuzzleKind) -> Int { kind.sizes.count }

    /// One puzzle per calendar day, taking turns between the three games.
    static func daily(day: Int) -> PuzzleLevel {
        let seed = UInt64(1_000_000 + max(day, 0))
        let kind = PuzzleKind.allCases[max(day, 0) % 3]
        let size: Int
        switch kind {
        case .visitors: size = 20 + max(day, 0) / 3 % 4
        case .lights: size = 6
        case .path: size = 14
        }
        return PuzzleLevel(kind: kind, number: nil, seed: seed, size: size, title: "Daily puzzle")
    }

    /// Days since 1 January 2001 in the user's calendar.
    static func dayNumber(_ date: Date, calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 43_200))
        return calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: date)).day ?? 0
    }

    var next: PuzzleLevel? {
        guard let number, number < Self.count(kind) else { return nil }
        return .numbered(kind, number + 1)
    }
}

/// How one corner is shown during a game.
enum CornerMark {
    case off, lit, visited, current, removed
}

/// The state of one game of "Lights" or "Path".
@Observable
final class PuzzleGame {
    enum Hint: Equatable {
        case corner(Int)
        case stepBack
    }

    let level: PuzzleLevel
    /// Corners that take part, as a bit mask. Always all 16 for "Lights".
    let open: Int
    /// The corners tapped (lights) or visited (path), oldest first.
    private(set) var history: [Int]
    private(set) var hint: Hint?
    private(set) var hintsUsed = 0

    @ObservationIgnored private let startLit: Int
    private static let all = 0xFFFF

    init(level: PuzzleLevel) {
        precondition(level.kind != .visitors, "use VisitorGame")
        self.level = level
        var random = SeededRandom(seed: level.seed)
        switch level.kind {
        case .lights:
            // Tapping these corners solves the level, and no other set does.
            let solution = random.shuffled(Array(0..<16)).prefix(level.size)
            startLit = solution.reduce(Self.all) { $0 ^ Self.toggled(by: $1) }
            open = Self.all
            history = []
        case .path, .visitors:
            let first = random.next(below: 16)
            var walk = [first]
            _ = Self.extend(&walk, to: level.size, random: &random)
            open = walk.reduce(0) { $0 | 1 << $1 }
            startLit = 0
            history = [first]
        }
    }

    // MARK: State

    var lit: Int { history.reduce(startLit) { $0 ^ Self.toggled(by: $1) } }

    var moves: Int { level.kind == .lights ? history.count : history.count - 1 }

    /// The smallest possible number of moves.
    var best: Int { level.kind == .lights ? level.size : level.size - 1 }

    var isSolved: Bool {
        level.kind == .lights ? lit == Self.all : history.count == level.size
    }

    /// 3 = perfect and without hints.
    var stars: Int {
        guard isSolved else { return 0 }
        if hintsUsed == 0 && moves == best { return 3 }
        return hintsUsed <= 2 && moves <= best + 4 ? 2 : 1
    }

    var marks: [CornerMark] {
        let lit = self.lit
        return (0..<16).map { corner in
            switch level.kind {
            case .lights: return lit >> corner & 1 == 1 ? .lit : .off
            case .path, .visitors:
                if open >> corner & 1 == 0 { return .removed }
                if corner == history.last { return .current }
                return history.contains(corner) ? .visited : .off
            }
        }
    }

    /// Indices of the edges walked so far.
    var walkedEdges: Set<Int> {
        guard level.kind == .path else { return [] }
        return Set(zip(history, history.dropFirst()).compactMap { Tesseract.edgeIndex($0, $1) })
    }

    // MARK: Moves

    /// Returns false if the move is not allowed.
    @discardableResult
    func tap(_ corner: Int) -> Bool {
        guard !isSolved, (0..<16).contains(corner) else { return false }
        if level.kind == .path {
            if history.count >= 2 && corner == history[history.count - 2] {
                undo()
                return true
            }
            guard open >> corner & 1 == 1, !history.contains(corner),
                  Tesseract.neighbours(of: history[history.count - 1]).contains(corner) else { return false }
        }
        history.append(corner)
        hint = nil
        return true
    }

    var canUndo: Bool { moves > 0 && !isSolved }

    func undo() {
        guard canUndo else { return }
        history.removeLast()
        hint = nil
    }

    func restart() {
        history = level.kind == .lights ? [] : [history[0]]
        hint = nil
        hintsUsed = 0
    }

    func showHint() {
        guard !isSolved, hint == nil else { return }
        hintsUsed += 1
        switch level.kind {
        case .lights:
            hint = Self.solution(lit: lit).first.map { .corner($0) }
        case .path, .visitors:
            var walk = history
            hint = Self.complete(&walk, open: open, size: level.size) ? .corner(walk[history.count]) : .stepBack
        }
    }

    // MARK: Mathematics

    /// The corner itself and its four neighbours.
    static func toggled(by corner: Int) -> Int {
        Tesseract.neighbours(of: corner).reduce(1 << corner) { $0 | 1 << $1 }
    }

    /// The corners that have to be tapped to light up everything.
    ///
    /// Let N be the 16×16 matrix over {0, 1} that describes what each tap switches.
    /// On the tesseract N·N = 1: applying the rule twice brings everything back. So N is its
    /// own inverse, every position has exactly one solution, and it is found by "tapping"
    /// all corners that are still dark.
    static func solution(lit: Int) -> [Int] {
        let dark = all & ~lit
        let taps = (0..<16).filter { dark >> $0 & 1 == 1 }.reduce(0) { $0 ^ toggled(by: $1) }
        return (0..<16).filter { taps >> $0 & 1 == 1 }
    }

    /// Grows a random walk that never visits a corner twice.
    private static func extend(_ walk: inout [Int], to size: Int, random: inout SeededRandom) -> Bool {
        if walk.count == size { return true }
        for corner in random.shuffled(Tesseract.neighbours(of: walk[walk.count - 1])) where !walk.contains(corner) {
            walk.append(corner)
            if extend(&walk, to: size, random: &random) { return true }
            walk.removeLast()
        }
        return false
    }

    /// Completes a walk through all open corners, if possible.
    private static func complete(_ walk: inout [Int], open: Int, size: Int) -> Bool {
        if walk.count == size { return true }
        for corner in Tesseract.neighbours(of: walk[walk.count - 1])
        where open >> corner & 1 == 1 && !walk.contains(corner) {
            walk.append(corner)
            if complete(&walk, open: open, size: size) { return true }
            walk.removeLast()
        }
        return false
    }
}

/// Stars and solved daily puzzles. Stored on the device only.
@Observable
final class PuzzleProgress {
    private struct Saved: Codable {
        var stars: [String: Int] = [:]
        var days: Set<Int> = []
    }

    private static let key = "puzzleProgress"
    private var saved: Saved
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        saved = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) } ?? Saved()
    }

    func stars(_ level: PuzzleLevel) -> Int { saved.stars[Self.id(level)] ?? 0 }

    func totalStars(_ kind: PuzzleKind) -> Int {
        (1...PuzzleLevel.count(kind)).reduce(0) { $0 + stars(.numbered(kind, $1)) }
    }

    /// Three unsolved levels are always open, so nobody gets stuck.
    func isUnlocked(_ kind: PuzzleKind, _ number: Int) -> Bool {
        let solvedBefore = (1..<max(number, 1)).filter { stars(.numbered(kind, $0)) > 0 }.count
        return number - 1 - solvedBefore < 3
    }

    func isSolved(day: Int) -> Bool { saved.days.contains(day) }

    /// Number of days in a row, ending today or yesterday.
    func streak(today: Int) -> Int {
        var day = isSolved(day: today) ? today : today - 1
        var count = 0
        while isSolved(day: day) {
            count += 1
            day -= 1
        }
        return count
    }

    /// Keeps the best result. `stars` is 0 for an unsolved level.
    func record(_ level: PuzzleLevel, stars newStars: Int, today: Int) {
        guard newStars > 0 else { return }
        if level.number == nil {
            saved.days.insert(today)
        } else {
            saved.stars[Self.id(level)] = max(stars(level), newStars)
        }
        if let data = try? JSONEncoder().encode(saved) { defaults.set(data, forKey: Self.key) }
    }

    private static func id(_ level: PuzzleLevel) -> String { "\(level.kind.rawValue)-\(level.number ?? 0)" }
}
