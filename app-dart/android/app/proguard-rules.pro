# Reglas propias de R8 para los builds release (SEG-APP-008-02).
#
# No hay -keep para BCS (net.erroba.bcssdk, Neurotec, protobuf), ML Kit, Firebase
# ni los plugins: cada AAR trae sus propias reglas (proguard.txt del AAR) y R8 las
# aplica solo. Se verifico en build/app/outputs/mapping/<flavor>Release/configuration.txt.
# Un -keep de mas desharia parte de la ofuscacion: si algo se rompe en release,
# agregar el -keep mas angosto que lo cubra, con un comentario del porque.

# Copiada de flutter_proguard_rules.pro (Flutter 3.47). Flutter solo agrega ese
# archivo cuando el shrink esta en su valor por defecto; con shrink=false R8
# sigue corriendo por build.gradle.kts, pero sin esta regla puede quitar
# plugins (flutter/flutter#154580).
-if class * implements io.flutter.embedding.engine.plugins.FlutterPlugin
-keep,allowshrinking,allowobfuscation class <1>

# Sin logs de depuracion en release, ni de la app ni de los SDK: logcat lo puede
# leer cualquiera con el telefono conectado. Log.w y Log.e se conservan para
# diagnosticar fallas.
-assumenosideeffects class android.util.Log {
    public static int v(...);
    public static int d(...);
    public static int i(...);
}
