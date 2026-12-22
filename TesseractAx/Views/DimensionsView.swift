//
//  DimensionsView.swift
//  TesseractAx
//
//  Builds the tesseract step by step: point, line, square, cube, tesseract.
//

import SwiftUI

struct DimensionsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model = TesseractModel(velocities: RotationPreset.threeD.velocities, dimension: 0)

    private struct Step {
        let name: String
        let text: String
    }

    private let steps = [
        Step(name: "Point", text: "No length, no width, no height. There is nowhere to go."),
        Step(name: "Line", text: "Pull the point in one direction. Its two copies become the ends of a line."),
        Step(name: "Square", text: "Pull the line in a new direction, at right angles to the first."),
        Step(name: "Cube", text: "Pull the square out of its plane. A flat creature could not imagine this direction."),
        Step(name: "Tesseract", text: "Pull the cube in a direction at right angles to all three we know. The old and the new cube are the same size – one just looks smaller because it is farther away in the fourth dimension."),
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                TesseractView(model: model)
                    .frame(minHeight: 140)

                ScrollingCard {
                    Text("\(model.dimension)D – \(steps[model.dimension].name)")
                        .font(.headline)
                        .foregroundStyle(.cyan)
                    Text(steps[model.dimension].text)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(countsText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Picker("Dimension", selection: $model.dimension) {
                    ForEach(0..<5, id: \.self) { n in
                        Text("\(n)D").tag(n)
                    }
                }
                .pickerStyle(.segmented)

                Button {
                    model.dimension = model.dimension == 4 ? 0 : model.dimension + 1
                } label: {
                    Text(model.dimension == 4 ? "Start again" : "Add a dimension")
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
            .navigationTitle("Build a Tesseract")
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear {
            // Growing is triggered by the user; the constant turning is optional.
            if reduceMotion { model.velocities = [Double](repeating: 0, count: 6) }
        }
    }

    private var countsText: String {
        let n = model.dimension
        let parts = [("corners", 0), ("edges", 1), ("squares", 2), ("cubes", 3)]
            .filter { $0.1 <= n }
            .map { "\(CubeCounts.elements(ofDimension: $0.1, inCube: n)) \($0.0)" }
        return parts.joined(separator: " · ")
    }
}

#Preview {
    DimensionsView()
}
