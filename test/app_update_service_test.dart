import 'package:flutter_test/flutter_test.dart';
import 'package:football_tic_tac_toe/core/services/app_update_service.dart';

void main() {
  group('AppUpdateService', () {
    test('compareVersions handles semver and build metadata accurately', () {
      expect(AppUpdateService.compareVersions('1.2.0', '1.1.1'), greaterThan(0));
      expect(AppUpdateService.compareVersions('1.1.2', '1.1.1+10'), greaterThan(0));
      expect(AppUpdateService.compareVersions('1.1.1+10', '1.1.1'), equals(0));
      expect(AppUpdateService.compareVersions('1.1.0', '1.1.1'), lessThan(0));
      expect(AppUpdateService.compareVersions('2.0', '1.9.9'), greaterThan(0));
    });

    test('checkForUpdate detects optional and forced updates via overrides', () async {
      final upToDate = await AppUpdateService.checkForUpdate(
        currentVersionOverride: '1.1.1',
        latestVersionOverride: '1.1.1',
        minRequiredVersionOverride: '1.0.0',
      );
      expect(upToDate, isNotNull);
      expect(upToDate!.updateAvailable, isFalse);
      expect(upToDate.forceUpdate, isFalse);

      final optionalUpdate = await AppUpdateService.checkForUpdate(
        currentVersionOverride: '1.1.1',
        latestVersionOverride: '1.2.0',
        minRequiredVersionOverride: '1.0.0',
      );
      expect(optionalUpdate, isNotNull);
      expect(optionalUpdate!.updateAvailable, isTrue);
      expect(optionalUpdate.forceUpdate, isFalse);

      final forcedUpdate = await AppUpdateService.checkForUpdate(
        currentVersionOverride: '1.1.1',
        latestVersionOverride: '1.2.0',
        minRequiredVersionOverride: '1.1.5',
      );
      expect(forcedUpdate, isNotNull);
      expect(forcedUpdate!.updateAvailable, isTrue);
      expect(forcedUpdate.forceUpdate, isTrue);
    });
  });
}
