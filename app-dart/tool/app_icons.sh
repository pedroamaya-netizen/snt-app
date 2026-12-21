#!/usr/bin/env bash
#
# Instala los iconos de aplicacion de Android e iOS desde el paquete del
# disenador (`assets/icono/1 - Icono`, isotipo sobre blanco, 2026-12-04).
#
# El paquete ya trae cada tamano exportado, asi que se copian tal cual en vez
# de redimensionar un maestro: el disenador los ajusto a mano y un `sips -Z`
# los volveria a suavizar. Lo que si hace el script es verificar lo que
# rompe recien en el telefono o al subir el binario: tamanos y canal alfa.
#
# No se usa `flutter_launcher_icons`: la tabla de paquetes de CLAUDE.md pide
# justificar cada dependencia nueva, y copiar veinte PNG no la justifica.
#
# Es idempotente: reaplicalo despues de cambiar el paquete del disenador o de
# un `flutter create` que haya repuesto los iconos por defecto de Flutter.
#
#   ./tool/app_icons.sh      # o: make icons
#
set -euo pipefail

cd "$(dirname "$0")/.."

readonly SOURCE='assets/icono/1 - Icono'
readonly ANDROID_RES='android/app/src/main/res'
readonly IOS_ICONS='ios/Runner/Assets.xcassets/AppIcon.appiconset'

if [[ ! -d "$SOURCE" ]]; then
  echo "No encuentro el paquete del icono: $SOURCE" >&2
  exit 1
fi

side_of() { # side_of <png> -> "<ancho>x<alto>"
  local w h
  w="$(sips -g pixelWidth "$1" | awk '/pixelWidth/ {print $2}')"
  h="$(sips -g pixelHeight "$1" | awk '/pixelHeight/ {print $2}')"
  echo "${w}x${h}"
}

expect_side() { # expect_side <png> <lado>
  local got
  got="$(side_of "$1")"
  if [[ "$got" != "$2x$2" ]]; then
    echo "  $1 mide $got, deberia medir $2x$2" >&2
    exit 1
  fi
}

# Icono heredado (48dp, Android 7 y anteriores) y capa de frente del adaptativo
# (108dp). La capa de frente trae el isotipo dentro de la zona segura de 66dp,
# con transparencia alrededor: se usa a lienzo completo, sin margen.
echo "Android — icono heredado y capa de frente del adaptativo"
for pair in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
  density="${pair%%:*}"
  legacy="${pair##*:}"
  foreground=$((legacy * 108 / 48))
  from="$SOURCE/Android/res/mipmap-$density"
  to="$ANDROID_RES/mipmap-$density"
  mkdir -p "$to"
  expect_side "$from/ic_launcher.png" "$legacy"
  expect_side "$from/ic_launcher_foreground.png" "$foreground"
  cp "$from/ic_launcher.png" "$to/ic_launcher.png"
  cp "$from/ic_launcher_foreground.png" "$to/ic_launcher_foreground.png"
done

# Los nombres y tamanos salen de Contents.json, que no se toca: es el que Xcode
# lee para saber que archivo corresponde a cada ranura.
echo "iOS — AppIcon.appiconset"
cp "$SOURCE/iOS/AppIcon.appiconset/"Icon-App-*.png "$IOS_ICONS/"

# App Store rechaza un icono con canal alfa, y el rechazo aparece recien al
# subir el binario.
echo "Verificando que los iconos de iOS no tengan canal alfa"
for icon in "$IOS_ICONS"/Icon-App-*.png; do
  if [[ "$(sips -g hasAlpha "$icon" | tail -1 | tr -d ' ')" != "hasAlpha:no" ]]; then
    echo "  $icon tiene canal alfa — App Store lo rechaza" >&2
    exit 1
  fi
done

# Si un archivo no mide lo que su ranura declara, Xcode lo acepta igual y el
# icono aparece borroso o en blanco recien en el dispositivo.
echo "Verificando los tamanos de iOS contra Contents.json"
python3 - "$IOS_ICONS" <<'PYCHECK'
import json, pathlib, subprocess, sys

icons = pathlib.Path(sys.argv[1])
manifest = json.loads((icons / 'Contents.json').read_text())

def side(path):
    out = subprocess.run(
        ['sips', '-g', 'pixelWidth', '-g', 'pixelHeight', str(path)],
        capture_output=True, text=True, check=True,
    ).stdout
    dims = [int(line.split(':')[1]) for line in out.splitlines() if ':' in line
            and ('pixelWidth' in line or 'pixelHeight' in line)]
    return dims

problems = []
for image in manifest['images']:
    name = image.get('filename')
    if not name:
        continue
    expected = round(float(image['size'].split('x')[0]) * int(image['scale'][0]))
    path = icons / name
    if not path.exists():
        problems.append(f'  falta {name}')
        continue
    w, h = side(path)
    if (w, h) != (expected, expected):
        problems.append(f'  {name}: mide {w}x{h}, deberia medir {expected}x{expected}')

if problems:
    print('\n'.join(problems), file=sys.stderr)
    sys.exit(1)
print(f'  {len([i for i in manifest["images"] if i.get("filename")])} ranuras correctas')
PYCHECK

echo "Listo."
