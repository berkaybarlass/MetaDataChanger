//
//  MetadataClipboard.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 17.02.2026.
//

import Foundation
import Observation

/// Uygulama içi metadata kopyalama tamponu.
/// Kullanıcı "Tüm meta verilerini kopyala" dediğinde veriler burada saklanır.
/// 5 dakika boyunca erişilebilir; süre dolarsa otomatik temizlenir.
@Observable
final class MetadataClipboard {

    // MARK: - Shared instance
    static let shared = MetadataClipboard()
    private init() {}

    // MARK: - TTL
    private let ttl: TimeInterval = 5 * 60   // 5 dakika

    // MARK: - Stored payload
    private(set) var payload: MetadataPayload?
    private var expiresAt: Date?
    private var expiryTask: Task<Void, Never>?

    // MARK: - Public API

    /// Kopyalanmış veri var mı ve süresi dolmadı mı?
    var hasValidContent: Bool {
        guard let exp = expiresAt else { return false }
        return payload != nil && Date.now < exp
    }

    /// Kalan süreyi saniye cinsinden döner (0…300).
    var remainingSeconds: TimeInterval {
        guard let exp = expiresAt, hasValidContent else { return 0 }
        return max(0, exp.timeIntervalSinceNow)
    }

    /// Metadata'yı panoya yazar ve 5 dakikalık sayacı başlatır.
    func store(_ payload: MetadataPayload) {
        self.payload = payload
        self.expiresAt = Date.now.addingTimeInterval(ttl)
        scheduleExpiry()
    }

    /// Panoyu manuel olarak temizler.
    func clear() {
        payload = nil
        expiresAt = nil
        expiryTask?.cancel()
        expiryTask = nil
    }

    // MARK: - Private

    private func scheduleExpiry() {
        expiryTask?.cancel()
        expiryTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(for: .seconds(ttl))
            guard !Task.isCancelled else { return }
            await MainActor.run { self.clear() }
        }
    }
}

// MARK: - Payload

struct MetadataPayload: Equatable {
    var author: String
    var title: String
    var description: String
    var comment: String
    var keywords: String
    var copyright: String

    // GPS
    var latitude: Double?
    var longitude: Double?
    var altitude: Double?
    var heading: Double?

    // Raw EXIF items (key → value string)
    var exifItems: [String: String]

    init(
        author: String = "",
        title: String = "",
        description: String = "",
        comment: String = "",
        keywords: String = "",
        copyright: String = "",
        latitude: Double? = nil,
        longitude: Double? = nil,
        altitude: Double? = nil,
        heading: Double? = nil,
        exifItems: [String: String] = [:]
    ) {
        self.author = author
        self.title = title
        self.description = description
        self.comment = comment
        self.keywords = keywords
        self.copyright = copyright
        self.latitude = latitude
        self.longitude = longitude
        self.altitude = altitude
        self.heading = heading
        self.exifItems = exifItems
    }
}
