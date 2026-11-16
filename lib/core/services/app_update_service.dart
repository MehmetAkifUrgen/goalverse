import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';

/// Remote Config-driven app update state.
@immutable
class AppUpdateInfo {
  final String currentVersion;
  final String latestVersion;
  final String minRequiredVersion;
  final bool updateAvailable;
  final bool forceUpdate;
  final String storeUrl;

  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.minRequiredVersion,
    required this.updateAvailable,
    required this.forceUpdate,
    required this.storeUrl,
  });
}

/// Checks Firebase Remote Config (`latest_app_version`, `min_required_app_version`)
/// against the installed binary version and prompts the user to update from
/// App Store / Google Play when a newer release is published.
class AppUpdateService {
  AppUpdateService._();

  static const String _latestVersionKey = 'latest_app_version';
  static const String _minRequiredVersionKey = 'min_required_app_version';
  static const String _dismissedVersionPrefKey = 'dismissed_update_version';

  static const String _iosStoreUrl =
      'https://apps.apple.com/app/id6831965187';
  static const String _androidStoreUrl =
      'https://play.google.com/store/apps/details?id=com.goalverse.footballsos';

  static bool _checkedThisSession = false;

  /// Compares two semantic version strings (e.g. `1.1.2` vs `1.1.1+10`).
  /// Returns `> 0` if [a] > [b], `< 0` if [a] < [b], `0` if equal.
  static int compareVersions(String a, String b) {
    final partsA = _parseVersionParts(a);
    final partsB = _parseVersionParts(b);
    final len = partsA.length > partsB.length ? partsA.length : partsB.length;
    for (var i = 0; i < len; i++) {
      final va = i < partsA.length ? partsA[i] : 0;
      final vb = i < partsB.length ? partsB[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  static List<int> _parseVersionParts(String version) {
    final clean = version.trim().split('+').first.split('-').first;
    if (clean.isEmpty) return const [0, 0, 0];
    return clean
        .split('.')
        .map((segment) => int.tryParse(segment.trim()) ?? 0)
        .toList();
  }

  static String defaultStoreUrl() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return _iosStoreUrl;
    }
    return _androidStoreUrl;
  }

  /// Evaluates whether an optional or forced update is available.
  /// Safe to call in unit/widget tests without Firebase initialized.
  static Future<AppUpdateInfo?> checkForUpdate({
    String? currentVersionOverride,
    String? latestVersionOverride,
    String? minRequiredVersionOverride,
  }) async {
    try {
      final currentVersion =
          currentVersionOverride ?? (await PackageInfo.fromPlatform()).version;

      String latestVersion = latestVersionOverride ?? currentVersion;
      String minRequiredVersion = minRequiredVersionOverride ?? '1.0.0';

      if (latestVersionOverride == null || minRequiredVersionOverride == null) {
        final rc = _tryGetRemoteConfig();
        if (rc == null) return null;

        await rc.setConfigSettings(
          RemoteConfigSettings(
            fetchTimeout: const Duration(seconds: 8),
            minimumFetchInterval: const Duration(minutes: 15),
          ),
        );
        await rc.setDefaults(<String, dynamic>{
          _latestVersionKey: currentVersion,
          _minRequiredVersionKey: '1.0.0',
        });
        await rc.fetchAndActivate();

        if (latestVersionOverride == null) {
          final remoteLatest = rc.getString(_latestVersionKey).trim();
          if (remoteLatest.isNotEmpty) latestVersion = remoteLatest;
        }
        if (minRequiredVersionOverride == null) {
          final remoteMin = rc.getString(_minRequiredVersionKey).trim();
          if (remoteMin.isNotEmpty) minRequiredVersion = remoteMin;
        }
      }

      final forceUpdate = compareVersions(minRequiredVersion, currentVersion) > 0;
      final updateAvailable =
          forceUpdate || compareVersions(latestVersion, currentVersion) > 0;

      return AppUpdateInfo(
        currentVersion: currentVersion,
        latestVersion: latestVersion,
        minRequiredVersion: minRequiredVersion,
        updateAvailable: updateAvailable,
        forceUpdate: forceUpdate,
        storeUrl: defaultStoreUrl(),
      );
    } catch (_) {
      return null;
    }
  }

  static FirebaseRemoteConfig? _tryGetRemoteConfig() {
    try {
      return FirebaseRemoteConfig.instance;
    } catch (_) {
      return null;
    }
  }

  /// Checks once per app session (or always when [forceUpdate] is true) and
  /// displays a localized update dialog if a newer version is configured.
  static Future<void> checkAndShowIfNeeded(BuildContext context) async {
    if (_checkedThisSession || kIsWeb) return;
    _checkedThisSession = true;

    final info = await checkForUpdate();
    if (info == null || !info.updateAvailable || !context.mounted) return;

    if (!info.forceUpdate) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final dismissed = prefs.getString(_dismissedVersionPrefKey);
        if (dismissed == info.latestVersion) return;
      } catch (_) {}
    }

    if (!context.mounted) return;
    await showUpdateDialog(context, info);
  }

  static Future<void> showUpdateDialog(
    BuildContext context,
    AppUpdateInfo info,
  ) async {
    final lang =
        (Localizations.maybeLocaleOf(context)?.languageCode ?? 'tr').toLowerCase();
    final strings = _localizedStrings[lang] ?? _localizedStrings['en']!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    await showDialog<void>(
      context: context,
      barrierDismissible: !info.forceUpdate,
      builder: (dialogContext) {
        return PopScope(
          canPop: !info.forceUpdate,
          child: AlertDialog(
            backgroundColor: isDark ? AppColors.surface : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: AppColors.electricLime.withValues(alpha: 0.35),
              ),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.electricLime.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.system_update_rounded,
                    color: AppColors.electricLime,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    info.forceUpdate
                        ? strings['force_title']!
                        : strings['title']!,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              (info.forceUpdate ? strings['force_body']! : strings['body']!)
                  .replaceAll('{version}', info.latestVersion),
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
            actions: [
              if (!info.forceUpdate)
                TextButton(
                  onPressed: () async {
                    try {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString(
                        _dismissedVersionPrefKey,
                        info.latestVersion,
                      );
                    } catch (_) {}
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                  child: Text(strings['later']!),
                ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.electricLime,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  final uri = Uri.parse(info.storeUrl);
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                  if (!info.forceUpdate && dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                },
                icon: const Icon(Icons.download_rounded, size: 18),
                label: Text(
                  strings['update']!,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static const Map<String, Map<String, String>> _localizedStrings = {
    'tr': {
      'title': 'Yeni Sürüm Mevcut',
      'force_title': 'Güncelleme Gerekli',
      'body':
          'Goalverse {version} sürümü mağazada yayında! Yeni özellikler ve iyileştirmeler için hemen güncelle.',
      'force_body':
          'Devam etmek için Goalverse {version} sürümüne güncellemen gerekiyor.',
      'update': 'Güncelle',
      'later': 'Daha Sonra',
    },
    'en': {
      'title': 'New Update Available',
      'force_title': 'Update Required',
      'body':
          'Goalverse {version} is now available! Update now to get the latest fixes and improvements.',
      'force_body':
          'Please update to Goalverse {version} to continue playing.',
      'update': 'Update Now',
      'later': 'Later',
    },
    'de': {
      'title': 'Neues Update verfügbar',
      'force_title': 'Update erforderlich',
      'body':
          'Goalverse {version} ist jetzt verfügbar! Aktualisiere jetzt für die neuesten Verbesserungen.',
      'force_body':
          'Bitte aktualisiere auf Goalverse {version}, um weiterzuspielen.',
      'update': 'Aktualisieren',
      'later': 'Später',
    },
    'es': {
      'title': 'Nueva actualización disponible',
      'force_title': 'Actualización obligatoria',
      'body':
          '¡Goalverse {version} ya está disponible! Actualiza ahora para disfrutar de las últimas mejoras.',
      'force_body':
          'Por favor, actualiza a Goalverse {version} para seguir jugando.',
      'update': 'Actualizar',
      'later': 'Más tarde',
    },
    'fr': {
      'title': 'Nouvelle mise à jour disponible',
      'force_title': 'Mise à jour requise',
      'body':
          'Goalverse {version} est disponible ! Mettez à jour dès maintenant pour profiter des dernières améliorations.',
      'force_body':
          'Veuillez mettre à jour vers Goalverse {version} pour continuer à jouer.',
      'update': 'Mettre à jour',
      'later': 'Plus tard',
    },
    'it': {
      'title': 'Nuovo aggiornamento disponibile',
      'force_title': 'Aggiornamento richiesto',
      'body':
          'Goalverse {version} è disponibile! Aggiorna ora per ottenere gli ultimi miglioramenti.',
      'force_body':
          'Aggiorna a Goalverse {version} per continuare a giocare.',
      'update': 'Aggiorna',
      'later': 'Più tardi',
    },
  };
}
