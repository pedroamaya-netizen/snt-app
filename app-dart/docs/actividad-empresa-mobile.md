# Historial de actividad de la empresa — nota para la app móvil

**Estado:** fusionado en la rama de integración `feat/integration-daniel` (merge `c3803e70`). Todavía no está en `develop` ni desplegado en dev, y antes de desplegar el DBA debe crear la tabla del historial. Se avisará cuando esté disponible.

## Qué cambia

Nuevo endpoint de solo lectura con el historial de una empresa: quién hizo qué y cuándo.

```
GET {{url}}/api/taxpayers/companies/me/activity?size=20&cursor=<nextCursor>
Authorization: Bearer <jwt_token>
Accept-Language: es
```

Existe también `GET /api/taxpayers/companies/{rif}/activity`, pero es solo para funcionarios internos del SENIAT; la
app no lo usa.

## Quién puede leerlo (`/me`)

- La cuenta de la empresa (token de la persona jurídica).
- El representante legal (rol 2) con su propio token.
- Cualquier persona relacionada que entró a la empresa con `POST /api/auth/signin/switch`. Su relación con la
  empresa se revisa en cada consulta: si se revocó o cerró, recibe 403 aunque su token siga vivo.
- El autorizado por internet (rol 5) **sin** entrar a la empresa recibe 403. Si entra con `signin/switch`, puede leer.
- Una persona natural con su propia sesión recibe 403: primero debe entrar a la empresa.

## Respuesta 200

```json
{
  "items": [
    {
      "occurredAt": "2026-11-15T10:12:04",
      "action": { "code": "RELATIONSHIP_REQUEST_APPROVED", "label": "Aprobó una solicitud de relación" },
      "actor": { "kind": "PERSON", "displayName": "PEREZ ANA" },
      "target": {
        "type": "RELATIONSHIP_REQUEST",
        "id": 45,
        "relation": { "code": "01", "label": "REPRESENTANTE LEGAL" },
        "personName": "GOMEZ LUIS"
      }
    },
    {
      "occurredAt": "2026-11-15T09:40:31",
      "action": { "code": "BRANCH_REGISTERED", "label": "Registró una sucursal" },
      "actor": { "kind": "COMPANY_ACCOUNT", "displayName": "Cuenta de la empresa" },
      "target": { "type": "BRANCH", "id": 9001 }
    }
  ],
  "nextCursor": "djE6MjAyNjExMTUwOTQwMzE6OTg2"
}
```

- `items` va de lo más reciente a lo más antiguo. Un historial vacío responde `{"items": []}`.
- `occurredAt` es hora local de Caracas, sin zona horaria. Mostrarla tal cual.
- `action.label` es el texto para mostrar; `action.code` sirve para íconos o filtros.
- `actor.displayName` es el texto para mostrar de quién actuó. `actor.kind` es `PERSON`, `COMPANY_ACCOUNT`,
  `OFFICIAL` o `SYSTEM`. No se envían el id ni el usuario de quien actuó. Si el servidor encuentra un tipo de
  actor que no conoce, lo envía como `COMPANY_ACCOUNT` con "Cuenta de la empresa": `kind` nunca trae otro valor.
- `target` falta cuando la acción no tiene objetivo; `target.relation` y `target.personName` solo vienen en
  solicitudes de relación.
- El nombre que se ve es el que tenía la persona en el momento de la acción.

## Catálogo de acciones

| `action.code` | `action.label` |
|---|---|
| `COMPANY_ENTERED` | Ingresó a la empresa |
| `BRANCH_REGISTERED` | Registró una sucursal |
| `RELATIONSHIP_REQUEST_CREATED` | Solicitó una relación con la empresa |
| `RELATIONSHIP_REQUEST_CANCELLED` | Canceló una solicitud de relación |
| `RELATIONSHIP_REQUEST_APPROVED` | Aprobó una solicitud de relación |
| `RELATIONSHIP_REQUEST_REJECTED` | Rechazó una solicitud de relación |
| `RELATIONSHIP_REVOKED` | Revocó una relación |
| `ADDRESS_UPDATED` | Modificó la dirección de la empresa |
| `EMAIL_CHANGED` | Cambió el correo de la cuenta de la empresa |
| `PRIMARY_PHONE_CHANGED` | Cambió el teléfono principal de la cuenta de la empresa |
| `SECONDARY_PHONE_CHANGED` | Cambió el teléfono secundario de la cuenta de la empresa |
| `PASSWORD_CHANGED` | Cambió la clave de la cuenta de la empresa |

Si llega un código que no está en esta tabla, el `label` es "Acción no registrada en el catálogo": mostrar el
`label` siempre, no traducir el código en la app.

## Paginación

- `size`: de 1 a 100; si no se envía, 20.
- Si la respuesta trae `nextCursor`, hay más: pedir la página siguiente con `cursor=<nextCursor>`. Si no lo trae,
  es la última página.
- El cursor es opaco: no interpretarlo ni construirlo.

## Errores

El acceso se revisa antes que los parámetros: quien no tiene acceso recibe 403 aunque `cursor` o `size` sean
inválidos. Los 400 solo los recibe quien puede leer el historial.

Todos con este cuerpo:

```json
{ "message": "...", "status": 403, "error": "Acceso denegado", "timestamp": "2026-11-15T10:21:30.218874512" }
```

| Status | Cuándo | `message` |
|---|---|---|
| 400 | Cursor inválido | El cursor de paginacion no es valido. Use el valor nextCursor de la respuesta anterior o consulte sin cursor. |
| 400 | `size` fuera de 1 a 100 | El tamano de pagina debe estar entre 1 y 100. |
| 400 | `size` no numérico | El valor del parámetro 'size' de la URL no es válido. |
| 401 | Sin token o token vencido | Cuerpo `application/problem+json` del gateway (`title`: "Autenticación requerida"). |
| 403 | No tiene acceso (rol 5 sin entrar, persona natural, relación revocada) | No tiene acceso al historial de esta empresa. Para consultarlo, ingrese a la empresa desde su cuenta. |
| 409 | Conflicto de RIF al preparar el expediente de la empresa | No se pudo preparar el expediente de la empresa porque su RIF ya existe asociado a otro contribuyente. Comuniquese con el administrador del sistema. |
| 500 | Error de base de datos | Error al consultar la base de datos. Comuniquese con el administrador del sistema. |

Ejemplos completos en Bruno: `docs/api-docs/tax-payer/empresa/actividad/`.

## Requisito para que funcione

El DBA debe ejecutar `docs/db/2026-11-15-actividad-empresa.sql` (tabla, secuencia, índice y permisos) en cada
entorno antes de desplegar tax-payer.
