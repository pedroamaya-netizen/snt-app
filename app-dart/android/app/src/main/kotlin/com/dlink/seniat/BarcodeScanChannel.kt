package com.dlink.seniat

import com.google.mlkit.vision.barcode.BarcodeScannerOptions
import com.google.mlkit.vision.barcode.BarcodeScanning
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.common.InputImage
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Lector de codigos QR con ML Kit para el lector de facturacion.
 *
 * Recibe un cuadro NV21 y devuelve el texto de cada codigo QR que encuentre.
 * Que hacer con el texto lo decide Dart. Los cuadros solo viven en memoria:
 * nada se escribe en disco.
 */
object BarcodeScanChannel {
    private const val CHANNEL = "com.dlink.seniat/barcode"

    private val scanner by lazy {
        BarcodeScanning.getClient(
            BarcodeScannerOptions.Builder()
                .setBarcodeFormats(Barcode.FORMAT_QR_CODE)
                .build(),
        )
    }

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method != "scan") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val bytes = call.argument<ByteArray>("bytes")
            val width = call.argument<Int>("width")
            val height = call.argument<Int>("height")
            val rotation = call.argument<Int>("rotation")
            if (bytes == null || width == null || height == null || rotation == null) {
                result.error("BARCODE_BAD_FRAME", "Cuadro invalido.", null)
                return@setMethodCallHandler
            }
            val image = InputImage.fromByteArray(bytes, width, height, rotation, InputImage.IMAGE_FORMAT_NV21)
            scanner.process(image)
                .addOnSuccessListener { codes -> result.success(codes.mapNotNull { it.rawValue }) }
                .addOnFailureListener { error -> result.error("BARCODE_FAILED", error.message, null) }
        }
    }
}
