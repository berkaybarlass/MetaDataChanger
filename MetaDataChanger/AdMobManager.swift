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
    // ⚠️ TEST ID'leri - Yayına almadan önce gerçek ID'lerle değiştirin!
    static let interstitial = "ca-app-pub-3940256099942544/4411468910"  // Google test interstitial ID
    static let banner       = "ca-app-pub-3940256099942544/2934735716"  // Google test banner ID
}

// MARK: - Interstitial Ad Manager
@Observable
class InterstitialAdManager: NSObject {
    private var interstitialAd: InterstitialAd?
    var isAdReady: Bool { interstitialAd != nil }
    var isLoading = false

    private var sdkInitialized = false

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
            self?.isLoading = false
            if let error = error {
                print("❌ Interstitial ad yüklenemedi: \(error.localizedDescription)")
                // Yükleme başarısız olursa 3 sn sonra tekrar dene
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    self?.loadAd()
                }
                return
            }
            self?.interstitialAd = ad
            self?.interstitialAd?.fullScreenContentDelegate = self
            print("✅ Interstitial ad hazır")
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
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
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
                print("❌ Interstitial ad yüklenemedi: \(error.localizedDescription)")
                completion()
                return
            }

            self.interstitialAd = ad
            self.interstitialAd?.fullScreenContentDelegate = self

            DispatchQueue.main.async {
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
            loadAd()
        }
    }

    nonisolated func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        MainActor.assumeIsolated {
            interstitialAd = nil
            adDismissCompletion?()
            adDismissCompletion = nil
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
        let banner = BannerView(adSize: currentOrientationAnchoredAdaptiveBanner(width: UIScreen.main.bounds.width))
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

