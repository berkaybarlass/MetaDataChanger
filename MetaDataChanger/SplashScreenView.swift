//
//  SplashScreenView.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 16.02.2026.
//

import SwiftUI

struct SplashScreenView: View {
    @State private var logoScale: CGFloat = 0.7
    @State private var logoOpacity: Double = 0
    @State private var titleOpacity: Double = 0
    @State private var subtitleOpacity: Double = 0
    @State private var glowRadius: CGFloat = 0

    var body: some View {
        ZStack {
            // Arka plan
            AppColors.background
                .ignoresSafeArea()

            // Arka planda hafif bir parlama efekti
            Circle()
                .fill(AppColors.accent.opacity(0.08))
                .frame(width: 320, height: 320)
                .blur(radius: 60)
                .scaleEffect(logoScale)

            VStack(spacing: 20) {
                // İkon
                ZStack {
                    Circle()
                        .fill(AppColors.iconBackground)
                        .frame(width: 100, height: 100)
                        .shadow(color: AppColors.accent.opacity(0.4), radius: glowRadius, x: 0, y: 0)

                    Image(systemName: "photo.badge.checkmark")
                        .font(.system(size: 44, weight: .medium))
                        .foregroundStyle(AppColors.accent)
                }
                .scaleEffect(logoScale)
                .opacity(logoOpacity)

                VStack(spacing: 8) {
                    // Uygulama adı
                    Text("MetaData Changer")
                        .font(.system(size: 28, weight: .bold, design: .default))
                        .foregroundColor(AppColors.textPrimary)
                        .opacity(titleOpacity)

                    // Alt yazı
                    Text(String(localized: "splash.welcome"))
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(AppColors.accent)
                        .tracking(1.5)
                        .opacity(subtitleOpacity)
                }
            }
        }
        .onAppear {
            animateIn()
        }
    }

    private func animateIn() {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
            logoScale = 1.0
            logoOpacity = 1.0
        }

        withAnimation(.easeOut(duration: 0.5).delay(0.3)) {
            titleOpacity = 1.0
        }

        withAnimation(.easeOut(duration: 0.5).delay(0.5)) {
            subtitleOpacity = 1.0
        }

        withAnimation(.easeInOut(duration: 1.0).delay(0.4)) {
            glowRadius = 20
        }
    }
}

#Preview {
    SplashScreenView()
}
