import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/app_update/update_policy_source.dart';

class _MockRemoteConfig extends Mock implements FirebaseRemoteConfig {}

void main() {
  late _MockRemoteConfig config;
  late RemoteConfigUpdatePolicySource source;

  setUpAll(() {
    registerFallbackValue(
      RemoteConfigSettings(
        fetchTimeout: Duration.zero,
        minimumFetchInterval: Duration.zero,
      ),
    );
  });

  setUp(() {
    config = _MockRemoteConfig();
    when(() => config.setConfigSettings(any())).thenAnswer((_) async {});
    when(() => config.setDefaults(any())).thenAnswer((_) async {});
    when(config.ensureInitialized).thenAnswer((_) async {});
    when(config.activate).thenAnswer((_) async => true);
    when(config.fetchAndActivate).thenAnswer((_) async => true);
    source = RemoteConfigUpdatePolicySource(
      config,
      minimumFetchInterval: const Duration(minutes: 30),
    );
  });

  void console({required int minimum, String url = ''}) {
    when(
      () => config.getInt(RemoteConfigUpdatePolicySource.minimumBuildKey),
    ).thenReturn(minimum);
    when(
      () => config.getString(RemoteConfigUpdatePolicySource.updateUrlKey),
    ).thenReturn(url);
  }

  test('fetch descarga, activa y lee las dos claves', () async {
    console(minimum: 40, url: ' https://apps.apple.com/app/id1 ');

    final policy = await source.fetch();

    expect(policy.minimumBuild, 40);
    expect(policy.updateUrl, Uri.parse('https://apps.apple.com/app/id1'));
    verify(config.fetchAndActivate).called(1);
  });

  test('cached activa lo ya descargado, sin pedir a la consola', () async {
    console(minimum: 40);

    final policy = await source.cached();

    expect(policy.minimumBuild, 40);
    verify(config.activate).called(1);
    verifyNever(config.fetchAndActivate);
  });

  test('fija ajustes y valores por defecto una sola vez', () async {
    console(minimum: 0);

    await source.cached();
    await source.fetch();

    final settings =
        verify(() => config.setConfigSettings(captureAny())).captured.single
            as RemoteConfigSettings;
    expect(settings.minimumFetchInterval, const Duration(minutes: 30));
    verify(
      () => config.setDefaults({
        RemoteConfigUpdatePolicySource.minimumBuildKey: 0,
        RemoteConfigUpdatePolicySource.updateUrlKey: '',
      }),
    ).called(1);
  });

  for (final url in [
    '',
    'http://apps.apple.com/app/id1',
    'itms-apps://apps.apple.com/app/id1',
    'https://',
    'no es una url',
  ]) {
    test('una pagina que no es https con host se toma como ausente: '
        '"$url"', () async {
      console(minimum: 40, url: url);

      expect((await source.fetch()).updateUrl, isNull);
    });
  }

  test('un minimo negativo se toma como cero', () async {
    console(minimum: -5);

    expect((await source.fetch()).minimumBuild, 0);
  });

  test('si los ajustes fallan, el proximo llamado los reintenta', () async {
    console(minimum: 0);
    when(
      () => config.setConfigSettings(any()),
    ).thenThrow(Exception('sin plugin'));
    await expectLater(source.cached(), throwsException);

    when(() => config.setConfigSettings(any())).thenAnswer((_) async {});
    await source.cached();

    verify(() => config.setConfigSettings(any())).called(2);
  });
}
