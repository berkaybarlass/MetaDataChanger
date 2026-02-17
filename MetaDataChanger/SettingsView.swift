//
//  SettingsView.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 16.02.2026.
//

import SwiftUI

struct SettingsView: View {
    var body: some View {
        ZStack {
            AppColors.background
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Spacer()

                Image(systemName: "gearshape.fill")
                    .font(.system(size: 56))
                    .foregroundColor(AppColors.textSecondary)

                Text(String(localized: "settings.title"))
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(AppColors.textPrimary)

                Text(String(localized: "settings.placeholder"))
                    .font(.subheadline)
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)

                Spacer()
            }
            .padding(.horizontal, 40)
        }
        .navigationTitle(String(localized: "settings.title"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(AppColors.background, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
