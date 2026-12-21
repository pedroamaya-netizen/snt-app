package com.dlink.seniat

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.DialogInterface
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyInfo
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import android.security.keystore.UserNotAuthenticatedException
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.security.GeneralSecurityException
import java.security.InvalidAlgorithmParameterException
import java.security.KeyFactory
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.PrivateKey
import java.security.Signature
import java.security.spec.ECGenParameterSpec

/**
 * Llave de firma del telefono, no exportable, en el AndroidKeyStore.
 *
 * Es la mitad "del telefono" del certificado de facturacion: la llave privada
 * nace aqui y nunca sale. Dart solo recibe la llave publica (para armar el CSR)
 * y las firmas.
 *
 * Autenticacion (API 28 o mas): cada uso de la llave exige una biometria
 * FUERTE en el momento. `sign` muestra el BiometricPrompt del framework con un
 * CryptoObject atado a la Signature, asi que la autorizacion vale para esa
 * firma y nada mas; el PIN o el patron del telefono no desbloquean la llave.
 * En API 30 o mas: `setUserAuthenticationParameters(0, AUTH_BIOMETRIC_STRONG)`;
 * en 28 y 29: `setUserAuthenticationValidityDurationSeconds(-1)`.
 *
 * API 26 y 27: el BiometricPrompt del framework no existe y no se agrega
 * ninguna dependencia (androidx.biometric), asi que la llave queda con la
 * ventana de 30 s de antes (biometria o credencial del telefono). `sign`
 * responde NOT_AUTHENTICATED y Dart confirma con local_auth y reintenta.
 *
 * Llaves heredadas (de ventana): la version anterior de la app (commit
 * 1b19a92) creaba la llave `seniat_invoicing_<RIF>` con una ventana de 30 s
 * (biometria fuerte o credencial del telefono). Su certificado ya existe en
 * Apacuana y pedirlo de nuevo es caro, asi que se sigue usando. `sign` lee el
 * `KeyInfo` de la llave: si pide autenticacion con
 * `userAuthenticationValidityDurationSeconds > 0` (ventana), muestra el
 * BiometricPrompt SIN CryptoObject y aceptando la credencial del telefono,
 * como aceptaba la llave (API 30 o mas: `setAllowedAuthenticators(
 * BIOMETRIC_STRONG or DEVICE_CREDENTIAL)`; API 29:
 * `setDeviceCredentialAllowed(true)`), y al confirmarse hace `initSign` y
 * firma dentro de la ventana. En API 26 a 28 (sin credencial en el
 * BiometricPrompt) firma directo: si la ventana no esta abierta responde
 * NOT_AUTHENTICATED y Dart confirma con local_auth y reintenta. Una llave
 * por uso (0 o -1) sigue con el CryptoObject. Si el `KeyInfo` no se puede
 * leer, la llave se trata como por uso.
 *
 * `setInvalidatedByBiometricEnrollment` queda en `false` A PROPOSITO: con
 * `true`, registrar una huella nueva mataria la llave en silencio y obligaria a
 * pedir el certificado completo de nuevo, porque el core todavia no deja pedir
 * solo el del telefono. Se activa cuando eso exista.
 *
 * Metodos: generate(alias) -> SubjectPublicKeyInfo DER; sign(alias, bytes,
 * title, subtitle, cancel) -> firma ECDSA SHA-256 en DER; exists(alias) ->
 * bool; delete(alias).
 *
 * Codigos de error: USER_CANCELED (cerro el dialogo), NOT_AUTHENTICATED (falta
 * autenticar), KEY_INVALIDATED, KEY_NOT_FOUND, NO_LOCK_SCREEN (sin bloqueo de
 * pantalla), NO_BIOMETRICS (sin biometria fuerte registrada), LOCKED_OUT
 * (demasiados intentos), BAD_ARGUMENTS, DEVICE_KEY_FAILED.
 */
object DeviceKeyChannel {
    private const val CHANNEL = "com.dlink.seniat/device_key"
    private const val PROVIDER = "AndroidKeyStore"
    private const val AUTH_WINDOW_SECONDS = 30

    fun register(messenger: BinaryMessenger, activity: Activity) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            val alias = call.argument<String>("alias")
            if (alias.isNullOrBlank()) {
                result.error("BAD_ARGUMENTS", "Falta el alias de la llave.", null)
                return@setMethodCallHandler
            }
            try {
                when (call.method) {
                    "generate" -> result.success(generate(activity, alias))
                    "sign" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        if (bytes == null) {
                            result.error("BAD_ARGUMENTS", "Faltan los bytes a firmar.", null)
                        } else {
                            val texts = PromptTexts(
                                title = call.argument<String>("title") ?: "",
                                subtitle = call.argument<String>("subtitle"),
                                cancel = call.argument<String>("cancel") ?: "",
                            )
                            sign(activity, alias, bytes, texts, Reply(result))
                        }
                    }
                    "exists" -> result.success(keyStore().containsAlias(alias))
                    "delete" -> {
                        val store = keyStore()
                        if (store.containsAlias(alias)) store.deleteEntry(alias)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                Reply(result).fail(e)
            }
        }
    }

    /** Textos del dialogo biometrico; los manda Dart, en espanol. */
    private class PromptTexts(val title: String, val subtitle: String?, val cancel: String)

    /** Responde a Dart una sola vez, aunque el dialogo llame varias. */
    private class Reply(private val result: MethodChannel.Result) {
        private var done = false

        fun success(value: Any?) {
            if (done) return
            done = true
            result.success(value)
        }

        fun error(code: String, message: String) {
            if (done) return
            done = true
            result.error(code, message, null)
        }

        fun fail(e: Exception) = when (e) {
            is UserNotAuthenticatedException ->
                error("NOT_AUTHENTICATED", "Falta autenticar al usuario.")
            is KeyPermanentlyInvalidatedException ->
                error("KEY_INVALIDATED", "La llave ya no es valida.")
            is KeyNotFoundException -> error("KEY_NOT_FOUND", "No hay llave con ese alias.")
            is NoLockScreenException ->
                error("NO_LOCK_SCREEN", "El telefono no tiene bloqueo de pantalla.")
            is NoBiometricsException ->
                error("NO_BIOMETRICS", "El telefono no tiene biometria fuerte registrada.")
            // Solo la clase: el mensaje del sistema no se manda a Dart.
            else -> error("DEVICE_KEY_FAILED", e.javaClass.simpleName)
        }
    }

    private class KeyNotFoundException : Exception()

    private class NoLockScreenException : Exception()

    private class NoBiometricsException : Exception()

    /** Si la llave pide biometria en cada uso (API 28 o mas). */
    private val perOperation: Boolean
        get() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.P

    private fun keyStore(): KeyStore =
        KeyStore.getInstance(PROVIDER).apply { load(null) }

    /**
     * Crea (reemplazando la que haya en ESE alias) la llave P-256 y devuelve
     * su SPKI DER. Dart solo la llama con alias temporales nuevos: nunca sobre
     * la llave de un certificado.
     *
     * Antes de crear revisa el bloqueo de pantalla y la biometria fuerte, para
     * no dejar una llave que despues no se podria usar.
     */
    private fun generate(context: Context, alias: String): ByteArray {
        val keyguard = context.getSystemService(KeyguardManager::class.java)
        if (keyguard == null || !keyguard.isDeviceSecure) throw NoLockScreenException()
        if (!hasStrongBiometrics(context)) throw NoBiometricsException()
        val store = keyStore()
        if (store.containsAlias(alias)) store.deleteEntry(alias)
        return try {
            generatePair(alias, strongBox = perOperation)
        } catch (e: Exception) {
            if (e is NoLockScreenException || e is NoBiometricsException) throw e
            // Sin StrongBox (o con un StrongBox que falla) se usa el TEE.
            generatePair(alias, strongBox = false)
        }
    }

    /**
     * Si hay biometria fuerte registrada. En API 28 no hay BiometricManager:
     * lo dice la creacion de la llave, que falla sin huella registrada.
     */
    @Suppress("DEPRECATION")
    private fun hasStrongBiometrics(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return true
        val manager = context.getSystemService(BiometricManager::class.java) ?: return false
        val answer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            manager.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_STRONG)
        } else {
            manager.canAuthenticate()
        }
        return answer == BiometricManager.BIOMETRIC_SUCCESS
    }

    private fun generatePair(alias: String, strongBox: Boolean): ByteArray {
        val builder = KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_SIGN)
            .setAlgorithmParameterSpec(ECGenParameterSpec("secp256r1"))
            .setDigests(KeyProperties.DIGEST_SHA256)
            .setUserAuthenticationRequired(true)
            // Ver el encabezado: apagado hasta poder pedir solo el
            // certificado del telefono.
            .setInvalidatedByBiometricEnrollment(false)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            builder.setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG)
        } else if (perOperation) {
            @Suppress("DEPRECATION")
            builder.setUserAuthenticationValidityDurationSeconds(-1)
        } else {
            @Suppress("DEPRECATION")
            builder.setUserAuthenticationValidityDurationSeconds(AUTH_WINDOW_SECONDS)
        }
        if (strongBox && perOperation) {
            builder.setIsStrongBoxBacked(true)
        }
        val generator = KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, PROVIDER)
        try {
            generator.initialize(builder.build())
            return generator.generateKeyPair().public.encoded
        } catch (e: IllegalStateException) {
            // Sin bloqueo de pantalla, o (por uso) sin biometria registrada.
            throw if (perOperation) NoBiometricsException() else NoLockScreenException()
        } catch (e: InvalidAlgorithmParameterException) {
            if (e.cause is IllegalStateException) {
                throw if (perOperation) NoBiometricsException() else NoLockScreenException()
            }
            throw e
        }
    }

    private fun sign(
        activity: Activity,
        alias: String,
        bytes: ByteArray,
        texts: PromptTexts,
        reply: Reply,
    ) {
        val key = keyStore().getKey(alias, null) as? PrivateKey
            ?: throw KeyNotFoundException()
        val signature = Signature.getInstance("SHA256withECDSA")
        if (isTimeBound(key)) {
            signWithinWindow(activity, key, signature, bytes, texts, reply)
            return
        }
        // Con la llave invalidada, esto lanza KeyPermanentlyInvalidatedException.
        signature.initSign(key)
        if (!perOperation) {
            // API 26-27: la ventana de 30 s ya tiene que estar abierta.
            signature.update(bytes)
            reply.success(signature.sign())
            return
        }
        prompt(activity, texts, reply, signature) { unlocked ->
            val signer = unlocked ?: signature
            signer.update(bytes)
            signer.sign()
        }
    }

    /**
     * Si [key] se desbloquea por una ventana de tiempo y no por uso: pide
     * autenticacion y `KeyInfo.userAuthenticationValidityDurationSeconds` es
     * mayor que 0 (las heredadas y las de API 26-27 tienen 30; las por uso, 0
     * o -1). Si el `KeyInfo` no se puede leer, `false`: se firma como por uso.
     */
    private fun isTimeBound(key: PrivateKey): Boolean {
        val info = try {
            KeyFactory.getInstance(key.algorithm, PROVIDER)
                .getKeySpec(key, KeyInfo::class.java)
        } catch (e: GeneralSecurityException) {
            return false
        }
        return info.isUserAuthenticationRequired &&
            info.userAuthenticationValidityDurationSeconds > 0
    }

    /**
     * Firma con una llave de ventana (ver el encabezado). En API 29 o mas
     * abre la ventana con el BiometricPrompt sin CryptoObject, aceptando la
     * credencial del telefono; en 26 a 28 la abre Dart con local_auth.
     */
    private fun signWithinWindow(
        activity: Activity,
        key: PrivateKey,
        signature: Signature,
        bytes: ByteArray,
        texts: PromptTexts,
        reply: Reply,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            // Sin la ventana abierta, initSign lanza
            // UserNotAuthenticatedException -> NOT_AUTHENTICATED.
            signature.initSign(key)
            signature.update(bytes)
            reply.success(signature.sign())
            return
        }
        prompt(activity, texts, reply, crypto = null) {
            signature.initSign(key)
            signature.update(bytes)
            signature.sign()
        }
    }

    /**
     * Pide la autenticacion y firma al confirmarla con [onAuthenticated], que
     * recibe la Signature desbloqueada por el CryptoObject (o `null`).
     *
     * Con [crypto], biometria fuerte atada a esa Signature (llave por uso).
     * Sin [crypto], biometria fuerte o credencial del telefono, para abrir la
     * ventana de una llave heredada (solo API 29 o mas).
     */
    private fun prompt(
        activity: Activity,
        texts: PromptTexts,
        reply: Reply,
        crypto: Signature?,
        onAuthenticated: (Signature?) -> ByteArray,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return
        val executor = activity.mainExecutor
        val builder = BiometricPrompt.Builder(activity).setTitle(texts.title)
        texts.subtitle?.let { builder.setSubtitle(it) }
        if (crypto == null) {
            // Con la credencial permitida el sistema pone su propio boton y
            // no admite uno negativo; cancelar llega como USER_CANCELED.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                builder.setAllowedAuthenticators(
                    BiometricManager.Authenticators.BIOMETRIC_STRONG or
                        BiometricManager.Authenticators.DEVICE_CREDENTIAL,
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                @Suppress("DEPRECATION")
                builder.setDeviceCredentialAllowed(true)
            }
        } else {
            builder.setNegativeButton(texts.cancel, executor) { _: DialogInterface, _: Int ->
                reply.error("USER_CANCELED", "La persona cancelo.")
            }
        }
        val callback = object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                try {
                    reply.success(onAuthenticated(result.cryptoObject?.signature))
                } catch (e: Exception) {
                    reply.fail(e)
                }
            }

            override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                when (errorCode) {
                    BiometricPrompt.BIOMETRIC_ERROR_USER_CANCELED,
                    BiometricPrompt.BIOMETRIC_ERROR_CANCELED,
                    BiometricPrompt.BIOMETRIC_ERROR_TIMEOUT,
                    -> reply.error("USER_CANCELED", "La persona cancelo.")
                    BiometricPrompt.BIOMETRIC_ERROR_NO_BIOMETRICS,
                    BiometricPrompt.BIOMETRIC_ERROR_HW_NOT_PRESENT,
                    BiometricPrompt.BIOMETRIC_ERROR_HW_UNAVAILABLE,
                    -> reply.error("NO_BIOMETRICS", "Sin biometria fuerte.")
                    BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT,
                    BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT_PERMANENT,
                    -> reply.error("LOCKED_OUT", "Demasiados intentos.")
                    BiometricPrompt.BIOMETRIC_ERROR_NO_DEVICE_CREDENTIAL,
                    -> reply.error("NO_LOCK_SCREEN", "Sin bloqueo de pantalla.")
                    else -> reply.error("NOT_AUTHENTICATED", "Falta autenticar al usuario.")
                }
            }
        }
        val cancel = CancellationSignal()
        if (crypto == null) {
            builder.build().authenticate(cancel, executor, callback)
        } else {
            builder.build().authenticate(
                BiometricPrompt.CryptoObject(crypto),
                cancel,
                executor,
                callback,
            )
        }
    }
}
