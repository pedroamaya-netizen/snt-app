# Deja ANDROID_HOME en un SDK de Android dentro de .ci/, que GitLab guarda en
# cache. Se usa con `source`, no se ejecuta.
#
# La imagen del job (cirruslabs/flutter:3.44.0) trae el SDK en
# /opt/android-sdk-linux con la plataforma 36, pero la app compila con
# compileSdk 37 (android/app/build.gradle.kts) y Gradle descarga el NDK en cada
# job. Lo que falta se instala aca, una vez, y queda en la cache:
#
# - Lo que la imagen ya trae (cmdline-tools, platform-tools, licencias y cada
#   version de platforms/ y build-tools/) entra como enlace simbolico a
#   /opt/android-sdk-linux: no se copia ni ocupa cache.
# - platforms/, build-tools/ y ndk/ son carpetas reales: lo que instala
#   sdkmanager o Gradle (el NDK de flutter.ndkVersion) cae aca y se guarda.
#
# El GitLab de 3dlinkweb no tiene el registro de contenedores activo, asi que no
# hay donde publicar una imagen propia con esto ya instalado.

ANDROID_IMAGE_SDK=/opt/android-sdk-linux
ANDROID_CI_SDK="${ANDROID_CI_SDK:-$PWD/.ci/android-sdk}"
# Lo que se instala ademas de la imagen. Cambiarlo invalida la carpeta.
ANDROID_CI_PACKAGES="platforms;android-37.0"
# Los enlaces apuntan a la imagen: otra imagen tambien invalida la carpeta.
ANDROID_CI_STAMP="${CI_JOB_IMAGE:-local} $ANDROID_CI_PACKAGES"

marker="$ANDROID_CI_SDK.installed"
# Ademas de la marca, que la cache restaurada sirva: la plataforma instalada y
# un enlace vivo a build-tools de la imagen (-x sigue el enlace).
if [ "$(cat "$marker" 2>/dev/null || true)" != "$ANDROID_CI_STAMP" ] ||
  [ ! -f "$ANDROID_CI_SDK/platforms/android-37.0/android.jar" ] ||
  [ ! -x "$ANDROID_CI_SDK/build-tools/36.0.0/aapt2" ]; then
  echo "Preparando el SDK de Android en $ANDROID_CI_SDK ($ANDROID_CI_PACKAGES)"
  rm -rf "$ANDROID_CI_SDK" "$marker"
  mkdir -p "$ANDROID_CI_SDK"/{platforms,build-tools,ndk}
  for d in cmdline-tools platform-tools licenses; do
    ln -s "$ANDROID_IMAGE_SDK/$d" "$ANDROID_CI_SDK/$d"
  done
  for d in platforms build-tools; do
    for v in "$ANDROID_IMAGE_SDK/$d"/*; do
      [ -e "$v" ] && ln -s "$v" "$ANDROID_CI_SDK/$d/"
    done
  done
  # shellcheck disable=SC2086  # una palabra por paquete
  sdkmanager --sdk_root="$ANDROID_CI_SDK" --install $ANDROID_CI_PACKAGES >/dev/null || return 1
fi

export ANDROID_HOME="$ANDROID_CI_SDK"
export ANDROID_SDK_ROOT="$ANDROID_CI_SDK"
flutter config --android-sdk "$ANDROID_CI_SDK" >/dev/null || return 1
# Se escribe al final: una instalacion cortada a la mitad no queda marcada como
# buena en la cache.
printf '%s' "$ANDROID_CI_STAMP" > "$marker"
