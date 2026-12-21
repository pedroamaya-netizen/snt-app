# SeniatApp 2: «La empresa ya tiene usuario del SENIAT»

Fuente: `SeniatApp 2/src/app/v3/grupos/procesos.tsx` (de `login-pj-existente` a
`solicitud-rechazada-pj`), `recuperar.tsx` (`rd-identidad-pj` y el modo empresa) y `retomar.ts`.

## Decisiones de Ezequiel (2026-11-06)

- Las mismas vistas del diseño, con los seis casos de prueba (11111111 a 66666666) y
  «¿Olvidó la clave de la empresa?».
- Casos 2222 y 4444 (cuenta personal sin onboarding): **todas las cédulas**, reales y de prueba,
  van por «Recuperar mis datos» en modo empresa. La cadena `ob-ex` deja de usarse en este camino.
- «¿Olvidó la clave de la empresa?»: pantallas del diseño más el captcha, integrado con
  `/api/user/password-recovery/*`, que atiende personas jurídicas.
- Vínculo y solicitudes de acceso siguen simulados: backend no tiene endpoints (`origin/develop`
  en `a67e37f8`). La empresa se identifica con `onboarding/legal/identification-company`, como hoy.

## Mapa de casos

| Cédula | Diseño | Destino |
|---|---|---|
| 11111111 | vinculada, enrolada | Login personal → inicio de la empresa |
| 22222222 | vinculada, sin onboarding | Recuperar mis datos (empresa) → «Entrar a la empresa» |
| 33333333 | sin vínculo, enrolada | «Inicie sesión con su cuenta personal» → login → «Solicite acceso» → pendiente |
| 44444444 | sin vínculo, sin onboarding | Recuperar mis datos (empresa) → «Seguir con mi solicitud de acceso» → «Solicite acceso» |
| 55555555 | solicitud pendiente | Login personal → «Su solicitud está pendiente» |
| 66666666 | solicitud rechazada | Login personal → «No fue posible aprobar la solicitud» → su inicio |
| otra sin cuenta | — | «Usuario no identificado» |

## Fase 1: acceso empresarial y clave de la empresa (hecha el 2026-11-06)

- `CompanyCredentialsScreen`: enlace «¿Olvidó la clave de la empresa?» bajo la clave; al volver
  con la clave cambiada, el RIF queda escrito.
- `PasswordRecoveryFlow.start(forCompany: true)`: mismas rutas, con los textos de
  `RecuperarClaveEmpresa` (proceso «Recupere la clave de la empresa», RIF J/G, «Cree la nueva clave
  de la empresa», «Clave de la empresa actualizada», «Volver al acceso empresarial»).
- `RecoveryIdentifyStep` deja pasar RIF de empresa solo en ese modo.
- «¿Olvidó todos los datos de la empresa?» en el paso del RIF y tras «Ya no tengo acceso a ninguno
  de los dos» en el del método: abre «Cree o reactive su cuenta» de persona natural.

## Fase 2: panel y login personal (1111, 3333, 5555, 6666 y desconocida) (hecha el 2026-11-06)

- Panel: 5555 y 6666 pasan por el login personal antes de su estado.
- Login personal (`login-pn-pj`): «Recordar sesión», «Recuperar acceso» y «Activar mi cuenta como
  persona natural»; al terminar esos procesos vuelve a la empresa (`retomar`).
- «Solicite acceso»: razón social y RIF, roles Autorizado y Representante legal, texto de los
  accionistas. Pendiente con empresa, cédula, rol y estado. Rechazada → «Ir a mi inicio».

## Fase 3: 2222 y 4444 por «Recuperar mis datos»

Hecha el 2026-11-08. Diferencia con el diseño: el recorrido simulado no abre sesión, así que al
terminar la persona inicia sesión con su RIF ya escrito. Una cédula real inicia sesión antes, porque
`identify` no distingue «sin cuenta» de «onboarding pendiente».

- `AccountRecoveryFlow.startForCompany`: paso 1 «Su cédula asociada a la cuenta» enmascarado
  (sin escanear la cédula ni captcha), proceso «Acceso empresarial».
- Final: «Entrar a la empresa» o «Seguir con mi solicitud de acceso».
- Documentación (`docs/features`, `backend-pendientes`, gaps y flujos de prueba).
