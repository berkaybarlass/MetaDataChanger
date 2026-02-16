//
//  HomeView.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 16.02.2026.
//

import SwiftUI
import PhotosUI
import Photos
import ImageIO

// MARK: - Safe SF Symbol helper
@inline(__always)
func safeSystemImage(_ primary: String, fallback: String) -> Image {
    if UIImage(systemName: primary) != nil {
        return Image(systemName: primary)
    } else {
        return Image(systemName: fallback)
    }
}

struct HomeView: View {
    @State private var selectedImageData: Data?
    @State private var selectedImage: UIImage?
    @State private var selectedFileName: String = "Görsel"
    @State private var selectedAssetID: String?
    @State private var showMetadataView = false
    @State private var showPicker = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        headerSection
                        photoPickerSection
                        whySection
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
            .navigationDestination(isPresented: $showMetadataView) {
                if let data = selectedImageData {
                    MetadataView(
                        imageData: data,
                        fileName: selectedFileName,
                        originalAssetID: selectedAssetID,
                        onSaved: {
                            resetSelection()
                        }
                    )
                }
            }
        }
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

                Text("Hello!")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(AppColors.textPrimary)
            }

            Spacer()

            NavigationLink(destination: SettingsView()) {
                Image(systemName: "gearshape.fill")
                    .font(.title2)
                    .foregroundColor(AppColors.textSecondary)
                    .frame(width: 44, height: 44)
                    .background(AppColors.cardBackground)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(AppColors.cardBorder, lineWidth: 1)
                    )
            }
        }
        .padding(.top, 16)
    }

    // MARK: - Photo Picker
    private var photoPickerSection: some View {
        ZStack(alignment: .topTrailing) {
            Button {
                showPicker = true
            } label: {
                VStack(spacing: 16) {
                    if let selectedImage {
                        Image(uiImage: selectedImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 200)
                            .cornerRadius(12)
                    } else {
                        safeSystemImage("camera.fill.badge.plus", fallback: "camera.fill")
                            .font(.system(size: 48))
                            .foregroundColor(AppColors.accent)
                            .padding(.top, 20)

                        Text("No image selected")
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(AppColors.textPrimary)

                        Text("Upload a photo to proceed")
                            .font(.subheadline)
                            .foregroundColor(AppColors.textSecondary)
                            .padding(.bottom, 8)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(minHeight: 200)
                .background(AppColors.cardBackground)
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(AppColors.cardBorder, lineWidth: 1)
                )
            }

            // Çarpı butonu — sadece görsel seçiliyken göster
            if selectedImage != nil {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        resetSelection()
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(AppColors.textPrimary)
                        .frame(width: 28, height: 28)
                        .background(Color.black.opacity(0.6))
                        .clipShape(Circle())
                }
                .padding(12)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showPicker) {
            PHPickerView { data, fileName, assetID in
                guard let data else { return }
                Task {
                    let preview = await Task.detached(priority: .userInitiated) {
                        Self.downsampledImage(from: data, maxPixelSize: 400)
                    }.value
                    selectedImageData = data
                    selectedImage = preview
                    selectedFileName = fileName ?? "Görsel"
                    selectedAssetID = assetID
                    showMetadataView = true
                }
            }
        }
    }

    // MARK: - Downsampled Image
    private static func downsampledImage(from data: Data, maxPixelSize: CGFloat) -> UIImage? {
        let options: [CFString: Any] = [kCGImageSourceShouldCache: false]
        guard let source = CGImageSourceCreateWithData(data as CFData, options as CFDictionary) else {
            return nil
        }
        let downsampleOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, downsampleOptions as CFDictionary) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }

    // MARK: - Reset Selection After Save
    private func resetSelection() {
        selectedImageData = nil
        selectedImage = nil
        selectedFileName = "Görsel"
        selectedAssetID = nil
        showMetadataView = false
    }

    // MARK: - Why Section
    private var whySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("WHY EXIF STUDIO?")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(AppColors.accent)
                .tracking(2)
                .padding(.top, 8)

            InfoCard(
                icon: "shield.checkered",
                title: "Protect your privacy",
                description: "Clear your location and device information before sharing on social media."
            )

            InfoCard(
                icon: "info.circle.fill",
                title: "What is metadata?",
                description: "Digital signatures that include when, where, and with what settings the photo was taken."
            )

            InfoCard(
                icon: "wand.and.stars",
                title: "Quick Editing",
                description: "Update the date, time, and copyright information with a single tap."
            )
        }
    }
}

// MARK: - Info Card Component
struct InfoCard: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(AppColors.accent)
                .frame(width: 44, height: 44)
                .background(AppColors.iconBackground)
                .cornerRadius(12)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(AppColors.textPrimary)

                Text(description)
                    .font(.subheadline)
                    .foregroundColor(AppColors.textSecondary)
                    .lineLimit(3)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppColors.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppColors.cardBorder, lineWidth: 1)
        )
    }
}

#Preview {
    HomeView()
}

// MARK: - PHPickerView (UIViewControllerRepresentable)
/// PhotosPicker'ın aksine PHPickerViewController, NSItemProvider üzerinden
/// doğrudan orijinal dosya adını ve asset ID'sini güvenilir şekilde verir.
struct PHPickerView: UIViewControllerRepresentable {
    /// data: görsel binary, fileName: IMG_3243.jpg gibi orijinal ad, assetID: PHAsset local identifier
    var onSelected: (Data?, String?, String?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelected: onSelected)
    }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.filter = .images
        config.selectionLimit = 1
        // assetIdentifier'a erişmek için photoLibrary ile init etmek şart
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onSelected: (Data?, String?, String?) -> Void

        init(onSelected: @escaping (Data?, String?, String?) -> Void) {
            self.onSelected = onSelected
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let result = results.first else {
                onSelected(nil, nil, nil)
                return
            }

            // assetIdentifier → PHAsset → originalFilename
            let assetID = result.assetIdentifier

            // Dosya adını PHAsset üzerinden çek (en güvenilir yol)
            var fileName: String? = nil
            if let id = assetID {
                let assets = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil)
                if let asset = assets.firstObject {
                    let resources = PHAssetResource.assetResources(for: asset)
                    fileName = resources.first(where: { $0.type == .photo })?.originalFilename
                        ?? resources.first(where: { $0.type == .fullSizePhoto })?.originalFilename
                        ?? resources.first?.originalFilename
                }
            }

            // Görsel datasını yükle
            let provider = result.itemProvider
            if provider.hasItemConformingToTypeIdentifier("public.image") {
                provider.loadDataRepresentation(forTypeIdentifier: "public.image") { data, error in
                    DispatchQueue.main.async {
                        self.onSelected(data, fileName, assetID)
                    }
                }
            } else {
                DispatchQueue.main.async {
                    self.onSelected(nil, fileName, assetID)
                }
            }
        }
    }
}

