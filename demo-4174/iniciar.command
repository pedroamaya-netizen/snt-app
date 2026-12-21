#!/bin/sh
# Demo local de SeniatApp: la app real en el navegador, con datos simulados.
# Mac: doble clic. Linux: sh iniciar.command. Levanta http://localhost:4174.
cd "$(dirname "$0")/servidor" || exit 1
if ! command -v node >/dev/null 2>&1; then
  echo "Falta Node.js (version 18 o superior). Instalalo desde https://nodejs.org y vuelve a abrir este archivo."
  exit 1
fi
URL=http://localhost:4174/telefono.html
( sleep 2; open "$URL" 2>/dev/null || xdg-open "$URL" 2>/dev/null ) &
echo "Demo de la app en $URL - Ctrl+C o cierra esta ventana para apagarla."
PORT=4174 exec node server.mjs
