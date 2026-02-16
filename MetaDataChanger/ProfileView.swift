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

            VStack(spacing: 16) {
                Spacer()

                Image(systemName: "person.circle.fill")
                    .font(.system(size: 56))
                    .foregroundColor(AppColors.textSecondary)

                Text("Profil")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(AppColors.textPrimary)

                Text("Profil ayarlariniz burada gorunecek.")
                    .font(.subheadline)
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)

                Spacer()
            }
            .padding(.horizontal, 40)
        }
    }
}

#Preview {
    ProfileView()
}
