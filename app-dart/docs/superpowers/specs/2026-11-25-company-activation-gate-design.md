# Bloqueo del cambio a una empresa sin activar

Aprobado por Ezequiel el 2026-11-25.

## Por qué

El dueño que entra como persona natural puede hacer `signin-switch` a su empresa y ver sus datos
aunque la empresa no haya hecho el onboarding. Tiene que activarla antes de entrar.

## De dónde sale el dato

`GET /api/onboarding/legal/company-activation/{rif}` (`ACTIVO_CONTRIBUYENTE`). **No sirven**
`onboarding` del token de switch ni `empresas[].onboarding` (verificación SAIME: en una empresa
siempre `false`), `relationships/me.authorized` (permiso de la persona) ni `profile/me`.

## Decisiones

- **Activa quien tenga el usuario y la clave de la empresa**, sin mirar el cargo. Activar no cambia
  su cargo ni `AUTORIZADO`.
- **Nadie entra hasta que alguien la active.** Alcanza a las empresas que hoy se usan sin activar.
- Todas las empresas pasan por SAREN antes; una que no aparezca ve el error del backend.
- La regla del 2026-11-09 («primero la empresa aprueba») se mantiene para las activadas. Se salta
  solo si la empresa **no está activada** (se comprueba otra vez antes de vincular), la persona **ya
  la tiene en las empresas de su sesión** (claim `empresas`, la lista que valida el switch) y
  escribió la **clave de esa empresa**. Una empresa sin activar no tiene quién apruebe.

## Comportamiento

1. Antes de `signin-switch` se consulta la activación. Activada: entra. Sin activar o 404: pantalla
   «Esta empresa no está activada» con «Activar ahora», «No tengo la clave» y «Volver a mi perfil».
2. Si la consulta falla, no entra: «Reintentar».
3. «Activar ahora» va **siempre al camino A**, con la persona de la sesión. El B rechaza toda empresa
   del padrón, así que un 404 de una empresa de la sesión tampoco va al B.
4. La clave de otra empresa se rechaza antes de vincular (`join-person` no se deshace).
5. «No tengo la clave»: la puede activar otra persona, o se recupera la clave de la empresa.
6. De una empresa a otra sin activar: primero `signin-back`, porque activar usa la cédula personal.
7. Con una sesión ya dentro de una empresa, el mismo control al reabrir la app.
8. Una empresa activada se recuerda mientras dure la sesión.

## Enfoques

- **En la app, antes del switch (elegido):** no depende de backend y no llega a mostrar datos.
- Después del switch: ya se emitió el token de la empresa y hay que deshacerlo.
- Solo en backend (rechazar `signin-switch`): es el cierre real, pero no tiene fecha. Se pide aparte.

## Fuera de alcance

Cambios en `core-backend`. Se pide: cuántas empresas están en `N`, que `signin-switch` las rechace y
`companyActivated` en `empresas[]`. Quien no tiene relación con la empresa sigue como hoy.

## Fases

1. Camino A para el dueño con relación del padrón.
2. Bloqueo y pantalla nueva.
3. Casos borde (empresa a empresa, reapertura, fallo de la consulta).
4. Prueba en dev con cédula y RIF autorizados por Ezequiel (activar no se deshace).
