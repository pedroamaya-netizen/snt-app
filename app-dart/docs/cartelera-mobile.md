# Cartelera de obligaciones y errores de tax-account-service: cambios para mobile

**Estado:** fusionado en la rama de integración `feat/integration-daniel` (merge `5e925fdb`). Todavía no está en
`develop` ni desplegado en dev. Se avisará cuando esté disponible.

Todos los cambios solo **agregan campos**: no se quitó ni se renombró ninguno. El renombre de `declaradas` a `porPagar` ya
se había hecho antes y está documentado en `backend-pendientes-resueltos.md`.

## `GET /api/obligaciones/cartelera`

### Campos nuevos

- **`rif`** (en la raíz): el RIF del titular, leído del padrón. Si consulta un delegado, es el RIF del representado.
  Puede venir `null`.
- **`id`** (en cada elemento de `porPagar` y de `pagadas`): un identificador opaco y estable. Úsenlo como clave de la
  lista y no lo interpreten.
  - En `porPagar` tiene la forma `OBLIGACION-28-202611-2`, o `OBLIGACION-30-202610` cuando la obligación no tiene porción.
  - En `pagadas` tiene la forma `PAGO-339739710` o `DECLARACION-348336239`. Identifica la fila más reciente, así que
    **cambia** si se registra un pago más nuevo o una declaración sustitutiva de la misma obligación.
  - Todavía no hay ningún endpoint que reciba estos ids para abrir un detalle.

### Montos de las declaraciones

Las filas con `origen` `DECLARACION` siguen trayendo `monto: null`.

- Si en la ventana existe un pago de la misma obligación, la declaración **no aparece**: se muestra su fila `PAGO`, que
  trae el monto.
- Si no hay pago en la ventana, la declaración aparece igual, pero sin monto.

```json
{
  "rif": "J313371661",
  "cubiertoHasta": "2027-01-15",
  "porPagar": [
    { "id": "OBLIGACION-28-202611-2", "impuesto": "28", "periodo": "202611", "porcion": 2, "...": "..." }
  ],
  "pagadas": [
    { "id": "PAGO-339739710", "origen": "PAGO", "monto": 840.75, "...": "..." },
    { "id": "DECLARACION-348336239", "origen": "DECLARACION", "monto": null, "...": "..." }
  ]
}
```

## Errores: `code` en todos los errores de tax-account-service

Todos los errores de aplicación traen ahora un campo **`code`**, estable y en inglés. **Decidan siempre por `code`**,
nunca comparando el `message`, porque el texto puede cambiar.

### 422 por datos faltantes en el padrón

Aplica a la cartelera y también al calendario. Además del `code`, trae **`faltantes`**: una lista con un código por cada
dato que falta, en este orden posible: `RIF_CHECK_DIGIT`, `TAXPAYER_TYPE`, `REGION`, `ASSIGNED_OFFICE`. Los demás
errores no traen esa clave.

```json
{
  "message": "No es posible armar su cartelera de obligaciones: en el padrón faltan los siguientes datos: región, dependencia asignada. Acuda a su oficina del SENIAT para completarlos.",
  "status": 422,
  "error": "Solicitud no procesable",
  "code": "BOARD_REGISTRY_INCOMPLETE",
  "timestamp": "2026-11-04T01:13:52",
  "faltantes": ["REGION", "ASSIGNED_OFFICE"]
}
```

### Códigos por endpoint

| Endpoint | Códigos |
|---|---|
| Cartelera | 403 `BOARD_NOT_AUTHORIZED` · 404 `TAXPAYER_NOT_IN_REGISTRY` · 422 `BOARD_REGISTRY_INCOMPLETE` · 500 `DATABASE_ERROR` · 500 `INTERNAL_ERROR` |
| Calendario | `CALENDAR_NOT_AUTHORIZED` · `TAXPAYER_NOT_IN_REGISTRY` · `CALENDAR_REGISTRY_INCOMPLETE` |
| Carrusel | 503 `CAROUSEL_LEGACY_UNAVAILABLE` |
| Compromisos y estado de cuenta | `DATE_RANGE_*` · `DATE_TO_IN_FUTURE` · `TAXPAYER_NOT_RESOLVED` · `RIF_NOT_RESOLVED` · `THIRD_PARTY_*` · `PAYMENT_COMMITMENT_*_NOT_FOUND` · `CUSTOMS_FILE_*` · `REQUEST_PARAMETER_MISSING` / `REQUEST_PARAMETER_INVALID` |
| Cualquier endpoint | 500 `INTERNAL_ERROR` (error inesperado) · 404 `REQUEST_RESOURCE_NOT_FOUND` (ruta inexistente) |

- **500 genérico nuevo.** El `INTERNAL_ERROR` responde «Ocurrió un error inesperado. Por favor, intente nuevamente más
  tarde.» y nunca trae detalle técnico.
- **Lista completa.** Los códigos de cada endpoint, con sus ejemplos, están en la colección de Bruno
  `docs/api-docs/tax-account-service/`.

## Lo que no cambia

- `message`, `status`, `error`, `timestamp` y los status HTTP siguen igual.
- Los errores de la aplicación siempre responden `application/json`, aunque la petición pida otro formato en `Accept`.
- `Cache-Control` vale `no-cache, no-store, max-age=0, must-revalidate` en todas las respuestas, tanto de éxito como de
  error.
- Todos los campos existentes de la cartelera conservan su nombre y su tipo.
- **Los 401 y 403 de seguridad** siguen en formato RFC 7807 (`type`, `title`, `detail`, `instance`) y **no traen
  `code`**. Para distinguirlos, miren el `content-type`:
  - `application/problem+json` es un error de seguridad;
  - `application/json` es un error de la aplicación.
- La cartelera sigue sin parámetros, así que no responde 400.
- No hace falta ninguna acción del DBA.
