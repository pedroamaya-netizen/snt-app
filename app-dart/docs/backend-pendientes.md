# Lo que backend nos debe

**Desde el 2026-12-07 lo pendiente con core-backend se lleva en Plane**, no en este archivo:
proyecto **Aplicacion mobile** (`APLICACION`) del workspace `st` en
`https://internal-1st-project.3dlinkweb.com`. Cada pedido es un ticket con su estado, su
prioridad y los comentarios de las revisiones.

Ese día se revisó el tablero entero contra `core-backend` `origin/develop` `c4b5a3b4d`, la app
en `dev` `765623ae` (v0.27.0+38) y el diseño `SeniatApp 3`:

- **Cancelados** los tickets que reemplazó un T (T1 a T13) o que el diseño ya no pide.
- **Nuevos, APLICACION-72 a 82:** lo que les faltó a T2, T5, T8 y T9 cuando se dieron por
  hechos, los huecos del diseño y las preguntas abiertas (escritura directa o solicitud en
  Actualizar RIF, documentos de la cartelera y lista blanca).
- **Se pide a backend y la app lo oculta hasta tenerlo** (decisión de Ezequiel del 07/12):
  - 2FA por SMS o correo, y el desbloqueo de la cuenta.
  - El chat con un asesor.
  - Los documentos recientes con QR.
  - Las tareas por rol y los documentos del expediente.
  - La foto de perfil.
  - Pedir el cargo de Representante legal.

Otros tableros:

- Las vulnerabilidades del pentest van en **ST Vulnerabilidades C** (`STVULNERAC`), por ejemplo
  la atestación del dispositivo SEG-APP-003-02.
- Las incidencias de QA van en **ST APP Contribuyente** (`STAPPCONTR`).

## Citas a este archivo

Otros documentos citan secciones y filas de la versión anterior («§7.2», «punto 10.8», «B-xx»).
Esa versión completa, con los flujos 1 a 17, «Resuelto por backend», «Ya no se pide» y
«Cumplido», quedó en el commit `4ec24076`:

```bash
git show 4ec24076:docs/backend-pendientes.md
```

Los contratos de los pedidos B-01 a B-37 siguen en
[diseno-21-11-analisis.md](diseno-21-11-analisis.md), sección 3.

## Antes de contestar en qué va algo

Revisar el ticket en Plane y comprobarlo contra el remoto. Lo que está en `develop` no
necesariamente está desplegado en dev:

```bash
cd ../core-backend && git fetch origin
git log -5 --format='%h %cs %s' origin/develop
```

Core-backend es de solo lectura desde aquí: lo pendiente se pide en Plane.
