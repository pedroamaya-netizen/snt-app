#!/usr/bin/env bash
# Build de APK debug del flavor dev en cada merge request: atrapa lo que rompe
# Gradle, el manifest o un plugin nativo, que el analisis y los tests no ven.
# Es el mismo comando que `make build-apk-dev`.
#
# Solo compila en x86_64: Google publica aapt2 (y el resto de build-tools) para
# Linux unicamente en esa arquitectura. El pool de runners `seniat` tambien
# tiene maquinas aarch64; si el job cae en una, sale con 77 y el
# .gitlab-ci.yml lo muestra en amarillo (allow_failure) en vez de rojo. Esa
# guarda esta en el before_script del job, antes de instalar Flutter, para no
# gastar el runner; este script supone que el PATH ya tiene Flutter.
set -euo pipefail

[ -f config/dev.json ] || cp config/dev.example.json config/dev.json

make --no-print-directory FLUTTER=flutter DART=dart build-apk-dev

apk=build/app/outputs/flutter-apk/app-dev-debug.apk
ls -l "$apk"
