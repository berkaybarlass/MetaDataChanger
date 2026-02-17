//
//  MetadataView.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 16.02.2026.
//

import SwiftUI
import Photos
import ImageIO
import MapKit
import CoreLocation

struct MetadataView: View {
    let imageData: Data
    var fileName: String = "Görsel"
    var originalAssetID: String?       // PHAsset local identifier to delete on save
    var onSaved: (() -> Void)? = nil

    @State private var metadataItems: [MetadataItem] = []
    @State private var editedValues: [UUID: String] = [:]   // pending edits
    @State private var deletedItemIDs: Set<UUID> = []        // pending deletions
    @State private var isEditMode = false
    @State private var modifiedData: Data?
    @State private var showShareSheet = false
    @State private var showRemoveAllAlert = false
    @State private var showRemoveGPSAlert = false
    @State private var showSavedToast = false
    @State private var showCopiedToast = false
    @State private var galleryFileName: String?

    // GPS derived values
    @State private var gpsLatitude: Double?
    @State private var gpsLongitude: Double?
    @State private var gpsAltitude: Double?
    @State private var gpsHeading: Double?
    @State private var gpsAddress: String?
    @State private var gpsRegion: MKCoordinateRegion = .init(center: CLLocationCoordinate2D(latitude: 0, longitude: 0), span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02))
    @State private var lastDragUpdate: Date = .distantPast
    @State private var showMapEditor = false
    
    // GPS editable text fields
    @State private var gpsLatText: String = ""
    @State private var gpsLonText: String = ""
    @State private var gpsAltText: String = ""
    @State private var gpsHeadingText: String = ""

    // IPTC editable fields
    @State private var iptcAuthor: String = ""
    @State private var iptcTitle: String = ""
    @State private var iptcDescription: String = ""
    @State private var iptcComment: String = ""
    @State private var iptcKeywords: String = ""
    @State private var iptcCopyright: String = ""

    // Cached preview image
    @State private var cachedPreviewImage: UIImage?

    // Uygulama içi metadata panosu (singleton, 5 dk TTL)
    private var metaClipboard: MetadataClipboard { MetadataClipboard.shared }
    // Kalan süreyi göstermek için timer
    @State private var clipboardRemainingSeconds: TimeInterval = 0
    @State private var clipboardTimerTask: Task<Void, Never>? = nil

    @State private var hasUnsavedChanges = false
    @State private var isSaving = false
    @State private var isLoadingMetadata = true
    @State private var showSaveError = false
    @State private var saveErrorMessage = ""
    @State private var showSaveConfirmation = false

    @Environment(\.dismiss) private var dismiss
    @Environment(InterstitialAdManager.self) private var adManager

    @State private var cachedGroupedItems: [(MetadataCategory, [MetadataItem])] = []
    @State private var cachedGroupedItemsNoGPS: [(MetadataCategory, [MetadataItem])] = []
    @State private var cachedFileSize: String = ""

    @State private var regroupTask: Task<Void, Never>? = nil
    @State private var lastPreviewDataSize: Int = -1
    @State private var lastPreviewDataHash: Int = 0

    private func iptcBinding(_ field: Binding<String>) -> Binding<String> {
        Binding(
            get: { field.wrappedValue },
            set: { newValue in
                field.wrappedValue = newValue
                if !isLoadingMetadata { hasUnsavedChanges = true }
            }
        )
    }

    private func recomputeGroupedItems() {
        let deletedIDs = deletedItemIDs
        let activeItems = metadataItems.filter { !deletedIDs.contains($0.id) }
        let grouped = Dictionary(grouping: activeItems) { $0.category }
        let order: [MetadataCategory] = [.imageProperties, .exif, .camera, .gps, .copyright]
        cachedGroupedItems = order.compactMap { cat in
            guard let items = grouped[cat], !items.isEmpty else { return nil }
            return (cat, items)
        }
        cachedGroupedItemsNoGPS = cachedGroupedItems.filter { $0.0 != .gps }
    }
    
    private func scheduleRecomputeGroupedItems() {
        regroupTask?.cancel()
        regroupTask = Task { @MainActor in
            // small debounce to coalesce rapid state changes
            try? await Task.sleep(for: .milliseconds(50))
            guard !Task.isCancelled else { return }
            recomputeGroupedItems()
        }
    }

    var body: some View {
        ZStack {
            AppColors.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Custom top bar
                topBar

                ScrollView {
                    VStack(spacing: 0) {
                        // Title
                        Text("EXIF Studio")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(AppColors.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 20)
                            .padding(.top, 12)
                            .padding(.bottom, 16)

                        // Top actions: Copy/Paste/Clear metadata
                        HStack(spacing: 8) {
                            Button {
                                copyAllMetadataToClipboard()
                            } label: {
                                Label(String(localized: "metadata.copy_all"), systemImage: "doc.on.doc")
                                    .font(.footnote)
                            }
                            .buttonStyle(.bordered)

                            Button {
                                pasteMetadataFromClipboard()
                            } label: {
                                VStack(spacing: 2) {
                                    Label(String(localized: "metadata.paste_all"), systemImage: "doc.on.clipboard")
                                        .font(.footnote)
                                    if metaClipboard.hasValidContent && clipboardRemainingSeconds > 0 {
                                        Text(remainingTimeLabel(clipboardRemainingSeconds))
                                            .font(.system(size: 9, weight: .medium))
                                            .foregroundColor(AppColors.accent)
                                            .monospacedDigit()
                                    }
                                }
                            }
                            .buttonStyle(.bordered)
                            .disabled(!metaClipboard.hasValidContent)
                            .opacity(metaClipboard.hasValidContent ? 1 : 0.4)

                            Button(role: .destructive) {
                                showRemoveAllAlert = true
                            } label: {
                                Label(String(localized: "metadata.remove_all"), systemImage: "trash")
                                    .font(.footnote)
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .tint(AppColors.accent)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 12)

                        // Image preview card
                        imagePreviewCard

                        // GPS Section rendered separately after Image Properties
                        ForEach(cachedGroupedItemsNoGPS, id: \.0) { category, items in
                            metadataSection(category: category, items: items)
                            if category == .imageProperties {
                                gpsSection()
                                    .padding(.top, 8)
                            }
                        }

                        // IPTC Section (custom fields) at bottom
                        iptcSection
                            .padding(.top, 8)

                        // Bottom spacer
                        Spacer().frame(height: 100)
                    }
                }
                .scrollDismissesKeyboard(.interactively)
            }

            // Loading / Saving overlay
            if isSaving || isLoadingMetadata {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()

                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(AppColors.accent)
                    Text(isLoadingMetadata ? String(localized: "action.loading") : String(localized: "action.saving"))
                        .font(.headline)
                        .foregroundColor(AppColors.textPrimary)
                }
                .padding(32)
                .background(AppColors.cardBackground)
                .cornerRadius(20)
            }
        }
        .navigationBarHidden(true)
        .onChange(of: modifiedData) { _, _ in updateCachedPreviewImage() }
        .onChange(of: deletedItemIDs) { _, _ in scheduleRecomputeGroupedItems() }
        .onChange(of: metadataItems)  { _, _ in scheduleRecomputeGroupedItems() }
        .task {
            // Ağır metadata işlemlerini arka planda çalıştır
            await loadMetadataAsync()
            isLoadingMetadata = false
            // Eğer panoda geçerli veri varsa geri sayımı başlat
            if MetadataClipboard.shared.hasValidContent {
                clipboardRemainingSeconds = MetadataClipboard.shared.remainingSeconds
                startClipboardTimer()
            }
        }
        .onDisappear {
            clipboardTimerTask?.cancel()
            clipboardTimerTask = nil
            geocodeTask?.cancel()
            geocodeTask = nil
        }
        .sheet(isPresented: $showShareSheet) {
            if let data = modifiedData ?? Optional(imageData),
               let image = UIImage(data: data) {
                ShareSheet(items: [image])
            }
        }
        .alert(String(localized: "alert.remove_all.title"), isPresented: $showRemoveAllAlert) {
            Button(String(localized: "action.cancel"), role: .cancel) {}
            Button(String(localized: "alert.remove_all.button"), role: .destructive) {
                removeAllMetadata()
            }
        } message: {
            Text(String(localized: "alert.remove_all.message"))
        }
        .alert(String(localized: "alert.remove_gps.title"), isPresented: $showRemoveGPSAlert) {
            Button(String(localized: "action.cancel"), role: .cancel) {}
            Button(String(localized: "action.delete"), role: .destructive) {
                removeGPSData()
            }
        } message: {
            Text(String(localized: "alert.remove_gps.message"))
        }
        .alert(String(localized: "alert.save.title"), isPresented: $showSaveConfirmation) {
            Button(String(localized: "action.cancel"), role: .cancel) {}
            Button(String(localized: "action.save")) {
                adManager.showAd {
                    Task {
                        // Düzenleme modundaysa önce kapat
                        if isEditMode {
                            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                            isEditMode = false
                        }
                        // Bekleyen değişiklikler varsa veriyi oluştur
                        if hasUnsavedChanges || !editedValues.isEmpty || !deletedItemIDs.isEmpty {
                            await applyEditsToDataAndWait()
                        }
                        await saveToGallery()
                    }
                }
            }
        } message: {
            Text(String(localized: "alert.save.message"))
        }
        .alert(String(localized: "alert.error.title"), isPresented: $showSaveError) {
            Button(String(localized: "alert.ok"), role: .cancel) {}
        } message: {
            Text(saveErrorMessage)
        }
        .overlay { toastOverlay }
    }

    // MARK: - Robust GPS String Parser
    private func parseDoubleSmart(_ s: String) -> Double? {
        // Try decimal with dot/comma
        if let d = Double(s.replacingOccurrences(of: ",", with: ".")) { return d }
        // Try rational a/b
        let parts = s.split(separator: "/").map(String.init)
        if parts.count == 2, let num = Double(parts[0].replacingOccurrences(of: ",", with: ".")), let den = Double(parts[1].replacingOccurrences(of: ",", with: ".")), den != 0 {
            return num / den
        }
        // Try DMS like 41° 5' 16.3" N
        let upper = s.uppercased()
        let hemiSign: Double = (upper.contains("S") || upper.contains("W")) ? -1 : 1
        let numberParts = upper.components(separatedBy: CharacterSet(charactersIn: "0123456789.,").inverted).filter { !$0.isEmpty }
        if !numberParts.isEmpty {
            let deg = Double(numberParts[0].replacingOccurrences(of: ",", with: ".")) ?? 0
            let min = numberParts.count > 1 ? (Double(numberParts[1].replacingOccurrences(of: ",", with: ".")) ?? 0) : 0
            let sec = numberParts.count > 2 ? (Double(numberParts[2].replacingOccurrences(of: ",", with: ".")) ?? 0) : 0
            return hemiSign * (deg + min/60.0 + sec/3600.0)
        }
        return nil
    }

    private func parseGPSFromMetadata() async {
        func stringValue(for names: [String]) -> String? {
            for n in names {
                if let v = metadataItems.first(where: { $0.displayName.lowercased() == n.lowercased() })?.value, !v.isEmpty {
                    return v
                }
            }
            return nil
        }

        if gpsLatitude == nil, let s = stringValue(for: ["GPSLatitude", "Latitude", "Enlem"]) { gpsLatitude = parseDoubleSmart(s) }
        if gpsLongitude == nil, let s = stringValue(for: ["GPSLongitude", "Longitude", "Boylam"]) { gpsLongitude = parseDoubleSmart(s) }
        if gpsAltitude == nil, let s = stringValue(for: ["GPSAltitude", "Altitude", "Rakım"]) { gpsAltitude = parseDoubleSmart(s) }
        if gpsHeading == nil, let s = stringValue(for: ["GPSImgDirection", "Heading", "Yön"]) { gpsHeading = parseDoubleSmart(s) }

        // Fallback 1: EXIF GPS dictionary
        if gpsLatitude == nil || gpsLongitude == nil {
            parseGPSFromImageData()
        }

        // Fallback 2: PHAsset.location (async - off main thread)
        if gpsLatitude == nil || gpsLongitude == nil {
            await fetchGPSFromPHAssetIfAvailable()
        }

        // Sync text fields
        gpsLatText = coordString(gpsLatitude)
        gpsLonText = coordString(gpsLongitude)
        gpsAltText = simpleString(gpsAltitude)
        gpsHeadingText = simpleString(gpsHeading)

        // Single reverse geocode at the end
        if let lat = gpsLatitude, let lon = gpsLongitude {
            gpsRegion.center = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            reverseGeocode(lat: lat, lon: lon)
        }
    }

    private func parseGPSFromImageData() {
        let data = modifiedData ?? imageData
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any],
              let gps = props[kCGImagePropertyGPSDictionary] as? [CFString: Any] else { return }

        if let lat = gps[kCGImagePropertyGPSLatitude] as? Double {
            var sign = 1.0
            if let ref = gps[kCGImagePropertyGPSLatitudeRef] as? String, ref.uppercased() == "S" { sign = -1.0 }
            gpsLatitude = sign * lat
        }
        if let lon = gps[kCGImagePropertyGPSLongitude] as? Double {
            var sign = 1.0
            if let ref = gps[kCGImagePropertyGPSLongitudeRef] as? String, ref.uppercased() == "W" { sign = -1.0 }
            gpsLongitude = sign * lon
        }
        if let alt = gps[kCGImagePropertyGPSAltitude] as? Double {
            if let ref = gps[kCGImagePropertyGPSAltitudeRef] as? Int, ref == 1 {
                gpsAltitude = -alt
            } else {
                gpsAltitude = alt
            }
        }
        if let dir = gps[kCGImagePropertyGPSImgDirection] as? Double {
            gpsHeading = dir
        }
    }

    private func fetchGPSFromPHAssetIfAvailable() async {
        guard let id = originalAssetID else { return }
        let result: (lat: Double, lon: Double, alt: Double?)? = await Task.detached(priority: .utility) {
            let assets = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil)
            guard let asset = assets.firstObject, let loc = asset.location else { return nil }
            let alt: Double? = loc.altitude != 0 ? loc.altitude : nil
            return (lat: loc.coordinate.latitude, lon: loc.coordinate.longitude, alt: alt)
        }.value
        if let r = result {
            gpsLatitude = gpsLatitude ?? r.lat
            gpsLongitude = gpsLongitude ?? r.lon
            if let alt = r.alt {
                gpsAltitude = gpsAltitude ?? alt
            }
        }
    }

    // MARK: - Top Bar
    private var topBar: some View {
        HStack(spacing: 12) {
            // Back button
            Button {
                dismiss()
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.title3)
                    .foregroundColor(AppColors.accent)
                    .frame(width: 40, height: 40)
                    .background(AppColors.cardBackground)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(AppColors.accent.opacity(0.5), lineWidth: 1))
            }

            Spacer()

            // Kaydet button (galeriye kaydet)
            Button {
                showSaveConfirmation = true
            } label: {
                Text(String(localized: "action.save"))
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(modifiedData != nil ? AppColors.background : AppColors.textPrimary)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(modifiedData != nil ? AppColors.accent : AppColors.cardBackground)
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(modifiedData != nil ? AppColors.accent : AppColors.cardBorder, lineWidth: 1)
                    )
            }
            .disabled(isSaving)

            // Düzenle / Bitti button
            Button {
                if isEditMode {
                    // 1. Önce klavyeyi kapat → focus kaybı → BufferedTextField localText'i commit eder
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    // Bir sonraki RunLoop tick'inde edit modunu kapat
                    // Bu sayede focus onChange tetiklenir ve tüm pending değerler editedValues'a yazılır
                    Task { @MainActor in
                        withAnimation(.easeInOut(duration: 0.2)) {
                            isEditMode = false
                        }
                    }
                } else {
                    // "Düzenle" — edit moduna gir
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isEditMode = true
                    }
                }
            } label: {
                Text(isEditMode ? String(localized: "action.done") : String(localized: "action.edit"))
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(isEditMode ? AppColors.background : AppColors.textPrimary)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(isEditMode ? AppColors.accent : AppColors.cardBackground)
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(isEditMode ? AppColors.accent : AppColors.cardBorder, lineWidth: 1)
                    )
            }
            .disabled(isSaving)

            // More menu
            Menu {
                Button {
                    showShareSheet = true
                } label: {
                    Label(String(localized: "action.share_image"), systemImage: "square.and.arrow.up")
                }

                Divider()

                Button(role: .destructive) {
                    showRemoveGPSAlert = true
                } label: {
                    Label(String(localized: "action.remove_gps"), systemImage: "location.slash")
                }

                Button(role: .destructive) {
                    showRemoveAllAlert = true
                } label: {
                    Label(String(localized: "action.remove_all_meta"), systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.title3)
                    .foregroundColor(AppColors.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(AppColors.cardBackground)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(AppColors.cardBorder, lineWidth: 1))
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
    }

    // MARK: - Image Preview Card
    private var imagePreviewCard: some View {
        VStack(spacing: 0) {
            if let image = cachedPreviewImage {
                ZStack(alignment: .topTrailing) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 220)
                        .cornerRadius(16)

                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(AppColors.textPrimary)
                            .frame(width: 28, height: 28)
                            .background(Color.black.opacity(0.6))
                            .clipShape(Circle())
                    }
                    .padding(8)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
        .onAppear { updateCachedPreviewImage() }
    }

    private func updateCachedPreviewImage() {
        let data = modifiedData ?? imageData
        let size = data.count
        // Basit hash: boyut + ilk/son 8 byte XOR
        let hash = size ^ (data.prefix(8).reduce(0) { $0 ^ Int($1) }) ^ (data.suffix(8).reduce(0) { $0 ^ Int($1) })
        if hash == lastPreviewDataHash && size == lastPreviewDataSize { return }
        lastPreviewDataSize = size
        lastPreviewDataHash = hash
        Task.detached(priority: .userInitiated) {
            let image = Self.downsampledImage(from: data, maxPixelSize: 600)
            await MainActor.run {
                cachedPreviewImage = image
            }
        }
    }

    private static func downsampledImage(from data: Data, maxPixelSize: CGFloat) -> UIImage? {
        let options: [CFString: Any] = [
            kCGImageSourceShouldCache: false
        ]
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

    // MARK: - IPTC Section
    private var iptcSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("IPTC")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(AppColors.accent)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)

            VStack(spacing: 0) {
                iptcRow(title: String(localized: "iptc.author"),      text: iptcBinding($iptcAuthor))
                AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                iptcRow(title: String(localized: "iptc.title"),       text: iptcBinding($iptcTitle))
                AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                iptcRow(title: String(localized: "iptc.description"), text: iptcBinding($iptcDescription))
                AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                iptcRow(title: String(localized: "iptc.comment"),     text: iptcBinding($iptcComment))
                AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                iptcRow(title: String(localized: "iptc.keywords"),    text: iptcBinding($iptcKeywords))
                AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                iptcRow(title: String(localized: "iptc.copyright"),   text: iptcBinding($iptcCopyright))
            }
            .background(AppColors.cardBackground)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(AppColors.cardBorder, lineWidth: 0.5)
            )
            .padding(.horizontal, 16)
        }
    }

    @ViewBuilder
    private func iptcRow(title: String, text: Binding<String>) -> some View {
        HStack(spacing: 0) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(AppColors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)

            if isEditMode {
                BufferedTextField(placeholder: title, value: text)
            } else {
                Text(text.wrappedValue.isEmpty ? "-" : text.wrappedValue)
                    .font(.subheadline)
                    .foregroundColor(AppColors.accent)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(
                        Capsule()
                            .fill(AppColors.editableBadge)
                            .overlay(
                                Capsule()
                                    .strokeBorder(AppColors.editableBadgeBorder, lineWidth: 1)
                            )
                    )
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    // MARK: - Metadata Section
    private func metadataSection(category: MetadataCategory, items: [MetadataItem]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // Section header
            Text(category.rawValue)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(AppColors.accent)
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 12)

            // Rows
            VStack(spacing: 0) {
                if category == .imageProperties {
                    let hiddenNames: Set<String> = ["File Name", "Görsel Adı", "Name", "Depth", "Derinlik"]
                    let remainingItems = items.filter { !hiddenNames.contains($0.displayName) }

                    customEditableRow(title: "Görsel Adı", keyMatch: ["File Name", "Görsel Adı", "Name"], placeholder: galleryFileName ?? fileName)
                    AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                    customEditableRow(title: "Derinlik", keyMatch: ["Depth", "Derinlik"], placeholder: "")
                    AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                    customReadOnlyRow(title: "Dosya Boyutu", value: cachedFileSize)

                    ForEach(Array(remainingItems.enumerated()), id: \.element.id) { index, item in
                        metadataRow(for: item)
                        if index < remainingItems.count - 1 {
                            AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                        }
                    }
                } else {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        metadataRow(for: item)
                        if index < items.count - 1 {
                            AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                        }
                    }
                }
            }
            .background(AppColors.cardBackground)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(AppColors.cardBorder, lineWidth: 0.5)
            )
            .padding(.horizontal, 16)
        }
    }

    @ViewBuilder
    private func metadataRow(for item: MetadataItem) -> some View {
        MetadataRowView(
            item: item,
            isEditMode: isEditMode,
            editedValue: Binding(
                get: { editedValues[item.id] ?? item.value },
                set: { newVal in
                    editedValues[item.id] = newVal
                    hasUnsavedChanges = true
                }
            ),
            onCopy: {
                UIPasteboard.general.string = editedValues[item.id] ?? item.value
                showCopiedToast = true
                Task {
                    try? await Task.sleep(for: .seconds(2))
                    showCopiedToast = false
                }
            },
            onDelete: {
                withAnimation {
                    deletedItemIDs.insert(item.id)
                    hasUnsavedChanges = true
                }
            }
        )
        .equatable()
    }

    // MARK: - GPS Section
    @ViewBuilder
    private func gpsSection() -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(String(localized: "gps.category"))
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(AppColors.accent)
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 12)

            VStack(spacing: 0) {
                customReadOnlyRow(title: String(localized: "gps.location"), value: gpsAddress ?? formattedLatLong())
                AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                if isEditMode {
                    // Editable decimal fields
                    editableRow(title: String(localized: "gps.latitude"), text: $gpsLatText, onCommit: {
                        gpsLatitude = parseDoubleSmart(gpsLatText)
                        if let lat = gpsLatitude, let lon = gpsLongitude {
                            gpsRegion.center = CLLocationCoordinate2D(latitude: lat, longitude: lon)
                            updateAddressForCurrentCoordinate()
                        }
                        hasUnsavedChanges = true
                    })
                    AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                    editableRow(title: String(localized: "gps.longitude"), text: $gpsLonText, onCommit: {
                        gpsLongitude = parseDoubleSmart(gpsLonText)
                        if let lat = gpsLatitude, let lon = gpsLongitude {
                            gpsRegion.center = CLLocationCoordinate2D(latitude: lat, longitude: lon)
                            updateAddressForCurrentCoordinate()
                        }
                        hasUnsavedChanges = true
                    })
                    AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                    customReadOnlyRow(title: String(localized: "gps.latitude_dms"), value: formattedDMS(gpsLatitude, isLat: true))
                    AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                    customReadOnlyRow(title: String(localized: "gps.longitude_dms"), value: formattedDMS(gpsLongitude, isLat: false))
                    AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                    editableRow(title: String(localized: "gps.altitude"), text: $gpsAltText, onCommit: {
                        gpsAltitude = parseDoubleSmart(gpsAltText)
                    })
                    AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                    editableRow(title: String(localized: "gps.heading"), text: $gpsHeadingText, onCommit: {
                        gpsHeading = parseDoubleSmart(gpsHeadingText)
                    })
                } else {
                    editableBadgeRow(title: String(localized: "gps.latitude"),     value: formattedDecimal(gpsLatitude))
                    AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                    editableBadgeRow(title: String(localized: "gps.longitude"),    value: formattedDecimal(gpsLongitude))
                    AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                    customReadOnlyRow(title: String(localized: "gps.latitude_dms"),  value: formattedDMS(gpsLatitude, isLat: true))
                    AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                    customReadOnlyRow(title: String(localized: "gps.longitude_dms"), value: formattedDMS(gpsLongitude, isLat: false))
                    AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                    editableBadgeRow(title: String(localized: "gps.altitude"),     value: formattedAltitude())
                    AppColors.separator.frame(height: 0.5).padding(.horizontal, 20)
                    editableBadgeRow(title: String(localized: "gps.heading"),      value: formattedHeading())
                }

                // Map preview
                if let lat = gpsLatitude, let lon = gpsLongitude {
                    let coord = CLLocationCoordinate2D(latitude: lat, longitude: lon)

                    ZStack(alignment: .bottomTrailing) {
                        Map(position: .constant(.region(gpsRegion))) {
                            Annotation("Konum", coordinate: coord) {
                                VStack(spacing: 0) {
                                    ZStack {
                                        Circle()
                                            .fill(AppColors.accent)
                                            .frame(width: 36, height: 36)
                                            .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
                                        Image(systemName: "mappin")
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundColor(.white)
                                    }
                                    // Pin gölgesi
                                    Ellipse()
                                        .fill(.black.opacity(0.15))
                                        .frame(width: 12, height: 4)
                                        .offset(y: -2)
                                }
                            }
                        }
                        .frame(height: 180)
                        .cornerRadius(12)
                        .disabled(true) // Harita scroll'unu engelle, sadece preview

                        // Edit modunda "Düzenle" butonu
                        if isEditMode {
                            Button {
                                showMapEditor = true
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "mappin.and.ellipse")
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                    Text(String(localized: "gps.edit_location"))
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                }
                                .foregroundColor(AppColors.background)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(AppColors.accent)
                                .cornerRadius(20)
                                .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                            }
                            .padding(12)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .onAppear {
                        gpsRegion.center = coord
                    }
                    .sheet(isPresented: $showMapEditor) {
                        MapPinEditorView(
                            coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                            address: gpsAddress
                        ) { newCoord in
                            setGPSFromCoordinate(newCoord)
                        }
                    }
                }

                // Remove location button
                HStack {
                    Spacer()
                    Button(role: .destructive) {
                        showRemoveGPSAlert = true
                    } label: {
                        Text(String(localized: "gps.remove"))
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppColors.destructive)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(AppColors.cardBackground)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(AppColors.cardBorder, lineWidth: 0.5)
            )
            .padding(.horizontal, 16)
        }
    }

    private func formattedDecimal(_ value: Double?) -> String {
        guard let v = value else { return "-" }
        return String(v)
    }
    private func coordString(_ v: Double?) -> String {
        guard let v = v else { return "" }
        return String(format: "%.8f", v)
    }
    private func simpleString(_ v: Double?) -> String {
        guard let v = v else { return "" }
        return String(v)
    }

    private func formattedDMS(_ value: Double?, isLat: Bool) -> String {
        guard let v = value else { return "-" }
        let absVal = abs(v)
        let degrees = Int(absVal)
        let minutesFull = (absVal - Double(degrees)) * 60
        let minutes = Int(minutesFull)
        let seconds = (minutesFull - Double(minutes)) * 60
        let hemi = isLat ? (v >= 0 ? "N" : "S") : (v >= 0 ? "E" : "W")
        return String(format: "%d° %d' %.3f\" %@", degrees, minutes, seconds, hemi)
    }

    private func formattedAltitude() -> String {
        guard let a = gpsAltitude else { return "-" }
        return String(format: "%.1f m", a)
    }

    private func formattedHeading() -> String {
        guard let h = gpsHeading else { return "-" }
        return String(format: "%.1f°", h)
    }

    private func formattedLatLong() -> String {
        switch (gpsLatitude, gpsLongitude) {
        case let (lat?, lon?):
            return String(format: "%.6f, %.6f", lat, lon)
        default:
            return "-"
        }
    }
    
    @ViewBuilder
    private func editableRow(title: String, text: Binding<String>, onCommit: @escaping () -> Void) -> some View {
        HStack(spacing: 0) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(AppColors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            DebouncedGPSTextField(placeholder: title, value: text, onCommit: onCommit)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    // Shared geocoder & debounce timer
    private static let sharedGeocoder = CLGeocoder()

    @State private var geocodeTask: Task<Void, Never>?

    private func reverseGeocode(lat: Double, lon: Double) {
        geocodeTask?.cancel()
        geocodeTask = Task {
            // 0.5s debounce — hızlı sürükleme sırasında çok fazla istek gönderilmesini önler
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            let geocoder = Self.sharedGeocoder
            geocoder.cancelGeocode()
            let location = CLLocation(latitude: lat, longitude: lon)
            let placemarks = try? await geocoder.reverseGeocodeLocation(location)
            guard !Task.isCancelled, let p = placemarks?.first else { return }
            let parts = [p.subLocality, p.locality, p.administrativeArea, p.country].compactMap { $0 }
            if !parts.isEmpty { gpsAddress = parts.joined(separator: ", ") }
        }
    }

    private func updateAddressForCurrentCoordinate() {
        if let lat = gpsLatitude, let lon = gpsLongitude {
            reverseGeocode(lat: lat, lon: lon)
        }
    }

    private func setGPSFromCoordinate(_ coord: CLLocationCoordinate2D) {
        gpsLatitude = coord.latitude
        gpsLongitude = coord.longitude
        gpsLatText = coordString(gpsLatitude)
        gpsLonText = coordString(gpsLongitude)
        gpsRegion.center = coord
        hasUnsavedChanges = true
        updateAddressForCurrentCoordinate()
    }
    
    private func setGPSDuringDrag(_ coord: CLLocationCoordinate2D) {
        gpsLatitude = coord.latitude
        gpsLongitude = coord.longitude
        gpsLatText = coordString(gpsLatitude)
        gpsLonText = coordString(gpsLongitude)
        gpsRegion.center = coord
    }

    // MARK: - Image Properties Helpers
    @ViewBuilder
    private func customEditableRow(title: String, keyMatch: [String], placeholder: String) -> some View {
        let lowercasedKeyMatch = keyMatch.map { $0.lowercased() }
        let matched = metadataItems.first { lowercasedKeyMatch.contains($0.displayName.lowercased()) }
        let matchedID = matched?.id
        let currentValue = matched?.value ?? placeholder
        let displayValue = matchedID.flatMap { editedValues[$0] } ?? currentValue

        HStack(spacing: 0) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(AppColors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)

            if isEditMode {
                BufferedTextField(
                    placeholder: title,
                    value: Binding(
                        get: { displayValue },
                        set: { newVal in
                            if let id = matchedID {
                                editedValues[id] = newVal
                            }
                            hasUnsavedChanges = true
                        }
                    )
                )
            } else {
                Text(displayValue.isEmpty ? "-" : displayValue)
                    .font(.subheadline)
                    .foregroundColor(AppColors.accent)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(
                        Capsule()
                            .fill(AppColors.editableBadge)
                            .overlay(
                                Capsule()
                                    .strokeBorder(AppColors.editableBadgeBorder, lineWidth: 1)
                            )
                    )
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    @ViewBuilder
    private func editableBadgeRow(title: String, value: String) -> some View {
        HStack(spacing: 0) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(AppColors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(value)
                .font(.subheadline)
                .foregroundColor(AppColors.accent)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(AppColors.editableBadge)
                        .overlay(
                            Capsule()
                                .strokeBorder(AppColors.editableBadgeBorder, lineWidth: 1)
                        )
                )
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    @ViewBuilder
    private func customReadOnlyRow(title: String, value: String) -> some View {
        HStack(spacing: 0) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(AppColors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(value.isEmpty ? "-" : value)
                .font(.subheadline)
                .foregroundColor(AppColors.textValue)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    @MainActor
    private func updateCachedFileSize() {
        let bytes = (modifiedData ?? imageData).count
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        cachedFileSize = formatter.string(fromByteCount: Int64(bytes))
    }

    // MARK: - Toast Overlay
    private var toastOverlay: some View {
        Group {
            if showSavedToast {
                VStack {
                    Spacer()
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                        Text(String(localized: "toast.saved_to_gallery"))
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(AppColors.accent.opacity(0.9))
                    .cornerRadius(24)
                    .padding(.bottom, 40)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if showCopiedToast {
                VStack {
                    Spacer()
                    HStack(spacing: 8) {
                        Image(systemName: "doc.on.doc.fill")
                        Text(String(localized: "toast.copied_to_clipboard"))
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(AppColors.accent.opacity(0.9))
                    .cornerRadius(24)
                    .padding(.bottom, 40)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.3), value: showSavedToast || showCopiedToast)
    }

    // MARK: - IPTC Copy/Paste Helpers

    private func copyAllMetadataToClipboard() {
        // Tüm aktif metadata item'larını displayName → value olarak sakla
        let exifSnapshot: [String: String] = metadataItems
            .filter { !deletedItemIDs.contains($0.id) }
            .reduce(into: [:]) { dict, item in
                dict[item.displayName] = editedValues[item.id] ?? item.value
            }

        let payload = MetadataPayload(
            author: iptcAuthor,
            title: iptcTitle,
            description: iptcDescription,
            comment: iptcComment,
            keywords: iptcKeywords,
            copyright: iptcCopyright,
            latitude: gpsLatitude,
            longitude: gpsLongitude,
            altitude: gpsAltitude,
            heading: gpsHeading,
            exifItems: exifSnapshot
        )
        MetadataClipboard.shared.store(payload)
        clipboardRemainingSeconds = MetadataClipboard.shared.remainingSeconds
        startClipboardTimer()
        showCopiedToast = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            showCopiedToast = false
        }
    }

    private func pasteMetadataFromClipboard() {
        guard let payload = MetadataClipboard.shared.payload,
              MetadataClipboard.shared.hasValidContent else { return }

        // 1. IPTC alanlarını yaz
        if !payload.author.isEmpty      { iptcAuthor      = payload.author }
        if !payload.title.isEmpty       { iptcTitle       = payload.title }
        if !payload.description.isEmpty { iptcDescription = payload.description }
        if !payload.comment.isEmpty     { iptcComment     = payload.comment }
        if !payload.keywords.isEmpty    { iptcKeywords    = payload.keywords }
        if !payload.copyright.isEmpty   { iptcCopyright   = payload.copyright }

        // 2. GPS alanlarını yaz
        if let lat = payload.latitude  {
            gpsLatitude = lat
            gpsLatText  = String(format: "%.6f", lat)
        }
        if let lon = payload.longitude {
            gpsLongitude = lon
            gpsLonText   = String(format: "%.6f", lon)
        }
        if let alt = payload.altitude  {
            gpsAltitude = alt
            gpsAltText  = String(format: "%.1f", alt)
        }
        if let hdg = payload.heading   {
            gpsHeading     = hdg
            gpsHeadingText = String(format: "%.1f", hdg)
        }
        // GPS bölgesi de güncelle
        if let lat = payload.latitude, let lon = payload.longitude {
            gpsRegion = MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
            )
        }

        // 3. EXIF item'larını displayName eşleşmesiyle editedValues'a yaz
        // (Yeni fotoğrafın metadataItems listesindeki item'larla eşleştir)
        if !payload.exifItems.isEmpty {
            for item in metadataItems where !deletedItemIDs.contains(item.id) {
                if let pastedValue = payload.exifItems[item.displayName],
                   !pastedValue.isEmpty {
                    editedValues[item.id] = pastedValue
                }
            }
        }

        hasUnsavedChanges = true
    }

    /// Geri sayım label'ı: "4:32" formatı
    private func remainingTimeLabel(_ seconds: TimeInterval) -> String {
        let m = Int(seconds) / 60
        let s = Int(seconds) % 60
        return String(format: "%d:%02d", m, s)
    }

    /// Her saniye `clipboardRemainingSeconds`'ı günceller.
    private func startClipboardTimer() {
        clipboardTimerTask?.cancel()
        clipboardTimerTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { break }
                await MainActor.run {
                    clipboardRemainingSeconds = MetadataClipboard.shared.remainingSeconds
                }
                if clipboardRemainingSeconds <= 0 { break }
            }
        }
    }


    // MARK: - Async Loading
    private func loadMetadataAsync() async {
        let data = modifiedData ?? imageData
        let fn = fileName
        let items = await Task.detached(priority: .userInitiated) {
            MetadataService.extractMetadataItems(from: data, fileName: fn)
        }.value

        metadataItems = items
        initializeIPTCFields()
        await fetchGalleryFileNameIfAvailable()
        await parseGPSFromMetadata()
        updateCachedFileSize()
        scheduleRecomputeGroupedItems()
    }

    private func initializeIPTCFields() {
        func value(for display: String, alternatives: [String] = []) -> String? {
            if let v = metadataItems.first(where: { $0.displayName.lowercased() == display.lowercased() })?.value { return v }
            for alt in alternatives {
                if let v = metadataItems.first(where: { $0.displayName.lowercased() == alt.lowercased() })?.value { return v }
            }
            return nil
        }
        iptcAuthor = value(for: "Author", alternatives: ["Yazar", "Artist"]) ?? iptcAuthor
        iptcTitle = value(for: "Title", alternatives: ["Başlık"]) ?? iptcTitle
        iptcDescription = value(for: "Description", alternatives: ["Açıklama", "Caption"]) ?? iptcDescription
        iptcComment = value(for: "Comment", alternatives: ["Yorum"]) ?? iptcComment
        iptcKeywords = value(for: "Keywords", alternatives: ["Anahtar Kelimeler"]) ?? iptcKeywords
        iptcCopyright = value(for: "Copyright", alternatives: ["Telif Hakkı"]) ?? iptcCopyright
    }

    // MARK: - Actions
    private func fetchGalleryFileNameIfAvailable() async {
        guard let id = originalAssetID else { return }
        let name: String? = await Task.detached(priority: .utility) {
            let assets = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil)
            guard let asset = assets.firstObject else { return nil }
            let resources = PHAssetResource.assetResources(for: asset)
            // Önce .photo tipini ara, bulamazsan .fullSizePhoto, sonra ilkini al
            return resources.first(where: { $0.type == .photo })?.originalFilename
                ?? resources.first(where: { $0.type == .fullSizePhoto })?.originalFilename
                ?? resources.first?.originalFilename
        }.value
        if let name {
            galleryFileName = name
        }
    }

    private func loadMetadata() {
        // Bu fonksiyon kullanılmıyor — loadMetadataAsync() kullan
    }

    /// Collect current pending edits into modification/removal arrays
    private func collectPendingEdits() -> (modifications: [(key: String, dictionaryKey: String?, value: String)], removals: [(key: String, dictionaryKey: String?)]) {
        var modifications: [(key: String, dictionaryKey: String?, value: String)] = []
        for (itemID, newValue) in editedValues {
            if let item = metadataItems.first(where: { $0.id == itemID }),
               !item.key.hasPrefix("_") {
                modifications.append((key: item.key, dictionaryKey: item.dictionaryKey, value: newValue))
            }
        }

        var removals: [(key: String, dictionaryKey: String?)] = []
        for itemID in deletedItemIDs {
            if let item = metadataItems.first(where: { $0.id == itemID }),
               !item.key.hasPrefix("_") {
                removals.append((key: item.key, dictionaryKey: item.dictionaryKey))
            }
        }

        func appendIfNeeded(_ key: String, dictKey: String? = nil, value: String) {
            guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            if !modifications.contains(where: { $0.key == key && ($0.dictionaryKey ?? "") == (dictKey ?? "") }) {
                modifications.append((key: key, dictionaryKey: dictKey, value: value))
            }
        }
        // NOT: IPTC ve GPS doğru CGImage sabitleriyle applyEditsToDataAndWait içinde ayrıca uygulanır

        return (modifications, removals)
    }

    /// Apply pending edits and wait until complete (used before gallery save)
    private func applyEditsToDataAndWait() async {
        let currentData = modifiedData ?? imageData
        let (modifications, removals) = collectPendingEdits()
        let fn = fileName
        let lat     = gpsLatitude
        let lon     = gpsLongitude
        let alt     = gpsAltitude
        let heading = gpsHeading
        let author      = iptcAuthor.isEmpty      ? nil : iptcAuthor
        let title       = iptcTitle.isEmpty       ? nil : iptcTitle
        let desc        = iptcDescription.isEmpty  ? nil : iptcDescription
        let comment     = iptcComment.isEmpty     ? nil : iptcComment
        let keywords    = iptcKeywords.isEmpty    ? nil : iptcKeywords
        let copyright   = iptcCopyright.isEmpty   ? nil : iptcCopyright

        let result: (data: Data?, items: [MetadataItem]) = await Task.detached(priority: .userInitiated) {
            var workingData = currentData

            // 1. EXIF / TIFF genel değişiklikleri
            if !modifications.isEmpty || !removals.isEmpty {
                if let updated = MetadataService.applyBatchModifications(
                    to: workingData,
                    modifications: modifications,
                    removals: removals
                ) { workingData = updated }
            }

            // 2. IPTC — doğru CGImage sabitleriyle yaz
            if author != nil || title != nil || desc != nil ||
               comment != nil || keywords != nil || copyright != nil {
                if let updated = MetadataService.applyIPTC(
                    to: workingData,
                    author: author,
                    title: title,
                    description: desc,
                    comment: comment,
                    keywords: keywords,
                    copyright: copyright
                ) { workingData = updated }
            }

            // 3. GPS — doğru CGImage sabitleriyle yaz
            if lat != nil || lon != nil {
                if let updated = MetadataService.applyGPS(
                    to: workingData,
                    latitude: lat,
                    longitude: lon,
                    altitude: alt,
                    heading: heading
                ) { workingData = updated }
            }

            let refreshedItems = MetadataService.extractMetadataItems(from: workingData, fileName: fn)
            return (workingData == currentData ? nil : workingData, refreshedItems)
        }.value

        if let data = result.data { modifiedData = data }
        metadataItems = result.items
        initializeIPTCFields()
        editedValues.removeAll()
        deletedItemIDs.removeAll()
        hasUnsavedChanges = false
        isEditMode = false
        updateCachedFileSize()
        recomputeGroupedItems() // zaten MainActor'dayız, debounce gerekmez
    }

    /// Save to gallery: delete original from photo library → save new image with updated metadata
    private func saveToGallery() async {
        isSaving = true

        do {
            let dataToSave = modifiedData ?? imageData

            if let assetID = originalAssetID {
                // Delete original & save new
                _ = try await PhotoLibraryManager.replacePhoto(
                    originalAssetID: assetID,
                    withImageData: dataToSave
                )
            } else {
                // No original asset ID — just save as new
                _ = try await PhotoLibraryManager.saveImageToLibrary(imageData: dataToSave)
            }

            isSaving = false
            onSaved?()

            // Show success
            showSavedToast = true
            Task {
                try? await Task.sleep(for: .seconds(2))
                showSavedToast = false
                try? await Task.sleep(for: .seconds(0.5))
                dismiss()
            }

        } catch {
            isSaving = false
            saveErrorMessage = error.localizedDescription
            showSaveError = true
        }
    }

    private func removeAllMetadata() {
        isSaving = true
        let currentData = modifiedData ?? imageData
        let fn = fileName
        Task.detached(priority: .userInitiated) {
            let newData = MetadataService.removeAllMetadata(from: currentData)
            let refreshedItems = MetadataService.extractMetadataItems(from: newData ?? currentData, fileName: fn)
            await MainActor.run {
                if let data = newData {
                    modifiedData = data
                }
                metadataItems = refreshedItems
                // initializeIPTCFields eriştiği state'ler artık güncel — güvenle çağır
                initializeIPTCFields()
                editedValues.removeAll()
                deletedItemIDs.removeAll()
                hasUnsavedChanges = true
                isSaving = false
                gpsLatitude = nil
                gpsLongitude = nil
                gpsAltitude = nil
                gpsHeading = nil
                gpsAddress = nil
                gpsLatText = ""
                gpsLonText = ""
                gpsAltText = ""
                gpsHeadingText = ""
                updateCachedFileSize()
                recomputeGroupedItems() // debounce gerekmez — zaten Main Actor'dayız
            }
        }
    }

    private func removeGPSData() {
        isSaving = true
        let currentData = modifiedData ?? imageData
        let fn = fileName
        Task.detached(priority: .userInitiated) {
            let newData = MetadataService.removeGPSData(from: currentData)
            let refreshedItems = MetadataService.extractMetadataItems(from: newData ?? currentData, fileName: fn)
            await MainActor.run {
                if let data = newData {
                    modifiedData = data
                }
                metadataItems = refreshedItems
                initializeIPTCFields()
                editedValues.removeAll()
                deletedItemIDs.removeAll()
                hasUnsavedChanges = true
                isSaving = false
                gpsLatitude = nil
                gpsLongitude = nil
                gpsAltitude = nil
                gpsHeading = nil
                gpsAddress = nil
                gpsLatText = ""
                gpsLonText = ""
                gpsAltText = ""
                gpsHeadingText = ""
                updateCachedFileSize()
                recomputeGroupedItems() // debounce gerekmez — zaten Main Actor'dayız
            }
        }
    }
}

// MARK: - Buffered Text Field (prevents parent re-renders on every keystroke)
struct BufferedTextField: View {
    let placeholder: String
    @Binding var value: String
    var foregroundColor: Color = AppColors.accent
    var alignment: TextAlignment = .trailing

    @State private var localText: String = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(placeholder, text: $localText)
            .font(.subheadline)
            .foregroundColor(foregroundColor)
            .multilineTextAlignment(alignment)
            .textFieldStyle(.plain)
            .submitLabel(.done)
            .focused($isFocused)
            .padding(.vertical, 10)
            .padding(.horizontal, 8)
            .contentShape(Rectangle())
            .onTapGesture { isFocused = true }
            .onAppear { localText = value }
            .onChange(of: isFocused) { _, focused in
                if !focused { value = localText }
            }
            .onSubmit { value = localText }
            .onChange(of: value) { _, newValue in
                if !isFocused { localText = newValue }
            }
    }
}

// MARK: - Debounced GPS Text Field (commits only after typing stops)
struct DebouncedGPSTextField: View {
    let placeholder: String
    @Binding var value: String
    var onCommit: () -> Void

    @State private var localText: String = ""
    @FocusState private var isFocused: Bool
    @State private var debounceTask: Task<Void, Never>?

    var body: some View {
        TextField(placeholder, text: $localText)
            .font(.subheadline)
            .foregroundColor(AppColors.accent)
            .multilineTextAlignment(.trailing)
            .textFieldStyle(.plain)
            .keyboardType(.decimalPad)
            .submitLabel(.done)
            .focused($isFocused)
            .padding(.vertical, 10)
            .padding(.horizontal, 8)
            .contentShape(Rectangle())
            .onTapGesture { isFocused = true }
            .onAppear { localText = value }
            .onChange(of: localText) { _, newText in
                debounceTask?.cancel()
                debounceTask = Task {
                    try? await Task.sleep(nanoseconds: 400_000_000)
                    guard !Task.isCancelled else { return }
                    value = newText
                    onCommit()
                }
            }
            .onChange(of: isFocused) { _, focused in
                if !focused {
                    debounceTask?.cancel()
                    value = localText
                    onCommit()
                }
            }
            .onSubmit {
                debounceTask?.cancel()
                value = localText
                onCommit()
            }
            .onChange(of: value) { _, newValue in
                if !isFocused { localText = newValue }
            }
    }
}

// MARK: - Row View
struct MetadataRowView: View, Equatable {
    let item: MetadataItem
    let isEditMode: Bool
    @Binding var editedValue: String
    let onCopy: () -> Void
    let onDelete: () -> Void

    static func == (lhs: MetadataRowView, rhs: MetadataRowView) -> Bool {
        lhs.item.id == rhs.item.id &&
        lhs.item.displayName == rhs.item.displayName &&
        lhs.isEditMode == rhs.isEditMode &&
        lhs.editedValue == rhs.editedValue
    }

    var body: some View {
        HStack(spacing: 0) {
            Text(item.displayName)
                .font(.subheadline)
                .foregroundColor(AppColors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)

            if isEditMode && item.isEditable {
                HStack(spacing: 8) {
                    BufferedTextField(
                        placeholder: item.displayName,
                        value: $editedValue,
                        foregroundColor: AppColors.destructive
                    )

                    Button(action: onDelete) {
                        Image(systemName: "minus.circle.fill")
                            .font(.body)
                            .foregroundColor(AppColors.destructive)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            } else if item.isEditable {
                Text(editedValue)
                    .font(.subheadline)
                    .foregroundColor(AppColors.accent)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(
                        Capsule()
                            .fill(AppColors.editableBadge)
                            .overlay(
                                Capsule()
                                    .strokeBorder(AppColors.editableBadgeBorder, lineWidth: 1)
                            )
                    )
                    .onTapGesture { onCopy() }
            } else {
                Text(editedValue)
                    .font(.subheadline)
                    .foregroundColor(AppColors.textValue)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .onTapGesture { onCopy() }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

// MARK: - Share Sheet
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    MetadataView(imageData: Data(), fileName: "IMG_3561.PNG")
}

