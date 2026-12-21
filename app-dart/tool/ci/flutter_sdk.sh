# Deja en el PATH el Flutter de .fvmrc. Se usa con `source`, no se ejecuta.
#
# Ninguna imagen publica trae Flutter 3.47.0 (cirruslabs llega a 3.44.0), asi
# que la imagen del job solo aporta JDK, Android SDK y herramientas, y el SDK se
# clona aca. Queda en .ci/, que GitLab guarda en cache: los pipelines siguientes
# lo reusan si la version no cambio.
#
# Una carpeta por arquitectura: el pool de runners mezcla aarch64 y amd64, y el
# SDK descarga su Dart y su engine para la maquina en la que corre. La clave de
# cache de GitLab no puede depender de la arquitectura (se calcula antes de que
# arranque el job), por eso la separacion va en la ruta.
#
# Fuera de CI tambien sirve para reproducir un job en un contenedor:
#   docker run --rm -v "$PWD:/w" -w /w ghcr.io/cirruslabs/flutter:3.44.0 \
#     bash -c 'source tool/ci/flutter_sdk.sh && tool/ci/verify.sh'
# (sobre un clon limpio: el job escribe config/dev.json y los generados).

FLUTTER_VERSION="$(sed -n 's/.*"flutter": *"\([^"]*\)".*/\1/p' .fvmrc)"
if [ -z "$FLUTTER_VERSION" ]; then
  echo "No se pudo leer la version de Flutter de .fvmrc" >&2
  return 1
fi

CI_FLUTTER_DIR="${CI_FLUTTER_DIR:-$PWD/.ci/flutter-$(uname -m)}"

# La marca va fuera del SDK: su raiz ya tiene un archivo `version` propio.
marker="$CI_FLUTTER_DIR.installed"
installed="$(cat "$marker" 2>/dev/null || true)"
if [ "$installed" != "$FLUTTER_VERSION" ]; then
  echo "Instalando Flutter $FLUTTER_VERSION en $CI_FLUTTER_DIR (cache: ${installed:-vacia})"
  rm -rf "$CI_FLUTTER_DIR" "$marker"
  mkdir -p "$(dirname "$CI_FLUTTER_DIR")"
  git -c advice.detachedHead=false clone --quiet --depth 1 \
    --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git \
    "$CI_FLUTTER_DIR" || return 1
fi

export PATH="$CI_FLUTTER_DIR/bin:$CI_FLUTTER_DIR/bin/cache/dart-sdk/bin:$PATH"
# Sin telemetria ni avisos interactivos en CI.
export FLUTTER_SUPPRESS_ANALYTICS=true
export CI=true
flutter config --no-analytics >/dev/null 2>&1 || true
dart --disable-analytics >/dev/null 2>&1 || true

# El primer comando descarga el Dart SDK y el engine si faltan.
flutter --version || return 1
# Se escribe al final: una instalacion cortada a la mitad no queda marcada
# como buena en la cache.
printf '%s' "$FLUTTER_VERSION" > "$marker"
