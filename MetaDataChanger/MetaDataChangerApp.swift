//
//  MetaDataChangerApp.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 16.02.2026.
//

import SwiftUI
import AppTrackingTransparency
import Photos

@main
struct MetaDataChangerApp: App {
    @State private var adManager = InterstitialAdManager()
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()
                    .environment(adManager)
                    // Test ortamlarında ekranın köşesine ortam etiketi göster
                    .overlay(alignment: .topTrailing) {
                        if let badge = AppEnvironment.displayBadge {
                            Text(badge)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(AppEnvironment.isDebug ? Color.orange : Color.purple)
                                .clipShape(Capsule())
                                .padding(.top, 56)
                                .padding(.trailing, 12)
                                .allowsHitTesting(false)
                        }
                    }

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
                // 1. ATT izni iste
                await requestTrackingPermission()
                // 2. ATT onayından hemen sonra fotoğraf kütüphanesi izni iste
                await requestPhotoLibraryPermission()
                // 3. Reklamları önceden yükle
                adManager.preloadAdIfNeeded()
            }
        }
    }

    /// ATT izni iste (iOS 14+)
    /// Dialog gösterilebilmesi için kısa bir bekleme gerekli
    private func requestTrackingPermission() async {
        try? await Task.sleep(for: .milliseconds(500))
        await withCheckedContinuation { continuation in
            ATTrackingManager.requestTrackingAuthorization { _ in
                continuation.resume()
            }
        }
    }

    /// Fotoğraf kütüphanesi izni iste.
    /// Kullanıcı daha önce izin verdiyse veya reddettiyse sistem dialog göstermez.
    private func requestPhotoLibraryPermission() async {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        guard status == .notDetermined else { return }
        await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { _ in
                continuation.resume()
            }
        }
    }
}
