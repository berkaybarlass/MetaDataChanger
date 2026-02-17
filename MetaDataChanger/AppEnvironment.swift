//
//  AppEnvironment.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 17.02.2026.
//

import Foundation

// MARK: - Build Environment

/// Uygulamanın hangi ortamda çalıştığını tek noktadan sorgula.
///
/// Kullanım:
///   AppEnvironment.current      // → .debug / .staging / .release
///   AppEnvironment.isDebug      // → true/false
///   AppEnvironment.name         // → "Debug" / "Staging" / "Release"
enum AppEnvironment {

    case debug
    case staging
    case release

    // MARK: - Current

    static let current: AppEnvironment = {
        #if DEBUG_MODE
        return .debug
        #elseif STAGING_MODE
        return .staging
        #else
        return .release
        #endif
    }()

    // MARK: - Convenience

    static var isDebug:   Bool { current == .debug }
    static var isStaging: Bool { current == .staging }
    static var isRelease: Bool { current == .release }

    /// Test ortamı mı? (Debug veya Staging)
    static var isTestEnvironment: Bool { current != .release }

    var name: String {
        switch self {
        case .debug:   return "Debug"
        case .staging: return "Staging"
        case .release: return "Release"
        }
    }
}

// MARK: - Build Info

/// Debug/Staging build'lerde uygulama adına ortam etiketi ekler.
/// Örnek: "MetaData Changer [DEBUG]"
extension AppEnvironment {
    static var displayBadge: String? {
        switch current {
        case .debug:   return "[DEBUG]"
        case .staging: return "[STAGING]"
        case .release: return nil
        }
    }
}
