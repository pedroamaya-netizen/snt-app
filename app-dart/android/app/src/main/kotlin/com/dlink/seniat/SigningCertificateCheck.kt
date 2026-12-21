package com.dlink.seniat

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import java.security.MessageDigest

/**
 * Dice si el APK instalado esta firmado con un certificado de la lista permitida
 * del flavor (SEG-APP-003-03). La lista sale de signing-certs.json, que Gradle
 * deja en @string/allowed_signing_certs.
 *
 * Devuelve "official", "unofficial" o "unknown". Cualquier fallo, o una lista
 * vacia, es "unknown": nunca se concluye "unofficial" sin haber leido la firma.
 * No escribe nada en el log.
 */
object SigningCertificateCheck {
    const val OFFICIAL = "official"
    const val UNOFFICIAL = "unofficial"
    const val UNKNOWN = "unknown"

    fun status(context: Context): String {
        return try {
            val allowed = context.getString(R.string.allowed_signing_certs)
                .split(",")
                .map { it.trim() }
                .filter { it.isNotEmpty() }
                .toSet()
            val certs = installedCerts(context)
            statusFor(certs, allowed)
        } catch (_: Throwable) {
            UNKNOWN
        }
    }

    /** Funcion pura: huellas SHA-256 en hex minuscula contra la lista permitida. */
    fun statusFor(certs: List<ByteArray>, allowed: Set<String>): String {
        if (allowed.isEmpty() || certs.isEmpty()) return UNKNOWN
        val digest = MessageDigest.getInstance("SHA-256")
        val official = certs.any { cert ->
            digest.reset()
            toHex(digest.digest(cert)) in allowed
        }
        return if (official) OFFICIAL else UNOFFICIAL
    }

    @Suppress("DEPRECATION")
    private fun installedCerts(context: Context): List<ByteArray> {
        val pm = context.packageManager
        val name = context.packageName
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val info = pm.getPackageInfo(name, PackageManager.GET_SIGNING_CERTIFICATES)
            val signing = info.signingInfo ?: return emptyList()
            val signatures = if (signing.hasMultipleSigners()) {
                signing.apkContentsSigners
            } else {
                signing.signingCertificateHistory
            }
            return signatures?.map { it.toByteArray() } ?: emptyList()
        }
        val info = pm.getPackageInfo(name, PackageManager.GET_SIGNATURES)
        return info.signatures?.map { it.toByteArray() } ?: emptyList()
    }

    private fun toHex(bytes: ByteArray): String {
        val out = StringBuilder(bytes.size * 2)
        for (b in bytes) out.append("%02x".format(b.toInt() and 0xff))
        return out.toString()
    }
}
