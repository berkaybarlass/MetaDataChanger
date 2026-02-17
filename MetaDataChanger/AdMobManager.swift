#if ADS_ENABLED
//
//  AdMobManager.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 16.02.2026.
//

import SwiftUI
import GoogleMobileAds

// MARK: - Ad Unit IDs
enum AdUnitIDs {
    static let interstitial: String = {
        #if STAGING_MODE || DEBUG_MODE
        return "ca-app-pub-3940256099942544/4411468910"   // Google test interstitial ID
        #else
        return "ca-app-pub-3638271148641955/1390939729"   // Prod interstitial ID
        #endif
    }()

    static let banner: String = {
        #if STAGING_MODE || DEBUG_MODE
        return "ca-app-pub-3940256099942544/2934735716"   // Google test banner ID
        #else
        return "ca-app-pub-3638271148641955/7857544640"   // Prod banner ID
        #endif
    }()
}

// MARK: - Interstitial Ad Manager
@Observable
class InterstitialAdManager: NSObject {
    private var interstitialAd: InterstitialAd?
    var isAdReady: Bool { interstitialAd != nil }
    var isLoading = false

    private var sdkInitialized = false

    // Sonsuz retry'ı önlemek için: max 3 deneme, denemeler arası süre katlanır
    private var retryCount = 0
    private static let maxRetryCount = 3
    private var retryTask: Task<Void, Never>?

    override init() {
        super.init()
    }

    private func ensureSDKInitialized() {
        guard !sdkInitialized else { return }
        sdkInitialized = true
        MobileAds.shared.start()
    }

    func preloadAdIfNeeded() {
        guard interstitialAd == nil && !isLoading else { return }
        loadAd()
    }

    func loadAd() {
        guard !isLoading else { return }
        ensureSDKInitialized()
        isLoading = true

        InterstitialAd.load(
            with: AdUnitIDs.interstitial,
            request: Request()
        ) { [weak self] ad, error in
            guard let self else { return }
            self.isLoading = false
            if let error = error {
                #if DEBUG
                print("❌ Interstitial ad yüklenemedi: \(error.localizedDescription)")
                #endif
                self.scheduleRetryIfNeeded()
                return
            }
            self.retryCount = 0
            self.interstitialAd = ad
            self.interstitialAd?.fullScreenContentDelegate = self
            #if DEBUG
            print("✅ Interstitial ad hazır")
            #endif
        }
    }

    /// Exponential backoff retry: 3s → 6s → 12s, max 3 deneme
    private func scheduleRetryIfNeeded() {
        guard retryCount < Self.maxRetryCount else {
            #if DEBUG
            print("⚠️ Ad retry limiti aşıldı, daha fazla denenmeyecek.")
            #endif
            return
        }
        retryCount += 1
        let delay: TimeInterval = pow(2.0, Double(retryCount)) * 1.5  // 3s, 6s, 12s
        retryTask?.cancel()
        retryTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            await MainActor.run { self?.loadAd() }
        }
    }

    func showAd(completion: @escaping () -> Void) {
        if let ad = interstitialAd, let rootVC = Self.getRootViewController() {
            // Reklam hazır — göster
            self.adDismissCompletion = completion
            ad.present(from: rootVC)
        } else {
            // Reklam henüz yüklenmemiş — yükle, sonra göster
            self.adDismissCompletion = completion
            loadAndShowAd(completion: completion)
        }
    }

    private func loadAndShowAd(completion: @escaping () -> Void) {
        guard !isLoading else {
            // Zaten yükleniyor, biraz bekle sonra tekrar dene
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(1.5))
                guard let self else { completion(); return }
                if let ad = self.interstitialAd, let rootVC = Self.getRootViewController() {
                    self.adDismissCompletion = completion
                    ad.present(from: rootVC)
                } else {
                    completion()
                }
            }
            return
        }

        ensureSDKInitialized()
        isLoading = true

        InterstitialAd.load(
            with: AdUnitIDs.interstitial,
            request: Request()
        ) { [weak self] ad, error in
            guard let self else { completion(); return }
            self.isLoading = false

            if let error = error {
                #if DEBUG
                print("❌ Interstitial ad yüklenemedi (loadAndShow): \(error.localizedDescription)")
                #endif
                completion()
                return
            }

            self.interstitialAd = ad
            self.interstitialAd?.fullScreenContentDelegate = self

            Task { @MainActor [weak self] in
                guard let self else { completion(); return }
                if let ad = self.interstitialAd, let rootVC = Self.getRootViewController() {
                    self.adDismissCompletion = completion
                    ad.present(from: rootVC)
                } else {
                    completion()
                }
            }
        }
    }

    private var adDismissCompletion: (() -> Void)?

    private static func getRootViewController() -> UIViewController? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first(where: { $0.isKeyWindow }),
              let rootVC = window.rootViewController else {
            return nil
        }

        // Presented VC varsa onu döndür
        var topVC = rootVC
        while let presented = topVC.presentedViewController {
            topVC = presented
        }
        return topVC
    }
}

// MARK: - Full Screen Content Delegate
extension InterstitialAdManager: FullScreenContentDelegate {
    nonisolated func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        MainActor.assumeIsolated {
            interstitialAd = nil
            adDismissCompletion?()
            adDismissCompletion = nil
            retryCount = 0
            loadAd()
        }
    }

    nonisolated func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        MainActor.assumeIsolated {
            interstitialAd = nil
            adDismissCompletion?()
            adDismissCompletion = nil
            retryCount = 0
            loadAd()
        }
    }

    nonisolated func adWillPresentFullScreenContent(_ ad: FullScreenPresentingAd) {
        // no-op
    }
}

// MARK: - Banner Ad View (UIViewRepresentable)
struct BannerAdView: UIViewRepresentable {
    let adUnitID: String

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: largeAnchoredAdaptiveBanner(width: UIScreen.main.bounds.width))
        banner.adUnitID = adUnitID
        banner.rootViewController = Self.getRootViewController()
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {}

    private static func getRootViewController() -> UIViewController? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first(where: { $0.isKeyWindow }) else { return nil }
        return window.rootViewController
    }
}

#else
import Foundation
import SwiftUI

// Ads disabled — stub banner view
struct BannerAdView: View {
    let adUnitID: String
    var body: some View { EmptyView() }
}

enum AdUnitIDs {
    static let interstitial = ""
    static let banner       = ""
}

@Observable
class InterstitialAdManager: NSObject {
    var isAdReady: Bool { false }
    var isLoading = false

    override init() {
        super.init()
    }

    func preloadAdIfNeeded() {
        // no-op when ads are disabled
    }

    func loadAd() {
        // no-op when ads are disabled
    }

    func showAd(completion: @escaping () -> Void) {
        // Immediately continue when ads are disabled
        completion()
    }
}
#endif

