# Diseño — Onboarding de persona jurídica con los endpoints `onboarding/legal`

- **Fecha:** 2026-10-29
- **Fuente del contrato:** colección Bruno, carpeta `auth-service/onboarding/juridica`
  (`existente/`, `no-existente/`, `vincular personas`, `activar empresa`), extraída del HTML de
  https://seniat-api-docs-documentation.vercel.app/ el 2026-10-29.
- **Reemplaza:** los caminos A y B descritos en [onboarding.md](../../features/onboarding.md)
  («Persona jurídica»), vigentes desde el 2026-10-22 y el 2026-10-27.
- **Restricción:** core-backend es solo lectura. Todo cambio vive en la app. Lo que depende de
  backend está en la sección 8. Ezequiel se lo pide a backend por su cuenta.

## 1. Por qué

Backend publicó un flujo propio para activar empresas. Una empresa se activa **a través de una
persona natural**:

1. Se identifica la empresa.
2. Se vincula a la persona (`join-person`).
3. La persona confirma su correo y su celular con el onboarding natural.
4. Se activa la empresa (`activate-company`).

El flujo tiene dos entradas. Una es para la empresa que ya tiene usuario del portal (`existente`).
La otra es para la empresa que no está en el padrón y que la app inscribe con los datos que el
usuario escribe (`no-existente`).

Hoy la app no inscribe ni activa nada. El camino A termina en un `signin-switch` con una marca
local, y el B termina en el Inicio personal. Con este diseño, los dos caminos terminan con la
empresa inscrita (en el B), vinculada a la persona en el SENIAT y activa.

## 2. Principios (decisiones de Ezequiel, 2026-10-29)

1. **Primero la persona, después la empresa.** Nadie hace nada de la empresa sin antes:
   - haber entrado con **su login personal**;
   - haber probado que la cuenta es de la cédula que escribió;
   - haber hecho **su onboarding de persona natural completo**. Es el que ya existe: checklist,
     SAIME, datos, direcciones, correo, celular y lo demás. No es solo SAIME, correo y celular.
2. **Los datos de la empresa no se muestran a cualquiera.** En el camino B, escribir un RIF no
   enseña nada. Los datos aparecen recién cuando la persona se validó y se probó que pertenece a la
   empresa.
3. **El `onboarding` de `/me` no cuenta para una empresa.** Para una cuenta J o G, ese campo es
   siempre `false`: es «la cédula pasó SAIME», y una empresa no pasa por SAIME. Ver la sección 7.
4. **El final es el mismo en los dos caminos.** Primero «¡Empresa activada!». La persona ya tiene
   su token, así que no vuelve al login: va a su Inicio y se cambia a la empresa con
   `signin-switch`.

## 3. Camino A — «La empresa ya tiene usuario SENIAT»

| # | Pantalla | Llamada | Notas |
|---|---|---|---|
| 1 | Usuario y clave de la empresa | `POST /api/onboarding/legal/identification-company` `{username, password}` | Sin captcha, sin JWT y sin HMAC (verificado en dev). Guarda `legalSessionToken` (30 min), `rif`, `razonSocial` y `personas`. **No abre sesión** |
| 2 | ¿Quién ingresa? (panel) | `POST /api/onboarding/identification` (la que ya usa el panel) | Muestra la razón social y el RIF. Las `personas` de SAREN se muestran solo como información: **no deciden**, porque pueden venir con `documento: null` (el usuario y la clave ya prueban la pertenencia) |
| 3 | Login personal | `POST /api/captcha` + `POST /api/auth/signin` | `OnboardingFlowLogin` en variante `operator`. Se valida que la cuenta sea de esa cédula y que no sea la de una empresa. **No se exige asociación**: el vínculo se crea en el paso 5 |
| 4 | Su onboarding de persona natural | Lo de siempre | Solo si el requisito de la persona está pendiente (`OnboardingRequirement.personal`). La pantalla de éxito, en vez de llevar al Inicio, **sigue al paso 5** |
| 5 | Confirmación | — | «Vas a asociar a V-12345678 con EMPRESA C.A. ante el SENIAT. No se puede deshacer.» |
| 5b | — | `POST /api/onboarding/legal/join-person` `{legalSessionToken, identificationCode: "CI", identificationSerial: "V-12345678"}` | Guarda `session.sessionToken` y `session.nextStep` |
| 6 | Correo / celular (solo si hace falta) | `contacts/availability` → `contacts/otp` → `contacts/otp/validate` con el `sessionToken` del 5b | `CONFIRM_EMAIL` → correo y después celular. `CONFIRM_PHONE` → solo celular. `READY_TO_REGISTER` → se salta. **No llamar a `POST /api/onboarding/session`**: gasta un captcha y reemplaza el token |
| 7 | — | `POST /api/onboarding/legal/activate-company` `{legalSessionToken}` | `companyActivated: true` |
| 8 | ¡Empresa activada! | — | Ver la sección 5 |

**Token de empresa vencido (decisión mía).** El `legalSessionToken` dura 30 minutos, y el
onboarding completo de la persona (paso 4) puede tardar más. Si `join-person` o `activate-company`
responden «La identificación de la empresa no es válida o ya venció», se le pide otra vez **solo la
clave de la empresa**: el usuario ya se conoce. Después se repite el paso 1 y se reintenta el
paso donde estaba. La clave **no se guarda en memoria** para reidentificar en silencio. Volver a
vincular a alguien ya vinculado no duplica nada.

## 4. Camino B — «Activar una empresa nueva con RIF asignado»

| # | Pantalla | Llamada | Notas |
|---|---|---|---|
| 1 | RIF | `GET /api/saren/companies?rif=&letter=` (ya existe, `SarenRepository`) | **No muestra nada de la empresa.** La respuesta queda en `CompanyOnboardingData.sarenCompany`. Los avisos 404, 400 y 502 se quedan como hoy |
| 2 | ¿Quién ingresa? (panel) | `POST /api/onboarding/identification` | El encabezado **no** muestra la razón social ni el RIF de SAREN, solo lo que escribió el usuario (cambia respecto de hoy). La cédula tiene que estar entre las `personas` de SAREN, como hoy. Si la lista viene vacía, nadie sigue |
| 3 | Login personal | Igual que A.3 | `requireAssociation: false`, como hoy |
| 4 | ¿Ya está en el padrón? | Ver la nota | Si la empresa ya está inscrita, se avisa y se ofrece el camino A **antes** de que la persona haga su onboarding |
| 5 | Su onboarding de persona natural | Igual que A.4 | La pantalla de éxito sigue al paso 6 |
| 6 | Datos de la empresa | — | Primera vez que se ven los datos. Precarga lo que trae SAREN. Ver «Formulario» |
| 7 | Dirección fiscal | — | Reusa la pantalla y los catálogos de dirección de la inscripción natural |
| 8 | Actividad económica | — | Ver «Formulario» |
| 9 | Resumen y envío | `POST /api/onboarding/legal/unregistered/identification-company` (con firma HMAC) | Responde **202** con `legalSessionToken` y `estado: EN_PROCESO` |
| 10 | Inscribiendo la empresa (espera) | `GET …/unregistered/identification-company/{legalSessionToken}` cada 2–3 s | `COMPLETADA` → paso 11. `RECHAZADA` → vuelve al resumen con `mensaje` y los datos intactos. `404` → «venció», vuelve al resumen para reenviar |
| 11 | Confirmación + `join-person` | Igual que A.5 y A.5b | La cédula es la del paso 2 |
| 12 | Correo / celular (si hace falta) | Igual que A.6 | |
| 13 | — | `activate-company` | |
| 14 | ¡Empresa activada! | — | Sección 5 |

**Nota sobre el paso 4 (decisión mía, a verificar).** El backend avisa que la empresa ya existe
recién en el paso 9 (400 «La empresa existe…»). Para no hacerle hacer a la persona todo su
onboarding y el formulario en vano, se consulta antes con
`GET /api/v1/inscripciones/busqueda?rifPrevio=` (`yaInscrito`). Ya se usó en el camino B viejo.
Va después del login porque probablemente exige JWT, y eso hay que confirmarlo. Si no sirve, el
400 del paso 9 lleva al mismo aviso. El 400 del paso 9 se maneja igual.

**Firma HMAC.** El paso 9 exige firma. Se verificó el 2026-10-29 que la de la app
(`saime-integration`, la misma de SAIME y SAREN) pasa el gateway. Con el cuerpo vacío respondió
400 de validación; sin firma, 401.

### Formulario

Los códigos salen de `GET /api/v1/catalogos/{tipo}` (`core/taxpayer/catalog_api.dart`).

| Campo | Obligatorio | Origen | Precarga desde SAREN |
|---|---|---|---|
| `rif` | sí | Paso 1 | El RIF escrito |
| `razonSocial` | sí | Texto | Sí |
| `nombreComercial` | no | Texto | — |
| `correo` | sí | Texto. **Correo de la empresa**, no puede ser de otro contribuyente | No. Vacío; no se precarga el de la persona, porque el backend lo rechazaría |
| `tipoSociedad` | sí | `tipos-sociedad?personalidad=3` | — |
| `claseEmpresa` | sí | `clases-empresa` | — |
| `registroMercantil.oficinaRegistro` | sí | `oficinas-registro` | **No**: el código de SAREN no es el del padrón (314 en SAREN es 331 en el padrón) |
| `registroMercantil.numero`, `tomo`, `folio`, `protocolo` | sí | Texto | Número y tomo, si SAREN los trae |
| `registroMercantil.fechaConstitucion` | sí | Fecha `AAAA-MM-DD` | La fecha de SAREN |
| `direccionFiscal` | sí | Pantalla de dirección existente (estados, municipios, parroquias, ciudades, zonas postales, vialidad, edificación, local y sector) | — |
| `actividadEconomica.ciiu` | sí | Árbol `grupos-actividad` → `divisiones-actividad` → `clases-actividad` → `actividades-economicas`, 4 caracteres | — |
| `actividadEconomica.identificacion`, `actividadPrincipal` | sí | Texto ≤ 160 | — |
| `actividadEconomica.sector` | sí | `privado` / `publico` / `mixto` | — |
| `obligaciones` | no | — | **No entra en esta versión** (decisión mía) |

`fechaInscripcion` y `fechaInicioActividades` no se piden: el backend usa la fecha de
constitución. Lo que SAREN precarga se puede editar.

## 5. El final: «¡Empresa activada!»

Se recupera `CompanyActivatedScreen` del historial (`92f4aec^`,
`company_activation_screens.dart`), ajustada a esto:

- Muestra la razón social, el RIF y «Activado por <nombre de la persona>».
- Saca la fila «Fecha» (era de demo) y la fila «Expediente: Enviado a revisión SENIAT»: no es lo
  que pasó.
- El botón dice **«Ir a la empresa»**. Llama a `enterCompanyHome`: limpia los dos flujos, hace
  `go` al Inicio y `signin-switch` a la empresa.
- Si `signin-switch` falla (sección 8), el overlay del cambio lo explica y la persona queda en su
  Inicio. Ese comportamiento ya existe.
- `enterCompanyHome` **deja de guardar la marca local de la empresa**: con la regla de la
  sección 7 ya no hace falta.

## 6. Lo que se va

- El acceso empresarial con login real y captcha **como primer paso del camino A**. Lo reemplaza
  `identification-company`. El login de empresa del login general sigue existiendo (sección 7).
- `requireAssociation: true` en el camino A del onboarding. La asociación se crea con
  `join-person`; antes de eso no existe.
- La razón social y el RIF de SAREN en el encabezado del panel del camino B, antes del login.
- `CompanyOnboarding.personalAccountMessage` y el `LoginGate` que rechazaba cuentas personales en
  el acceso empresarial, si dejan de usarse.

## 7. Entrar con el usuario de la empresa (login general)

Esto no es el onboarding. Es lo que pasa cada vez que alguien inicia sesión con la cuenta de una
empresa:

- `_onboardingOf` (`auth_notifier.dart`), para una cuenta J o G **sin** cuenta de origen
  (`!user.links.isSwitched`), devuelve siempre `OnboardingRequirement.company`. No lee `onboarding`
  ni la marca local.
- Para una sesión de `signin-switch`, devuelve `none`: la persona ya se identificó.
- El guard la lleva al panel con la cédula. Después viene el login personal, que valida que la
  cuenta sea de la cédula **y** que la empresa esté en sus `empresas` (`requireAssociation: true`,
  como hoy).
  - Si la persona tiene su onboarding hecho: Inicio y `signin-switch`.
  - Si no: su onboarding completo, y al terminar, Inicio y `signin-switch`.

Así desaparece el ciclo «se activa → entra → vuelve al onboarding», sin depender de backend ni de
la marca en el teléfono. La lógica es la de hoy después del panel. Lo que cambia es que ya no se
mira el `onboarding` de la empresa.

## 8. Dependencias de backend (Ezequiel las pide aparte)

Verificado en `origin/develop` del 2026-10-29:

1. **`signin-switch` revisa la asociación en el padrón, no en la base nueva.** `SessionServiceImpl`
   usa `EmpresaDirectory`, que recibe el `EmpresaRepository` `@Primary` (`EmpresaAdapter`, el
   padrón). `join-person` escribe la relación solo en la base nueva (`EmpresaNewRepositoryAdapter.link`,
   persona como origen y empresa como destino). Resultado: quien quedó vinculado solo por
   `join-person` recibe **403 «empresa no asociada»** al cambiarse.
2. **`signin-switch` exige que la empresa tenga usuario** (`EMPRESA_SIN_USUARIO`). Una empresa
   recién inscrita por el camino B no tiene.
3. **Primer login de una cuenta no migrada.** Su `/me` lee las `empresas` del padrón y no trae el
   vínculo nuevo, así que la validación de la sección 7 la rechaza. Desde el segundo login lee la
   base nueva, porque la migración corre en segundo plano. No es un bloqueo del onboarding, pero
   conviene que backend lo sepa.

**La app se diseña suponiendo que 1 y 2 se corrigen.** Hasta entonces, el final del flujo deja a
la persona en su Inicio, con el aviso del cambio fallido.

## 9. Fuera de alcance

- **Vincular a más de una persona por recorrido.** El backend lo permite; la app vincula solo a
  quien está ingresando.
- **`obligaciones`** en el formulario del B.
- **Una persona sin usuario SENIAT personal.** Sigue sin poder hacer ninguno de los dos caminos,
  igual que hoy. Se dice en la tarjeta del camino.
- **Una persona sin RIF.** `join-person` responde 400 «Cédula no encontrada». No debería pasar,
  porque tiene login personal. Si pasa, se muestra el mensaje del backend.
- **Retomar el flujo después de cerrar la app.** El estado vive en memoria, como hoy.

## 10. Errores

Se muestra el `message` del backend salvo donde la tabla dice otra cosa.

| Llamada | Respuesta | Qué hace la app |
|---|---|---|
| `identification-company` | 404 «Credenciales incorrectas.» | Error en el formulario; se borra la clave |
| | 400 «La cuenta no corresponde a una persona jurídica.» | Mensaje que explica que hay que usar la cuenta de la empresa, no la de un representante |
| | 404 «Empresa no encontrada en SAREN.» | Aviso, sin seguir |
| | 429 / 503 | Aviso y reintento |
| `unregistered/identification-company` | 400 «La empresa existe…» | Aviso y botón al camino A |
| | 400 «Complete los datos…» | No debería pasar (el formulario valida); se muestra en el resumen |
| | 409 | «Ya hay una inscripción en curso para este RIF. Espera unos minutos.» |
| | 401 (gateway) | Error genérico: es un problema de firma, no del usuario |
| estado | `RECHAZADA` | Vuelve al resumen con `mensaje` |
| `join-person` | 400 «…ya venció» | A: pide la clave de la empresa (sección 3). B: reenvía la inscripción desde el resumen |
| | 404 «…no ha pasado la verificación» | No debería pasar después de su onboarding; mensaje y vuelta al checklist |
| | 503 | Aviso y reintento |
| `activate-company` | 400 «Hay personas vinculadas que no han confirmado…» | Vuelve a la pantalla de contacto que indique `GET /api/onboarding/session` |
| | 400 «…ya venció» | Igual que en `join-person` |
| | 503 | Aviso y reintento (repetir es inocuo: con la empresa activa responde 200) |

Los POST de `join-person` y `activate-company` **no se reintentan solos** (regla del
`RetryInterceptor`). `activate-company` sí se puede marcar como idempotente.

## 11. Lo que queda al criterio de quien implementa

- Nombres de rutas, de notifiers y de DTOs. Si el formulario del B vive en `CompanyOnboarding` o
  en un notifier propio.
- Cómo la pantalla de éxito del onboarding natural sabe que tiene que seguir a la empresa en lugar
  de ir al Inicio. Hoy lo decide `switchToCompanyRif`; hace falta un destino nuevo, por ejemplo un
  valor que diga «sigue la activación de la empresa».
- Cuántas pantallas ocupa el formulario del B. La tabla es el contenido, no la paginación.
- Si `protocolo` es texto libre o tiene catálogo: confirmar en la colección `tax-payer` antes de
  armar el campo.

## 12. Verificación

- Tests de DTO y mapeo para los cuatro endpoints nuevos, con las respuestas reales de dev.
- Notifier con repositorio mockeado: los dos caminos, el vencimiento del token y cada `nextStep`.
- Rutas: A y B de punta a punta con fakes, incluido que el B no muestra la razón social antes del
  login.
- `_onboardingOf`: una empresa sin origen siempre es `company`; con origen, `none`.
- Tests `live` contra dev, solo con lo que no escribe:
  - `identification-company` con `exicol`;
  - el 400 de validación del inscribir firmado;
  - el estado con un token inventado (404).

  `join-person` y `activate-company` escriben vínculos irreversibles: se prueban de punta a punta
  solo con una cédula de prueba que Ezequiel indique.
- `docs/features/onboarding.md`, `docs/backend-api.md` y el README se actualizan en el mismo
  trabajo (CLAUDE.md §6).
