//
//  LearnView.swift
//  TesseractAx
//
//  Background reading, user guide and privacy policy. Works offline.
//

import SwiftUI

struct LearnView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("The app") {
                    NavigationLink("How to use this app") { GuideArticle() }
                }
                Section("Test yourself") {
                    NavigationLink("Quiz") { QuizView() }
                }
                Section("The fourth dimension") {
                    NavigationLink("Welcome to the 4th dimension") { WelcomeArticle() }
                    NavigationLink("What a tesseract is made of") { StructureArticle() }
                    NavigationLink("Rotating in four dimensions") { RotationArticle() }
                    NavigationLink("From 4D to your screen") { ProjectionArticle() }
                    NavigationLink("Slicing a tesseract") { SliceArticle() }
                    NavigationLink("Flatland") { FlatlandArticle() }
                    NavigationLink("Historical journey") { HistoryArticle() }
                }
                Section("About") {
                    NavigationLink("Privacy policy") { PrivacyArticle() }
                    NavigationLink("About this app") { AboutArticle() }
                }
            }
            .navigationTitle("Learn")
        }
    }
}

// MARK: - Building blocks

private struct Article<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                content
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct Headline: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.system(.title3, design: .rounded).bold())
            .foregroundStyle(.cyan)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Monospaced formula that scrolls sideways instead of wrapping.
private struct Formula: View {
    let text: String
    let spoken: String

    var body: some View {
        Card {
            ScrollView(.horizontal, showsIndicators: false) {
                Text(text)
                    .font(.system(.callout, design: .monospaced))
                    .foregroundStyle(.cyan)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }
}

// MARK: - Articles

private struct GuideArticle: View {
    var body: some View {
        Article(title: "How to use this app") {
            Headline("Play")
            Text("""
            • **Visitors**: something from a higher dimension passes through your world. Move the slider, study the slices and find out who it is. The first twelve levels take place in Flatland, the others in our own space.
            • **Lights**: a tap switches a corner and its four neighbours. Light up all 16.
            • **Path**: walk along the edges and visit every bright corner exactly once. Tap the previous corner to step back.
            • There is a new **daily puzzle** every day. Three stars mean: perfect and without help.
            """)

            Headline("Explore")
            Text("""
            • **Drag** to turn the tesseract. With **Drag in 3D** you turn it like any object in your hand. With **Drag in 4D** you turn it through the fourth dimension.
            • **Pinch** to zoom.
            • **Settings** lets you choose a motion, set the speed of all six rotation planes, and switch between wireframe and solid, perspective and parallel projection.
            """)

            Headline("Build")
            Text("Grow a point into a line, a square, a cube and finally a tesseract – one dimension at a time.")

            Headline("Slices")
            Text("Move the slider to push the tesseract through our space. The orange solid is the part we would see. Choose which side goes first.")

            Headline("Learning strategy")
            Text("""
            1. Start with the motion **3D only** to see how an ordinary rotation looks.
            2. Stop all planes and switch on **XW** alone. Watch the inner cube move out and become the outer one.
            3. Switch to **parallel** projection and look for the eight cubes.
            4. Try **double rotation**: two planes turn at once and no direction stands still. This is impossible in 3D.
            """)
        }
    }
}

private struct WelcomeArticle: View {
    var body: some View {
        Article(title: "Welcome") {
            Text("""
            Have you ever wondered what it would be like to have an extra dimension? We live in a world with three dimensions – up/down, left/right, and forward/backward. Every movement you make, every object you see, exists within these three dimensions. But what if there was more?

            If you draw a square on a piece of paper, that is a two-dimensional shape. If you pull that square up off the paper, you create a cube. The cube is what you get when you extend a square into a new dimension.

            What happens when you extend a cube into a fourth dimension? The shape you get is called a tesseract or hypercube. We cannot physically see it, just as a flat paper creature could not see a full cube. But we can understand it through its shadow, and that is what you see in this app.

            It is like being a detective, piecing together clues about something we cannot directly see. Just as we can understand a cube by looking at its shadows, we can understand a tesseract by watching how its shadow changes as it rotates through four-dimensional space.

            It is natural if this seems mind-bending at first. Even mathematicians needed time to wrap their heads around it. Let your imagination work alongside the mathematics.
            """)

            Headline("An ant on a sheet of paper")
            Text("""
            Consider an ant living on a flat piece of paper. Forward, backward, left and right are its only possible movements. The concept of “up” would be as incomprehensible to the ant as a fourth dimension is to us.

            If a cube were to pass through the ant's world, it would appear as a series of changing shapes that come out of nowhere and vanish again. The Slices tab shows the same for a tesseract that passes through our world.
            """)
        }
    }
}

private struct StructureArticle: View {
    var body: some View {
        Article(title: "Structure") {
            Text("Every step follows the same pattern: take the previous shape and extend it in a new direction, perpendicular to all previous ones. The corners double each time.")

            Card {
                Grid(alignment: .trailing, horizontalSpacing: 14, verticalSpacing: 8) {
                    GridRow {
                        Text("").gridColumnAlignment(.leading)
                        Text("corners")
                        Text("edges")
                        Text("squares")
                        Text("cubes")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    ForEach(Array(["Point", "Line", "Square", "Cube", "Tesseract"].enumerated()), id: \.offset) { n, name in
                        GridRow {
                            Text(name)
                            ForEach(0..<4, id: \.self) { k in
                                Text("\(CubeCounts.elements(ofDimension: k, inCube: n))")
                                    .monospacedDigit()
                            }
                        }
                    }
                }
                .font(.subheadline)
            }

            Text("""
            The 16 corners of the tesseract in this app are all combinations of +1 and −1 for the four coordinates x, y, z and w. Two corners are joined by an edge if they differ in exactly one coordinate, so all 32 edges have the same length.

            The eight cubes are the “sides” of the tesseract, as six squares are the sides of a cube. Every square belongs to exactly two cubes.
            """)

            Headline("Inner and outer cube")
            Text("""
            In the perspective view you often see a small cube inside a large one. Both have the same size. The small one is farther away in the fourth dimension, so it is drawn smaller, just as the back of a glass box looks smaller than its front.

            The lines between them are edges like all others. They run along the fourth dimension. The six distorted shapes between the inner and the outer cube are the remaining six cubes, seen at an angle.
            """)
        }
    }
}

private struct RotationArticle: View {
    var body: some View {
        Article(title: "Rotation") {
            Text("""
            In our everyday world we say that something rotates around a line, its axis. In four dimensions this no longer works. What always works is to say that a rotation happens **in a plane**: two directions trade places, and everything perpendicular to them stays where it is.

            In 3D only a line is left over, so we call it the axis. In 4D a whole plane is left over. There are six independent planes:
            """)

            Card {
                Text("**XY** – like the hands of a clock")
                Text("**XZ** – like a revolving door")
                Text("**YZ** – like a somersault")
                Text("**XW, YW, ZW** – new motions that are impossible in 3D")
            }

            Headline("The rotation matrix")
            Text("A rotation by the angle θ in the XW plane multiplies every point by this matrix. X and W are mixed, Y and Z are untouched:")
            Formula(
                text: """
                ⎛ cos θ   0   0  −sin θ ⎞
                ⎜   0     1   0     0   ⎟
                ⎜   0     0   1     0   ⎟
                ⎝ sin θ   0   0   cos θ ⎠
                """,
                spoken: "Rotation matrix for the X W plane: x prime equals x cosine theta minus w sine theta, w prime equals x sine theta plus w cosine theta, y and z stay the same")

            Headline("Turning inside out")
            Text("When the tesseract turns in a plane that contains W, the inner cube moves towards us in the fourth dimension, grows, and becomes the outer cube. Nothing is bent or stretched. Only the shadow changes its shape.")

            Headline("Double rotation")
            Text("In 4D two planes can be completely perpendicular and share only a single point, for example XY and ZW. An object can turn in both at once. Then only its centre stays still.")
        }
    }
}

private struct ProjectionArticle: View {
    var body: some View {
        Article(title: "Projection") {
            Text("Your screen is flat, so the tesseract has to lose two dimensions. That happens in two steps, 4D → 3D → 2D, and both work like a camera: things farther away get smaller.")

            Formula(
                text: "(x, y, z)  ·  d / (d − w)",
                spoken: "x, y, z times d divided by d minus w")
            Text("Here d is the distance of the eye in the fourth dimension; this app uses d = 3. A point with a large w is close to the eye and gets enlarged. The second step does the same with the ordinary depth z.")

            Headline("Parallel projection")
            Text("The parallel projection simply leaves out w and then z. There is no size difference between near and far. In return, edges that are parallel in 4D stay parallel on the screen.")

            Headline("What the colours mean")
            WLegend()
            Text("Colour shows the position along the fourth dimension, the one that is hardest to see. Brightness and line width show the ordinary depth.")
        }
    }
}

private struct SliceArticle: View {
    var body: some View {
        Article(title: "Slices") {
            Text("""
            A projection is a shadow of the whole tesseract. A slice is something different: the exact part of it that lies in our space at one moment.

            Cut a cube with a plane and you get a polygon, from a triangle up to a hexagon. Cut a tesseract with our space and you get a solid.
            """)
            Card {
                Text("**Cube first** – a cube appears, stays unchanged and vanishes")
                Text("**Square first** – a square opens into a box and closes again")
                Text("**Edge first** – a triangular prism grows into a hexagonal prism")
                Text("**Corner first** – tetrahedron, truncated tetrahedron, regular octahedron and back")
            }
            Text("The app computes these solids exactly. Each edge that crosses our space gives a corner of the slice, each square gives an edge, and each cube gives a face.")
        }
    }
}

private struct FlatlandArticle: View {
    var body: some View {
        Article(title: "Flatland") {
            Text("""
            In 1884 the English schoolmaster Edwin A. Abbott published a small book called “Flatland: A Romance of Many Dimensions”. Its narrator is a Square who lives in a world as flat as a sheet of paper.

            One evening a stranger appears in his closed house: a circle that comes out of nowhere, grows, shrinks and disappears. It is a Sphere, passing through the plane of Flatland. The Square only understands when the Sphere lifts him out of his world and he sees it from above.

            Then the Square asks the obvious question: if there is a third dimension, why not a fourth? The Sphere does not want to hear about it.
            """)

            Headline("You are the Square")
            Text("The game “Visitors” puts you in his place. First you live in Flatland and meet solids such as the Sphere. Then you are back in our space, and the visitors come from the fourth dimension. What you see of them is exactly what the Square would call impossible.")

            Headline("What to look for")
            Text("""
            • Does the slice appear as a point, an edge or all at once?
            • Does it grow steadily, or fast at first and then slowly?
            • Is the second half a mirror image of the first?
            • What is the largest number of sides or faces?
            """)
        }
    }
}

private struct HistoryArticle: View {
    var body: some View {
        Article(title: "History") {
            Headline("The 1800s")
            Text("""
            • Around 1850 Ludwig Schläfli describes the regular bodies of four-dimensional space, among them the tesseract.
            • In 1884 Edwin Abbott Abbott publishes “Flatland”, a story about a square that meets a sphere.
            • In 1888 Charles Howard Hinton coins the word “tesseract”.
            """)
            Headline("The 1900s")
            Text("""
            • Alicia Boole Stott explores the slices of four-dimensional bodies with cardboard models.
            • In 1908 Hermann Minkowski unites space and time into a four-dimensional spacetime, the stage for Einstein's theory of relativity. There the fourth dimension is time. In this app it is one more direction in space.
            • Artists such as Marcel Duchamp are fascinated by the idea. In 1954 Salvador Dalí paints a crucifixion on an unfolded tesseract.
            """)
            Headline("Today")
            Text("Computer graphics let us turn higher-dimensional objects with a finger. Spaces with many dimensions are everyday tools in physics, statistics and computer science.")

            Card {
                Text("“The only way of discovering the limits of the possible is to venture a little way past them into the impossible.”")
                    .italic()
                Text("Arthur C. Clarke")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Card {
                Text("“In mathematics you don't understand things. You just get used to them.”")
                    .italic()
                Text("attributed to John von Neumann")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct PrivacyArticle: View {
    var body: some View {
        Article(title: "Privacy policy") {
            Text("""
            TesseractAx does not collect, transmit or share any personal data. It contains no advertising, no tracking and no third-party code, and it works without an internet connection.

            The app stores your game progress and your best quiz score. Both stay on your device and are removed when you delete the app.

            If you have chosen to share diagnostics with app developers in the iOS settings, Apple may provide anonymous crash reports. Apple's privacy policy applies to these.
            """)
            Link("Privacy policy on the web",
                 destination: URL(string: "https://a-schmidtlab.github.io/TesseractAx/privacy-policy.html")!)
            Headline("Contact")
            Link("tesseractax@schmidtlab.net", destination: URL(string: "mailto:tesseractax@schmidtlab.net")!)
        }
    }
}

private struct AboutArticle: View {
    var body: some View {
        Article(title: "About") {
            Text("TesseractAx is an interactive introduction to four-dimensional geometry.")
            VStack(alignment: .trailing, spacing: 8) {
                Text("This App is for Silke")
                Text("So Long, and Thanks for All the Fish")
                    .italic()
                Text("– Axel Schmidt (Berlin, 2025)")
            }
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

#Preview {
    LearnView()
        .preferredColorScheme(.dark)
}
