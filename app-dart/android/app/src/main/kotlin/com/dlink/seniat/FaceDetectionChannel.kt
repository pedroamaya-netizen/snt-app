package com.dlink.seniat

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageFormat
import android.graphics.Matrix
import android.graphics.Rect
import android.graphics.YuvImage
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.face.FaceDetection
import com.google.mlkit.vision.face.FaceDetectorOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

/**
 * Deteccion de rostro con ML Kit para la fe de vida SIMULADA de Apacuana.
 *
 * Es temporal: cuando llegue el SDK de Apacuana (AWS Amplify) se borra este
 * archivo, su registro en MainActivity y la dependencia face-detection del
 * Gradle. Ver docs/features/invoicing.md.
 *
 * Los cuadros solo viven en memoria: nada se escribe en disco.
 */
object FaceDetectionChannel {
    private const val CHANNEL = "com.dlink.seniat/face_detection"

    private val detector by lazy {
        FaceDetection.getClient(
            FaceDetectorOptions.Builder()
                .setPerformanceMode(FaceDetectorOptions.PERFORMANCE_MODE_FAST)
                // Probabilidad de ojos abiertos: es lo que permite el reto de
                // parpadeo.
                .setClassificationMode(FaceDetectorOptions.CLASSIFICATION_MODE_ALL)
                .setMinFaceSize(0.2f)
                .build(),
        )
    }

    // La compresion a JPEG no va en el hilo de la UI.
    private val encoder = Executors.newSingleThreadExecutor()

    fun register(messenger: BinaryMessenger, runOnUi: (Runnable) -> Unit) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            val bytes = call.argument<ByteArray>("bytes")
            val width = call.argument<Int>("width")
            val height = call.argument<Int>("height")
            val rotation = call.argument<Int>("rotation")
            if (bytes == null || width == null || height == null || rotation == null) {
                result.error("FACE_BAD_FRAME", "Cuadro invalido.", null)
                return@setMethodCallHandler
            }
            when (call.method) {
                "detect" -> detect(bytes, width, height, rotation, result)
                "jpeg" -> {
                    val maxSide = call.argument<Int>("maxSide") ?: 720
                    encoder.execute {
                        try {
                            val jpeg = toJpeg(bytes, width, height, rotation, maxSide)
                            runOnUi(Runnable { result.success(jpeg) })
                        } catch (e: Exception) {
                            runOnUi(Runnable { result.error("FACE_JPEG_FAILED", e.message, null) })
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun detect(
        bytes: ByteArray,
        width: Int,
        height: Int,
        rotation: Int,
        result: MethodChannel.Result,
    ) {
        val image = InputImage.fromByteArray(bytes, width, height, rotation, InputImage.IMAGE_FORMAT_NV21)
        // Ancho del cuadro ya rotado, para medir que tan cerca esta el rostro.
        val uprightWidth = if (rotation % 180 == 0) width else height
        detector.process(image)
            .addOnSuccessListener { faces ->
                val face = faces.maxByOrNull { it.boundingBox.width() }
                result.success(
                    mapOf(
                        "faces" to faces.size,
                        "leftEyeOpen" to face?.leftEyeOpenProbability?.toDouble(),
                        "rightEyeOpen" to face?.rightEyeOpenProbability?.toDouble(),
                        "yaw" to face?.headEulerAngleY?.toDouble(),
                        "pitch" to face?.headEulerAngleX?.toDouble(),
                        "roll" to face?.headEulerAngleZ?.toDouble(),
                        "widthRatio" to face?.let { it.boundingBox.width().toDouble() / uprightWidth },
                    ),
                )
            }
            .addOnFailureListener { error -> result.error("FACE_FAILED", error.message, null) }
    }

    /** NV21 a JPEG derecho y reducido, sin dependencias: YuvImage + Bitmap. */
    private fun toJpeg(bytes: ByteArray, width: Int, height: Int, rotation: Int, maxSide: Int): ByteArray {
        val raw = ByteArrayOutputStream()
        YuvImage(bytes, ImageFormat.NV21, width, height, null).compressToJpeg(Rect(0, 0, width, height), 90, raw)
        val decoded = BitmapFactory.decodeByteArray(raw.toByteArray(), 0, raw.size())
        val scale = minOf(1f, maxSide.toFloat() / maxOf(width, height))
        val matrix = Matrix().apply {
            postScale(scale, scale)
            postRotate(rotation.toFloat())
        }
        val upright = Bitmap.createBitmap(decoded, 0, 0, decoded.width, decoded.height, matrix, true)
        val out = ByteArrayOutputStream()
        upright.compress(Bitmap.CompressFormat.JPEG, 80, out)
        decoded.recycle()
        if (upright !== decoded) upright.recycle()
        return out.toByteArray()
    }
}
