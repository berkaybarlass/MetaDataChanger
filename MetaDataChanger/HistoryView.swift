//
//  HistoryView.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 16.02.2026.
//

import SwiftUI

struct HistoryView: View {
    var body: some View {
        ZStack {
            AppColors.background
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Spacer()

                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 56))
                    .foregroundColor(AppColors.textSecondary)

                Text("Gecmis")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(AppColors.textPrimary)

                Text("Duzenlenen gorseller burada gorunecek.")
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
    HistoryView()
}
