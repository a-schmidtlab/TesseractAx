//
//  SlicesView.swift
//  TesseractAx
//
//  The tesseract passes through our space and we see its exact 3D cross-sections.
//

import SwiftUI

struct SlicesView: View {
    private enum Approach: String, CaseIterable, Identifiable {
        case cube = "Cube first"
        case square = "Square first"
        case edge = "Edge first"
        case corner = "Corner first"

        var id: String { rawValue }

        /// The direction that points along the fourth axis.
        var direction: Vector4 {
            switch self {
            case .cube: return Vector4(1, 0, 0, 0)
            case .square: return Vector4(1, 1, 0, 0)
            case .edge: return Vector4(1, 1, 1, 0)
            case .corner: return Vector4(1, 1, 1, 1)
            }
        }

        var rotation: Rotation4 { .aligningWithW(direction) }
    }

    private static let range = -2.0...2.0

    private static func makeModel() -> TesseractModel {
        let model = TesseractModel(velocities: [0, 0.3, 0, 0, 0, 0],
                                   rotation: TesseractModel.tilted(Approach.corner.rotation))
        model.slicePosition = 1.3
        return model
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model = SlicesView.makeModel()
    @State private var approach = Approach.corner
    @State private var position = 1.3
    @State private var isSweeping = false

    /// Turning the view in 3D does not change the shape, so it can be computed from the approach.
    private var section: CrossSection {
        let rotation = approach.rotation
        return CrossSection(vertices: Tesseract.vertices.map { rotation.apply($0) },
                            position: CrossSection.snappedToCentre(position))
    }

    var body: some View {
        let section = self.section

        NavigationStack {
            VStack(spacing: 14) {
                TesseractView(model: model)
                    .frame(minHeight: 140)

                ScrollingCard {
                    Text(section.name)
                        .font(.headline)
                        .foregroundStyle(.orange)
                    Text("\(section.points.count) corners · \(section.edges.count) edges · \(section.faces.count) faces")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("A flat creature sees a cube falling through its world as a changing polygon. We see a tesseract as a changing solid – the orange one.")
                        .font(.footnote)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Picker("Direction", selection: $approach) {
                    ForEach(Approach.allCases) { approach in
                        Text(approach.rawValue).tag(approach)
                    }
                }
                .pickerStyle(.menu)

                Slider(value: $position, in: Self.range) {
                    Text("Position in the fourth dimension")
                } minimumValueLabel: {
                    Text("−2").font(.caption)
                } maximumValueLabel: {
                    Text("+2").font(.caption)
                } onEditingChanged: { isEditing in
                    // The finger takes over from the running animation.
                    if isEditing { isSweeping = false }
                }

                Button {
                    isSweeping.toggle()
                } label: {
                    Label(isSweeping ? "Stop" : "Let it pass through",
                          systemImage: isSweeping ? "stop.fill" : "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(.black)
                .controlSize(.large)
            }
            .padding()
            // Leave room for the tesseract at the largest text sizes.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Slices")
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear {
            if reduceMotion { model.velocities = [Double](repeating: 0, count: 6) }
        }
        .onDisappear { isSweeping = false }
        .onChange(of: position) { _, newValue in
            model.slicePosition = CrossSection.snappedToCentre(newValue)
        }
        .onChange(of: approach) { _, newValue in
            model.reset(to: TesseractModel.tilted(newValue.rotation))
        }
        .task(id: isSweeping) {
            await sweep()
        }
    }

    /// Moves the slice once from the near to the far end, at a constant speed.
    private func sweep() async {
        guard isSweeping else { return }
        if position <= Self.range.lowerBound + 0.05 { position = Self.range.upperBound }
        let start = position
        let clock = ContinuousClock()
        let begin = clock.now
        while !Task.isCancelled && position > Self.range.lowerBound {
            try? await Task.sleep(for: .milliseconds(16))
            if Task.isCancelled { return }
            let seconds = begin.duration(to: clock.now) / .seconds(1)
            position = max(start - 0.5 * seconds, Self.range.lowerBound)
        }
        isSweeping = false
    }
}

#Preview {
    SlicesView()
}
