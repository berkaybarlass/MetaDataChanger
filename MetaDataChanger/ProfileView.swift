//
//  ProfileView.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 16.02.2026.
//

import SwiftUI

struct ProfileView: View {
    var body: some View {
        ZStack {
            AppColors.background
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    headerSection
                    comingSoonCard
                    featureList
                    bannerSection
                    Spacer().frame(height: 120)
                }
                .padding(.horizontal, 20)
            }
        }
        .navigationBarHidden(true)
    }

    // MARK: - Header
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("MetaData Change Studio")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(AppColors.accent)
                    .tracking(2)

                Text(String(localized: "profile.title"))
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(AppColors.textPrimary)
            }
            Spacer()

            // Paket ikonu — shippingbox ile uyumlu
            ZStack {
                Circle()
                    .fill(AppColors.iconBackground)
                    .frame(width: 44, height: 44)
                    .overlay(
                        Circle().stroke(AppColors.cardBorder, lineWidth: 1)
                    )
                Image(systemName: "shippingbox.fill")
                    .font(.body)
                    .foregroundColor(AppColors.accent)
            }
        }
        .padding(.top, 16)
        .padding(.bottom, 24)
    }

    // MARK: - Coming Soon Card
    private var comingSoonCard: some View {
        VStack(spacing: 20) {
            // İkon + badge
            ZStack(alignment: .topTrailing) {
                ZStack {
                    Circle()
                        .fill(AppColors.iconBackground)
                        .frame(width: 80, height: 80)

                    Image(systemName: "shippingbox.fill")
                        .font(.system(size: 36, weight: .medium))
                        .foregroundStyle(AppColors.accent)
                }

                // "Yakında" badge
                Text("Yakında")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(AppColors.background)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(AppColors.accent)
                    .clipShape(Capsule())
                    .offset(x: 8, y: -4)
            }
            .padding(.top, 8)

            VStack(spacing: 8) {
                Text("Paketler Yakında")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(AppColors.textPrimary)
                    .multilineTextAlignment(.center)

                Text("Toplu düzenleme, özel ön ayarlar ve daha fazlasını içeren premium paketler yakında burada listelenecek.")
                    .font(.subheadline)
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 24)
        .background(AppColors.cardBackground)
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(AppColors.accent.opacity(0.25), lineWidth: 1)
        )
        .padding(.bottom, 16)
    }

    // MARK: - Feature List
    private var featureList: some View {
        VStack(spacing: 0) {
            featureRow(
                icon: "photo.stack.fill",
                text: "Toplu metadata düzenleme"
            )
            AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
            featureRow(
                icon: "slider.horizontal.3",
                text: "Özel ön ayarlar ve şablonlar"
            )
            AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
            featureRow(
                icon: "hand.raised.fill",
                text: "Reklamsız kullanım"
            )
        }
        .background(AppColors.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppColors.cardBorder, lineWidth: 0.5)
        )
        .padding(.bottom, 24)
    }

    private func featureRow(icon: String, text: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.body)
                .foregroundColor(AppColors.accent)
                .frame(width: 32, height: 32)
                .background(AppColors.iconBackground)
                .cornerRadius(8)

            Text(text)
                .font(.subheadline)
                .foregroundColor(AppColors.textPrimary)

            Spacer()

            Image(systemName: "lock.fill")
                .font(.caption)
                .foregroundColor(AppColors.textSecondary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    // MARK: - Banner Reklam
    @ViewBuilder
    private var bannerSection: some View {
        BannerAdView(adUnitID: AdUnitIDs.banner)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(AppColors.cardBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(AppColors.cardBorder, lineWidth: 0.5)
            )
    }
}

#Preview {
    ProfileView()
}
