import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/preferences/app_preferences.dart';
import 'package:seniat/core/storage/install_guard.dart';

import '../../support/in_memory_device_flags.dart';

void main() {
  late int clears;
  late int keyDeletes;

  setUp(() {
    clears = 0;
    keyDeletes = 0;
  });

  InstallGuard guardOver(InMemoryDeviceFlags flags) => InstallGuard(
    flags: flags,
    clearSecureStorage: () async => clears++,
    deleteDeviceKey: () async => keyDeletes++,
    previousInstallMarkers: const [AppPreferences.welcomeSeenKey],
  );

  test('a fresh install or a reinstall clears storage and the key', () async {
    final flags = InMemoryDeviceFlags();

    expect(await guardOver(flags).run(), isTrue);

    expect(clears, 1);
    expect(keyDeletes, 1);
    expect(flags.values[InstallGuard.installedKey], isTrue);
  });

  test('an update from a version that saw the welcome keeps the session', () {
    final flags = InMemoryDeviceFlags.welcomeSeen();

    return guardOver(flags).run().then((cleared) {
      expect(cleared, isFalse);
      expect(clears, 0);
      expect(keyDeletes, 0);
      expect(flags.values[InstallGuard.installedKey], isTrue);
    });
  });

  test('it runs once per install', () async {
    final flags = InMemoryDeviceFlags();
    final guard = guardOver(flags);

    await guard.run();
    expect(await guard.run(), isFalse);

    expect(clears, 1);
    expect(keyDeletes, 1);
  });

  test('the test flag key matches the real welcome key', () {
    expect(
      InMemoryDeviceFlags.welcomeSeenKey,
      AppPreferences.welcomeSeenKey,
    );
  });

  test('unreadable flags clear nothing and do not throw', () async {
    final guard = InstallGuard(
      flags: ThrowingDeviceFlags(),
      clearSecureStorage: () async => clears++,
      deleteDeviceKey: () async => keyDeletes++,
      previousInstallMarkers: const [AppPreferences.welcomeSeenKey],
    );

    expect(await guard.run(), isFalse);
    expect(clears, 0);
    expect(keyDeletes, 0);
  });

  test('a failed clear leaves the marker unset, so it retries', () async {
    final flags = InMemoryDeviceFlags();
    final guard = InstallGuard(
      flags: flags,
      clearSecureStorage: () async => throw StateError('keychain'),
      deleteDeviceKey: () async => keyDeletes++,
      previousInstallMarkers: const [AppPreferences.welcomeSeenKey],
    );

    expect(await guard.run(), isFalse);
    expect(flags.values[InstallGuard.installedKey], isNull);
  });
}
