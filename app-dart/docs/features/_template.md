# Feature: <nombre>

> Plantilla obligatoria. Ver la seccion 6 de [CLAUDE.md](../../CLAUDE.md): ninguna feature
> se considera terminada sin este documento completo, dartdoc en los miembros publicos,
> la entrada en el indice del README y sus tests.
>
> Borrar estas instrucciones al usar la plantilla. Si una seccion no aplica, escribir
> "No aplica" y por que — no eliminarla.

## Que resuelve

Una o dos frases sobre el problema de negocio. No describas la implementacion aca.

## Endpoints que consume

| Metodo | Path | Request | Response | Notas |
|---|---|---|---|---|
| `POST` | `/ejemplo` | `{ ... }` | `{ ... }` | codigos de error relevantes |

Si el contrato real del backend difiere de lo implementado, decilo explicitamente y marca
que DTO habria que ajustar.

## Modelo de datos

- **DTO** (`data/`): que campos vienen del backend y con que nombres exactos.
- **Entities** (`domain/`): el modelo de negocio.
- **Mapeo**: donde vive la conversion DTO -> entity y que transformaciones aplica
  (defaults, campos derivados, normalizaciones).

## Estados

Estados del notifier y que ve el usuario en cada uno, incluyendo los de error.

| Estado | UI | Transiciones |
|---|---|---|
| | | |

## Rutas

| Ruta | Pantalla | Requiere sesion |
|---|---|---|
| | | |

## Decisiones de diseno

Las alternativas que se consideraron y por que se eligio esta. Es la seccion mas
valiosa del documento a los seis meses: aca va el *por que*, no el *que*.

## Fuera de alcance

Lo que deliberadamente **no** hace esta feature, para que nadie lo lea como un bug.

## Tests

Que cubren y, mas importante, que **no** cubren.
