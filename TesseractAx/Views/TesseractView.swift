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

    @State private var isVisible = false
    @State private var lastTranslation = CGSize.zero
    @State private var zoomAtStart: Double?
    // Unlike onEnded, gesture state is also reset when the system cancels a gesture,
    // for example when a second finger turns a drag into a pinch.
    @GestureState private var isDragActive = false
    @GestureState private var isZoomActive = false

    init(model: TesseractModel, dragsInFourthDimension: Bool = false) {
        self.model = model
        self.dragsInFourthDimension = dragsInFourthDimension
    }

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.animation(paused: !isVisible || !model.isPlaying)) { timeline in
                TesseractFrame(model: model, date: timeline.date)
            }
            .contentShape(Rectangle())
            .gesture(dragGesture(size: geometry.size))
            .simultaneousGesture(zoomGesture)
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

    var body: some View {
        let scene = model.scene(at: date)
        let zoom = model.zoom
        Canvas { context, size in
            SceneRenderer(size: size, zoom: zoom).draw(scene, in: context)
        }
    }
}

/// Draws a scene into a SwiftUI canvas.
private struct SceneRenderer {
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
