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
            PlayView()
                .tabItem { Label("Play", systemImage: "gamecontroller") }
            ExploreView()
                .tabItem { Label("Explore", systemImage: "cube.transparent") }
            DimensionsView()
                .tabItem { Label("Build", systemImage: "square.stack.3d.up") }
            SlicesView()
                .tabItem { Label("Slices", systemImage: "scissors") }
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
