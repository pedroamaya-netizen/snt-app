package com.dlink.seniat

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import net.erroba.bcssdk.BCSClient
import net.erroba.bcssdk.VerifyCallback

/**
 * Activity principal.
 *
 * Extiende FlutterFragmentActivity y NO FlutterActivity: local_auth necesita un
 * FragmentActivity para poder mostrar el dialogo biometrico del sistema. Con
 * FlutterActivity el proyecto compila igual, pero la autenticacion falla en
 * runtime con "local_auth requires activity to be a FragmentActivity", que es un
 * error dificil de rastrear porque no aparece hasta que alguien toca el boton.
 */
class MainActivity : FlutterFragmentActivity() {
    private val textRecognizer by lazy {
        TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
    }

    private companion object {
        const val RUNTIME_CHANNEL = "com.dlink.seniat/runtime"
        const val BCS_CHANNEL = "com.dlink.seniat/bcs"
        const val TEXT_CHANNEL = "com.dlink.seniat/text_recognition"

        // Tiene que coincidir con default_notification_channel_id del
        // AndroidManifest. Renombrarlo crea un canal nuevo y deja el viejo
        // huerfano en los Ajustes del usuario, con su configuracion.
        const val NOTIFICATION_CHANNEL_ID = "seniat_notices"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannel()
    }

    /**
     * Canal de las notificaciones push. Crearlo es idempotente: si ya existe,
     * Android conserva lo que el usuario haya ajustado y no cambia nada.
     *
     * IMPORTANCE_HIGH para que el aviso aparezca como banner y no solo en la
     * bandeja: una notificacion de una fiscalizacion o de un vencimiento que
     * nadie ve no sirve. minSdk es 26, asi que NotificationChannel siempre
     * existe y no hace falta chequear la version.
     */
    private fun createNotificationChannel() {
        val channel = NotificationChannel(
            NOTIFICATION_CHANNEL_ID,
            "Avisos del SENIAT",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Vencimientos, seguridad de tu cuenta y comunicaciones oficiales."
        }
        getSystemService(NotificationManager::class.java)
            .createNotificationChannel(channel)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Lee el texto de un cuadro NV21 con ML Kit. El cuadro solo vive en
        // memoria: no se guarda ninguna imagen.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            TEXT_CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method != "recognize") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val bytes = call.argument<ByteArray>("bytes")
            val width = call.argument<Int>("width")
            val height = call.argument<Int>("height")
            val rotation = call.argument<Int>("rotation")
            if (bytes == null || width == null || height == null || rotation == null) {
                result.error("OCR_BAD_FRAME", "Cuadro invalido.", null)
                return@setMethodCallHandler
            }
            val image = InputImage.fromByteArray(
                bytes,
                width,
                height,
                rotation,
                InputImage.IMAGE_FORMAT_NV21,
            )
            textRecognizer.process(image)
                .addOnSuccessListener { text -> result.success(text.text) }
                .addOnFailureListener { error ->
                    result.error("OCR_FAILED", error.message, null)
                }
        }

        // Fe de vida simulada de Apacuana (temporal, ver FaceDetectionChannel).
        FaceDetectionChannel.register(flutterEngine.dartExecutor.binaryMessenger) { runOnUiThread(it) }

        // Lector de codigos QR del lector de facturacion (permanente).
        BarcodeScanChannel.register(flutterEngine.dartExecutor.binaryMessenger)

        // Llave de firma del telefono en el AndroidKeyStore (certificado del
        // telefono, B1a).
        DeviceKeyChannel.register(flutterEngine.dartExecutor.binaryMessenger, this)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            RUNTIME_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isEmulator" -> result.success(isProbablyEmulator())
                "signingStatus" -> result.success(SigningCertificateCheck.status(this))
                "environmentSignals" -> {
                    // Fuera del hilo principal por el socket de EnvironmentSignals.
                    // result.success se llama una sola vez, en el hilo principal.
                    val emulator = runCatching { isProbablyEmulator() }.getOrDefault(false)
                    val started = runCatching {
                        Thread {
                            val signals = runCatching {
                                EnvironmentSignals.collect(emulator)
                            }.getOrDefault(emptyList())
                            Handler(Looper.getMainLooper())
                                .post { result.success(signals) }
                        }.start()
                    }.isSuccess
                    if (!started) result.success(emptyList<String>())
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BCS_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "faceVerify" -> {
                    val code = call.argument<String>("code")
                    if (code.isNullOrBlank()) {
                        result.error(
                            "BCS_INVALID_CODE",
                            "El codigo de transaccion esta vacio.",
                            null,
                        )
                        return@setMethodCallHandler
                    }

                    // Vacio deja el default del SDK (produccion). Si no
                    // coincide con el ambiente donde el backend creo la
                    // transaccion, BCS responde TRANSACTION_NOT_FOUND.
                    val environment = call.argument<String>("environment")
                    if (!environment.isNullOrBlank() &&
                        !BCSClient.setEnvironment(environment)
                    ) {
                        result.error(
                            "BCS_ENVIRONMENT_REJECTED",
                            "BCS rechazo el ambiente $environment.",
                            null,
                        )
                        return@setMethodCallHandler
                    }

                    val started = BCSClient.startVerify(
                        this,
                        code,
                        VerifyCallback { response ->
                            runOnUiThread { result.success(response.name) }
                        },
                    )
                    if (!started) {
                        result.error(
                            "BCS_START_FAILED",
                            "BCS no pudo iniciar la verificacion.",
                            null,
                        )
                    }
                }

                "setColors" -> {
                    val primary = call.argument<String>("primary")
                    val onPrimary = call.argument<String>("onPrimary")
                    if (primary == null || onPrimary == null) {
                        result.error(
                            "BCS_INVALID_COLORS",
                            "Faltan los colores de BCS.",
                            null,
                        )
                        return@setMethodCallHandler
                    }

                    result.success(BCSClient.setColors(primary, onPrimary))
                }

                else -> result.notImplemented()
            }
        }
    }

    /**
     * Usa las senales documentadas por Android para reconocer imagenes de
     * emulador. Un resultado dudoso queda en `false`; la simulacion adicional
     * se protege tambien con flavor dev y modo debug desde Dart.
     */
    private fun isProbablyEmulator(): Boolean {
        val fingerprint = Build.FINGERPRINT.lowercase()
        val model = Build.MODEL.lowercase()
        val manufacturer = Build.MANUFACTURER.lowercase()
        val brand = Build.BRAND.lowercase()
        val device = Build.DEVICE.lowercase()
        val product = Build.PRODUCT.lowercase()
        val hardware = Build.HARDWARE.lowercase()

        return fingerprint.startsWith("generic") ||
            fingerprint.contains("emulator") ||
            model.contains("google_sdk") ||
            model.contains("emulator") ||
            model.contains("android sdk built for") ||
            manufacturer.contains("genymotion") ||
            product.contains("sdk_gphone") ||
            product.contains("vbox86") ||
            hardware.contains("goldfish") ||
            hardware.contains("ranchu") ||
            (brand.startsWith("generic") && device.startsWith("generic"))
    }
}
