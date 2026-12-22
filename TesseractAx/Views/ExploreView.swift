//
//  ExploreView.swift
//  TesseractAx
//
//  Start screen: the rotating tesseract.
//

import SwiftUI

struct ExploreView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var model = TesseractModel()
    @State private var dragsInFourthDimension = false
    @State private var showsSettings = false
    @State private var hasStarted = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                TesseractView(model: model, dragsInFourthDimension: dragsInFourthDimension)

                WLegend()

                Picker("Drag to turn in", selection: $dragsInFourthDimension) {
                    Text("Drag in 3D").tag(false)
                    Text("Drag in 4D").tag(true)
                }
                .pickerStyle(.segmented)

                HStack(spacing: 12) {
                    Button {
                        model.isPlaying.toggle()
                    } label: {
                        Label(model.isPlaying ? "Pause" : "Rotate",
                              systemImage: model.isPlaying ? "pause.fill" : "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(.black)

                    Button {
                        model.reset()
                    } label: {
                        Label("Reset", systemImage: "arrow.counterclockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .controlSize(.large)
            }
            .padding()
            // Leave room for the tesseract at the largest text sizes.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Tesseract")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showsSettings = true
                    } label: {
                        Label("Settings", systemImage: "slider.horizontal.3")
                    }
                }
            }
            .sheet(isPresented: $showsSettings) {
                SettingsView(model: model)
                    .presentationDetents([.medium, .large])
                    .presentationBackgroundInteraction(.enabled(upThrough: .medium))
            }
        }
        .onAppear {
            // Respect the system setting "Reduce Motion": start paused, but let the user decide.
            guard !hasStarted else { return }
            hasStarted = true
            if reduceMotion { model.isPlaying = false }
        }
    }
}

/// Style, projection and the speeds of all six rotation planes.
struct SettingsView: View {
    @Bindable var model: TesseractModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Appearance") {
                    Picker("Style", selection: $model.style) {
                        Text("Wireframe").tag(RenderStyle.wireframe)
                        Text("Solid").tag(RenderStyle.solid)
                    }
                    .pickerStyle(.segmented)

                    Picker("Projection", selection: $model.projection) {
                        Text("Perspective").tag(ProjectionMode.perspective)
                        Text("Parallel").tag(ProjectionMode.parallel)
                    }
                    .pickerStyle(.segmented)
                }

                Section("Motion") {
                    ForEach(RotationPreset.allCases) { preset in
                        Button {
                            model.velocities = preset.velocities
                            model.isPlaying = true
                        } label: {
                            HStack {
                                Text(preset.title)
                                Spacer()
                                if model.velocities == preset.velocities {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                        .accessibilityAddTraits(model.velocities == preset.velocities ? .isSelected : [])
                    }

                    LabeledContent("Overall speed", value: "\(formatted(model.speed))×")
                    Slider(value: $model.speed, in: 0.1...3) {
                        Text("Overall speed")
                    }
                }

                Section {
                    ForEach(RotationPlane.allCases) { plane in
                        PlaneSlider(plane: plane, velocity: $model.velocities[plane.rawValue])
                    }
                    Button("Stop all planes") {
                        model.velocities = [Double](repeating: 0, count: RotationPlane.allCases.count)
                    }
                } header: {
                    Text("The six rotation planes")
                } footer: {
                    Text("Radians per second. The planes containing W turn the tesseract through the fourth dimension.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func formatted(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)))
    }
}

private struct PlaneSlider: View {
    let plane: RotationPlane
    @Binding var velocity: Double

    /// Makes it easy to stop a plane completely.
    private var snappedVelocity: Binding<Double> {
        Binding(
            get: { velocity },
            set: { velocity = abs($0) < 0.05 ? 0 : $0 }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("\(plane.name) plane")
                Text(plane.involvesW ? "4D" : "3D")
                    .font(.caption.bold())
                    .foregroundStyle(plane.involvesW ? Color.cyan : Color.secondary)
                Spacer()
                Text(velocity.formatted(.number.precision(.fractionLength(2))))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Slider(value: snappedVelocity, in: -1.5...1.5) {
                Text("\(plane.name) plane speed")
            }
        }
    }
}

#Preview {
    ExploreView()
}
