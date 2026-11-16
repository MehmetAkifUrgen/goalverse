# Football SOS (Goalverse) — Kapsamlı Hata Düzeltme, Veri Kalitesi & UI İyileştirme Raporu

**Tarih:** 2026-11-14  
**Kapsam:** Futbol SOS tur/maç mantığı, ham takım/oyuncu ID sızıntıları, uygulama ikonu & splash yenilemesi, tüm uygulama localization denetimi, eksik futbolcuların tamamlanması, İlkay Gündoğan (`Manchester City × Galatasaray`) & isim normalizasyonu ve Apple Sign-In düzeltmeleri.  
**Not:** Üretim dağıtımı (Google Play / App Store yayını) bu faz kapsamında bilerek yapılmamıştır.

---

## Özet Durum Tablosu

| # | Alan | Durum |
|---|------|-------|
| 1 | Futbol SOS — Pas Geç / Berabere Mekaniği | `FIXED_AND_VERIFIED` |
| 2 | Takım ve Oyuncu ID Sızıntıları (`team_101`, `player_...`) | `FIXED_AND_VERIFIED` |
| 3 | Uygulama İkonu ve Splash Tasarımı | `FIXED_AND_VERIFIED` |
| 4 | Tüm Uygulamada Localization Denetimi (6 dil: `en`, `tr`, `de`, `es`, `fr`, `it`) | `FIXED_AND_VERIFIED` |
| 5 | Eksik Futbolcuların Tamamlanması | `FIXED_AND_VERIFIED` |
| 6 | Futbolcu İsimlerinin Yanlış Reddedilmesi (İlkay Gündoğan & Normalizasyon) | `FIXED_AND_VERIFIED` |
| 7 | Apple Sign-In Hatası | `FIXED_BUT_DEVICE_TEST_PENDING` |

---

## 1. Futbol SOS — Pas Geç / Berabere Mekaniği (`FIXED_AND_VERIFIED`)

### Kök Neden
- Çok turlu serilerde (`totalRounds > 1`) beraberlik teklifi kabul edildiğinde veya tahta dolduğunda tur bitişi (`endRound`) ile maç bitişi (`endGame`) yeterince ayrılmamıştı; çevrimiçi maçlarda beraberlik teklifi kabulü tüm maçı sonlandırabiliyordu.
- `vs AI` modunda kullanıcının kendi gönderdiği beraberlik teklifini onaylama/reddetme banner'ında kendine cevap verebilme riski bulunuyordu.

### Yapılan Düzeltmeler
- [game_engine.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/features/game/engine/game_engine.dart): `endTurn()`, `endRound({required String roundWinnerId, bool byDrawOffer = false})` ve `endGame({String? winnerUserId, bool byDrawOffer = false})` metodları ayrıştırıldı. `passTurn()` ve `skipTurn()` yalnızca `endTurn()` çağırır. `respondToDrawOffer(accept: true)` ve tahta dolumu yalnızca `endRound(...)` çağırır; seri bitmediyse `isRoundSummary = true` ile sonraki tura geçilir, `startNextRound()` `drawOffer` alanını temizler.
- [online_match_service.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/features/game/data/online_match_service.dart): `makeMove` ve `respondToDrawOffer` içinde `!isLastOrSingleRound` durumunda `status: 'playing'`, `roundStatus: 'round_summary'`, `lastRoundWinnerId: 'draw'` ayarlanarak çok turlu serinin erken bitmesi engellendi.
- [game_page.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/features/game/presentation/game_page.dart): `_buildDrawOfferBanner` içinde `canRespond = !(_isVsAi && offer.fromUserId == 'local-player-1')` kontrolü ve yerelleştirilmiş gönderen etiketleri eklendi.

---

## 2. Takım ve Oyuncu ID Sızıntıları (`FIXED_AND_VERIFIED`)

### Kök Neden
- İpucu üretimi (`ClueLocalizer`), sahtekar açıklaması (`ImposterPage`), tahta üreticisi (`BoardGenerator`) ve hamle geçmişi (`GamePage`, `OnlineGamePage`) bazı durumlarda `team_141` veya `player_0067` gibi ham ID'leri doğrudan arayüze yansıtıyordu.

### Yapılan Düzeltmeler
- [team_name_resolver.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/core/utils/team_name_resolver.dart) *(yeni)*: 30 kulübün tamamını (`tr`/`de` Bayern Münih yerelleştirmesi dahil) çözer; bilinmeyen `team_*` ID'leri için ham ID yerine dile uygun kontrollü fallback (`Kulüp` / `Club` / `Verein`) döner.
- [clue_localizer.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/core/utils/clue_localizer.dart), [imposter_page.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/features/imposter/presentation/imposter_page.dart), [board_generator.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/features/game/engine/board_generator.dart), [game_page.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/features/game/presentation/game_page.dart), [online_game_page.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/features/game/presentation/online_game_page.dart): Takım ve oyuncu ID'leri kullanıcıya gösterilmeden önce gerçek isimlere çözümlendi.

---

## 3. Uygulama İkonu ve Splash Tasarımı (`FIXED_AND_VERIFIED`)

### Yapılan Düzeltmeler
- Goalverse koyu stadyum paletine (`#17182B` lacivert arka plan, `#20233E` kalkan, `#79E2C0` mint & `#FF786B` mercan 3×3 SOS taktiksel ızgara + merkez minimalist futbol topu, **sıfır yazı**) uygun yüksek çözünürlüklü yeni ikon üretildi ([app_icon_1024.png](file:///Users/a./flutterProjects/football_tic_tac_toe/assets/branding/app_icon_1024.png)).
- **iOS:** `ios/Runner/Assets.xcassets/AppIcon.appiconset/` altındaki tüm boyutlar (alpha kanalı olmadan RGB) ve `LaunchImage.imageset/` (`1x`, `2x`, `3x`) güncellendi.
- **Android:** `mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png` & `ic_launcher_round.png`, vektörel [ic_launcher_foreground.xml](file:///Users/a./flutterProjects/football_tic_tac_toe/android/app/src/main/res/drawable/ic_launcher_foreground.xml), [ic_launcher_monochrome.xml](file:///Users/a./flutterProjects/football_tic_tac_toe/android/app/src/main/res/drawable/ic_launcher_monochrome.xml), adaptive XML'ler (`ic_launcher.xml`, `ic_launcher_round.xml`) ve Android 12+ Splash ([values-v31/styles.xml](file:///Users/a./flutterProjects/football_tic_tac_toe/android/app/src/main/res/values-v31/styles.xml)) entegre edildi.
- **Flutter Splash:** [auth_gate.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/features/auth/presentation/auth_gate.dart) içindeki `_SplashPage` koyu `#17182B` stadyum temasına uyarlandı.

---

## 4. Tüm Uygulamada Localization Denetimi (`FIXED_AND_VERIFIED`)

### Yapılan Düzeltmeler
- 6 desteklenen dilin tamamına (`en`, `tr`, `de`, `es`, `fr`, `it`) eksik anahtarlar eklendi (`lib/l10n/app_{en,tr,de,es,fr,it}.arb`) ve `flutter gen-l10n` yeniden çalıştırıldı.
- Sabit Türkçe/İngilizce metinler yerelleştirildi: `login_screen.dart`, `forgot_password_screen.dart`, `email_verification_screen.dart`, `premium_paywall_page.dart`, `football_bomb_page.dart`, `daily_challenge_page.dart`, `two_teams_page.dart`, `imposter_page.dart`, `transfer_path_page.dart`, `rating_battle_page.dart`, `settings_page.dart`, `profile_page.dart`, `game_page.dart`, `online_game_page.dart`.

---

## 5. Eksik Futbolcular & 6. İlkay Gündoğan / İsim Doğrulama (`FIXED_AND_VERIFIED`)

### Kök Neden
- `player_0067` (İlkay Gündoğan) kaydında 2025 sonrası Galatasaray (`team_141`) kulüp geçmişi bulunmuyordu; `answer_index.json` yalnızca önceden oluşturulmuş çiftleri içeriyordu ve `clubs` ile `player_team_history.json` tam çapraz senkronize değildi.
- Bazı Avrupa/Balkan karakterleri (`ý`, `ÿ`, `ł`, `đ`, `ą`, `ę`, `ś`, `ź`, `ż`) `_normalizeQuery` içinde normalleştirilmiyordu.

### Yapılan Düzeltmeler
- [players.json](file:///Users/a./flutterProjects/football_tic_tac_toe/assets/dataset/players.json), [player_team_history.json](file:///Users/a./flutterProjects/football_tic_tac_toe/assets/dataset/player_team_history.json), [answer_index.json](file:///Users/a./flutterProjects/football_tic_tac_toe/assets/dataset/answer_index.json): **417 futbolcu**, **1.205 kulüp geçmişi kaydı**, **366 kulüp çifti**. İlkay Gündoğan'a `team_141` (2025–2026) eklendi; ayrıca doğrulanmış 11 futbolcu (`Fernando Reges`, `Elano Blumer`, `Jason Denayer`, `Leroy Sané`, `Alexandre Lacazette`, `Mathieu Valbuena`, `Bafétimbi Gomis`, `Owen Hargreaves`, `Fábio Vieira`, `Roberto Soldado`, `Justin Kluivert`) veri tabanına işlendi.
- [web_data_store.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/data/repositories/web_data_store.dart): `init()` aşamasında `clubs` + `player_team_history.json` birleştirilerek tüm kulüp çiftleri `_answerIndex` içine çapraz işlendi ve `_normalizeQuery` genişletildi.

---

## 7. Apple Sign-In Hatası (`FIXED_BUT_DEVICE_TEST_PENDING`)

### Kök Neden
- `OAuthProvider('apple.com').credential(...)` çağrısında `accessToken: appleCredential.authorizationCode` hatalı şekilde gönderiliyordu (`authorizationCode` bir OAuth access token değildir).
- `identityToken` null kontrolü eksikti, ilk girişte Apple'ın yalnızca bir kez verdiği `givenName`/`familyName` bilgisi korunmuyordu, anonim misafir hesapları Apple ile bağlanmıyordu, `deleteAccount()` içinde `apple.com` yeniden doğrulama akışı yoktu ve `Runner` hedefinde `com.apple.AppleSignIn` `SystemCapabilities` eksikti.
- Giriş ekranında Apple butonu yarım genişlikte ikincil buton olarak yer alıyordu (Apple HIG / Guideline 4.8 ihlali riski).

### Yapılan Düzeltmeler
- [firebase_auth_repository.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/features/auth/data/firebase_auth_repository.dart): `_obtainNativeAppleCredential()` içinde `identityToken` doğrulaması eklendi, hatalı `accessToken` parametresi kaldırıldı, `givenName`/`familyName` yakalanıp `_updateAppleDisplayNameIfMissing` ile kaydedildi, anonim kullanıcılar için `linkWithCredential` + `credential-already-in-use` kurtarması ve `deleteAccount()` için `apple.com` re-authentication eklendi.
- [auth_error_mapper.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/features/auth/domain/auth_error_mapper.dart): `apple-sign-in-failed` hata kodu 6 dilde eşlendi.
- [login_screen.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/features/auth/presentation/login_screen.dart) & [link_account_screen.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/lib/features/auth/presentation/link_account_screen.dart): `SignInWithApple.isAvailable()` kontrolüyle tam genişlikte resmi `SignInWithAppleButton` eklendi.
- [project.pbxproj](file:///Users/a./flutterProjects/football_tic_tac_toe/ios/Runner.xcodeproj/project.pbxproj): `Runner` hedefine `com.apple.AppleSignIn = { enabled = 1; }` eklendi.

### Kullanıcının Fiziksel iOS Cihaz / Apple Developer Portal Kontrol Listesi
Bu terminal ortamında fiziksel iOS cihaz testi yapılamadığı için aşağıdakilerin Apple Developer Portal ve Xcode üzerinde doğrulanması gerekir:
1. Apple Developer Console → Identifiers → `com.goalverse.footballSos` (Bundle ID) altında **Sign in with Apple** capability'sinin aktif olduğunu doğrulayın ve Provisioning Profile'ları yenileyin.
2. Firebase Console → Authentication → Sign-in method → **Apple** sağlayıcısının aktif olduğunu doğrulayın.
3. Gerçek bir iOS cihazda Apple Sign-In ile ilk giriş, çıkış-giriş ve hesap silme akışını test edin.

---

## Eklenen Testler ve Gözlemlenen Komut Çıktıları

- Eklenen regresyon test dosyası: [comprehensive_fixes_test.dart](file:///Users/a./flutterProjects/football_tic_tac_toe/test/comprehensive_fixes_test.dart)
- Çalıştırılan komutlar ve gözlemlenen sonuçlar:
  - `flutter analyze` → `No issues found! (ran in 7.0s)` (exit code `0`)
  - `flutter test --exclude-tags=generator` → `00:02 +49: All tests passed!` (exit code `0`, 49/49 test geçti; `generator` etiketli ekran görüntüsü üretim testi hariç tutuldu)
