---
name: release
description: Use when the user requests a new SeniatApp version, build or publication for Android or iOS in dev, staging or prod, including QA, TestFlight, Firebase, version bumps, release tags, CHANGELOG or QA notes ("saca una versión", "sube una actualización", "/release").
---

# Publicar versiones de SeniatApp

Antes de actuar, leer completa la [guía de publicación](../../../docs/releases.md)
(`docs/releases.md`, desde la raíz de `app-contribuyente-mobile`), además de
`AGENTS.md` y `CLAUDE.md`. Esa guía contiene el procedimiento operativo único para
Codex y Claude Code, los comandos, las notas y la recuperación de errores.

- Al empezar, ver el modo en «Modo de entrega» de la guía:
  `grep -q '^cortar-version:' .gitlab-ci.yml`. Sin ese job (modo Mac) todo sale del
  Mac; con él (modo GitLab) Android se corta, compila y distribuye desde los botones
  del pipeline, y desde el Mac solo sale iOS de un tag existente.
- El número, la sección del CHANGELOG, el commit `chore(release)` y el tag los hace
  `tool/release/cut_release.py`, también en modo Mac (`--no-push`). El contenido sale
  de las notas de `changelog.d/` y las notas de Firebase de `tool/release/qa_notes.py`:
  no redactar el CHANGELOG ni elegir el número a mano.
- Respetar plataformas y entornos solicitados. QA sin entorno usa dev y sin
  plataforma incluye Android e iOS; «solo staging» excluye distribuir dev.
- Comprobar código, configuración, accesos, firma y máximo build remoto en cada
  entrega. Conservar el mismo commit y número en las combinaciones incluidas.
- Una rama por ambiente: el commit de entrega y su tag van en `dev`; `staging`
  (y `main` en producción) solo avanza por fast-forward hasta ese commit. Nunca
  forzar ni commitear directo en `staging` o `main`.
- Aplicar las autorizaciones vigentes del usuario para cada acción. Preparar
  binarios y notas antes de solicitar una autorización externa que todavía falte.
- Producción tiene requisitos y automatización pendientes, detallados en la guía;
  un flavor existente no demuestra que su publicación esté resuelta.

Mantener este archivo idéntico en `.agents/skills/release/SKILL.md` y
`.claude/skills/release/SKILL.md`. Actualizar el procedimiento en `docs/releases.md`
para evitar que dos copias del flujo diverjan. Una petición de revisar o actualizar
estos documentos no ejecuta una entrega.
