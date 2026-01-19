//
//  FlashcardsApp.swift
//  Flashcards
//
//  Created by Adam Kuzma on 1/14/26.
//

import SwiftUI

@main
struct FlashcardsApp: App {
    @State private var appState = AppState()
    
    init() {
        // Debug: Print all available fonts to find PostScript names
        for family in UIFont.familyNames.sorted() {
            print("Family: \(family)")
            for name in UIFont.fontNames(forFamilyName: family) {
                print("  → \(name)")
            }
        }
    }
    
    var body: some Scene {
        WindowGroup {
            MainView()
                .environment(appState)
                .preferredColorScheme(.light)
                .persistentSystemOverlays(.visible)
        }
    }
}
