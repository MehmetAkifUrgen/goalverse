@Tags(['generator'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_tic_tac_toe/core/monetization/cosmetic_store_service.dart';
import 'package:football_tic_tac_toe/core/monetization/monetization_models.dart';
import 'package:football_tic_tac_toe/core/monetization/premium_service.dart';
import 'package:football_tic_tac_toe/core/monetization/purchase_service.dart';
import 'package:football_tic_tac_toe/core/providers.dart';
import 'package:football_tic_tac_toe/core/providers/auth_providers.dart';
import 'package:football_tic_tac_toe/core/providers/settings_and_stats_provider.dart';
import 'package:football_tic_tac_toe/core/theme/app_theme.dart';
import 'package:football_tic_tac_toe/data/repositories/web_data_store.dart';
import 'package:football_tic_tac_toe/features/auth/domain/app_user.dart';
import 'package:football_tic_tac_toe/features/auth/domain/auth_repository.dart';
import 'package:football_tic_tac_toe/features/monetization/presentation/premium_paywall_page.dart';
import 'package:football_tic_tac_toe/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthRepository implements AuthRepository {
  final AppUser user;
  const _FakeAuthRepository(this.user);

  @override
  Stream<AppUser?> authStateChanges() => Stream<AppUser?>.value(user);

  @override
  AppUser? get currentUser => user;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _loadRealFonts() async {
  Future<void> registerFontFile(String family, String path) async {
    final file = File(path);
    if (!file.existsSync()) return;
    final bytes = file.readAsBytesSync();
    final loader = FontLoader(family);
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }

  await registerFontFile('Sora', 'assets/fonts/Sora.ttf');
  await registerFontFile('Manrope', 'assets/fonts/Manrope.ttf');
  await registerFontFile('SpaceGrotesk', 'assets/fonts/SpaceGrotesk.ttf');
  await registerFontFile('Roboto', 'assets/fonts/Manrope.ttf');

  final possibleMaterialIconPaths = <String>[
    '/Users/a./flutter/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/opt/homebrew/share/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/Users/a./development/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/Users/a./flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ];
  for (final iconPath in possibleMaterialIconPaths) {
    if (File(iconPath).existsSync()) {
      await registerFontFile('MaterialIcons', iconPath);
      break;
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    FlutterError.onError = (FlutterErrorDetails details) {
      if (details.exceptionAsString().contains('overflowed')) return;
      FlutterError.presentError(details);
    };
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await _loadRealFonts();
  });

  testWidgets('Generate Subscription Review Screenshots', (tester) async {
    await tester.runAsync(() async {
      await WebDataStore.instance.init();
    });

    const fakeUser = AppUser(
      uid: 'review_user',
      email: 'review@goalverse.app',
      displayName: 'Goalverse Reviewer',
      isAnonymous: false,
      emailVerified: true,
      providerId: 'apple.com',
    );

    final boundaryKey = GlobalKey();
    const logicalSize = Size(430, 932);
    const pixelRatio = 3.0; // 1290 x 2796

    tester.view.physicalSize = Size(
      logicalSize.width * pixelRatio,
      logicalSize.height * pixelRatio,
    );
    tester.view.devicePixelRatio = pixelRatio;

    final premiumService = PremiumService(
      uid: 'review_user',
      clockMs: () => DateTime.now().millisecondsSinceEpoch,
    );
    final cosmeticService = CosmeticStoreService(uid: 'review_user');
    final userStatsNotifier = UserStatsNotifier(uid: 'review_user');
    final billingClient = RevenueCatStoreBillingClient();
    final purchaseService = PurchaseService(
      uid: 'review_user',
      billingClient: billingClient,
      premiumService: premiumService,
      cosmeticStoreService: cosmeticService,
      remoteConfig: const MonetizationRemoteConfig(),
      clockMs: () => DateTime.now().millisecondsSinceEpoch,
    );

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: ProviderScope(
          overrides: [
            isarDatabaseProvider.overrideWith((ref) async => null),
            playerRepositoryProvider.overrideWithValue(WebDataStore.instance.playerRepo),
            teamRepositoryProvider.overrideWithValue(WebDataStore.instance.teamRepo),
            answerValidatorRepositoryProvider.overrideWithValue(WebDataStore.instance.answerRepo),
            authRepositoryProvider.overrideWithValue(_FakeAuthRepository(fakeUser)),
            currentUserProvider.overrideWithValue(fakeUser),
            userStatsProvider.overrideWith((_) => userStatsNotifier),
            premiumServiceProvider.overrideWith((_) => premiumService),
            cosmeticStoreServiceProvider.overrideWith((_) => cosmeticService),
            purchaseServiceProvider.overrideWith((_) => purchaseService),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.darkTheme,
            home: const PremiumPaywallPage(),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    final boundary = boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final bytes = await tester.runAsync<Uint8List>(() async {
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return byteData!.buffer.asUint8List();
    });

    final outputDir = Directory('fastlane/metadata/ios')..createSync(recursive: true);
    final outputFile = File('${outputDir.path}/subscription_review.png');
    outputFile.writeAsBytesSync(bytes!);

    final appDataDir = Directory('/Users/a./.gemini/antigravity/brain/8a721bbc-9430-483d-9f81-9d1190f826b3');
    File('${appDataDir.path}/subscription_review.png').writeAsBytesSync(bytes);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
