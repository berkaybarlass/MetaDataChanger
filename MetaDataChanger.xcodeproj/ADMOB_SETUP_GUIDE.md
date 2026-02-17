# 📱 MetaData Changer — AdMob & Reklam Kurulum Rehberi

Bu dosya, AdMob kaydından App Store yayınına kadar tüm reklam kurulum
adımlarını kapsar. Sırayla ilerle, hiçbir adımı atlama.

---

## 📋 İÇİNDEKİLER

1. AdMob Hesabı Oluşturma
2. Uygulama & Ad Unit Oluşturma
3. Kodda Yapılacak Değişiklikler
4. Info.plist Düzenlemeleri
5. GitHub Pages ile Web Sitesi & app-ads.txt
6. App Store Connect Ayarları
7. Yayın Öncesi Kontrol Listesi
8. Gelir Takibi

---

## BÖLÜM 1 — AdMob Hesabı Oluşturma

### 1.1 Kayıt

1. https://admob.google.com adresine git
2. **"Get Started"** butonuna tıkla
3. Mevcut Google hesabınla giriş yap
   (Yoksa yeni bir Google hesabı oluştur)
4. Ülke: **Turkey** seç
5. Para birimi: **USD** veya **TRY** (USD önerilir)
6. Ödeme bilgilerini doldur (banka/vergi bilgileri)
   → Gerçek gelir elde etmeden önce bu zorunlu değil
   → Ama önceden doldurmak iyi pratiktir

### 1.2 Publisher ID'ni Bul

Kayıt sonrası AdMob panelinde sol üstte görünür:

```
AdMob → Account → Account Information
→ Publisher ID: pub-XXXXXXXXXXXXXXXX
```

⚠️ BU ID'Yİ NOT AL — app-ads.txt için lazım olacak.

Örnek format: pub-1234567890123456

---

## BÖLÜM 2 — Uygulama & Ad Unit Oluşturma

### 2.1 Uygulama Ekle

```
AdMob Paneli → Apps (sol menü) → "Add App"
→ Platform: iOS seç
→ "Is the app listed on a supported app store?" 
   → Henüz yayında değilse: NO
   → Yayındaysa: YES → App Store'da ara
→ App name: MetaData Changer
→ "Add App" butonuna tıkla
```

Uygulama eklendikten sonra sana verilecek:

```
┌─────────────────────────────────────────────────────┐
│  App ID (tilde ~ içerir):                           │
│  ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX             │
│                                                     │
│  ⚠️ BU ID'Yİ KOPYALA — Info.plist'e girecek        │
└─────────────────────────────────────────────────────┘
```

### 2.2 Interstitial Ad Unit Oluştur

```
Apps → MetaData Changer → "Add ad unit"
→ Select ad format: Interstitial seç
→ Ad unit name: MetaDataChanger-Interstitial
→ (Diğer ayarları default bırak)
→ "Create ad unit"
```

Verilecek ID:

```
┌─────────────────────────────────────────────────────┐
│  INTERSTITIAL AD UNIT ID:                           │
│  ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX             │
│                                                     │
│  ⚠️ BU ID'Yİ KOPYALA — AdMobManager.swift'e girecek│
└─────────────────────────────────────────────────────┘
```

### 2.3 Banner Ad Unit Oluştur

```
Apps → MetaData Changer → "Add ad unit"
→ Select ad format: Banner seç
→ Ad unit name: MetaDataChanger-Banner
→ Banner size: Adaptive Banner seç (önerilir)
→ "Create ad unit"
```

Verilecek ID:

```
┌─────────────────────────────────────────────────────┐
│  BANNER AD UNIT ID:                                 │
│  ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX             │
│                                                     │
│  ⚠️ BU ID'Yİ KOPYALA — AdMobManager.swift'e girecek│
└─────────────────────────────────────────────────────┘
```

---

## BÖLÜM 3 — Kodda Yapılacak Değişiklikler

### 3.1 AdMobManager.swift — Prod ID'leri Gir

Dosyayı aç: MetaDataChanger/AdMobManager.swift

ŞUAN KODDA ŞU SATIRLAR VAR:

```swift
static let interstitial: String = {
    #if STAGING_MODE || DEBUG_MODE
    return "ca-app-pub-3940256099942544/4411468910"  // Test ID (değiştirme)
    #else
    return "ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX"  // ← BURAYI DEĞİŞTİR
    #endif
}()

static let banner: String = {
    #if STAGING_MODE || DEBUG_MODE
    return "ca-app-pub-3940256099942544/2934735716"  // Test ID (değiştirme)
    #else
    return "ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX"  // ← BURAYI DEĞİŞTİR
    #endif
}()
```

DEĞİŞTİRMEN GEREKEN SATIRLAR:

```
"ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX"  ← Interstitial ID'nle değiştir
"ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX"  ← Banner ID'nle değiştir
```

ÖRNEK (senin ID'lerinle):

```swift
return "ca-app-pub-1234567890123456/1111111111"  // Interstitial
return "ca-app-pub-1234567890123456/2222222222"  // Banner
```

⚠️ Debug/Staging satırlarına DOKUNMA — test ID'leri olduğu gibi kalmalı.

---

## BÖLÜM 4 — Info.plist Düzenlemeleri

Xcode'da Info.plist dosyasını aç:
→ Sağ tıkla → "Open As" → "Source Code"

</dict> kapanış etiketinden HEMEN ÖNCE şunları ekle:

### 4.1 GADApplicationIdentifier (ZORUNLU — eksikse CRASH yapar)

```xml
<!-- AdMob App ID — BU KISMI DEĞİŞTİR -->
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX</string>
```

⚠️ BURAYA YAZACAĞIN ID:
- Bölüm 2.1'de aldığın App ID
- Tilde (~) işareti içeren uzun format
- Örnek: ca-app-pub-1234567890123456~9876543210

### 4.2 NSUserTrackingUsageDescription (ATT İzni — ZORUNLU)

```xml
<!-- Kullanıcı takip izni metni -->
<key>NSUserTrackingUsageDescription</key>
<string>Size daha alakalı reklamlar gösterebilmek için kullanılır. Verileriniz üçüncü taraflarla paylaşılmaz.</string>
```

Bu metni değiştirebilirsin ama kısa ve anlaşılır olsun.

### 4.3 SKAdNetworkItems (Reklam Ölçüm — ZORUNLU)

```xml
<!-- AdMob SKAdNetwork tanımlayıcıları -->
<key>SKAdNetworkItems</key>
<array>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>cstr6suwn9.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>4fzdc2evr5.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>4pfyvq9l8r.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>2fnua5tdw4.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>ydx93a7ass.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>5a6flpkh64.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>p78axxw29g.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>v72qych5uu.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>ludvb6z4gh.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>cp8zw746q7.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>3sh42y64l3.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>c6k4g5qg8m.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>s39g8k73mm.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>3qy4746246.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>f38h382jlk.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>hs6bdukanm.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>prcb7njmu6.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>wzmmz9fp6w.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>mlmmfzh3r3.skadnetwork</string>
    </dict>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>t38b2kh725.skadnetwork</string>
    </dict>
</array>
```

📌 Güncel ve tam liste için:
https://developers.google.com/admob/ios/privacy/strategies

---

## BÖLÜM 5 — GitHub Pages ile Web Sitesi & app-ads.txt

app-ads.txt olmadan AdMob reklam gelirin %30-50 düşebilir.
Bu adımı kesinlikle atla.

### 5.1 GitHub Repository Oluştur

```
1. github.com → giriş yap (yoksa hesap aç)
2. Sağ üstte "+" → "New repository"
3. Repository name: metadatachanger-site
   (veya istediğin herhangi bir isim)
4. Public seç ✅
5. "Add a README file" ✅ işaretle
6. "Create repository" butonuna tıkla
```

### 5.2 app-ads.txt Dosyası Oluştur

Repository sayfasında:

```
"Add file" → "Create new file"
→ Dosya adı: app-ads.txt
→ İçerik:
```

```
google.com, pub-XXXXXXXXXXXXXXXX, DIRECT, f08c47fec0942fa0
```

⚠️ BURAYA YAZACAĞIN DEĞER:
- `pub-XXXXXXXXXXXXXXXX` kısmını Bölüm 1.2'deki Publisher ID'nle değiştir
- `f08c47fec0942fa0` kısmı Google'ın sabit certification authority ID'si — DEĞİŞTİRME

ÖRNEK:
```
google.com, pub-1234567890123456, DIRECT, f08c47fec0942fa0
```

Dosyayı kaydet:
```
"Commit changes" → "Commit directly to main branch" → "Commit changes"
```

### 5.3 GitHub Pages'i Aktif Et

```
Repository → Settings (üst menü)
→ Sol menüde "Pages"
→ Source: "Deploy from a branch"
→ Branch: main → / (root)
→ "Save"
```

1-2 dakika bekle. Sonra site adresi şu olacak:

```
https://GITHUB_KULLANICI_ADIN.github.io/metadatachanger-site/
```

app-ads.txt adresi:

```
https://GITHUB_KULLANICI_ADIN.github.io/metadatachanger-site/app-ads.txt
```

### 5.4 Basit Bir Ana Sayfa Ekle (Opsiyonel ama önerilir)

Repository'de `index.html` oluştur:

```html
<!DOCTYPE html>
<html lang="tr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>MetaData Changer</title>
    <style>
        body {
            font-family: -apple-system, sans-serif;
            max-width: 600px;
            margin: 60px auto;
            padding: 0 20px;
            background: #0d1117;
            color: #e6edf3;
            text-align: center;
        }
        h1 { color: #00bfbd; }
        p  { color: #8b949e; line-height: 1.6; }
        a  { color: #00bfbd; }
    </style>
</head>
<body>
    <h1>MetaData Changer</h1>
    <p>Fotoğraflarınızdaki metadata bilgilerini düzenleyin,<br>
       GPS verilerini temizleyin ve gizliliğinizi koruyun.</p>
    <p>
        <a href="https://apps.apple.com/app/idXXXXXXXXXX">App Store'dan İndir</a>
    </p>
    <p style="font-size: 12px; margin-top: 60px;">
        <a href="/metadatachanger-site/privacy">Gizlilik Politikası</a> · 
        <a href="mailto:SENIN_EMAILIN@gmail.com">İletişim</a>
    </p>
</body>
</html>
```

⚠️ DEĞİŞTİRECEKLERİN:
- `idXXXXXXXXXX` → App Store'daki uygulama ID'n (yayına alınca)
- `SENIN_EMAILIN@gmail.com` → Kendi e-posta adresin

### 5.5 Privacy Policy Sayfası Ekle (App Store Zorunluluğu)

AdMob kullanan uygulamalar için App Store gizlilik politikası zorunlu.
`privacy.html` oluştur:

```html
<!DOCTYPE html>
<html lang="tr">
<head>
    <meta charset="UTF-8">
    <title>Gizlilik Politikası - MetaData Changer</title>
    <style>
        body {
            font-family: -apple-system, sans-serif;
            max-width: 600px;
            margin: 40px auto;
            padding: 0 20px;
            color: #333;
            line-height: 1.6;
        }
        h1 { color: #00bfbd; }
        h2 { margin-top: 30px; }
    </style>
</head>
<body>
    <h1>Gizlilik Politikası</h1>
    <p><strong>Son güncelleme:</strong> Şubat 2026</p>

    <h2>Toplanan Veriler</h2>
    <p>MetaData Changer uygulaması, fotoğraflarınızı yalnızca cihazınızda işler.
       Fotoğraflarınız hiçbir sunucuya gönderilmez.</p>

    <h2>Reklamlar</h2>
    <p>Uygulamamız Google AdMob aracılığıyla reklam göstermektedir.
       AdMob, reklam kişiselleştirme amacıyla bazı verileri toplayabilir.
       Daha fazla bilgi için:
       <a href="https://policies.google.com/privacy">Google Gizlilik Politikası</a>
    </p>

    <h2>Fotoğraf Erişimi</h2>
    <p>Uygulama, yalnızca siz seçtiğinizde fotoğraflarınıza erişir.
       Hiçbir fotoğraf verisi cihazınız dışına aktarılmaz.</p>

    <h2>İletişim</h2>
    <p>Sorularınız için: <a href="mailto:SENIN_EMAILIN@gmail.com">SENIN_EMAILIN@gmail.com</a></p>
</body>
</html>
```

⚠️ DEĞİŞTİRECEKLERİN:
- `SENIN_EMAILIN@gmail.com` → Kendi e-posta adresin (2 yerde)

Gizlilik politikası URL'in:
```
https://GITHUB_KULLANICI_ADIN.github.io/metadatachanger-site/privacy
```

### 5.6 app-ads.txt Doğrula

Dosyayı koyduktan sonra tarayıcıda şu adrese git:

```
https://GITHUB_KULLANICI_ADIN.github.io/metadatachanger-site/app-ads.txt
```

Sayfada şunu görmelisin:
```
google.com, pub-XXXXXXXXXXXXXXXX, DIRECT, f08c47fec0942fa0
```

Görünüyorsa ✅ — Google birkaç gün içinde otomatik kontrol eder.

---

## BÖLÜM 6 — App Store Connect Ayarları

### 6.1 URL'leri Kaydet

```
App Store Connect → Apps → MetaData Changer
→ App Information sekmesi
```

Doldurulacak alanlar:

```
Marketing URL:
https://GITHUB_KULLANICI_ADIN.github.io/metadatachanger-site

Support URL:
https://GITHUB_KULLANICI_ADIN.github.io/metadatachanger-site

Privacy Policy URL:
https://GITHUB_KULLANICI_ADIN.github.io/metadatachanger-site/privacy
```

⚠️ Privacy Policy URL AdMob kullanan uygulamalar için ZORUNLU.
Olmadan uygulama reddedilebilir.

### 6.2 App Privacy (Data Usage) Beyan

```
App Store Connect → Apps → MetaData Changer
→ App Privacy sekmesi
→ "Get Started"
```

Doldurulacaklar:

**Data Types — işaretle:**
- ✅ Identifiers → Device ID (AdMob için)
- ✅ Usage Data → Product Interaction (AdMob için)
- ✅ Diagnostics → Crash Data

**Her biri için:**
- Used for: Third-Party Advertising ✅
- Linked to User: No
- Used for Tracking: Yes (ATT izni istiyorsun zaten)

---

## BÖLÜM 7 — Yayın Öncesi Kontrol Listesi

Aşağıdaki her maddeyi işaretle:

### AdMob
- [ ] AdMob hesabı oluşturuldu
- [ ] Publisher ID not alındı: pub-________________
- [ ] App ID not alındı: ca-app-pub-________________~________________
- [ ] Interstitial Ad Unit oluşturuldu: ca-app-pub-________________/________________
- [ ] Banner Ad Unit oluşturuldu: ca-app-pub-________________/________________

### Kod
- [ ] AdMobManager.swift → Interstitial prod ID güncellendi
- [ ] AdMobManager.swift → Banner prod ID güncellendi
- [ ] Info.plist → GADApplicationIdentifier eklendi
- [ ] Info.plist → NSUserTrackingUsageDescription eklendi
- [ ] Info.plist → SKAdNetworkItems eklendi

### Web Sitesi
- [ ] GitHub repository oluşturuldu
- [ ] app-ads.txt oluşturuldu (doğru Publisher ID ile)
- [ ] GitHub Pages aktif edildi
- [ ] app-ads.txt URL'i tarayıcıda açılıyor ve doğru içerik görünüyor
- [ ] Privacy policy sayfası oluşturuldu

### App Store Connect
- [ ] Marketing URL girildi
- [ ] Support URL girildi
- [ ] Privacy Policy URL girildi
- [ ] App Privacy beyanı tamamlandı

### Test
- [ ] Debug scheme'de test reklamlar görünüyor
- [ ] Staging scheme'de test reklamlar görünüyor
- [ ] Release scheme'de prod ID'ler aktif (PROD reklamlar)
- [ ] ATT izin dialogu çıkıyor
- [ ] Reklam gösterimi sonrası uygulama normal devam ediyor

---

## BÖLÜM 8 — Gelir Takibi

### AdMob Paneli

Yayına girdikten sonra şuradan takip et:

```
AdMob → Home → Dashboard
→ Günlük / Haftalık / Aylık gelir
→ eCPM (1000 gösterim başına gelir)
→ Fill rate (reklam doldurma oranı)
```

### Önemli Metrikler

| Metrik | İyi Değer | Açıklama |
|--------|-----------|----------|
| Fill Rate | %80+ | Reklamın ne kadar dolduğu |
| eCPM (Banner) | $0.5-2 | 1000 gösterim geliri |
| eCPM (Interstitial) | $3-10 | 1000 gösterim geliri |
| CTR | %1-3 | Tıklama oranı |

### Ödeme Eşiği

AdMob ödemeleri her ayın 21-26'sı arasında yapılır.
Minimum ödeme eşiği: **$100**

Ödeme almak için:
```
AdMob → Payments → Payment settings
→ Ödeme yöntemi ekle (banka havalesi veya IBAN)
→ Vergi bilgileri doldur
```

---

## 📞 ÖZET — DEĞİŞTİRMEN GEREKEN ID'LER

Tüm kurulumdan sonra değiştirmen gereken 3 kritik yer:

### 1. AdMobManager.swift (Prod ID'ler)
```
Dosya: MetaDataChanger/AdMobManager.swift
Satır: return "ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX" (interstitial)
Satır: return "ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX" (banner)
```

### 2. Info.plist (App ID)
```
Key: GADApplicationIdentifier
Value: ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX
       ↑ Tilde (~) içeren App ID — dikkat et
```

### 3. app-ads.txt (Publisher ID)
```
Dosya: GitHub'daki app-ads.txt
İçerik: google.com, pub-XXXXXXXXXXXXXXXX, DIRECT, f08c47fec0942fa0
                     ↑ Buraya Publisher ID
```

---

*Bu dosya MetaData Changer projesi için hazırlanmıştır.*
*Sorular için AdMob destek: https://support.google.com/admob*
