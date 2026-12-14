//
//  Magickal_ClockApp.swift
//  Magickal Clock
//
//  Created by Mark Pemburn on 12/9/26.
//

import SwiftUI

@main
struct MagickalClockApp: App {
    @State private var isReady = false
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                if isReady {
                    ContentView()
                        .transition(.opacity)
                }

                if showSplash {
                    SplashScreenView(isLoadingComplete: isReady)
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .background(Color.black.ignoresSafeArea())
            .task {
                // Run heavy setup off the main actor so SwiftUI can draw the splash screen first
                await Task.detached(priority: .userInitiated) {
                    await Self.loadInitialData()
                }.value

                // Ensure the splash screen is visible for a brief moment if loading was instant
                withAnimation(.easeOut(duration: 0.35)) {
                    isReady = true
                }

                try? await Task.sleep(for: .milliseconds(350))
                withAnimation(.easeOut(duration: 0.25)) {
                    showSplash = false
                }
            }
        }
    }

    private static func loadInitialData() async {
        try? await Task.sleep(for: .seconds(1.5))
    }
}
