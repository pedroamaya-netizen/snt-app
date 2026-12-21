# Notas para QA

Cada MR que cambia algo que QA puede ver (un `feat` o un `fix`) deja aquí **un archivo** con su
nota. Al cortar una versión, el corte junta todos los archivos en la sección de esa versión del
[CHANGELOG](../CHANGELOG.md), los borra y con eso arma las notas que recibe QA por Firebase. Hoy
corta Ezequiel desde su Mac; con el hito 2 del CI, cualquiera de la lista desde GitLab. El recorrido
completo está en [docs/flujo-de-trabajo.md](../docs/flujo-de-trabajo.md).

Un archivo por MR, y no una sección compartida dentro del CHANGELOG, para que dos MRs no choquen
en las mismas líneas.

## Cómo escribir la nota

1. Copia [`_template.md`](_template.md) con un nombre en kebab-case por tema, por ejemplo
   `factura-general-mixto.md`.
2. Borra las subsecciones que no apliquen. Las permitidas, en este orden, son:
   - `### Novedades`: qué puede hacer ahora quien usa la app.
   - `### Cambios`: qué pantallas o pasos cambiaron de lugar o desaparecieron.
   - `### Correcciones`: qué fallaba en la versión que recibió QA y ya no.
   - `### Qué probar`: lista numerada; desde dónde entrar, qué tocar y qué debe pasar.
   - `### Problemas conocidos`: qué verá QA y no necesita reportar otra vez.
3. Escribe para QA, en español: nombres de pantallas, botones y mensajes. Nada de clases,
   providers, endpoints ni hashes.
4. **Ningún dato de prueba personal** (cédulas, usuarios, claves): esas notas son públicas para
   todo el grupo de QA. Los datos de prueba van por el canal privado.

Cada ítem empieza con `- ` (o con `1. ` en «Qué probar»). Si un ítem ocupa varias líneas, las
siguientes van con sangría.

## Lo que solo existe en dev

Si el cambio solo se ve en dev (por ejemplo, está detrás de `FACTURACION`, que solo está encendida
en dev), la primera línea del archivo es:

```
solo: dev
```

Sus ítems salen en el CHANGELOG marcados _(solo dev)_ y no van en las notas de staging.

## Cuándo no hace falta nota

El CI (`nota-qa`) exige nota en todo MR con algún commit `feat`, `fix` o `perf`. Si el cambio no se
ve en la app (por ejemplo, arregla algo que QA nunca vio fallar), pon al MR la etiqueta
`sin-nota-qa` y lanza un pipeline nuevo («Run pipeline» en el MR): «Retry» repite el job con las
etiquetas que tenía el MR cuando se creó el pipeline.

Para cambios que no son de la app (CI, herramientas, documentación) usa los tipos `ci:`, `build:`,
`chore:` o `docs:`, no `feat`/`fix`: no piden nota ni suben la versión.

## Ejemplo

`changelog.d/retenciones-iva.md`:

```markdown
solo: dev

### Novedades
- **Comprobantes de retención de IVA**: el agente de retención ve en Facturación los documentos
  que esperan comprobante (**Ver retenciones pendientes**) y emite y firma el de cada factura.

### Qué probar
1. Con una empresa agente de retención, entrar a **Facturar** → **Ver retenciones pendientes**.
2. Elegir una factura, tocar **Emitir comprobante** y firmar: el comprobante aparece en PDF y XML.
```
