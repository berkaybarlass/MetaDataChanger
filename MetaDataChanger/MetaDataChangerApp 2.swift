//
//  MetaDataChangerApp.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 16.02.2026.
//

import SwiftUI

@main
struct MetaDataChangerApp: App {
    @State private var adManager = InterstitialAdManager()
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()
                    .environment(adManager)

                if showSplash {
                    SplashScreenView()
                        .transition(
                            .asymmetric(
                                insertion: .opacity,
                                removal: .opacity.combined(with: .scale(scale: 1.05))
                            )
                        )
                        .zIndex(1)
                }
            }
            .animation(.easeInOut(duration: 0.4), value: showSplash)
            .task {
                try? await Task.sleep(for: .seconds(1.5))
                showSplash = false
                // Splash biter bitmez interstitial reklamı önceden yükle
                adManager.preloadAdIfNeeded()
            }
        }
    }
}
