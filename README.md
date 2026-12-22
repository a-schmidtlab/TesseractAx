# TesseractAx – a window into the fourth dimension

An interactive iPhone app about the tesseract, the four-dimensional cube. SwiftUI, no dependencies, no network access.

![Rotating tesseract](docs/preview.gif)

| Tab | What it does |
| --- | --- |
| **Play** | 72 levels and a daily puzzle: *Visitors* (inspired by "Flatland"), *Lights* and *Path* |
| **Explore** | Rotating tesseract. Drag in 3D or 4D, pinch to zoom, set the speed of all six rotation planes, wireframe/solid, perspective/parallel |
| **Build** | Point → line → square → cube → tesseract |
| **Slices** | Exact 3D cross-sections while the tesseract passes through our space |
| **Learn** | Quiz, articles, user guide, privacy policy |

## Structure

```
TesseractAx/
├── Core/     Geometry, cross-sections, scene, model, games, quiz. No SwiftUI, unit tested
├── Views/    SwiftUI screens
└── PrivacyInfo.xcprivacy
TesseractAxTests/     Unit tests for Core
TesseractAxUITests/   Launch test
AppStore/             Store texts, review notes, privacy policy for the website
docs/                 Preview animation
```

Everything inside `TesseractAx/` is added to the app automatically by Xcode, so keep other files out of that folder.

## The mathematics

- **Tesseract:** the 16 points (±1, ±1, ±1, ±1). 32 edges of equal length, 24 squares, 8 cubes.
- **Rotation:** an orthogonal 4×4 matrix, advanced in small steps in the six planes XY, XZ, YZ, XW, YW and ZW. The steps are applied symmetrically (forwards and backwards with half the angle), so the motion does not depend on the frame rate.
- **Projection 4D → 3D → 2D:** two central projections, `(x, y, z) · d / (d − w)` with d = 3 and then the same with z and distance 8. The parallel mode drops w and z.
- **Cross-section w = const:** each crossed edge gives a corner, each square an edge and each cube a face of the resulting polyhedron. The tests check Euler's formula and that the volumes of all slices add up to 2⁴ = 16.

- **Lights:** the 16×16 matrix N of the rule satisfies N·N = 1 over {0, 1}, so every position has exactly one shortest solution.

## Building

Xcode 26 or later, iOS 17.2 or later. Open `TesseractAx.xcodeproj` and run the scheme *TesseractAx*. Tests: ⌘U.

The bundle identifier is still `net.schmidtlab.SofaRotator`, the project's former name, because the App Store Connect entry is tied to it.

## License

MIT, see [LICENSE](LICENSE). Copyright © 2025 Axel Schmidt.
