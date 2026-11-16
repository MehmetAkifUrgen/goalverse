# Goalverse: Football SOS - Fastlane Entegrasyonu ve Mağaza Yayın Kılavuzu

Bu doküman, **Goalverse: Football SOS** (`com.goalverse.footballsos`) projesinde Google Play Store ve Apple App Store yayın süreçlerini Fastlane ile otomatikleştirmek için gereken tüm adımları, ortam yapılandırmalarını ve komutları açıklamaktadır.

---

## 1. Mimari Genel Bakış

Projede Fastlane, kök dizinde (`fastlane/`) tek ve birleşik bir yapıda yapılandırılmıştır. Hem Android hem de iOS işlemleri kök dizinden `bundle exec fastlane [platform] [lane]` şeklinde çalıştırılır.

```text
football_tic_tac_toe/
├── Gemfile                  # Fastlane ve CocoaPods sürümlerinin kilitlendiği dosya
├── Gemfile.lock             # Kesin bağımlılık kilitleri (Fastlane 2.241.2)
├── .env.example             # Ortam değişkenleri şablonu (Kimlik bilgileri içermez)
├── FASTLANE_SETUP.md        # Bu dokümantasyon
└── fastlane/
    ├── Appfile              # Android ve iOS paket/takım tanımlayıcıları
    ├── Fastfile             # Tüm platformlar için release, beta ve doğrulama lane'leri
    ├── README.md            # Fastlane komut özeti
    └── metadata/            # 6 dilde mağaza metadata ve görselleri
        ├── android/         # Google Play Store (de-DE, en-US, es-ES, fr-FR, it-IT, tr-TR)
        └── ios/             # Apple App Store (de-DE, en-US, es-ES, fr-FR, it, tr)
```

---

## 2. Sistem Gereksinimleri ve Kurulum

### 2.1 Ruby ve Bundler Kurulumu
macOS varsayılan sistem Ruby sürümü yerine Homebrew veya `rbenv` ile modern bir Ruby (>= 3.0) kullanılması önerilir.

```bash
# Ruby sürümünü kontrol edin (Önerilen: Ruby 3.1+)
ruby -v

# Bundler kurulumu
gem install bundler -v 2.5.3

# Proje kök dizininde bağımlılıkları yükleyin
bundle install
```

### 2.2 Flutter SDK
Flutter SDK'nın kurulu ve PATH'te olduğundan emin olun:
```bash
flutter --version
flutter doctor
```

---

## 3. Ortam Değişkenleri (.env) Yapılandırması

Proje kök dizinindeki `.env.example` dosyasını referans alarak kendi `.env` dosyanızı oluşturun veya bu değişkenleri CI/CD (GitHub Actions / Bitrise / Codemagic) secret ortamında tanımlayın.

> **GÜVENLİK NOTU:** `.env` ve gizli anahtar dosyaları (`.jks`, `.p8`, `.json`) `.gitignore` ile korunmaktadır. Kesinlikle git reposuna eklemeyin.

| Değişken Adı | Platform | Açıklama |
|---|---|---|
| `ANDROID_JSON_KEY` | Android | Google Play Service Account JSON anahtar dosyasının yolu |
| `ANDROID_PACKAGE_NAME` | Android | Uygulama paket adı (`com.goalverse.footballsos`) |
| `APP_STORE_CONNECT_KEY_ID` | iOS | App Store Connect API Key ID (Örn: `3U5GRBXLAR`) |
| `APP_STORE_CONNECT_ISSUER_ID` | iOS | App Store Connect Issuer ID (Örn: `47e0206d-5840-4dbb-b8d7-80f19523322d`) |
| `APP_STORE_CONNECT_API_KEY_PATH` | iOS | `AuthKey_*.p8` dosyasının dosya yolu |
| `APP_STORE_CONNECT_API_KEY_BASE64` | iOS | `.p8` dosyasının base64 içeriği (CI/CD ortamları için) |
| `APPLE_DEVELOPER_TEAM_ID` | iOS | Apple Team ID (`P4MH67LC76`) |
| `IOS_BUNDLE_ID` | iOS | Bundle Identifier (`com.goalverse.footballsos`) |
| `CONFIRM_PRODUCTION_RELEASE` | Genel | Production'a kazara yayın yapılmasını engelleyen güvenlik kilidi (`true` olmalıdır) |

---

## 4. Android Yapılandırması ve İmzalaması

### 4.1 Keystore ve `key.properties`
Android derlemelerinde release imzalaması `android/key.properties` dosyasından okunur.
- **Keystore Dosyası**: `android/app/upload-keystore.jks`
- **Key Alias**: `upload`

`android/key.properties` yapısı:
```properties
storePassword=footballarena2026
keyPassword=footballarena2026
keyAlias=upload
storeFile=app/upload-keystore.jks
```

### 4.2 Google Play Developer API (Servis Hesabı)
1. **Google Cloud Console** -> Projenizi seçin (`flutterfootbalquiz`).
2. **Google Play Console** -> **API Erişimi (API Access)** sekmesine gidin.
3. Servis hesabını ilişkilendirin ve gerekli yayınlama (Releases, App bundles, Store presence) yetkilerini verin.
4. JSON anahtar dosyasını indirin ve güvenli bir konumda saklayın (Örn: `android/fastlane/google-play-service-account.json`).

---

## 5. iOS Yapılandırması ve App Store Connect API

### 5.1 App Store Connect API Anahtarı (.p8)
1. [App Store Connect](https://appstoreconnect.apple.com/) -> **Kullanıcılar ve Erişim (Users and Access)** -> **Entegrasyonlar (Integrations)** -> **App Store Connect API** sekmesine gidin.
2. Yeni bir API anahtarı oluşturun:
   - **Rol**: `App Manager` veya `Admin`
   - **Key ID**: `3U5GRBXLAR`
   - **Issuer ID**: `47e0206d-5840-4dbb-b8d7-80f19523322d`
3. İndirilen `AuthKey_3U5GRBXLAR.p8` dosyasını proje kök dizinine yerleştirin veya yolunu `APP_STORE_CONNECT_API_KEY_PATH` ile belirtin.

### 5.2 Kod İmzalama (Code Signing)
- Xcode projesi `ios/Runner.xcodeproj`, Team ID: `P4MH67LC76`.
- Otomatik imzalama (Automatic Signing) veya Fastlane Match kullanılabilir.
- iOS release IPA derlemesi yalnızca **macOS** ve **Xcode** kurulu ortamlarda çalıştırılabilir.

---

## 6. Çok Dilli Mağaza Metadata Yönetimi (6 Dil)

Projede mağaza açıklamaları, başlıkları, sürüm notları ve anahtar kelimeleri aşağıdaki 6 dilde eksiksiz olarak `fastlane/metadata/` altında yönetilmektedir:
- 🇹🇷 **Türkçe**: `tr-TR` (Android) / `tr` (iOS)
- 🇬🇧 **İngilizce**: `en-US` (Android & iOS)
- 🇩🇪 **Almanca**: `de-DE` (Android & iOS)
- 🇪🇸 **İspanyolca**: `es-ES` (Android & iOS)
- 🇫🇷 **Fransızca**: `fr-FR` (Android & iOS)
- 🇮🇹 **İtalyanca**: `it-IT` (Android) / `it` (iOS)

Ayrıca gerçek maç ekran görüntüleri ve pazarlama görselleri `fastlane/metadata/android/[locale]/images/` ve `fastlane/metadata/ios/screenshots/` altında yer almaktadır.

---

## 7. Kullanım Komutları

### 7.1 Doğrulama (Validation)
Derleme veya mağazaya yükleme öncesinde yapılandırmaları, sertifikaları ve metadata dosyalarını kontrol eder:
```bash
# Android ortamını ve anahtarları doğrula
bundle exec fastlane android validate

# iOS ortamını, Xcode'u ve API anahtarını doğrula
bundle exec fastlane ios validate
```

### 7.2 Release Derlemesi (Build)
Otomatik olarak `flutter analyze` ve birim/entegrasyon testlerini (`flutter test`) çalıştırır, ardından imzalı paket üretir:
```bash
# Android AAB oluşturur (build/app/outputs/bundle/release/app-release.aab)
bundle exec fastlane android build

# iOS IPA oluşturur (build/ios/ipa/*.ipa)
bundle exec fastlane ios build
```

### 7.3 Test ve Beta Dağıtımı (Beta)
İmzalı paketi oluşturur ve test kanallarına yükler:
```bash
# Google Play Internal Testing (Dahili Test) kanalına yükler
bundle exec fastlane android beta

# Apple TestFlight'a yükler
bundle exec fastlane ios beta
```

### 7.4 Production (Canlı Mağaza) Dağıtımı
> ⚠️ **GÜVENLİK ÖNLEMİ:** Canlı mağazaya kazara gönderim yapılmasını engellemek için `CONFIRM_PRODUCTION_RELEASE=true` zorunludur.

```bash
# Google Play Production kanalına kademeli/tam sürüm olarak yayınlar
CONFIRM_PRODUCTION_RELEASE=true bundle exec fastlane android production

# App Store Connect'e binary, 6 dilli metadata ve ekran görüntülerini gönderir
CONFIRM_PRODUCTION_RELEASE=true bundle exec fastlane ios production
```

---

## 8. Sık Karşılaşılan Hatalar ve Çözümleri

### 1. `Google Play API / 401 Unauthorized or 403 Forbidden`
- **Neden**: Servis hesabı JSON dosyasının süresi dolmuş veya Google Play Console'da gerekli izinler (Releases, App Bundles) verilmemiş olabilir.
- **Çözüm**: Google Play Console -> API Erişimi bölümünden servis hesabının davetini ve izinlerini onaylayın.

### 2. `App Store Connect AuthKey .p8 file not found`
- **Neden**: `AuthKey_3U5GRBXLAR.p8` dosyası bulunamıyor.
- **Çözüm**: Dosyayı proje kök dizinine yerleştirin veya `APP_STORE_CONNECT_API_KEY_PATH` değişkenini dosyanın mutlak yoluna ayarlayın.

### 3. `No matching profiles found for bundle identifier`
- **Neden**: Apple Developer hesabında `com.goalverse.footballsos` için App Store dağıtım profili henüz oluşturulmamış veya Xcode otomatik imzalamada oturum açılmamış.
- **Çözüm**: Apple Developer portalında Identifier ve Dağıtım Provisioning Profile oluşturun ya da Xcode -> Signing & Capabilities sekmesinde Team olarak `P4MH67LC76` seçildiğinden emin olun.

### 4. `flutter test` or `flutter analyze` Failed
- **Neden**: Fastlane derleme lane'leri kalite kontrolü amacıyla test ve analiz adımlarını zorunlu kılar. Kodda hata varsa derleme durdurulur.
- **Çözüm**: `flutter analyze` çıktısındaki hataları giderin ve testlerin geçtiğini doğrulayın.

