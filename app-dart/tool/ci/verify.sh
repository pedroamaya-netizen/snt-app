#!/usr/bin/env bash
# Controles de cada merge request: los mismos de `make ci`, menos el APK, que
# va en su propio job (tool/ci/build_apk_dev.sh).
#
# Uso: tool/ci/verify.sh [codegen|lint|test|all] (por defecto, all). El CI corre
# cada grupo en su propio job, en paralelo; `test` se reparte entre las copias
# de un job con `parallel:` (CI_NODE_INDEX de CI_NODE_TOTAL), por archivo.
#
# No corta en el primer fallo: un pipeline muestra todos los errores de una vez,
# y el que abrio el MR no tiene que empujar cinco veces para descubrirlos.
#
# Llama a los targets del Makefile con FLUTTER y DART sin fvm (en CI hay un solo
# SDK, el que instala tool/ci/flutter_sdk.sh), asi la lista de comandos no se
# duplica entre el Makefile y el CI.
set -uo pipefail

group="${1:-all}"
case "$group" in
  codegen | lint | test | all) ;;
  *)
    echo "Uso: $0 [codegen|lint|test|all]" >&2
    exit 2
    ;;
esac

MAKE_SDK=(FLUTTER=flutter DART=dart)
fail=0
failed=()

step() {
  local name=$1
  shift
  echo
  echo "== $name"
  if ! "$@"; then
    echo "FALLO: $name"
    fail=1
    failed+=("$name")
  fi
}

# Los config reales estan ignorados. Los tests no los leen, pero el build y
# AppConfig si; el ejemplo versionado alcanza para compilar y testear.
[ -f config/dev.json ] || cp config/dev.example.json config/dev.json

# Sin dependencias no corre nada de lo demas: este si corta.
echo "== pub get"
flutter pub get --enforce-lockfile || {
  echo "FALLO: pub get (pubspec.lock no coincide con pubspec.yaml?)"
  exit 1
}

# El codigo generado (*.g.dart, *.freezed.dart) se versiona; aca se regenera y
# se compara. Atrapa tambien el hash viejo de un provider @Riverpod, que
# `make ci` no ve. Se mira `git status --porcelain` y no `git diff`: un
# generado nuevo sin commitear no aparece en diff.
#
# Antes se borra .dart_tool/build: build_runner es incremental y, con su cache
# de una corrida anterior, no relee los .g.dart commiteados. Probado el
# 2026-12-09: con la cache, un hash cambiado a mano en un .g.dart paso como
# "al dia". GitLab limpia los ignorados entre jobs, pero el control no tiene que
# depender de eso.
codegen_up_to_date() {
  rm -rf .dart_tool/build
  make --no-print-directory "${MAKE_SDK[@]}" gen || return 1
  local changes
  changes="$(git status --porcelain)"
  if [ -n "$changes" ]; then
    echo "$changes"
    echo "Codigo generado desactualizado: corre 'make gen' y commitea el resultado."
    git --no-pager diff --stat
    return 1
  fi
}

# En un job con `parallel:`, esta copia corre solo su parte de los archivos de
# test: uno de cada CI_NODE_TOTAL, en orden alfabetico, desde el numero
# CI_NODE_INDEX. Se reparte por archivo y no con `--total-shards`, que reparte
# los tests de cada archivo y obliga a cada copia a compilarlos todos.
test_args=()
if [ "${CI_NODE_TOTAL:-1}" -gt 1 ]; then
  shard_files="$(find test -name '*_test.dart' | LC_ALL=C sort |
    awk -v n="$CI_NODE_TOTAL" -v i="$CI_NODE_INDEX" '(NR - 1) % n == i - 1' |
    tr '\n' ' ')"
  echo "Parte $CI_NODE_INDEX de $CI_NODE_TOTAL: $(wc -w <<<"$shard_files") archivos de test"
  test_args=("TEST_ARGS=$shard_files")
fi

if [ "$group" = codegen ] || [ "$group" = all ]; then
  step "codigo generado al dia" codegen_up_to_date
fi
if [ "$group" = lint ] || [ "$group" = all ]; then
  step "formato" dart format --output=none --set-exit-if-changed lib test
  step "analisis" flutter analyze
  step "tests de tool/" make --no-print-directory test-tools
fi
if [ "$group" = test ] || [ "$group" = all ]; then
  step "tests" make --no-print-directory "${MAKE_SDK[@]}" ${test_args[@]+"${test_args[@]}"} test
fi

echo
if [ "$fail" -ne 0 ]; then
  echo "Fallaron: ${failed[*]}"
  exit 1
fi
echo "Todo en verde."
