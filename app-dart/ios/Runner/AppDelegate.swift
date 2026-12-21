import CoreVideo
import Flutter
import UIKit
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var activeBcsClient: NSObject?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    DeviceKeyChannel.register(messenger: engineBridge.applicationRegistrar.messenger())

    // Lector de codigos QR del lector de facturacion.
    BarcodeScanChannel.register(messenger: engineBridge.applicationRegistrar.messenger())

    let runtimeChannel = FlutterMethodChannel(
      name: "com.dlink.seniat/runtime",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    runtimeChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "isEmulator":
        #if targetEnvironment(simulator)
          result(true)
        #else
          result(false)
        #endif
      case "environmentSignals":
        EnvironmentSignals.collect { result($0) }
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let textChannel = FlutterMethodChannel(
      name: "com.dlink.seniat/text_recognition",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    textChannel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "recognize" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.recognizeText(call.arguments, result: result)
    }

    let bcsChannel = FlutterMethodChannel(
      name: "com.dlink.seniat/bcs",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    bcsChannel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(
          FlutterError(
            code: "BCS_BRIDGE_UNAVAILABLE",
            message: "El bridge de BCS no esta disponible.",
            details: nil
          )
        )
        return
      }

      self.bcsDebugLog("MethodChannel recibio \(call.method)")

      switch call.method {
      case "faceVerify":
        guard
          let arguments = call.arguments as? [String: Any],
          let code = arguments["code"] as? String,
          !code.isEmpty
        else {
          self.bcsDebugLog("faceVerify rechazo un codigo vacio")
          result(
            FlutterError(
              code: "BCS_INVALID_CODE",
              message: "El codigo de transaccion esta vacio.",
              details: nil
            )
          )
          return
        }

        guard let viewController = self.activeViewController() else {
          self.bcsDebugLog("faceVerify no encontro un UIViewController activo")
          result(
            FlutterError(
              code: "BCS_NO_VIEW_CONTROLLER",
              message: "No se encontro un controlador para presentar BCS.",
              details: nil
            )
          )
          return
        }

        guard
          let sdkClientClass = NSClassFromString(
            "bcssdk.BcsSdkClient"
          ) as? NSObject.Type
        else {
          self.bcsDebugLog("faceVerify no encontro bcssdk.BcsSdkClient")
          result(
            FlutterError(
              code: "BCS_CLASS_NOT_FOUND",
              message: "BcsSdkClient no esta disponible.",
              details: nil
            )
          )
          return
        }

        let client = sdkClientClass.init()

        // Vacio deja el default del SDK (produccion). Si no coincide con el
        // ambiente donde el backend creo la transaccion, BCS responde
        // TRANSACTION_NOT_FOUND apenas abre.
        let environment = arguments["environment"] as? String ?? ""
        if !environment.isEmpty {
          let environmentSelector = NSSelectorFromString(
            "setEnvironmentWithEnvironment:"
          )
          guard client.responds(to: environmentSelector) else {
            self.bcsDebugLog("faceVerify no encontro setEnvironment en el SDK")
            result(
              FlutterError(
                code: "BCS_METHOD_NOT_FOUND",
                message: "BCS no expone setEnvironment.",
                details: nil
              )
            )
            return
          }

          typealias SetEnvironment = @convention(c) (
            AnyObject,
            Selector,
            String
          ) -> Bool
          let setEnvironment = unsafeBitCast(
            client.method(for: environmentSelector),
            to: SetEnvironment.self
          )
          let applied = setEnvironment(client, environmentSelector, environment)
          self.bcsDebugLog(
            "BCS setEnvironment(\(environment)) retorno applied=\(applied)"
          )
          guard applied else {
            result(
              FlutterError(
                code: "BCS_ENVIRONMENT_REJECTED",
                message: "BCS rechazo el ambiente \(environment).",
                details: nil
              )
            )
            return
          }
        }

        let selector = NSSelectorFromString(
          "startVerifyFrom:code:completion:"
        )
        guard client.responds(to: selector) else {
          self.bcsDebugLog("faceVerify no encontro startVerify en el SDK")
          result(
            FlutterError(
              code: "BCS_METHOD_NOT_FOUND",
              message: "BCS no expone startVerify.",
              details: nil
            )
          )
          return
        }

        self.activeBcsClient = client
        let completion: (String) -> Void = { [weak self] response in
          self?.bcsDebugLog("faceVerify callback=\(response)")
          self?.activeBcsClient = nil
          result(response)
        }

        typealias StartVerify = @convention(c) (
          AnyObject,
          Selector,
          UIViewController,
          String,
          @escaping (String) -> Void
        ) -> Bool
        let implementation = unsafeBitCast(
          client.method(for: selector),
          to: StartVerify.self
        )
        self.bcsDebugLog(
          "Invocando BCS startVerify; codeLength=\(code.count)"
        )
        let started = implementation(
          client,
          selector,
          viewController,
          code,
          completion
        )
        self.bcsDebugLog("BCS startVerify retorno started=\(started)")
        if !started {
          self.activeBcsClient = nil
          result(
            FlutterError(
              code: "BCS_START_FAILED",
              message: "BCS no pudo iniciar la verificacion.",
              details: nil
            )
          )
        }

      case "setColors":
        guard
          let arguments = call.arguments as? [String: Any],
          let primary = arguments["primary"] as? String,
          let onPrimary = arguments["onPrimary"] as? String
        else {
          self.bcsDebugLog("setColors recibio argumentos incompletos")
          result(
            FlutterError(
              code: "BCS_INVALID_COLORS",
              message: "Faltan los colores de BCS.",
              details: nil
            )
          )
          return
        }

        guard
          let sdkClientClass = NSClassFromString(
            "bcssdk.BcsSdkClient"
          ) as? NSObject.Type
        else {
          self.bcsDebugLog("setColors no encontro bcssdk.BcsSdkClient")
          result(
            FlutterError(
              code: "BCS_CLASS_NOT_FOUND",
              message: "BcsSdkClient no esta disponible.",
              details: nil
            )
          )
          return
        }

        let client = sdkClientClass.init()
        let selector = NSSelectorFromString(
          "setColorsWithPrimary:onPrimary:"
        )
        guard client.responds(to: selector) else {
          self.bcsDebugLog("setColors no encontro el metodo en el SDK")
          result(
            FlutterError(
              code: "BCS_METHOD_NOT_FOUND",
              message: "BCS no expone setColors.",
              details: nil
            )
          )
          return
        }

        typealias SetColors = @convention(c) (
          AnyObject,
          Selector,
          String,
          String
        ) -> Bool
        let implementation = unsafeBitCast(
          client.method(for: selector),
          to: SetColors.self
        )
        let applied = implementation(client, selector, primary, onPrimary)
        self.bcsDebugLog("BCS setColors retorno applied=\(applied)")
        result(applied)

      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func bcsDebugLog(_ message: String) {
    #if DEBUG
      print("[BCS][iOS] \(message)")
    #endif
  }

  private func activeViewController() -> UIViewController? {
    let root = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows)
      .first(where: \.isKeyWindow)?
      .rootViewController

    return visibleViewController(from: root)
  }

  private func visibleViewController(
    from viewController: UIViewController?
  ) -> UIViewController? {
    if let presented = viewController?.presentedViewController {
      return visibleViewController(from: presented)
    }
    if let navigation = viewController as? UINavigationController {
      return visibleViewController(from: navigation.visibleViewController)
    }
    if let tabs = viewController as? UITabBarController {
      return visibleViewController(from: tabs.selectedViewController)
    }
    return viewController
  }

  /// Lee el texto de un cuadro BGRA con Apple Vision. El cuadro solo vive en
  /// memoria: no se guarda ninguna imagen.
  private func recognizeText(_ arguments: Any?, result: @escaping FlutterResult) {
    guard
      let arguments = arguments as? [String: Any],
      let bytes = arguments["bytes"] as? FlutterStandardTypedData,
      let width = arguments["width"] as? Int,
      let height = arguments["height"] as? Int,
      let bytesPerRow = arguments["bytesPerRow"] as? Int,
      let rotation = arguments["rotation"] as? Int
    else {
      result(FlutterError(code: "OCR_BAD_FRAME", message: "Cuadro invalido.", details: nil))
      return
    }

    let orientation: CGImagePropertyOrientation
    switch rotation {
    case 90: orientation = .right
    case 180: orientation = .down
    case 270: orientation = .left
    default: orientation = .up
    }

    DispatchQueue.global(qos: .userInitiated).async {
      var failure: Error?
      var lines: [String] = []
      var data = bytes.data
      data.withUnsafeMutableBytes { (raw: UnsafeMutableRawBufferPointer) in
        var buffer: CVPixelBuffer?
        CVPixelBufferCreateWithBytes(
          kCFAllocatorDefault, width, height, kCVPixelFormatType_32BGRA,
          raw.baseAddress!, bytesPerRow, nil, nil, nil, &buffer
        )
        guard let buffer else { return }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        // La correccion de idioma cambia digitos por palabras parecidas.
        request.usesLanguageCorrection = false
        do {
          try VNImageRequestHandler(
            cvPixelBuffer: buffer, orientation: orientation, options: [:]
          ).perform([request])
          lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        } catch {
          failure = error
        }
      }

      DispatchQueue.main.async {
        if let failure {
          result(
            FlutterError(
              code: "OCR_FAILED", message: failure.localizedDescription, details: nil
            )
          )
        } else {
          result(lines.joined(separator: "\n"))
        }
      }
    }
  }
}
