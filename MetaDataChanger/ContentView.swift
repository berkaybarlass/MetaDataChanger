//
//  ContentView.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 16.02.2026.
//

import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0

    private static let configureAppearance: Void = {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(AppColors.tabBarBackground)

        let normalAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor(AppColors.textSecondary)
        ]
        let selectedAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor(AppColors.accent)
        ]

        appearance.stackedLayoutAppearance.normal.iconColor = UIColor(AppColors.textSecondary)
        appearance.stackedLayoutAppearance.selected.iconColor = UIColor(AppColors.accent)
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = normalAttributes
        appearance.stackedLayoutAppearance.selected.titleTextAttributes = selectedAttributes

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }()

    init() {
        _ = Self.configureAppearance
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                HomeView()
                    .tabItem {
                        Image(systemName: "house.fill")
                        Text(String(localized: "tab.home"))
                    }
                    .tag(0)

                packagesTab
                    .tabItem {
                        Image(systemName: "shippingbox.fill")
                        Text(String(localized: "tab.packages"))
                    }
                    .tag(1)
            }

            // Banner reklam — TabBar'ın hemen üstünde (sadece Home tab'ında göster)
            if selectedTab == 0 {
                VStack(spacing: 0) {
                    Spacer()
                    homeBanner
                        .background(AppColors.tabBarBackground)
                        .padding(.bottom, tabBarHeight)
                }
                .ignoresSafeArea(edges: .bottom)
            }
        }
    }

    /// Cihazın TabBar yüksekliğini dinamik olarak hesaplar
    private var tabBarHeight: CGFloat {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else { return 49 }
        return window.safeAreaInsets.bottom + 49
    }

    /// ProfileView'ı net View tipine sarar — TabView içi init() belirsizliğini önler
    @ViewBuilder
    private var packagesTab: some View {
        ProfileView()
    }

    /// BannerAdView'ı net View tipine sarar — #if ADS_ENABLED tip çakışmasını önler
    @ViewBuilder
    private var homeBanner: some View {
        BannerAdView(adUnitID: AdUnitIDs.banner)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
    }
}

#Preview {
    ContentView()
}
