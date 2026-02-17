//
//  MetadataService.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 16.02.2026.
//

import Foundation
import ImageIO
import UIKit
import CoreLocation

// MARK: - Models

struct MetadataItem: Identifiable, Equatable {
    let id = UUID()
    let category: MetadataCategory
    let key: String
    let dictionaryKey: String?  // parent dictionary (e.g. EXIF, TIFF, GPS)
    let displayName: String
    var value: String
    var isEditable: Bool
    let sortOrder: Int

    static func == (lhs: MetadataItem, rhs: MetadataItem) -> Bool {
        lhs.id == rhs.id
    }
}

enum MetadataCategory: String, CaseIterable, Identifiable {
    case imageProperties = "Görsel Özellikleri"
    case exif = "EXIF"
    case camera = "Kamera"
    case gps = "GPS"
    case copyright = "Telif"

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .imageProperties: return "photo"
        case .exif: return "camera.aperture"
        case .camera: return "camera"
        case .gps: return "location"
        case .copyright: return "c.circle"
        }
    }
}

// MARK: - Service

class MetadataService {

    // MARK: - Extract Items (with filename support)
    nonisolated static func extractMetadataItems(from data: Data, fileName: String? = nil) -> [MetadataItem] {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else {
            return []
        }

        var items: [MetadataItem] = []
        var order = 0

        // ─── Görsel Özellikleri ───

        // Görsel Adı
        if let name = fileName {
            items.append(MetadataItem(category: .imageProperties, key: "_fileName", dictionaryKey: nil, displayName: "Görsel Adı", value: name, isEditable: false, sortOrder: order)); order += 1
        }


        // Derinlik (bit)
        if let depth = properties[kCGImagePropertyDepth as String] {
            items.append(MetadataItem(category: .imageProperties, key: kCGImagePropertyDepth as String, dictionaryKey: nil, displayName: "Derinlik", value: "\(depth)-bit", isEditable: true, sortOrder: order)); order += 1
        }

        // Dosya Boyutu
        if let fileSize = properties[kCGImagePropertyFileSize as String] {
            let size = (fileSize as? Int) ?? 0
            let formatted = ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)
            items.append(MetadataItem(category: .imageProperties, key: kCGImagePropertyFileSize as String, dictionaryKey: nil, displayName: "Dosya Boyutu", value: formatted, isEditable: false, sortOrder: order)); order += 1
        }

        // Boyutlar (Genislik x Yükseklik)
        let width = properties[kCGImagePropertyPixelWidth as String] as? Int
        let height = properties[kCGImagePropertyPixelHeight as String] as? Int
        if let w = width, let h = height {
            items.append(MetadataItem(category: .imageProperties, key: "_dimensions", dictionaryKey: nil, displayName: "Boyutlar", value: "\(w) x \(h)", isEditable: false, sortOrder: order)); order += 1

            // Çözünürlük (MP)
            let mp = Double(w * h) / 1_000_000.0
            items.append(MetadataItem(category: .imageProperties, key: "_megapixels", dictionaryKey: nil, displayName: "Çözünürlük (MP)", value: String(format: "%.1f MP", mp), isEditable: false, sortOrder: order)); order += 1

            // En/Boy Oranı
            let gcd = gcdCalc(w, h)
            let ratioW = w / gcd
            let ratioH = h / gcd
            items.append(MetadataItem(category: .imageProperties, key: "_aspectRatio", dictionaryKey: nil, displayName: "En/Boy Oranı", value: "\(ratioW) x \(ratioH)", isEditable: false, sortOrder: order)); order += 1
        }

        // Renk Modeli
        if let colorModel = properties[kCGImagePropertyColorModel as String] {
            items.append(MetadataItem(category: .imageProperties, key: kCGImagePropertyColorModel as String, dictionaryKey: nil, displayName: "Renk Modeli", value: "\(colorModel)", isEditable: true, sortOrder: order)); order += 1
        }

        // Profil Adı
        if let profileName = properties[kCGImagePropertyProfileName as String] {
            items.append(MetadataItem(category: .imageProperties, key: kCGImagePropertyProfileName as String, dictionaryKey: nil, displayName: "Profil Adı", value: "\(profileName)", isEditable: true, sortOrder: order)); order += 1
        }

        // Yön
        if let orientation = properties[kCGImagePropertyOrientation as String] {
            let orientationText = orientationDescription(orientation)
            items.append(MetadataItem(category: .imageProperties, key: kCGImagePropertyOrientation as String, dictionaryKey: nil, displayName: "Yön", value: orientationText, isEditable: true, sortOrder: order)); order += 1
        }

        // DPI
        if let dpiW = properties[kCGImagePropertyDPIWidth as String] {
            items.append(MetadataItem(category: .imageProperties, key: kCGImagePropertyDPIWidth as String, dictionaryKey: nil, displayName: "Yatay DPI", value: "\(dpiW) dpi", isEditable: true, sortOrder: order)); order += 1
        }
        if let dpiH = properties[kCGImagePropertyDPIHeight as String] {
            items.append(MetadataItem(category: .imageProperties, key: kCGImagePropertyDPIHeight as String, dictionaryKey: nil, displayName: "Dikey DPI", value: "\(dpiH) dpi", isEditable: true, sortOrder: order)); order += 1
        }

        // ─── EXIF ───
        if let exif = properties[kCGImagePropertyExifDictionary as String] as? [String: Any] {
            let dict = kCGImagePropertyExifDictionary as String

            if let dateOriginal = exif[kCGImagePropertyExifDateTimeOriginal as String] {
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifDateTimeOriginal as String, dictionaryKey: dict, displayName: "Çekim Tarihi", value: "\(dateOriginal)", isEditable: true, sortOrder: order)); order += 1
            }
            if let dateDigitized = exif[kCGImagePropertyExifDateTimeDigitized as String] {
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifDateTimeDigitized as String, dictionaryKey: dict, displayName: "Dijitalleştirme Tarihi", value: "\(dateDigitized)", isEditable: true, sortOrder: order)); order += 1
            }
            if let exposureTime = exif[kCGImagePropertyExifExposureTime as String] {
                let formatted = formatExposureTime(exposureTime)
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifExposureTime as String, dictionaryKey: dict, displayName: "Pozlama Süresi", value: formatted, isEditable: true, sortOrder: order)); order += 1
            }
            if let fNumber = exif[kCGImagePropertyExifFNumber as String] {
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifFNumber as String, dictionaryKey: dict, displayName: "F Değeri", value: "f/\(fNumber)", isEditable: true, sortOrder: order)); order += 1
            }
            if let iso = exif[kCGImagePropertyExifISOSpeedRatings as String] as? [Int], let first = iso.first {
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifISOSpeedRatings as String, dictionaryKey: dict, displayName: "ISO", value: "\(first)", isEditable: true, sortOrder: order)); order += 1
            }
            if let focalLength = exif[kCGImagePropertyExifFocalLength as String] {
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifFocalLength as String, dictionaryKey: dict, displayName: "Odak Uzaklığı", value: "\(focalLength) mm", isEditable: true, sortOrder: order)); order += 1
            }
            if let focalLen35 = exif[kCGImagePropertyExifFocalLenIn35mmFilm as String] {
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifFocalLenIn35mmFilm as String, dictionaryKey: dict, displayName: "35mm Eşdeğeri", value: "\(focalLen35) mm", isEditable: true, sortOrder: order)); order += 1
            }
            if let flash = exif[kCGImagePropertyExifFlash as String] {
                let flashText = (flash as? Int) == 0 ? "Kapalı" : "Açık"
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifFlash as String, dictionaryKey: dict, displayName: "Flaş", value: flashText, isEditable: true, sortOrder: order)); order += 1
            }
            if let whiteBalance = exif[kCGImagePropertyExifWhiteBalance as String] {
                let wbText = (whiteBalance as? Int) == 0 ? "Otomatik" : "Manuel"
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifWhiteBalance as String, dictionaryKey: dict, displayName: "Beyaz Dengesi", value: wbText, isEditable: true, sortOrder: order)); order += 1
            }
            if let meteringMode = exif[kCGImagePropertyExifMeteringMode as String] {
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifMeteringMode as String, dictionaryKey: dict, displayName: "Ölçüm Modu", value: "\(meteringMode)", isEditable: true, sortOrder: order)); order += 1
            }
            if let exposureBias = exif[kCGImagePropertyExifExposureBiasValue as String] {
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifExposureBiasValue as String, dictionaryKey: dict, displayName: "Pozlama Sapması", value: "\(exposureBias) EV", isEditable: true, sortOrder: order)); order += 1
            }
            if let colorSpace = exif[kCGImagePropertyExifColorSpace as String] {
                let csText = (colorSpace as? Int) == 1 ? "sRGB" : "\(colorSpace)"
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifColorSpace as String, dictionaryKey: dict, displayName: "Renk Alanı", value: csText, isEditable: true, sortOrder: order)); order += 1
            }
            if let lensMake = exif[kCGImagePropertyExifLensMake as String] {
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifLensMake as String, dictionaryKey: dict, displayName: "Lens Markası", value: "\(lensMake)", isEditable: true, sortOrder: order)); order += 1
            }
            if let lensModel = exif[kCGImagePropertyExifLensModel as String] {
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifLensModel as String, dictionaryKey: dict, displayName: "Lens Modeli", value: "\(lensModel)", isEditable: true, sortOrder: order)); order += 1
            }
            if let userComment = exif[kCGImagePropertyExifUserComment as String] {
                items.append(MetadataItem(category: .exif, key: kCGImagePropertyExifUserComment as String, dictionaryKey: dict, displayName: "Kullanıcı Yorumu", value: "\(userComment)", isEditable: true, sortOrder: order)); order += 1
            }
        }

        // ─── Kamera (TIFF) ───
        // TIFF dictionary bir kez parse edilip hem Kamera hem Telif bölümünde kullanılır
        let tiffDict = properties[kCGImagePropertyTIFFDictionary as String] as? [String: Any]

        if let tiff = tiffDict {
            let dict = kCGImagePropertyTIFFDictionary as String

            if let make = tiff[kCGImagePropertyTIFFMake as String] {
                items.append(MetadataItem(category: .camera, key: kCGImagePropertyTIFFMake as String, dictionaryKey: dict, displayName: "Üretici", value: "\(make)", isEditable: true, sortOrder: order)); order += 1
            }
            if let model = tiff[kCGImagePropertyTIFFModel as String] {
                items.append(MetadataItem(category: .camera, key: kCGImagePropertyTIFFModel as String, dictionaryKey: dict, displayName: "Model", value: "\(model)", isEditable: true, sortOrder: order)); order += 1
            }
            if let software = tiff[kCGImagePropertyTIFFSoftware as String] {
                items.append(MetadataItem(category: .camera, key: kCGImagePropertyTIFFSoftware as String, dictionaryKey: dict, displayName: "Yazılım", value: "\(software)", isEditable: true, sortOrder: order)); order += 1
            }
            if let dateTime = tiff[kCGImagePropertyTIFFDateTime as String] {
                items.append(MetadataItem(category: .camera, key: kCGImagePropertyTIFFDateTime as String, dictionaryKey: dict, displayName: "Tarih/Saat", value: "\(dateTime)", isEditable: true, sortOrder: order)); order += 1
            }
        }

        // ─── Telif ───
        if let tiff = tiffDict {
            let dict = kCGImagePropertyTIFFDictionary as String

            if let artist = tiff[kCGImagePropertyTIFFArtist as String] {
                items.append(MetadataItem(category: .copyright, key: kCGImagePropertyTIFFArtist as String, dictionaryKey: dict, displayName: "Sanatçı", value: "\(artist)", isEditable: true, sortOrder: order)); order += 1
            }
            if let copyright = tiff[kCGImagePropertyTIFFCopyright as String] {
                items.append(MetadataItem(category: .copyright, key: kCGImagePropertyTIFFCopyright as String, dictionaryKey: dict, displayName: "Telif Hakkı", value: "\(copyright)", isEditable: true, sortOrder: order)); order += 1
            }
            if let desc = tiff[kCGImagePropertyTIFFImageDescription as String] {
                items.append(MetadataItem(category: .copyright, key: kCGImagePropertyTIFFImageDescription as String, dictionaryKey: dict, displayName: "Açıklama", value: "\(desc)", isEditable: true, sortOrder: order)); order += 1
            }
        }

        // IPTC copyright extras
        if let iptc = properties[kCGImagePropertyIPTCDictionary as String] as? [String: Any] {
            let dict = kCGImagePropertyIPTCDictionary as String
            if let caption = iptc[kCGImagePropertyIPTCCaptionAbstract as String] {
                items.append(MetadataItem(category: .copyright, key: kCGImagePropertyIPTCCaptionAbstract as String, dictionaryKey: dict, displayName: "Başlık", value: "\(caption)", isEditable: true, sortOrder: order)); order += 1
            }
        }

        // ─── GPS ───
        if let gps = properties[kCGImagePropertyGPSDictionary as String] as? [String: Any] {
            let dict = kCGImagePropertyGPSDictionary as String

            if let lat = gps[kCGImagePropertyGPSLatitude as String],
               let latRef = gps[kCGImagePropertyGPSLatitudeRef as String] {
                items.append(MetadataItem(category: .gps, key: kCGImagePropertyGPSLatitude as String, dictionaryKey: dict, displayName: "Enlem", value: "\(lat)° \(latRef)", isEditable: true, sortOrder: order)); order += 1
            }
            if let lon = gps[kCGImagePropertyGPSLongitude as String],
               let lonRef = gps[kCGImagePropertyGPSLongitudeRef as String] {
                items.append(MetadataItem(category: .gps, key: kCGImagePropertyGPSLongitude as String, dictionaryKey: dict, displayName: "Boylam", value: "\(lon)° \(lonRef)", isEditable: true, sortOrder: order)); order += 1
            }
            if let alt = gps[kCGImagePropertyGPSAltitude as String] {
                items.append(MetadataItem(category: .gps, key: kCGImagePropertyGPSAltitude as String, dictionaryKey: dict, displayName: "Yükseklik", value: "\(alt) m", isEditable: true, sortOrder: order)); order += 1
            }
            if let speed = gps[kCGImagePropertyGPSSpeed as String] {
                items.append(MetadataItem(category: .gps, key: kCGImagePropertyGPSSpeed as String, dictionaryKey: dict, displayName: "Hız", value: "\(speed)", isEditable: true, sortOrder: order)); order += 1
            }
            if let timestamp = gps[kCGImagePropertyGPSTimeStamp as String] {
                items.append(MetadataItem(category: .gps, key: kCGImagePropertyGPSTimeStamp as String, dictionaryKey: dict, displayName: "GPS Zamanı", value: "\(timestamp)", isEditable: true, sortOrder: order)); order += 1
            }
            if let datestamp = gps[kCGImagePropertyGPSDateStamp as String] {
                items.append(MetadataItem(category: .gps, key: kCGImagePropertyGPSDateStamp as String, dictionaryKey: dict, displayName: "GPS Tarihi", value: "\(datestamp)", isEditable: true, sortOrder: order)); order += 1
            }
        }


        return items.sorted { $0.sortOrder < $1.sortOrder }
    }

    // MARK: - Apply GPS to Data
    nonisolated static func applyGPS(
        to data: Data,
        latitude: Double?,
        longitude: Double?,
        altitude: Double?,
        heading: Double?
    ) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let uti = CGImageSourceGetType(source),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else {
            return nil
        }

        var mutableProperties = properties
        var gpsDictionary = mutableProperties[kCGImagePropertyGPSDictionary as String] as? [String: Any] ?? [:]

        if let lat = latitude {
            gpsDictionary[kCGImagePropertyGPSLatitude as String]    = abs(lat)
            gpsDictionary[kCGImagePropertyGPSLatitudeRef as String] = lat >= 0 ? "N" : "S"
        }
        if let lon = longitude {
            gpsDictionary[kCGImagePropertyGPSLongitude as String]    = abs(lon)
            gpsDictionary[kCGImagePropertyGPSLongitudeRef as String] = lon >= 0 ? "E" : "W"
        }
        if let alt = altitude {
            gpsDictionary[kCGImagePropertyGPSAltitude as String]    = abs(alt)
            gpsDictionary[kCGImagePropertyGPSAltitudeRef as String] = alt < 0 ? 1 : 0
        }
        if let heading = heading {
            gpsDictionary[kCGImagePropertyGPSImgDirection as String]    = heading
            gpsDictionary[kCGImagePropertyGPSImgDirectionRef as String] = "T"
        }

        mutableProperties[kCGImagePropertyGPSDictionary as String] = gpsDictionary

        let mutableData = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(mutableData, uti, 1, nil) else { return nil }
        CGImageDestinationAddImageFromSource(destination, source, 0, mutableProperties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return mutableData as Data
    }

    // MARK: - Apply IPTC to Data
    nonisolated static func applyIPTC(
        to data: Data,
        author: String?,
        title: String?,
        description: String?,
        comment: String?,
        keywords: String?,
        copyright: String?
    ) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let uti = CGImageSourceGetType(source),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else {
            return nil
        }

        var mutableProperties = properties
        var tiffDict = mutableProperties[kCGImagePropertyTIFFDictionary as String] as? [String: Any] ?? [:]
        var iptcDict = mutableProperties[kCGImagePropertyIPTCDictionary as String] as? [String: Any] ?? [:]
        var exifDict = mutableProperties[kCGImagePropertyExifDictionary as String] as? [String: Any] ?? [:]

        if let v = author,      !v.isEmpty { tiffDict[kCGImagePropertyTIFFArtist as String]            = v }
        if let v = copyright,   !v.isEmpty { tiffDict[kCGImagePropertyTIFFCopyright as String]         = v }
        if let v = description, !v.isEmpty {
            tiffDict[kCGImagePropertyTIFFImageDescription as String]                                    = v
            iptcDict[kCGImagePropertyIPTCCaptionAbstract as String]                                     = v
        }
        if let v = title,       !v.isEmpty { iptcDict[kCGImagePropertyIPTCObjectName as String]        = v }
        if let v = keywords,    !v.isEmpty {
            let kw = v.components(separatedBy: ",")
                      .map { $0.trimmingCharacters(in: .whitespaces) }
                      .filter { !$0.isEmpty }
            iptcDict[kCGImagePropertyIPTCKeywords as String] = kw
        }
        if let v = comment,     !v.isEmpty { exifDict[kCGImagePropertyExifUserComment as String]       = v }

        mutableProperties[kCGImagePropertyTIFFDictionary as String] = tiffDict
        mutableProperties[kCGImagePropertyIPTCDictionary as String] = iptcDict
        mutableProperties[kCGImagePropertyExifDictionary as String] = exifDict

        let mutableData = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(mutableData, uti, 1, nil) else { return nil }
        CGImageDestinationAddImageFromSource(destination, source, 0, mutableProperties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return mutableData as Data
    }

    // MARK: - Modify Metadata (batch)
    nonisolated static func applyBatchModifications(to data: Data, modifications: [(key: String, dictionaryKey: String?, value: String)], removals: [(key: String, dictionaryKey: String?)]) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let uti = CGImageSourceGetType(source),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else {
            return nil
        }

        var mutableProperties = properties

        // Apply modifications
        for mod in modifications {
            if let dictKey = mod.dictionaryKey {
                var dict = mutableProperties[dictKey] as? [String: Any] ?? [:]
                dict[mod.key] = mod.value
                mutableProperties[dictKey] = dict
            } else {
                mutableProperties[mod.key] = mod.value
            }
        }

        // Apply removals
        for removal in removals {
            if let dictKey = removal.dictionaryKey {
                if var dict = mutableProperties[dictKey] as? [String: Any] {
                    dict.removeValue(forKey: removal.key)
                    mutableProperties[dictKey] = dict
                }
            } else {
                mutableProperties.removeValue(forKey: removal.key)
            }
        }

        let mutableData = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(mutableData, uti, 1, nil) else {
            return nil
        }
        CGImageDestinationAddImageFromSource(destination, source, 0, mutableProperties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            return nil
        }
        return mutableData as Data
    }

    // MARK: - Remove All Metadata
    nonisolated static func removeAllMetadata(from data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let uti = CGImageSourceGetType(source) else {
            return nil
        }

        let cleanProperties: [String: Any] = [
            kCGImagePropertyExifDictionary as String: kCFNull as Any,
            kCGImagePropertyGPSDictionary as String: kCFNull as Any,
            kCGImagePropertyTIFFDictionary as String: kCFNull as Any,
            kCGImagePropertyIPTCDictionary as String: kCFNull as Any,
        ]

        let mutableData = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(mutableData, uti, 1, nil) else {
            return nil
        }
        CGImageDestinationAddImageFromSource(destination, source, 0, cleanProperties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            return nil
        }
        return mutableData as Data
    }

    // MARK: - Remove GPS
    nonisolated static func removeGPSData(from data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let uti = CGImageSourceGetType(source),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else {
            return nil
        }

        var mutableProperties = properties
        mutableProperties[kCGImagePropertyGPSDictionary as String] = kCFNull

        let mutableData = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(mutableData, uti, 1, nil) else {
            return nil
        }
        CGImageDestinationAddImageFromSource(destination, source, 0, mutableProperties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            return nil
        }
        return mutableData as Data
    }

    // MARK: - Helpers
    nonisolated private static func gcdCalc(_ a: Int, _ b: Int) -> Int {
        b == 0 ? a : gcdCalc(b, a % b)
    }

    nonisolated private static func orientationDescription(_ value: Any) -> String {
        guard let intVal = value as? Int else { return "\(value)" }
        switch intVal {
        case 1: return "Yukarı (1)"
        case 2: return "Yukarı Ayna (2)"
        case 3: return "Aşağı (3)"
        case 4: return "Aşağı Ayna (4)"
        case 5: return "Sol Ayna (5)"
        case 6: return "Sağ (6)"
        case 7: return "Sağ Ayna (7)"
        case 8: return "Sol (8)"
        default: return "\(intVal)"
        }
    }

    nonisolated private static func formatExposureTime(_ value: Any) -> String {
        guard let doubleVal = value as? Double else { return "\(value)" }
        if doubleVal >= 1 {
            return String(format: "%.1f s", doubleVal)
        } else {
            let denominator = Int(round(1.0 / doubleVal))
            return "1/\(denominator) s"
        }
    }
}
