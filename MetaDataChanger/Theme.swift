//
//  Theme.swift
//  MetaDataChanger
//
//  Created by Berkay Barlas on 16.02.2026.
//

import SwiftUI

enum AppColors {
    static let background = Color(red: 0.08, green: 0.09, blue: 0.12)
    static let cardBackground = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let cardBorder = Color(red: 0.2, green: 0.22, blue: 0.28)
    static let accent = Color(red: 0.0, green: 0.75, blue: 0.72)
    static let textPrimary = Color.white
    static let textSecondary = Color(red: 0.6, green: 0.62, blue: 0.68)
    static let textValue = Color(red: 0.78, green: 0.80, blue: 0.84)
    static let tabBarBackground = Color(red: 0.06, green: 0.07, blue: 0.10)
    static let iconBackground = Color(red: 0.1, green: 0.18, blue: 0.2)
    static let separator = Color(red: 0.18, green: 0.20, blue: 0.25)
    static let destructive = Color(red: 0.85, green: 0.25, blue: 0.20)
    static let editableBadge = Color.white.opacity(0.1)
    static let editableBadgeBorder = Color.white.opacity(0.15)
}
// MARK: - Localization

enum L10n {
    // MARK: - Splash
    static let splashWelcome       = String(localized: "splash.welcome",           defaultValue: "Hoşgeldiniz")

    // MARK: - Tab Bar
    static let tabHome             = String(localized: "tab.home",                 defaultValue: "Home")
    static let tabPackages         = String(localized: "tab.packages",             defaultValue: "Paketler")

    // MARK: - Home
    static let homeGreeting        = String(localized: "home.greeting",            defaultValue: "Merhaba!")
    static let homeNoImage         = String(localized: "home.no_image",            defaultValue: "Görsel seçilmedi")
    static let homeUploadPrompt    = String(localized: "home.upload_prompt",       defaultValue: "Upload a photo to proceed")
    static let homeWhyTitle        = String(localized: "home.why_title",           defaultValue: "WHY EXIF STUDIO?")
    static let homePrivacyTitle    = String(localized: "home.privacy_title",       defaultValue: "Protect your privacy")
    static let homePrivacyDesc     = String(localized: "home.privacy_desc",        defaultValue: "Clear your location and device information before sharing on social media.")
    static let homeMetaTitle       = String(localized: "home.meta_title",          defaultValue: "What is metadata?")
    static let homeMetaDesc        = String(localized: "home.meta_desc",           defaultValue: "Digital signatures that include when, where, and with what settings the photo was taken.")
    static let homeEditTitle       = String(localized: "home.edit_title",          defaultValue: "Quick Editing")
    static let homeEditDesc        = String(localized: "home.edit_desc",           defaultValue: "Update the date, time, and copyright information with a single tap.")

    // MARK: - Actions
    static let save                = String(localized: "action.save",              defaultValue: "Kaydet")
    static let edit                = String(localized: "action.edit",              defaultValue: "Düzenle")
    static let done                = String(localized: "action.done",              defaultValue: "Bitti")
    static let cancel              = String(localized: "action.cancel",            defaultValue: "İptal")
    static let delete              = String(localized: "action.delete",            defaultValue: "Sil")

    // MARK: - States
    static let loading             = String(localized: "state.loading",            defaultValue: "Yükleniyor...")
    static let saving              = String(localized: "state.saving",             defaultValue: "Kaydediliyor...")
    static let savedToGallery      = String(localized: "state.saved_gallery",      defaultValue: "Galeriye kaydedildi!")
    static let copiedToClipboard   = String(localized: "state.copied",            defaultValue: "Panoya kopyalandı!")

    // MARK: - Menu
    static let shareImage          = String(localized: "menu.share",               defaultValue: "Görseli Paylaş")
    static let removeGPS           = String(localized: "menu.remove_gps",          defaultValue: "GPS Verisini Sil")
    static let removeAllMeta       = String(localized: "menu.remove_all",          defaultValue: "Tüm Metadata'yı Sil")

    // MARK: - Alerts
    static let alertRemoveAllTitle = String(localized: "alert.remove_all.title",   defaultValue: "Tüm Metadata'yı Sil")
    static let alertRemoveAllMsg   = String(localized: "alert.remove_all.message", defaultValue: "Tüm metadata bilgileri kalıcı olarak silinecek. Devam etmek istiyor musunuz?")
    static let alertRemoveAllBtn   = String(localized: "alert.remove_all.button",  defaultValue: "Tümünü Sil")
    static let alertRemoveGPSTitle = String(localized: "alert.remove_gps.title",   defaultValue: "GPS Verisini Sil")
    static let alertRemoveGPSMsg   = String(localized: "alert.remove_gps.message", defaultValue: "Konum bilgileri kalıcı olarak silinecek. Devam etmek istiyor musunuz?")
    static let alertSaveTitle      = String(localized: "alert.save.title",         defaultValue: "Galeriye Kaydet")
    static let alertSaveMsg        = String(localized: "alert.save.message",       defaultValue: "Orijinal görsel galeriden silinecek ve yeni metadata bilgileri ile tekrar kaydedilecek. Devam etmek istiyor musunuz?")
    static let alertErrorTitle     = String(localized: "alert.error.title",        defaultValue: "Hata")
    static let alertOK             = String(localized: "alert.ok",                 defaultValue: "Tamam")

    // MARK: - GPS
    static let catGPS              = String(localized: "cat.gps",                  defaultValue: "GPS")
    static let gpsLocation         = String(localized: "gps.location",             defaultValue: "Konum")
    static let gpsLatitude         = String(localized: "gps.latitude",             defaultValue: "Enlem")
    static let gpsLongitude        = String(localized: "gps.longitude",            defaultValue: "Boylam")
    static let gpsLatDMS           = String(localized: "gps.lat_dms",              defaultValue: "Enlem (DMS)")
    static let gpsLonDMS           = String(localized: "gps.lon_dms",              defaultValue: "Boylam (DMS)")
    static let gpsAltitude         = String(localized: "gps.altitude",             defaultValue: "Rakım")
    static let gpsHeading          = String(localized: "gps.heading",              defaultValue: "Yön")
    static let gpsRemove           = String(localized: "gps.remove",               defaultValue: "Konumu Kaldır")
    static let gpsEditLocation     = String(localized: "gps.edit_location",        defaultValue: "Konumu Düzenle")

    // MARK: - Map Editor
    static let mapEditorTitle      = String(localized: "map.editor_title",         defaultValue: "Konumu Düzenle")
    static let mapApply            = String(localized: "map.apply",                defaultValue: "Uygula")
    static let mapSelectingLoc     = String(localized: "map.selecting",            defaultValue: "Konum seçiliyor...")
    static let mapHint             = String(localized: "map.hint",                 defaultValue: "Haritaya dokunarak pin'i taşıyın")

    // MARK: - IPTC
    static let iptcAuthor          = String(localized: "iptc.author",              defaultValue: "Yazar")
    static let iptcTitle           = String(localized: "iptc.title_field",         defaultValue: "Başlık")
    static let iptcDescription     = String(localized: "iptc.description",         defaultValue: "Açıklama")
    static let iptcComment         = String(localized: "iptc.comment",             defaultValue: "Yorum")
    static let iptcKeywords        = String(localized: "iptc.keywords",            defaultValue: "Anahtar Kelimeler")
    static let iptcCopyright       = String(localized: "iptc.copyright",           defaultValue: "Telif Hakkı")
}

