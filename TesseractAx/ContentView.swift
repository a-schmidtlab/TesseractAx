//
//  ContentView.swift
//  TesseractAx
//
//  Created by Axel Schmidt on 10.02.25.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            ExploreView()
                .tabItem { Label("Explore", systemImage: "cube.transparent") }
            DimensionsView()
                .tabItem { Label("Build", systemImage: "square.stack.3d.up") }
            SlicesView()
                .tabItem { Label("Slices", systemImage: "scissors") }
            QuizView()
                .tabItem { Label("Quiz", systemImage: "questionmark.circle") }
            LearnView()
                .tabItem { Label("Learn", systemImage: "book") }
        }
        .tint(.cyan)
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
}
