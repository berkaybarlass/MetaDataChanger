//
//  PhotoLibraryManager.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 16.02.2026.
//

import Foundation
import Photos
import UIKit

class PhotoLibraryManager {

    enum SaveError: LocalizedError {
        case permissionDenied
        case assetNotFound
        case deleteFailed(String)
        case saveFailed(String)
        case unknown

        var errorDescription: String? {
            switch self {
            case .permissionDenied:
                return "Fotoğraf kütüphanesi izni verilmedi."
            case .assetNotFound:
                return "Orijinal görsel bulunamadı."
            case .deleteFailed(let msg):
                return "Silme hatası: \(msg)"
            case .saveFailed(let msg):
                return "Kaydetme hatası: \(msg)"
            case .unknown:
                return "Bilinmeyen bir hata oluştu."
            }
        }
    }

    // MARK: - Request Permission
    static func requestPermission() async -> Bool {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch status {
        case .authorized, .limited:
            return true
        case .notDetermined:
            let newStatus = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            return newStatus == .authorized || newStatus == .limited
        default:
            return false
        }
    }

    // MARK: - Delete Original & Save New
    /// Deletes the original photo from library, then saves the new image data.
    /// Returns the local identifier of the newly saved asset.
    static func replacePhoto(
        originalAssetID: String,
        withImageData newImageData: Data
    ) async throws -> String {
        // 1. Check permission
        guard await requestPermission() else {
            throw SaveError.permissionDenied
        }

        // 2. Save the new image first (so user doesn't lose data if delete fails)
        let newAssetID = try await saveImageToLibrary(imageData: newImageData)

        // 3. Delete the original
        try await deleteAsset(localIdentifier: originalAssetID)

        return newAssetID
    }

    // MARK: - Save Image Data to Photo Library
    static func saveImageToLibrary(imageData: Data) async throws -> String {
        guard await requestPermission() else {
            throw SaveError.permissionDenied
        }

        var localIdentifier = ""

        try await PHPhotoLibrary.shared().performChanges {
            let request = PHAssetCreationRequest.forAsset()
            request.addResource(with: .photo, data: imageData, options: nil)
            localIdentifier = request.placeholderForCreatedAsset?.localIdentifier ?? ""
        }

        if localIdentifier.isEmpty {
            throw SaveError.saveFailed("Yeni görsel kaydedilemedi.")
        }

        return localIdentifier
    }

    // MARK: - Delete Asset
    static func deleteAsset(localIdentifier: String) async throws {
        let fetchResult = PHAsset.fetchAssets(
            withLocalIdentifiers: [localIdentifier],
            options: nil
        )

        guard let asset = fetchResult.firstObject else {
            throw SaveError.assetNotFound
        }

        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.deleteAssets([asset] as NSFastEnumeration)
            }
        } catch {
            throw SaveError.deleteFailed(error.localizedDescription)
        }
    }

    // MARK: - Get asset local identifier from PhotosPickerItem
    /// Extracts the PHAsset local identifier from a PhotosPickerItem's itemIdentifier.
    /// iOS'un PhotosPicker'ı itemIdentifier'ı farklı formatlarda verebilir:
    ///   - Doğrudan UUID: "F3D4A1B2-1234-..."
    ///   - Slash ile: "F3D4A1B2-1234-.../L0/001"
    ///   - Prefix ile: "com.apple.photos.localIdentifier/F3D4A1B2-..."
    static func extractAssetIdentifier(from itemIdentifier: String?) -> String? {
        guard let identifier = itemIdentifier else { return nil }

        // 1. Doğrudan dene
        if PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject != nil {
            return identifier
        }

        // 2. "/" ile ayrılmış parçaları dene (örn: "UUID/L0/001")
        let slashParts = identifier.components(separatedBy: "/")
        for part in slashParts {
            let trimmed = part.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }
            if PHAsset.fetchAssets(withLocalIdentifiers: [trimmed], options: nil).firstObject != nil {
                return trimmed
            }
        }

        // 3. UUID formatında bir parça bul (8-4-4-4-12)
        let uuidPattern = #"[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}"#
        if let regex = try? NSRegularExpression(pattern: uuidPattern),
           let match = regex.firstMatch(in: identifier, range: NSRange(identifier.startIndex..., in: identifier)),
           let range = Range(match.range, in: identifier) {
            let uuid = String(identifier[range])
            // PHAsset local identifier UUID + "/..." formatı olabilir
            let candidates = [uuid, "\(uuid)/L0/001", "\(uuid)/L0/001/"]
            for candidate in candidates {
                if PHAsset.fetchAssets(withLocalIdentifiers: [candidate], options: nil).firstObject != nil {
                    return candidate
                }
            }
            // Bulamazsa UUID'yi yine de döndür, MetadataView'da tekrar denenir
            return uuid
        }

        return nil
    }
}
