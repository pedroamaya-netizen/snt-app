import CoreVideo
import Flutter
import Foundation
import Vision

/// Lector de codigos QR con Apple Vision para el lector de facturacion.
///
/// Par de `BarcodeScanChannel.kt` en Android, con el mismo canal, metodo y
/// codigos de error: Dart (`PlatformQrScannerService`) no distingue la
/// plataforma. Recibe un cuadro BGRA de la camara y devuelve el texto de cada
/// codigo QR que encuentre; que hacer con el texto lo decide Dart. Los cuadros
/// solo viven en memoria: nada se escribe en disco.
///
/// Metodo: scan(bytes, width, height, bytesPerRow, rotation) -> [String].
/// Codigos de error: BARCODE_BAD_FRAME, BARCODE_FAILED.
enum BarcodeScanChannel {
  static let name = "com.dlink.seniat/barcode"

  /// Una cola serie: Dart ya manda un cuadro a la vez, y asi dos lecturas
  /// nunca compiten por la CPU.
  private static let queue = DispatchQueue(
    label: "com.dlink.seniat.barcode", qos: .userInitiated
  )

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: name, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "scan" else {
        result(FlutterMethodNotImplemented)
        return
      }
      scan(call.arguments, result: result)
    }
  }

  private static func scan(_ arguments: Any?, result: @escaping FlutterResult) {
    guard
      let arguments = arguments as? [String: Any],
      let bytes = arguments["bytes"] as? FlutterStandardTypedData,
      let width = arguments["width"] as? Int,
      let height = arguments["height"] as? Int,
      let bytesPerRow = arguments["bytesPerRow"] as? Int,
      let rotation = arguments["rotation"] as? Int,
      width > 0, height > 0, bytesPerRow >= width * 4,
      bytes.data.count >= bytesPerRow * height
    else {
      result(FlutterError(code: "BARCODE_BAD_FRAME", message: "Cuadro invalido.", details: nil))
      return
    }

    let orientation: CGImagePropertyOrientation
    switch rotation {
    case 90: orientation = .right
    case 180: orientation = .down
    case 270: orientation = .left
    default: orientation = .up
    }

    queue.async {
      var failure: Error?
      var codes: [String] = []
      var data = bytes.data
      data.withUnsafeMutableBytes { (raw: UnsafeMutableRawBufferPointer) in
        guard let base = raw.baseAddress else { return }
        var buffer: CVPixelBuffer?
        // Sin copia: el buffer apunta a `data`, que vive hasta el final de
        // este bloque, y Vision termina antes (perform es sincrono).
        CVPixelBufferCreateWithBytes(
          kCFAllocatorDefault, width, height, kCVPixelFormatType_32BGRA,
          base, bytesPerRow, nil, nil, nil, &buffer
        )
        guard let buffer else {
          failure = NSError(
            domain: name, code: 1,
            userInfo: [NSLocalizedDescriptionKey: "No se pudo armar el cuadro."]
          )
          return
        }

        let request = VNDetectBarcodesRequest()
        request.symbologies = [.qr]
        do {
          try VNImageRequestHandler(
            cvPixelBuffer: buffer, orientation: orientation, options: [:]
          ).perform([request])
          codes = (request.results ?? []).compactMap(\.payloadStringValue)
        } catch {
          failure = error
        }
      }

      DispatchQueue.main.async {
        if let failure {
          result(
            FlutterError(
              code: "BARCODE_FAILED", message: failure.localizedDescription, details: nil
            )
          )
        } else {
          result(codes)
        }
      }
    }
  }
}
