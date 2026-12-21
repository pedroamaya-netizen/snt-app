import Flutter
import Foundation
import LocalAuthentication
import Security

/// Llave de firma del telefono, no exportable, en el Secure Enclave.
///
/// Par de `DeviceKeyChannel.kt` en Android, con el mismo canal, metodos y
/// codigos de error: Dart (`PlatformSigningKeyService`) no distingue la
/// plataforma. La llave privada nace en el Secure Enclave y nunca sale; Dart
/// solo recibe la llave publica (SubjectPublicKeyInfo DER, para armar el CSR)
/// y las firmas.
///
/// Autenticacion: cada firma exige Face ID o Touch ID en el momento
/// (`.biometryAny`). Se usa `.biometryAny` y no `.biometryCurrentSet` A
/// PROPOSITO, igual que `setInvalidatedByBiometricEnrollment(false)` en
/// Android: registrar otro rostro o huella no debe matar la llave, porque el
/// core todavia no deja pedir solo el certificado del telefono.
///
/// Metodos: generate(alias) -> SPKI DER; sign(alias, bytes, title, subtitle,
/// cancel) -> firma ECDSA SHA-256 en DER; exists(alias) -> bool;
/// delete(alias).
///
/// Codigos de error: USER_CANCELED, NOT_AUTHENTICATED, KEY_NOT_FOUND,
/// NO_LOCK_SCREEN, NO_BIOMETRICS, LOCKED_OUT, BAD_ARGUMENTS,
/// DEVICE_KEY_FAILED. En el simulador no hay Secure Enclave: generate
/// responde DEVICE_KEY_FAILED y el alta sigue sin certificado del telefono.
enum DeviceKeyChannel {
  static let name = "com.dlink.seniat/device_key"

  /// Encabezado DER de un SubjectPublicKeyInfo EC P-256 (id-ecPublicKey,
  /// prime256v1, BIT STRING de 66 bytes). Le sigue el punto sin comprimir
  /// (0x04 || X || Y) que devuelve `SecKeyCopyExternalRepresentation`.
  private static let spkiHeaderP256: [UInt8] = [
    0x30, 0x59, 0x30, 0x13, 0x06, 0x07, 0x2A, 0x86, 0x48, 0xCE, 0x3D, 0x02,
    0x01, 0x06, 0x08, 0x2A, 0x86, 0x48, 0xCE, 0x3D, 0x03, 0x01, 0x07, 0x03,
    0x42, 0x00,
  ]

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: name, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      let arguments = call.arguments as? [String: Any] ?? [:]
      guard let alias = arguments["alias"] as? String, !alias.isEmpty else {
        result(FlutterError(code: "BAD_ARGUMENTS", message: "Falta el alias de la llave.", details: nil))
        return
      }
      switch call.method {
      case "generate":
        reply(result) { try generate(alias: alias) }
      case "sign":
        guard let bytes = arguments["bytes"] as? FlutterStandardTypedData else {
          result(FlutterError(code: "BAD_ARGUMENTS", message: "Faltan los bytes a firmar.", details: nil))
          return
        }
        let title = arguments["title"] as? String ?? ""
        let subtitle = arguments["subtitle"] as? String
        let cancel = arguments["cancel"] as? String ?? ""
        // La firma muestra Face ID y bloquea hasta que el usuario responde:
        // fuera del hilo principal.
        DispatchQueue.global(qos: .userInitiated).async {
          let outcome = Result {
            try sign(alias: alias, data: bytes.data, title: title, subtitle: subtitle, cancel: cancel)
          }
          DispatchQueue.main.async { reply(result) { try outcome.get() } }
        }
      case "exists":
        result(exists(alias: alias))
      case "delete":
        SecItemDelete(keyQuery(alias: alias) as CFDictionary)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private struct ChannelError: Error {
    let code: String
    let message: String
  }

  private static func reply(_ result: FlutterResult, _ body: () throws -> Any?) {
    do {
      result(try body())
    } catch let e as ChannelError {
      result(FlutterError(code: e.code, message: e.message, details: nil))
    } catch {
      // Solo el tipo: el mensaje del sistema no se manda a Dart.
      result(FlutterError(code: "DEVICE_KEY_FAILED", message: String(describing: type(of: error)), details: nil))
    }
  }

  private static func tag(_ alias: String) -> Data {
    Data("com.dlink.seniat.device_key.\(alias)".utf8)
  }

  private static func keyQuery(alias: String) -> [String: Any] {
    [
      kSecClass as String: kSecClassKey,
      kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
      kSecAttrApplicationTag as String: tag(alias),
    ]
  }

  /// Crea (reemplazando la que haya en ESE alias) la llave P-256 y devuelve
  /// su SPKI DER. Antes revisa el codigo del telefono y la biometria, para no
  /// dejar una llave que despues no se podria usar.
  private static func generate(alias: String) throws -> FlutterStandardTypedData {
    var policyError: NSError?
    if !LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &policyError) {
      throw mapLocalAuthentication(policyError)
    }
    SecItemDelete(keyQuery(alias: alias) as CFDictionary)

    var cfError: Unmanaged<CFError>?
    guard
      let access = SecAccessControlCreateWithFlags(
        kCFAllocatorDefault,
        kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly,
        [.privateKeyUsage, .biometryAny],
        &cfError
      )
    else {
      throw ChannelError(code: "DEVICE_KEY_FAILED", message: "SecAccessControl")
    }
    let attributes: [String: Any] = [
      kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
      kSecAttrKeySizeInBits as String: 256,
      kSecAttrTokenID as String: kSecAttrTokenIDSecureEnclave,
      kSecPrivateKeyAttrs as String: [
        kSecAttrIsPermanent as String: true,
        kSecAttrApplicationTag as String: tag(alias),
        kSecAttrAccessControl as String: access,
      ],
    ]
    guard let privateKey = SecKeyCreateRandomKey(attributes as CFDictionary, &cfError) else {
      throw ChannelError(code: "DEVICE_KEY_FAILED", message: "SecKeyCreateRandomKey")
    }
    guard
      let publicKey = SecKeyCopyPublicKey(privateKey),
      let point = SecKeyCopyExternalRepresentation(publicKey, &cfError) as Data?,
      point.count == 65
    else {
      throw ChannelError(code: "DEVICE_KEY_FAILED", message: "SecKeyCopyExternalRepresentation")
    }
    return FlutterStandardTypedData(bytes: Data(spkiHeaderP256) + point)
  }

  private static func sign(
    alias: String,
    data: Data,
    title: String,
    subtitle: String?,
    cancel: String
  ) throws -> FlutterStandardTypedData {
    let context = LAContext()
    let reason = [title, subtitle].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "\n")
    context.localizedReason = reason.isEmpty ? " " : reason
    if !cancel.isEmpty { context.localizedCancelTitle = cancel }

    var query = keyQuery(alias: alias)
    query[kSecAttrKeyClass as String] = kSecAttrKeyClassPrivate
    query[kSecReturnRef as String] = true
    query[kSecUseAuthenticationContext as String] = context
    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    guard status == errSecSuccess, let found = item else {
      throw status == errSecItemNotFound
        ? ChannelError(code: "KEY_NOT_FOUND", message: "No hay llave con ese alias.")
        : ChannelError(code: "DEVICE_KEY_FAILED", message: "SecItemCopyMatching \(status)")
    }
    let key = found as! SecKey

    var cfError: Unmanaged<CFError>?
    guard
      let signature = SecKeyCreateSignature(
        key, .ecdsaSignatureMessageX962SHA256, data as CFData, &cfError
      ) as Data?
    else {
      throw mapSignatureError(cfError?.takeRetainedValue())
    }
    return FlutterStandardTypedData(bytes: signature)
  }

  /// Si existe la llave, sin pedir Face ID.
  private static func exists(alias: String) -> Bool {
    let context = LAContext()
    context.interactionNotAllowed = true
    var query = keyQuery(alias: alias)
    query[kSecAttrKeyClass as String] = kSecAttrKeyClassPrivate
    query[kSecReturnAttributes as String] = true
    query[kSecUseAuthenticationContext as String] = context
    let status = SecItemCopyMatching(query as CFDictionary, nil)
    return status == errSecSuccess || status == errSecInteractionNotAllowed
  }

  private static func mapLocalAuthentication(_ error: NSError?) -> ChannelError {
    switch error.flatMap({ LAError.Code(rawValue: $0.code) }) {
    case .passcodeNotSet:
      return ChannelError(code: "NO_LOCK_SCREEN", message: "El telefono no tiene codigo.")
    case .biometryLockout:
      return ChannelError(code: "LOCKED_OUT", message: "Demasiados intentos.")
    default:
      return ChannelError(code: "NO_BIOMETRICS", message: "El telefono no tiene Face ID o Touch ID registrado.")
    }
  }

  private static func mapSignatureError(_ error: CFError?) -> ChannelError {
    guard let cfError = error else {
      return ChannelError(code: "DEVICE_KEY_FAILED", message: "SecKeyCreateSignature")
    }
    let error = cfError as Error as NSError
    if error.domain == NSOSStatusErrorDomain && error.code == Int(errSecUserCanceled) {
      return ChannelError(code: "USER_CANCELED", message: "El usuario cancelo.")
    }
    if error.domain == LAErrorDomain {
      switch LAError.Code(rawValue: error.code) {
      case .userCancel, .appCancel, .systemCancel, .userFallback:
        return ChannelError(code: "USER_CANCELED", message: "El usuario cancelo.")
      case .biometryLockout:
        return ChannelError(code: "LOCKED_OUT", message: "Demasiados intentos.")
      case .authenticationFailed:
        return ChannelError(code: "NOT_AUTHENTICATED", message: "Falta autenticar al usuario.")
      case .biometryNotEnrolled, .biometryNotAvailable:
        return ChannelError(code: "NO_BIOMETRICS", message: "Sin Face ID o Touch ID.")
      default:
        break
      }
    }
    return ChannelError(code: "DEVICE_KEY_FAILED", message: "SecKeyCreateSignature \(error.code)")
  }
}
