# API keys de Firebase restringidas (SEG-APP-005-01)

Desde el 2026-12-14, las API keys de Firebase de la app solo aceptan llamadas de la app oficial. En
Android, eso significa el paquete del flavor firmado con una huella SHA-1 autorizada. En iOS, el
bundle id del flavor. Además, cada key solo sirve para las APIs de Firebase que usa la app. Es la
remediación de SEG-APP-005-01 (Plane STVULNERAC-32, hallazgo MOV-005 del pentest).

Las keys están en `google-services.json` y `GoogleService-Info.plist`. Esos archivos se versionan y
no son secretos. La restricción vive en la consola de Google Cloud, no en el repositorio: por eso
este documento.

## Lo que tenés que hacer si corrés la app en Android

Un `fvm flutter run` en Android firma con **tu** llave debug (`~/.android/debug.keystore`), que es
distinta en cada máquina. Si su SHA-1 no está en la key del ambiente que corrés, la app abre y
funciona contra el backend, pero Firebase la rechaza:

- no llega el token de FCM, así que no hay notificaciones push;
- Remote Config no descarga, así que no ves el aviso de versión mínima;
- en logcat aparecen errores 403 / `PERMISSION_DENIED` de Firebase Installations.

Para arreglarlo:

1. Sacá tu SHA-1:

   ```bash
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android | grep SHA1
   ```

2. Pasásela a quien administra los proyectos de Firebase (hoy Ezequiel), con el ambiente en el que
   vas a depurar: dev o staging.
3. Esa persona la agrega en la key Android de ese proyecto (ver [Cómo se edita](#cómo-se-edita)).
   El cambio tarda unos 5 minutos en aplicarse.

En iOS no hace falta nada: la restricción es por bundle id, que no cambia entre debug y release ni
entre máquinas.

Los APK release, los de App Distribution y los del CI se firman con la upload key, que ya está
autorizada. Un APK `--profile` o un release sin `key.properties` se firma con la llave debug. Ese
APK, además, ya muestra «Esta copia de SeniatApp no es oficial» (CLAUDE.md §7).

## Valores por proyecto

Las APIs permitidas son las mismas en las seis keys:

- Firebase Installations API (`firebaseinstallations.googleapis.com`)
- FCM Registration API (`fcmregistrations.googleapis.com`)
- Firebase Remote Config API (`firebaseremoteconfig.googleapis.com`)
- Firebase Management API (`firebase.googleapis.com`)
- Cloud Logging API (`logging.googleapis.com`)

Salen de la [tabla oficial de Firebase](https://firebase.google.com/docs/projects/api-keys) para los
SDK que usa la app: Messaging, Remote Config sin escucha en tiempo real, y Analytics. Analytics no
necesita ninguna API en la lista. **Si agregás un SDK de Firebase**, buscá sus APIs en esa tabla y
sumalas a las seis keys antes de publicar: si no, ese SDK falla con 403 en todos los ambientes.

### `app-contribuyente-dev`

| Key | Restricción de app |
|---|---|
| Android `AIzaSyCv…` | Paquete `com.dlink.seniat.dev` con estas SHA-1: |
| | `10:AC:3F:69:B2:E7:E0:2E:20:C0:00:50:AF:67:7E:49:6E:FC:73:F6` (upload key) |
| | `43:02:D3:C3:0A:68:42:64:9F:2D:79:DC:40:4E:90:1B:B3:C6:2A:2B` (debug de Ezequiel) |
| | (la debug de cada persona que corra dev) |
| iOS `AIzaSyCx…` | Bundle `com.dlink.seniat.dev` |

### `app-contribuyente-staging`

| Key | Restricción de app |
|---|---|
| Android `AIzaSyDh…` | Paquete `com.dlink.seniat.staging` con estas SHA-1: |
| | `10:AC:3F:69:B2:E7:E0:2E:20:C0:00:50:AF:67:7E:49:6E:FC:73:F6` (upload key) |
| | `43:02:D3:C3:0A:68:42:64:9F:2D:79:DC:40:4E:90:1B:B3:C6:2A:2B` (debug de Ezequiel, para depurar staging en su teléfono) |
| | Play App Signing de staging, antes de publicar en la pista interna de Play |
| iOS `AIzaSyDi…` | Bundle `com.dlink.seniat.staging` |

### `app-contribuyente` (prod)

| Key | Restricción de app |
|---|---|
| Android `AIzaSyC6…` | Paquete `com.dlink.seniat` con estas SHA-1: |
| | `10:AC:3F:69:B2:E7:E0:2E:20:C0:00:50:AF:67:7E:49:6E:FC:73:F6` (upload key) |
| | Play App Signing de prod, antes de la primera publicación en Play |
| iOS `AIzaSyBF…` | Bundle `com.dlink.seniat` |

En prod no se agregan llaves debug: nadie depura contra el proyecto de producción.

La SHA-1 de la upload key sale de `keytool -list -v -keystore ~/keys/seniat-upload.jks -alias
upload` (pide la clave del keystore). Su SHA-256 es la que figura en
`android/app/signing-certs.json`.

## Play App Signing

Play vuelve a firmar con su propia llave. Antes de la primera publicación de staging o de prod en
Play, la **SHA-1** de Play App Signing (Play Console → Integridad de la app → Firma de apps) va en la
key Android de ese proyecto. Es el mismo momento en que su SHA-256 va a `signing-certs.json`
([releases.md](releases.md) §Producción). Si falta, la app que baja de Play no recibe push ni Remote
Config. El «Uso compartido interno de apps» firma con otra llave más: si se usa, su SHA-1 también va.

## Cómo se edita

Con `gcloud` (Google Cloud CLI, `brew install --cask gcloud-cli`, y `gcloud auth login` con una
cuenta que administre los proyectos). Es el camino recomendado: la consola de Google Cloud
(APIs y servicios → Credenciales) sirve para mirar, pero el 2026-12-14 no dejó guardar el recorte
de APIs.

Ids de las keys (`projects/<proyecto>/locations/global/keys/<id>`):

| Proyecto | Android | iOS |
|---|---|---|
| `app-contribuyente-dev` | `0ead74bf-9d23-44a6-88b7-d6c517b1f752` | `18642833-f3ea-40f9-9634-de622925fa85` |
| `app-contribuyente-staging` | `1c678831-ac92-410d-af5f-75d9610180bf` | `cd88382d-73d0-4e9b-aa08-f9e5acbd41de` |
| `app-contribuyente` | `d6617d9f-7630-4b30-b7b9-ed2fd4ebab95` | `71f403fb-cac3-418d-af05-7e7cce1156f1` |

Para leer cómo está cada una:

```bash
gcloud services api-keys list --project=<proyecto> --format=json
```

**`update` reemplaza todas las restricciones de la key.** Para agregar una SHA-1 hay que volver a
pasar las huellas que ya estaban y las cinco APIs, o usar `--append`. Por ejemplo, para la key
Android de dev con la upload key y la debug de Ezequiel:

```bash
APIS="--api-target=service=firebaseinstallations.googleapis.com --api-target=service=fcmregistrations.googleapis.com --api-target=service=firebaseremoteconfig.googleapis.com --api-target=service=firebase.googleapis.com --api-target=service=logging.googleapis.com"

gcloud services api-keys update projects/app-contribuyente-dev/locations/global/keys/0ead74bf-9d23-44a6-88b7-d6c517b1f752 \
  --allowed-application=sha1_fingerprint=10:AC:3F:69:B2:E7:E0:2E:20:C0:00:50:AF:67:7E:49:6E:FC:73:F6,package_name=com.dlink.seniat.dev \
  --allowed-application=sha1_fingerprint=43:02:D3:C3:0A:68:42:64:9F:2D:79:DC:40:4E:90:1B:B3:C6:2A:2B,package_name=com.dlink.seniat.dev \
  $APIS
```

Para sumar solo una huella nueva sin reescribir el resto:

```bash
gcloud services api-keys update <key> --append \
  --allowed-application=sha1_fingerprint=<SHA-1>,package_name=<paquete>
```

En iOS es igual, con `--allowed-bundle-ids=<bundle>` en lugar de `--allowed-application`.

Google rechaza (`APIKEYS_RESTRICTION_INCOMPATIBLE_WITH_USAGE`) quitar una API que la key usó hace
poco, y lo cuenta aunque el uso sea una prueba manual. Si el uso que marca no es de la app,
`--no-check-existing-usage` salta ese chequeo. Si es de la app, esa API no se quita.

Para revertir, se repite el `update` con los valores anteriores, leídos antes con `list`.

## Cómo se comprueba

Con los valores del `google-services.json` del flavor (`project_number`, `mobilesdk_app_id` y
`current_key`):

```bash
curl -s -o /dev/null -w '%{http_code}\n' -X POST \
  "https://firebaseremoteconfig.googleapis.com/v1/projects/<project_number>/namespaces/firebase:fetch?key=<current_key>" \
  -H 'Content-Type: application/json' -d '{"appId":"<mobilesdk_app_id>","appInstanceId":"check"}'
```

- Sin cabeceras de app tiene que dar **403**.
- Con `-H 'X-Android-Package: <paquete>' -H 'X-Android-Cert: <SHA-1 sin los dos puntos>'` y una
  huella autorizada tiene que dar **200**.
- Con una huella o un paquete ajenos, **403**.
- Para iOS: `-H 'X-Ios-Bundle-Identifier: <bundle>'` con el `API_KEY` y el `GOOGLE_APP_ID` del
  plist (el número de proyecto es `GCM_SENDER_ID`).

Para la restricción por API, una llamada con la identidad oficial a una API que no está en la lista
tiene que dar **403**:

```bash
curl -s -o /dev/null -w '%{http_code}\n' \
  "https://www.googleapis.com/identitytoolkit/v3/relyingparty/getProjectConfig?key=<current_key>" \
  -H 'X-Android-Package: <paquete>' -H 'X-Android-Cert: <SHA-1 de la upload key, sin los dos puntos>'
```

Ojo: esa prueba cuenta como uso de la API. Si después hay que volver a recortar la lista, Google va
a pedir `--no-check-existing-usage`.

## Estado

Aplicado y verificado en las seis keys el 2026-12-14:

- **Por app:** la upload key y el bundle oficial dan 200; sin app, con huella ajena, con paquete
  ajeno o con bundle ajeno, 403. La debug de Ezequiel da 200 en dev y staging y 403 en prod.
- **Por API:** las seis tienen solo las cinco APIs de la lista. Con la identidad oficial, Identity
  Toolkit y Secure Token dan 403; antes, con la lista por defecto de Firebase (25 APIs), pasaban.

Cada proyecto tiene además una «Browser key (auto created by Firebase)». La app no la usa: no hay
apps web registradas y no figura en los archivos de config. Tenía 27 APIs y ninguna restricción por
sitio. El 2026-12-14 se restringió a los dominios propios del proyecto (`https://<proyecto>.web.app/*`
y `https://<proyecto>.firebaseapp.com/*`) y a las mismas cinco APIs. Google aceptó el cambio sin
`--no-check-existing-usage`, así que nadie la usaba para las APIs que se quitaron. Sin referer o con
uno ajeno da 403. Ids: dev `d5d6ce3a-dd5c-4887-b914-171e947f231f`, staging
`1c5f6068-3236-4aa9-963a-fb0ecbab6c3e`, prod `3c52af6e-9d19-4f95-bab2-06a433795444`.

STVULNERAC-32 y el padre SENIAT-APP-005 (#5) se cerraron el 2026-12-14, después de confirmar que
llega una notificación push en un teléfono real.
