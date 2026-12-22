import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/services.dart' show appFlavor;
import 'package:seniat/core/config/flavor.dart';

/// Unico punto de lectura de la configuracion inyectada por
/// `--dart-define-from-file config/<flavor>.json`.
///
/// Ningun otro archivo del proyecto debe llamar a `String.fromEnvironment` ni a
/// `bool.fromEnvironment`. Si hace falta un valor nuevo, se agrega aca.
abstract final class AppConfig {
  static const String _flavorName = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'dev',
  );

  static const bool _useFakeAuth = bool.fromEnvironment('USE_FAKE_AUTH');

  /// URL base de la API. Sin barra final.
  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Identificador de cliente para la firma HMAC de `external-bridge-service`.
  ///
  /// Hoy es el mismo que usan las herramientas internas de backend
  /// (`saime-integration`). Se deja configurable para el dia que la app tenga
  /// una credencial propia y se puedan revocar por separado.
  static const String hmacClientId = String.fromEnvironment('HMAC_CLIENT_ID');

  /// Secreto con el que se firman las llamadas a `/api/saime/**`.
  ///
  /// ⚠️ **Un secreto embebido en una app movil no es un secreto.** Viaja dentro
  /// del APK y del IPA, y extraer una constante de ahi es cuestion de minutos
  /// con herramientas estandar; la ofuscacion lo demora, no lo impide. Quien lo
  /// saque puede firmar peticiones validas y llamar al endpoint de verificacion
  /// facial desde fuera de la app.
  ///
  /// Esta aca porque el backend protegio el endpoint con HMAC de cliente y el
  /// onboarding no tiene sesion con la cual autenticarse. La forma que si
  /// cierra es que firme el servidor: la app se autentica con su JWT y el
  /// backend hace el HMAC hacia `external-bridge-service`. Ver
  /// `docs/backend-api.md`.
  static const String hmacClientSecretSaime = String.fromEnvironment(
    'HMAC_CLIENT_SECRET_SAIME',
  );

  /// Ambiente de BCS que el SDK de prueba de vida recibe en
  /// `setEnvironment`.
  ///
  /// El SDK 2.0.0 lo convierte en `https://<valor>.bcsidentity.com`. Vacio
  /// significa no llamar a `setEnvironment`, y el SDK usa su default:
  /// produccion (`service`). Tiene que coincidir con el ambiente donde el
  /// backend crea la transaccion; si no, el SDK responde
  /// `TRANSACTION_NOT_FOUND` apenas abre. Preproduccion es `staging`, segun
  /// Erroba.
  static const String bcsEnvironment = String.fromEnvironment(
    'BCS_ENVIRONMENT',
  );

  /// Mismo patron con el que el SDK valida el ambiente: una sola etiqueta de
  /// dominio, sin puntos ni esquema.
  static final _bcsEnvironmentPattern = RegExp(
    r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$',
  );

  /// Entorno con el que se compilo esta build.
  static Flavor get flavor => Flavor.fromName(_flavorName);

  /// Indica si la app debe usar el datasource de autenticacion falso, que
  /// permite trabajar sin backend.
  ///
  /// El valor del archivo de config se cruza con el flavor a proposito: aunque
  /// alguien ponga `USE_FAKE_AUTH: true` en `staging.json` o `prod.json`, aca
  /// devuelve `false`. Un login falso fuera de `dev` seria un agujero de
  /// seguridad, y no queremos que dependa de que el JSON este bien escrito.
  ///
  /// Es `const`, y no un getter, a proposito: asi cada
  /// `if (AppConfig.useFakeAuth)` se resuelve al compilar, y en una build sin
  /// login falso el compilador AOT elimina los fakes, sus usuarios y su clave
  /// de demostracion. Con un getter quedaban dentro del binario aunque no se
  /// usaran (hallazgo SENIAT-MOV-006 del pentest de 2026-11).
  static const bool useFakeAuth = _useFakeAuth && _flavorName == 'dev';

  /// Solo demo publica: el login falso acepta cualquier usuario y clave
  /// (`DEMO_ANY_LOGIN`). Sin el login falso no hace nada.
  static const bool demoAnyLogin =
      bool.fromEnvironment('DEMO_ANY_LOGIN') && useFakeAuth;

  /// Si el codigo de demostracion de la interfaz puede estar en el binario.
  ///
  /// Son los textos "Demo: usuario ..., clave ..." y los botones "Simular
  /// fallo". En release solo entran si la build usa el login falso; en debug
  /// (tests incluidos) siempre, porque los tests encienden esas ayudas
  /// sobreescribiendo `demoHelpersEnabledProvider`. Las pantallas lo ponen
  /// **antes** del provider: `AppConfig.demoCodeIncluded && ref.watch(...)`.
  /// Como es constante, en release el compilador descarta la rama completa.
  static const bool demoCodeIncluded = !kReleaseMode || useFakeAuth;

  /// Si el boton "Saltar verificación" puede estar en el binario.
  ///
  /// Llama a `POST /api/test-support/force-identity-verified` o
  /// `force-recovery-identity-verified`, que dan por verificada la identidad
  /// de una inscripcion o una recuperacion sin pasar por SAIME. Es un
  /// atajo de pruebas **solo para dev**: el backend lo deja abierto en todos
  /// los ambientes menos `onprem-prod`, staging incluido, asi que lo unico
  /// que impide usarlo desde una build de staging es esta constante.
  ///
  /// Exige dos cosas, y las dos se resuelven al compilar:
  ///
  /// - `FLAVOR` del JSON igual a `dev`;
  /// - el flavor nativo (`--flavor`, que Flutter expone en [appFlavor]) igual
  ///   a `dev`, o ausente. Ausente solo pasa en `flutter test`; una build de
  ///   Android o iOS siempre lleva flavor.
  ///
  /// La segunda cubre un JSON sin `FLAVOR`: [_flavorName] cae en `dev` por
  /// defecto, y una build `--flavor staging` con ese JSON traeria el atajo.
  /// Como es constante y se pone **primero** en cada condicion, en staging y
  /// prod el compilador elimina el boton, la llamada y la ruta del endpoint.
  /// Se verifica con `strings` sobre el APK release (ver
  /// `docs/security-hardening-2026-11.md`).
  static const bool identityBypassIncluded =
      _flavorName == 'dev' && (appFlavor == null || appFlavor == 'dev');

  /// Si esta build manda datos de uso a Google Analytics (Firebase).
  ///
  /// Solo `staging` y `prod`, y solo si el `FLAVOR` del JSON coincide con el
  /// flavor nativo (`--flavor`, [appFlavor]): una build `--flavor staging`
  /// compilada con el JSON de dev no manda nada, y `flutter test`, que no
  /// tiene flavor nativo, tampoco. En `dev` nunca: sus pruebas no tienen que
  /// mezclarse con el uso real.
  ///
  /// Es la mitad Dart del apagado. La otra mitad es nativa: el manifest de
  /// Android y el `Info.plist` arrancan con la recoleccion apagada, y solo
  /// `AnalyticsService.start` la enciende cuando esto es `true`. Ver
  /// `docs/features/analytics.md`.
  static const bool analyticsEnabled =
      (_flavorName == 'staging' || _flavorName == 'prod') &&
      appFlavor == _flavorName;

  /// `true` solo en el flavor `dev`.
  ///
  /// A diferencia de [flavor], **no lanza** con un `FLAVOR` vacio o
  /// desconocido: devuelve `false`. Lo usan los providers que eligen si
  /// rellenar datos de demostracion, y esos providers tambien se construyen
  /// en los tests, que corren sin dart-define.
  static bool get isDev => _flavorName == Flavor.dev.name;

  /// Interruptor de la facturacion (`FACTURACION`), el del prototipo v3.
  ///
  /// Apagado salvo que el JSON del flavor lo encienda: sin el, `/facturas` no
  /// existe en el router.
  static const bool invoicingEnabled = bool.fromEnvironment('FACTURACION');

  /// URL base alternativa de la facturacion (`INVOICING_API_BASE_URL`), sin
  /// barra final. OPCIONAL, solo desarrollo.
  ///
  /// Vacia (lo normal), la facturacion usa [apiBaseUrl] y la sesion del
  /// usuario: el facturador esta detras del api-gateway. Con valor apunta a
  /// otro servidor, por ejemplo el mock local del prototipo web. Solo `dev`
  /// admite http, y solo hacia la maquina de desarrollo: ver
  /// [invoicingApiBaseUrlProblem].
  static const String invoicingApiBaseUrl = String.fromEnvironment(
    'INVOICING_API_BASE_URL',
  );

  /// Llave del mock local del facturador (`INVOICING_API_KEY`). Opcional: solo
  /// se manda si hay [invoicingApiBaseUrl].
  ///
  /// Solo existe en `dev`: en los otros flavors es vacia aunque el JSON la
  /// traiga, y el compilador la descarta. No es un secreto (el mock acepta
  /// `local-dev`); el core real autentica con una llave de servidor que la app
  /// nunca debe llevar, y quien identifica a la persona esta pendiente de
  /// decidir (pregunta 12 para Teo).
  static const String invoicingApiKey = _flavorName == 'dev'
      ? String.fromEnvironment('INVOICING_API_KEY')
      : '';

  /// Hosts de la maquina de desarrollo, los unicos a los que `dev` puede
  /// hablar por http. Coinciden con `dev_network_security_config.xml`.
  static const Set<String> _localHosts = {'10.0.2.2', 'localhost', '127.0.0.1'};

  /// `true` si [url] es http hacia la maquina de desarrollo y [flavor] es
  /// `dev`: el unico http admitido (gateway local en `localhost:8080`, mock
  /// local). Coincide con `dev_network_security_config.xml`.
  static bool isDevLocalHttp(Flavor flavor, String url) {
    final uri = Uri.tryParse(url);
    return flavor == Flavor.dev &&
        uri != null &&
        uri.scheme == 'http' &&
        _localHosts.contains(uri.host);
  }

  /// Explica por que [url] no sirve como [invoicingApiBaseUrl] en [flavor], o
  /// `null` si sirve. Vacia sirve: la facturacion es opcional.
  static String? invoicingApiBaseUrlProblem(Flavor flavor, String url) {
    if (url.isEmpty || url.startsWith('https://')) return null;
    if (isDevLocalHttp(flavor, url)) return null;
    return 'INVOICING_API_BASE_URL debe usar https. Solo dev admite http, y '
        'solo hacia 10.0.2.2 o localhost (el mock local). Recibido: $url.';
  }

  /// Valida la configuracion recibida y falla temprano si algo falta.
  ///
  /// Se llama desde `bootstrap()` antes de montar la app. Sin esto, una build
  /// lanzada sin `--dart-define-from-file` arrancaria con [apiBaseUrl] vacia y
  /// el sintoma recien aparecería en el primer request, lejos de la causa.
  static void validate() {
    // Fuerza el parseo de FLAVOR: si el nombre es invalido, lanza aca.
    final currentFlavor = flavor;

    if (apiBaseUrl.isEmpty) {
      throw StateError(
        'API_BASE_URL vacía para el flavor ${currentFlavor.name}. '
        'Falta correr con --dart-define-from-file '
        'config/${currentFlavor.name}.json (ver `make run-dev`).',
      );
    }

    if (hmacClientId.isEmpty || hmacClientSecretSaime.isEmpty) {
      throw StateError(
        'Falta HMAC_CLIENT_ID o HMAC_CLIENT_SECRET_SAIME en '
        'config/${currentFlavor.name}.json. Sin ellos, la verificación de '
        'identidad con SAIME responde 401 y el error recién aparecería al '
        'abrir la cámara, lejos de la causa.',
      );
    }

    if (!apiBaseUrl.startsWith('https://') &&
        !isDevLocalHttp(currentFlavor, apiBaseUrl)) {
      throw StateError(
        'API_BASE_URL debe usar https (solo dev admite http hacia localhost '
        'o 10.0.2.2, para el gateway local). Recibido: $apiBaseUrl. '
        'Android tiene cleartext deshabilitado e iOS no tiene excepciones ATS, '
        'así que http no funcionaría en runtime.',
      );
    }

    final bcsProblem = bcsEnvironmentProblem(currentFlavor, bcsEnvironment);
    if (bcsProblem != null) throw StateError(bcsProblem);

    final invoicingProblem = invoicingApiBaseUrlProblem(
      currentFlavor,
      invoicingApiBaseUrl,
    );
    if (invoicingProblem != null) throw StateError(invoicingProblem);

    if (sdkLivenessIncluded &&
        (!apacuanaApiUrl.startsWith('https://') ||
            apacuanaApiKey.isEmpty ||
            apacuanaVerificationId.isEmpty)) {
      throw StateError(
        'APACUANA_LIVENESS=sdk necesita APACUANA_API_URL (https), '
        'APACUANA_API_KEY y APACUANA_VERIFICATION_ID de Apacuana staging.',
      );
    }

    if (simulatedLivenessIncluded) {
      if (apacuanaApiUrl.isEmpty) {
        throw StateError(
          'APACUANA_LIVENESS=simulated necesita APACUANA_API_URL (la '
          'Apacuana simulada, ~/seniat/apacuana-mock).',
        );
      }
      final apacuanaProblem = invoicingApiBaseUrlProblem(
        currentFlavor,
        apacuanaApiUrl,
      );
      if (apacuanaProblem != null) {
        throw StateError(
          apacuanaProblem.replaceAll(
            'INVOICING_API_BASE_URL',
            'APACUANA_API_URL',
          ),
        );
      }
    }
  }

  static const String _livenessMode = String.fromEnvironment(
    'APACUANA_LIVENESS',
  );

  /// La fe de vida SIMULADA de Apacuana (`APACUANA_LIVENESS=simulated`).
  ///
  /// Temporal, mientras Apacuana publica un SDK compatible con la app. Es
  /// constante y cruza el flavor: fuera de `dev` es `false` aunque el JSON lo
  /// pida, y el compilador descarta el modulo simulado del binario.
  static const bool simulatedLivenessIncluded =
      _flavorName == 'dev' && _livenessMode == 'simulated';

  /// La fe de vida LOCAL (`APACUANA_LIVENESS=local`), solo para la DEMO.
  ///
  /// La fe de vida se toma con la camara del telefono y se descarta: la
  /// solicitud va sin fe de vida (decision del 18-nov) y no se habla con
  /// Apacuana. Misma regla que
  /// [simulatedLivenessIncluded]: constante, cruza el flavor y el compilador
  /// la descarta fuera de `dev`.
  static const bool localLivenessIncluded =
      _flavorName == 'dev' && _livenessMode == 'local';

  /// La fe de vida REAL con el SDK de Apacuana (`APACUANA_LIVENESS=sdk`),
  /// contra su staging. Solo en `dev` y solo para la DEMO: el SDK exige la
  /// api-key del integrador en el telefono (`APACUANA_API_KEY`) y Apacuana no
  /// ofrece todavia otra forma. Misma regla que [simulatedLivenessIncluded]:
  /// constante y cruzada con el flavor.
  static const bool sdkLivenessIncluded =
      _flavorName == 'dev' && _livenessMode == 'sdk';

  /// URL de la Apacuana simulada (`APACUANA_API_URL`). Solo en `dev`.
  static const String apacuanaApiUrl = _flavorName == 'dev'
      ? String.fromEnvironment('APACUANA_API_URL')
      : '';

  /// `apiKey` de prueba que el SDK de Apacuana lleva en su config. Solo en
  /// `dev` y solo valores locales: el SDK real exige llaves en el cliente, y
  /// ese es un problema abierto con Apacuana (ver docs/features/invoicing.md).
  static const String apacuanaApiKey = _flavorName == 'dev'
      ? String.fromEnvironment('APACUANA_API_KEY')
      : '';

  /// `secretKey` de prueba de la config del SDK. Mismas reglas que
  /// [apacuanaApiKey].
  static const String apacuanaSecretKey = _flavorName == 'dev'
      ? String.fromEnvironment('APACUANA_SECRET_KEY')
      : '';

  /// `verificationId` de prueba de la config del SDK. Mismas reglas que
  /// [apacuanaApiKey].
  static const String apacuanaVerificationId = _flavorName == 'dev'
      ? String.fromEnvironment('APACUANA_VERIFICATION_ID')
      : '';

  /// Explica por que [environment] no sirve para [flavor], o `null` si sirve.
  ///
  /// Separado de [validate] porque los `fromEnvironment` son constantes de
  /// compilacion y los tests no pueden cambiarlos. Fuera de `prod` el valor es
  /// obligatorio: vacio, el SDK va a produccion y la transaccion creada en
  /// preproduccion nunca aparece. En `prod` se permite vacio hasta que Erroba
  /// confirme el valor, y entonces se usa el default del SDK.
  static String? bcsEnvironmentProblem(Flavor flavor, String environment) {
    if (environment.isEmpty) {
      if (flavor == Flavor.prod) return null;
      return 'Falta BCS_ENVIRONMENT en config/${flavor.name}.json. Sin él, '
          'el SDK de BCS usa producción y responde TRANSACTION_NOT_FOUND con '
          'las transacciones de preproducción.';
    }

    if (!_bcsEnvironmentPattern.hasMatch(environment)) {
      return 'BCS_ENVIRONMENT inválido: "$environment". Debe ser solo el '
          'nombre del ambiente (por ejemplo "staging"), sin https:// ni '
          'dominio: el SDK lo convierte en <valor>.bcsidentity.com.';
    }

    return null;
  }
}
