//
//  ContentView.swift
//  SketchPets
//
//  Created by Zoe Hazan on 4/29/26.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            DrawingCanvasView()
                .tabItem {
                    Label("Draw", systemImage: "pencil.tip")
                }

            PetWorldView()
                .tabItem {
                    Label("World", systemImage: "house")
                }

            ShopView()
                .tabItem {
                    Label("Shop", systemImage: "storefront")
                }
        }
    }
}

#Preview {
    ContentView()
}
