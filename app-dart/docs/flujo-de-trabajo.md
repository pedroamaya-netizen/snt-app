# Flujo de trabajo: de tu rama a QA

Cómo llega un cambio desde tu rama hasta las manos de QA en dev y en staging. Para el detalle
operativo de una entrega (firmas, Firebase, TestFlight, errores) está
[docs/releases.md](releases.md); esta guía es el mapa.

```
feat/mi-cambio ──MR──► dev ──[cortar versión]──► tag vX.Y.Z+N ──► QA en dev
                                                       │
                                              [promover a staging]
                                                       ▼
                                                    staging ──► QA en staging
```

| Rama | Qué tiene | Quién escribe ahí |
|---|---|---|
| `dev` | El trabajo diario y cada versión cortada (`chore(release)` + tag) | Los MR y el corte |
| `staging` | La última versión que recibió QA en staging | Nadie: solo avanza hasta un tag de `dev` |
| `main` | Producción (pendiente) | Nadie todavía |

`staging` y `main` nunca reciben commits propios. Un arreglo para staging se hace en `dev` y llega
con la versión siguiente.

## Qué funciona hoy y qué llega después

| Paso | Hoy | Con el hito 2 de la fase 2 del CI |
|---|---|---|
| Rama, commits, nota y MR | Así, desde ya | Igual |
| CI del MR (`verify-*`, `nota-qa`) | Activo | Igual |
| Cortar la versión | Ezequiel, desde su Mac, con la skill `release` | Botón en el pipeline de `dev` (Ezequiel, Guillermo o Teo) |
| APK de dev y staging a Firebase | Ezequiel, desde su Mac | Automático, desde GitLab |
| Promover a staging | Ezequiel, desde su Mac | Botón en el pipeline del tag (solo Ezequiel) |
| iOS a TestFlight | Ezequiel, desde su Mac | Igual (fase 3) |

El hito 2 espera lo que se le pidió a DevOps: un runner amd64, las ramas y tags protegidos, la
credencial del bot y las variables con las llaves.

## 1. Tu rama

Sale de `dev` actualizado:

```bash
git switch dev && git pull
git switch -c feat/pago-movil
```

Los commits siguen [Conventional Commits](https://www.conventionalcommits.org/es/), en inglés. El
tipo importa: decide si QA tiene que enterarse y cuánto sube la versión.

| Tipo | QA lo ve | Pide nota | Sube la versión |
|---|---|---|---|
| `feat` | Sí | Sí | Menor: `0.29.0` → `0.30.0` |
| `fix`, `perf` | Sí | Sí | Parche: `0.29.0` → `0.29.1` |
| `refactor`, `test`, `docs`, `ci`, `build`, `chore`, `style` | No | No | No |

Si un cambio de CI, herramientas o documentación lleva `feat`, la próxima versión sube la menor
sin que QA vea nada nuevo. Usa `ci:`, `build:`, `chore:` o `docs:` para esas cosas.

## 2. La nota para QA

Si el MR trae un `feat`, `fix` o `perf`, agrega **un archivo** en `changelog.d/`, por ejemplo
`changelog.d/pago-movil.md`:

```markdown
### Novedades
- **Cobrar** acepta Pago móvil como forma de pago.

### Qué probar
1. Entrar a **Facturar** → **Cobrar**, elegir **Pago móvil** y emitir la factura.
```

Las reglas completas están en [changelog.d/README.md](../changelog.d/README.md): las subsecciones
permitidas, la marca `solo: dev` para lo que solo existe en dev y qué no escribir (nada de datos de
prueba personales). Escribe para QA, con los nombres de pantallas y botones que ven, no para quien
lee el código.

Un archivo por MR, y no una sección compartida en el CHANGELOG, para que dos MR no choquen en las
mismas líneas. Al cortar la versión, todos los archivos se juntan en la sección de esa versión del
[CHANGELOG](../CHANGELOG.md) y se borran.

## 3. El MR a `dev`

Antes de abrirlo:

```bash
make ci     # lo mismo que los verify-* de GitLab, salvo la comparación del código generado
```

El pipeline del MR corre estos jobs:

| Job | Qué revisa | Si falla |
|---|---|---|
| `run-verify` | Nada: es el botón que arranca los `verify-*`. No corren en cada push; apretalo (▶) cuando el MR esté listo, y otra vez después de cada push o «Run pipeline» (cada uno es un pipeline nuevo). Hasta entonces el pipeline queda bloqueado y el MR no se fusiona | — |
| `verify-codegen` | Código generado al día | `make gen` y commitear |
| `verify-lint` | Formato, análisis y tests de `tool/` | `make format` / `make analyze` y corregir |
| `verify-test` (3 jobs) | Tests, un tercio cada job | `make test` local; el log del job dice qué test falló |
| `nota-qa` | Que haya nota si hay `feat`/`fix`/`perf`, y que todas las notas de `changelog.d/` estén bien escritas | Agrega o corrige la nota. Si QA no va a ver el cambio, ponle al MR la etiqueta `sin-nota-qa` y lanza un pipeline nuevo («Run pipeline»): «Retry» no ve la etiqueta |
| `build-apk-dev` | Que el APK de dev compile | En amarillo si cayó en un runner arm, donde no se puede compilar Android; no bloquea |
| `gitleaks` | Que ningún commit del MR traiga un secreto (token, llave, contraseña) | Sacar el secreto del historial de la rama (no basta con borrarlo en un commit nuevo) y rotarlo. Un falso positivo revisado va en `.gitleaksignore` |
| `trivy-deps` | Que ninguna dependencia (pub, CocoaPods, SwiftPM) tenga una vulnerabilidad HIGH/CRITICAL con versión corregida | Subir la dependencia; si no se puede, la excepción va en `.trivyignore` con su motivo |

Un MR que toca `.gitleaksignore`, `.trivyignore`, `.gitleaks.toml` o `.gitlab-ci.yml` puede apagar
estos controles: quien lo revisa mira ese cambio a propósito antes de fusionarlo.

Con el MR aprobado y en verde, se fusiona en `dev` con merge commit. Las notas se van acumulando en
`changelog.d/` hasta el próximo corte.

## 4. Cortar la versión

Cortar es convertir lo acumulado en `dev` en una versión numerada para QA.

**Hoy** lo hace Ezequiel desde su Mac (ahí están las llaves de firma, Firebase y Xcode): le pide a
Claude Code o a Codex «saca una versión», y la skill `release` sigue [docs/releases.md](releases.md).

**Con el hito 2**, en GitLab: **Build → Pipelines**, el pipeline más reciente de `dev` (tiene que
ser el del último commit) y el botón ▶ del job **`cortar-version`**. Pueden cortar los usuarios de
[`tool/release/cortan.txt`](../tool/release/cortan.txt).

En los dos casos el corte hace lo mismo, con el mismo script
([`tool/release/cut_release.py`](../tool/release/cut_release.py)):

1. Comprueba que quien corta esté en la lista.
2. Calcula el número con los commits desde el último tag: con algún `feat`, sube la menor; si no,
   con algún `fix` o `perf`, el parche. El build (`+N`) sube siempre en uno y es el mismo en
   Android e iOS. Si no hay nada visible para QA, no corta (salvo que se fuerce: sube el parche).
3. Junta las notas de `changelog.d/` en una sección nueva del CHANGELOG y borra los archivos.
4. Cambia la `version:` del `pubspec.yaml`.
5. Hace el commit `chore(release): vX.Y.Z+N` en `dev` y el tag `vX.Y.Z+N`.

Nadie cambia la `version:` del `pubspec.yaml` ni escribe en el CHANGELOG a mano.

## 5. Entrega a QA en dev

El APK de dev se compila desde el tag, firmado y desde una ruta neutra; pasa
[`tool/check_release_artifact.py`](../tool/check_release_artifact.py), que tiene que dar APTO, y
sube a Firebase App Distribution, grupo `qa`, con las notas armadas desde el CHANGELOG. Los binarios
y los símbolos se guardan.

QA recibe la invitación por correo o en la app App Tester. El mismo número llega a TestFlight
(app SeniatApp) cuando Ezequiel sube iOS.

## 6. Promover a staging

Cuando QA aprueba en dev, Ezequiel promueve **esa misma versión** a staging. No se compila código
nuevo: la rama `staging` avanza hasta el tag y se compila el flavor `staging` desde ahí.

- Si staging se saltó versiones (por ejemplo, de `+41` a `+43`), sus notas juntan todas las
  intermedias y quitan lo marcado `solo: dev`.
- Staging solo avanza: no acepta una versión más vieja que la que tiene ni commits propios.
- El servidor de staging (`apiq.seniat.gob.ve`) solo responde desde Venezuela o con la VPN.

## 7. iOS y producción

- **iOS** sigue saliendo del Mac de Ezequiel, con el mismo número del tag. Pasarlo al CI es la
  fase 3.
- **Producción** (`main`, Play, App Store) es la fase 4 y todavía no está definida. Los
  requisitos pendientes están en [docs/releases.md](releases.md#producción-preparación-pendiente).

## Preguntas frecuentes

**Mi MR quedó en rojo por `nota-qa` y el cambio no se ve en la app.** Etiqueta `sin-nota-qa` y
«Run pipeline». Si es un cambio de herramientas, la próxima vez usa `ci:`/`chore:` en vez de
`feat`.

**Me equivoqué en una nota que ya está en `dev`.** Corrígela con otro MR antes del corte; el
archivo sigue en `changelog.d/` hasta entonces.

**¿Puedo agregar algo directo en `staging`?** No. Va a `dev` y sale en la versión siguiente.

**¿Cómo sé qué versión tiene cada ambiente?** `git describe --tags --abbrev=0 origin/staging` para
staging; el último tag de `dev` para dev. Con el hito 2, también en **Operate → Environments**
(`qa-dev` y `qa-staging`).
