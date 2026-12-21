# SeniatApp (Dart) + demo local — lo que se ve en http://localhost:4174/telefono.html

Respaldo del 19-dic-2026 (Pedro Amaya). Rama `app-dart-demo-4174`; el prototipo HTML sigue en `main`.

- `app-dart/`: código Flutter/Dart de la app con todas las ramas de trabajo aplicadas (Bloques A, B y C, órdenes y guías, etc.) y la rama `demo-web` (datos de demostración). Sin archivos de Firebase ni compilaciones.
- `demo-4174/`: el servidor de demostración (`servidor/`) y la web compilada (`web/`). Con Node 18+: `iniciar.bat` (Windows) o `iniciar.command`; abre http://localhost:4174/telefono.html.
- `parches-pedro/`, `notas/`, `RESUMEN-parches-seniatapp_2026-12-19.txt`, `parches-seniatapp_2026-12-19.zip`: parches por rama sobre `flujo-unico`, nota técnica para el core y resumen.

Credenciales de la demo (datos de prueba locales): usuario `msalas1985`, clave de firma `Fact#2026x`.

## Vercel
`vercel.json` sirve `demo-4174/web` como sitio estático y `api/index.mjs` ejecuta el servidor simulado (`demo-4174/servidor`) como función serverless. La web llama a su mismo dominio. El estado de la demo vive en memoria: se reinicia cuando Vercel recicla la función (es una demostración). Abrir `/telefono.html`.
