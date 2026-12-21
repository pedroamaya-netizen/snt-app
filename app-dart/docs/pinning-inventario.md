# Inventario TLS para certificate pinning (SEG-APP-004-01)

Revisado el 2026-12-03 contra `dev` (v0.25.0+36), el código de `lib/`, el AAR de BCS
(`android/app/libs/bcssdk-2.0.0.aar`), el xcframework de BCS (`ios/bcssdk`) y
`apacuana_flutter` 0.7.1. Responde a la incidencia SENIAT-APP-004 y es la base de
SEG-APP-004-02 (pinning en Flutter), 004-03 (pinning del SDK de BCS) y 004-04
(rotación). El plan general está en M2 de [security-pendientes.md](security-pendientes.md).

## 1. Matriz de dominios

| Tráfico | Cliente TLS | dev | staging | prod | ¿Se pinea? |
|---|---|---|---|---|---|
| API de la app (auth, perfil, empresa, onboarding, recuperación, notificaciones SSE, facturación) | Dart `HttpClient` vía Dio (`buildDio` y `buildBareDio`) | `d1swf0axwk3b0j.cloudfront.net` | `apiq.seniat.gob.ve` | **sin definir** (`config/prod.json` tiene `https://api.ejemplo.com`) | Sí, en Dart (004-02) |
| Prueba de vida BCS (mensajes) | Android `HttpURLConnection`; iOS `NSURLSession` | `staging.bcsidentity.com` | `staging.bcsidentity.com` | `service.bcsidentity.com` | Sí, nativo (004-03), con Erroba |
| Prueba de vida BCS (pantalla) | Android `WebView` (`CustomWebView`); iOS `WKWebView` | por confirmar con Erroba | por confirmar | por confirmar | Por confirmar |
| Fe de vida Apacuana (SDK) | Dio propio del SDK + InAppWebView | `api.apacuana.pre.3dlinkweb.com`, `web.onbo.pre.apacuana.3dlinkweb.com` | no se compila | no se compila | No: solo existe en `dev` (`AppConfig.sdkLivenessIncluded`) |
| Push (FCM) | SDK nativo de Firebase / Google Play services | hosts de Google | hosts de Google | hosts de Google | No (ver §4) |
| Videos de ayuda | `video_player` | sin URL todavía | sin URL todavía | sin URL todavía | Decidir cuando haya host |
| Enlaces externos (`declaraciones.seniat.gob.ve`, teléfono) | `url_launcher`: se abren en el navegador | — | — | — | No: no es tráfico de la app |

Cómo se arma cada host:

- **API:** sale solo de `API_BASE_URL` del JSON del flavor. SSE y facturación usan el mismo
  gateway: `INVOICING_API_BASE_URL` es opcional, solo `dev` y solo hacia la máquina local.
  No hay hosts dinámicos que lleguen desde el backend.
- **BCS:** el SDK arma `https://<BCS_ENVIRONMENT>.bcsidentity.com`, o
  `https://service.bcsidentity.com` si el valor está vacío. El nombre se valida como etiqueta DNS
  (`[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?`). Hoy dev y staging usan `staging`, y prod va vacío.
  En iOS aparece además el prefijo `https://basservices.`, que hay que aclarar con Erroba.

No hay otro cliente HTTP en `lib/` (ni `package:http` ni `HttpClient` directo), ni imágenes de red.

## 2. Cadenas TLS observadas (2026-12-03)

SPKI en SHA-256 y base64, el formato de `<pin>` en Android y de `NSPinnedDomains` en iOS.

| Host | Hoja | Intermedia | Raíz |
|---|---|---|---|
| `d1swf0axwk3b0j.cloudfront.net` | `*.cloudfront.net`, vence 2027-03-10 | Amazon RSA 2048 M04 `G9LNNAql897egYsabashkzUCTEJkWBzgoEtk8X/678c=` | Amazon Root CA 1 `++MBgDH5WGvL9Bcn5Be30cRcL0f5O+NyoXuWtQdX1aI=` |
| `staging.bcsidentity.com` | vence 2027-02-01 | Let's Encrypt YE1 `brzvtCELCIZUo4sD/qPX0ccRtPsd3DY6RfmxpOU9oB4=` | ISRG Root X2 `diGVwiVYbubAI3RW4hB9xU8e/CH2GnkuvVFZE8zmgzI=` (vía Root YE `sCkq5UWXjg+7mKu9lMhhYF5bGLsy7VI/UNW3tccdR7w=`) |
| `service.bcsidentity.com` | vence 2027-02-16 | Let's Encrypt YE2 `s/tdAOmUzd8syaTuqfgGvFcn6DzA5Cmb+Vby1ST+U3Y=` | igual que staging |
| `api.apacuana.pre.3dlinkweb.com` | vence 2027-01-26 | Let's Encrypt YE1 | igual que staging |
| `apiq.seniat.gob.ve` | sin datos: solo responde desde Venezuela o por VPN | | |

Las hojas no se pinean. Let's Encrypt renueva cada 90 días o menos, y la hoja de CloudFront es
de AWS y cambia sin aviso. Los pines van a la CA (intermedia o raíz) y siempre con uno de
respaldo.

## 3. Lo que ya protege hoy

- **El tráfico nativo de Android no confía en CAs instaladas por el usuario.** Con
  `targetSdk` 36, el default es confiar solo en las CAs del sistema, y no hay
  `<debug-overrides>` en release. Un proxy necesita un teléfono con root.
- **BCS firma su canal en la capa de aplicación.** En Android (`net.erroba.bcssdk.e`) y en iOS, el
  SDK verifica con `SHA256withRSA` una firma del servidor contra un certificado propio que lleva
  embebido (`cert_prod` para `service.*` y `cert_desa` para el resto). Después acuerda una clave
  ECDH. Un proxy que rompa el TLS no puede falsificar esa firma, y en la práctica ya hay un pin de
  Erroba sobre los mensajes.
  - Los dos certificados están vencidos: `cert_prod` el 2026-01-03 y `cert_desa` el 2025-12-19.
    Sigue funcionando porque el SDK solo usa la clave pública y no llama a `checkValidity`. Pero
    cambiar esa clave exige un AAR y un xcframework nuevos: entra en la rotación (004-04).
- **Un error de certificado en el WebView de BCS cancela la carga.** `onReceivedSslError` llama a
  `SslErrorHandler.cancel()` y no a `proceed()`.
- **iOS no tiene excepciones de ATS** (no hay `NSAppTransportSecurity` en `Info.plist`).

## 4. Decisión técnica propuesta

1. **API, en Dart (004-02).**
   - Dónde: `IOHttpClientAdapter` en `buildDio` y en `buildBareDio`; si se pinea uno solo, el
     logout queda afuera.
   - Mecanismo: `SecurityContext(withTrustedRoots: false)` que confíe solo en las CAs del
     flavor, la actual y una de respaldo. No se usa `validateCertificate`: Dart solo entrega
     la hoja, y la hoja no se puede pinear (§2).
   - Las CAs van como assets por flavor, elegidos por `FLAVOR`.
   - dev: Amazon Root CA 1 a 4 (CloudFront puede emitir con cualquiera de las cuatro).
   - staging y prod: dependen de la CA del dominio de SENIAT, que hoy no conocemos.
   - Falta comprobar que `withTrustedRoots: false` funciona igual en iOS.
2. **BCS, nativo (004-03).**
   - Android: `network_security_config.xml` en main, con `<pin-set expiration="…">` para
     `bcsidentity.com` con `includeSubdomains`. Pines: ISRG Root X1 y X2 más las intermedias
     YE1 y YE2.
   - iOS: `NSPinnedDomains` con `NSPinnedCAIdentities`, con las mismas CAs.
   - Solo con el acuerdo de Erroba: si cambian de CA sin avisar, la prueba de vida deja de
     funcionar.
3. **Firebase y Google: sin pinning.** Google no lo recomienda para sus endpoints, rota CAs y
   el payload del push no lleva datos sensibles.
4. **Apacuana: fuera de alcance mientras sea solo de `dev`.** Se revisa cuando su SDK entre en
   staging o prod.
5. **Rotación (004-04).**
   - Cada pin lleva una CA de respaldo y una fecha de vencimiento, después de la cual la app
     vuelve a la validación normal.
   - Antes de cambiar de CA, infraestructura avisa y sale una versión de la app con los dos
     pines.
   - El checklist de entrega revisa los vencimientos.

## 5. Lo que falta para cerrar SEG-APP-004-01

- **Infraestructura o backend:**
  - El host definitivo de la API de prod.
  - La CA de `apiq.seniat.gob.ve` y la de prod, con su política de renovación.
  - Saber si el dominio de prod va a pasar por CloudFront o por otro CDN.
- **Erroba:**
  - La lista de hosts por ambiente, incluido `basservices.*`, y qué carga el WebView.
  - Si mantienen Let's Encrypt o se puede fijar una CA.
  - Si aceptan el pinning por `network_security_config` y `NSPinnedDomains`.
  - Su plan para renovar `cert_prod` y `cert_desa`.
  - En el mismo pedido conviene incluir el AAR con soporte de 16 KB.
- **Equipo:** aprobar la decisión de §4.
