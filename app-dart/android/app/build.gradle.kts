import java.io.FileInputStream
import java.util.Properties

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// Huellas SHA-256 permitidas por flavor (SEG-APP-003-03). Es la misma lista que valida
// tool/check_release_artifact.py; se normaliza con la misma regla que normalize_cert:
// minusculas y sin `:` ni espacios.
val signingCertsFile = file("signing-certs.json")

// Se lee una sola vez; un JSON roto corta la configuracion nombrando el archivo.
val signingCertsByFlavor: Map<*, *> = try {
    groovy.json.JsonSlurper().parseText(signingCertsFile.readText()) as Map<*, *>
} catch (e: Exception) {
    error("No se pudo leer ${signingCertsFile.path} (tiene que ser un objeto JSON con una lista por flavor): ${e.message}")
}

fun allowedSigningCerts(flavor: String): String {
    val certs = (signingCertsByFlavor[flavor] as? List<*>)
        ?.map { it.toString().replace(Regex("[:\\s]"), "").lowercase() }
        ?.filter { it.isNotEmpty() }
        .orEmpty()
    if (certs.isEmpty()) {
        error("Falta la lista de huellas del flavor '$flavor' en ${signingCertsFile.path}.")
    }
    // Un SHA-1 o un valor a medias compilaria, y la app bloquearia a todos los de Play.
    certs.firstOrNull { !Regex("[0-9a-f]{64}").matches(it) }?.let { bad ->
        error("La huella '$bad' del flavor '$flavor' en ${signingCertsFile.path} no es un SHA-256 (64 caracteres hexadecimales).")
    }
    return certs.joinToString(",")
}

plugins {
    id("com.android.application")
    // Firebase: cada flavor trae su google-services.json en src/<flavor>/, que
    // apunta a su propio proyecto (app-contribuyente-dev, -staging y
    // app-contribuyente). Un flavor sin su archivo no compila, a proposito.
    id("com.google.gms.google-services")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.dlink.seniat"
    // Fijado en 37 en lugar de `flutter.compileSdkVersion` (36): flutter_secure_storage 11.0.0
    // exige compilar contra la API 37 o superior. AGP 9.1.0 avisa que su maximo "recomendado"
    // es 36, pero compila y corre bien. Volver a `flutter.compileSdkVersion` cuando el default
    // de Flutter llegue a 37.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        // AGP 9 desactiva resValues por default y falla con
        // "Product Flavor dev contains custom resource values, but the feature is disabled".
        // Lo necesitamos para que cada flavor defina su propio @string/app_name.
        resValues = true
    }

    packaging {
        resources {
            // Metadatos de tooling de Kotlin que no usa nadie en runtime: el pentest
            // de 2026-11 los marco como artefactos de depuracion (SEG-MOV-009-01).
            // DebugProbesKt.bin solo sirve para depurar corrutinas con el agente de
            // kotlinx-coroutines-debug, que la app no carga.
            excludes += setOf("DebugProbesKt.bin", "kotlin-tooling-metadata.json")
        }
    }

    defaultConfig {
        // Application id base del flavor `prod`. En la Fase 2 los flavors dev y staging
        // le agregan `.dev` / `.staging` con `applicationIdSuffix`.
        applicationId = "com.dlink.seniat"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // BCS SDK 2.0.0 declara minSdk 26 en su AAR. No usar overrideLibrary:
        // permitiria instalar en Android 7 y fallar durante la prueba de vida.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Los tres flavors difieren solo en identidad (application id + nombre visible).
    // La configuracion de la app (API_BASE_URL, USE_FAKE_AUTH) NO vive aca: entra por
    // --dart-define-from-file config/<flavor>.json y se lee desde AppConfig.
    // `app_name` se expone como recurso para que el manifest use @string/app_name y
    // cada flavor pueda tener su propio label sin duplicar manifests.
    flavorDimensions += "env"

    // secure_screen: FLAG_SECURE en todas las actividades, via SeniatApplication (M8 de
    // docs/security-pendientes.md).
    // Bloquea capturas, grabacion de pantalla y la miniatura de recientes. En staging
    // y prod, porque staging es donde se certifica y se repite el pentest; solo dev
    // queda sin bloquear, para que QA pueda sacar capturas.
    productFlavors {
        create("dev") {
            dimension = "env"
            resValue("string", "allowed_signing_certs", allowedSigningCerts("dev"))
            applicationIdSuffix = ".dev"
            resValue("string", "app_name", "SeniatApp")
            resValue("bool", "secure_screen", "false")
        }
        create("staging") {
            dimension = "env"
            resValue("string", "allowed_signing_certs", allowedSigningCerts("staging"))
            applicationIdSuffix = ".staging"
            resValue("string", "app_name", "SeniatApp")
            resValue("bool", "secure_screen", "true")
        }
        create("prod") {
            dimension = "env"
            resValue("string", "allowed_signing_certs", allowedSigningCerts("prod"))
            // Sin sufijo: prod usa el application id base, com.dlink.seniat.
            resValue("string", "app_name", "SeniatApp")
            resValue("bool", "secure_screen", "true")
        }
    }

    signingConfigs {
    if (keystorePropertiesFile.exists()) {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }
}

buildTypes {
    release {
        // Con key.properties se firma con la upload key; sin ella cae a debug
        // para que `flutter run --release` siga funcionando en otras maquinas.
        signingConfig = if (keystorePropertiesFile.exists())
            signingConfigs.getByName("release") else signingConfigs.getByName("debug")
        // R8 (SEG-APP-008-02). El plugin de Flutter ya lo activa, pero solo por defecto: la
        // propiedad shrink=false lo apaga sin aviso. Declararlo aca lo deja fijo, y
        // tool/check_release_artifact.py corta la entrega si algun dex no paso por R8.
        isMinifyEnabled = true
        isShrinkResources = true
        proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
    }
}
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Binario nativo BCS 2.0.0, provisto por Erroba por separado del plugin.
    implementation(files("libs/bcssdk-2.0.0.aar"))
    // Lectura de la cedula: el modelo va dentro de la app, sin descargas.
    implementation("com.google.mlkit:text-recognition:16.0.1")
    // Fe de vida SIMULADA de Apacuana (temporal): rostro, ojos y giro de la
    // cabeza. Modelo dentro de la app. Se quita al integrar el SDK de Apacuana.
    implementation("com.google.mlkit:face-detection:16.1.7")
    // Lector de codigos QR del lector de facturacion (BarcodeScanChannel).
    implementation("com.google.mlkit:barcode-scanning:17.3.0")
}
