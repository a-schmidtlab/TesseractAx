//
//  TesseractView.swift
//  TesseractAx
//
//  Created by Axel Schmidt on 10.02.25.
//

import SwiftUI

/// The animated, touchable tesseract.
struct TesseractView: View {
    let model: TesseractModel
    /// If true, dragging turns the object through the fourth dimension.
    let dragsInFourthDimension: Bool
    /// Set while a game is played on the corners.
    let board: Board?

    struct Board {
        let marks: [CornerMark]
        let walkedEdges: Set<Int>
        let hint: Int?
        let onTap: (Int) -> Void
    }

    @State private var isVisible = false
    @State private var lastTranslation = CGSize.zero
    @State private var zoomAtStart: Double?
    // Unlike onEnded, gesture state is also reset when the system cancels a gesture,
    // for example when a second finger turns a drag into a pinch.
    @GestureState private var isDragActive = false
    @GestureState private var isZoomActive = false

    init(model: TesseractModel, dragsInFourthDimension: Bool = false, board: Board? = nil) {
        self.model = model
        self.board = board
        self.dragsInFourthDimension = dragsInFourthDimension
    }

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.animation(paused: !isVisible || !model.isPlaying)) { timeline in
                TesseractFrame(model: model, date: timeline.date, board: board)
            }
            .contentShape(Rectangle())
            .gesture(dragGesture(size: geometry.size))
            .simultaneousGesture(zoomGesture)
            .simultaneousGesture(tapGesture(size: geometry.size))
        }
        .onAppear { isVisible = true }
        .onDisappear {
            isVisible = false
            finishDrag()
            zoomAtStart = nil
        }
        .onChange(of: isDragActive) { _, isActive in
            if !isActive { finishDrag() }
        }
        .onChange(of: isZoomActive) { _, isActive in
            if !isActive { zoomAtStart = nil }
        }
        .accessibilityElement()
        .accessibilityLabel("Tesseract")
        .accessibilityIdentifier("tesseract-canvas")
        .accessibilityValue(model.isPlaying ? "Rotating" : "Paused")
        .accessibilityHint("Drag with one finger to turn, pinch to zoom")
        .accessibilityAddTraits(.isImage)
        .accessibilityChildren {
            if let board {
                ForEach(board.marks.indices.filter { board.marks[$0] != .removed }, id: \.self) { corner in
                    Button(Self.spokenName(of: corner, mark: board.marks[corner])) { board.onTap(corner) }
                }
            }
        }
    }

    private static func spokenName(of corner: Int, mark: CornerMark) -> String {
        let state: String
        switch mark {
        case .off, .removed: state = "off"
        case .lit: state = "lit"
        case .visited: state = "visited"
        case .current: state = "you are here"
        }
        return "Corner \(corner + 1), \(state)"
    }

    private func tapGesture(size: CGSize) -> some Gesture {
        SpatialTapGesture().onEnded { value in
            guard let board else { return }
            let renderer = SceneRenderer(size: size, zoom: model.zoom)
            let point = renderer.normalised(value.location)
            // A finger needs about 44 points.
            if let corner = model.corner(x: point.x, y: point.y, within: 30 / renderer.radius,
                                         where: { board.marks[$0] != .removed }) {
                board.onTap(corner)
            }
        }
    }

    private func dragGesture(size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 1)
            .updating($isDragActive) { _, state, _ in state = true }
            .onChanged { value in
                let side = max(Double(min(size.width, size.height)), 1)
                let dx = Double(value.translation.width - lastTranslation.width) / side
                let dy = Double(value.translation.height - lastTranslation.height) / side
                lastTranslation = value.translation
                model.drag(dx: dx, dy: dy, inFourthDimension: dragsInFourthDimension)
            }
            .onEnded { _ in finishDrag() }
    }

    private func finishDrag() {
        lastTranslation = .zero
        model.endDrag()
    }

    private var zoomGesture: some Gesture {
        MagnifyGesture()
            .updating($isZoomActive) { _, state, _ in state = true }
            .onChanged { value in
                let start = zoomAtStart ?? model.zoom
                zoomAtStart = start
                model.setZoom(start * Double(value.magnification))
            }
            .onEnded { _ in
                zoomAtStart = nil
                finishDrag()
            }
    }
}

/// One frame. Only this small view is re-evaluated by the animation.
private struct TesseractFrame: View {
    let model: TesseractModel
    let date: Date
    let board: TesseractView.Board?

    var body: some View {
        let scene = model.scene(at: date)
        let zoom = model.zoom
        Canvas { context, size in
            let renderer = SceneRenderer(size: size, zoom: zoom)
            if let board {
                renderer.draw(scene, board: board, in: context)
            } else {
                renderer.draw(scene, in: context)
            }
        }
    }
}

/// Draws a scene into a SwiftUI canvas.
struct SceneRenderer {
    let center: CGPoint
    let radius: Double

    init(size: CGSize, zoom: Double) {
        center = CGPoint(x: size.width / 2, y: size.height / 2)
        radius = Double(min(size.width, size.height)) / 2 * 0.96 * zoom
    }

    func draw(_ scene: TesseractScene, in context: GraphicsContext) {
        let hasSlice = !scene.slicePolygons.isEmpty
        // The tesseract steps back when a cross-section is shown inside it.
        let strength = hasSlice ? 0.35 : 1.0

        for polygon in scene.polygons {
            context.fill(path(polygon), with: .color(color(w: polygon.w).opacity(0.16 * strength)))
        }

        for line in scene.lines {
            let start = position(line.start)
            let end = position(line.end)
            let opacity = SceneStyle.opacity(depth: line.depth) * strength
            let gradient = Gradient(colors: [
                color(w: line.startW).opacity(opacity),
                color(w: line.endW).opacity(opacity),
            ])
            context.stroke(
                segment(start, end),
                with: .linearGradient(gradient, startPoint: start, endPoint: end),
                style: StrokeStyle(lineWidth: CGFloat(SceneStyle.lineWidth(depth: line.depth)), lineCap: .round)
            )
        }

        for dot in scene.dots {
            let p = position(dot.point)
            let r = CGFloat(SceneStyle.lineWidth(depth: dot.point.depth) * 1.3)
            let circle = Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r))
            context.fill(circle, with: .color(color(w: dot.w).opacity(strength)))
        }

        let orange = color(SceneStyle.slice)
        for polygon in scene.slicePolygons {
            context.fill(path(polygon), with: .color(orange.opacity(0.22)))
        }
        for line in scene.sliceLines {
            context.stroke(
                segment(position(line.start), position(line.end)),
                with: .color(orange.opacity(SceneStyle.opacity(depth: line.depth))),
                style: StrokeStyle(lineWidth: CGFloat(SceneStyle.lineWidth(depth: line.depth) + 0.6), lineCap: .round)
            )
        }
    }

    /// The tesseract as a game board.
    func draw(_ scene: TesseractScene, board: TesseractView.Board, in context: GraphicsContext) {
        for line in scene.lines {
            let edge = Tesseract.edges[line.edge]
            let isWalked = board.walkedEdges.contains(line.edge)
            let isOutside = board.marks[edge.a] == .removed || board.marks[edge.b] == .removed
            let width = SceneStyle.lineWidth(depth: line.depth)
            let opacity = isWalked ? 1 : SceneStyle.opacity(depth: line.depth) * (isOutside ? 0.15 : 0.75)
            let lineColor = isWalked ? Color.yellow : color(w: (line.startW + line.endW) / 2)
            context.stroke(
                segment(position(line.start), position(line.end)),
                with: .color(lineColor.opacity(opacity)),
                style: StrokeStyle(lineWidth: CGFloat(isWalked ? width + 2 : width), lineCap: .round)
            )
        }

        // Far corners first, so that near ones cover them.
        for index in scene.dots.indices.sorted(by: { scene.dots[$0].point.depth < scene.dots[$1].point.depth }) {
            let dot = scene.dots[index]
            let center = position(dot.point)
            let size = 6.0 + 1.6 * SceneStyle.lineWidth(depth: dot.point.depth)
            switch board.marks[index] {
            case .removed:
                continue
            case .off:
                context.fill(circle(center, size), with: .color(.black))
                context.stroke(circle(center, size), with: .color(color(w: dot.w)), lineWidth: 2.5)
            case .lit:
                context.fill(circle(center, size * 1.9), with: .color(.yellow.opacity(0.22)))
                context.fill(circle(center, size), with: .color(.yellow))
            case .visited:
                context.fill(circle(center, size * 0.8), with: .color(.yellow))
            case .current:
                context.fill(circle(center, size * 1.1), with: .color(.yellow))
                context.stroke(circle(center, size * 1.7), with: .color(.white), lineWidth: 2.5)
            }
            if board.hint == index {
                context.stroke(circle(center, size * 2.2), with: .color(.green),
                               style: StrokeStyle(lineWidth: 4, dash: [6, 4]))
            }
        }
    }

    private func circle(_ center: CGPoint, _ radius: Double) -> Path {
        let r = CGFloat(radius)
        return Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r))
    }

    /// The inverse of `position(_:)`.
    func normalised(_ point: CGPoint) -> (x: Double, y: Double) {
        (Double(point.x - center.x) / radius, Double(center.y - point.y) / radius)
    }

    /// Normalised coordinates have y pointing up, the screen has y pointing down.
    private func position(_ p: Projector.Point) -> CGPoint {
        CGPoint(x: center.x + CGFloat(p.x * radius), y: center.y - CGFloat(p.y * radius))
    }

    private func segment(_ start: CGPoint, _ end: CGPoint) -> Path {
        var path = Path()
        path.move(to: start)
        path.addLine(to: end)
        return path
    }

    private func path(_ polygon: TesseractScene.Polygon) -> Path {
        var path = Path()
        path.addLines(polygon.points.map { position($0) })
        path.closeSubpath()
        return path
    }

    private func color(w: Double) -> Color {
        color(SceneStyle.color(w: w))
    }

    private func color(_ rgb: SceneStyle.RGB) -> Color {
        Color(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }
}
