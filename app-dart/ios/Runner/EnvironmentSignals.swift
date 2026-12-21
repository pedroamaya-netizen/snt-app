import Darwin
import Foundation
import MachO

/// Senales del entorno de ejecucion para SEG-APP-003-01.
///
/// Devuelve solo los textos `root`, `hooking`, `debugger` y `emulator`: nunca
/// rutas ni detalles, y no escribe en el log. Cada comprobacion corre aislada y
/// devuelve falso ante cualquier fallo, asi una que falla no oculta otra.
enum EnvironmentSignals {
  /// Rutas propias de un jailbreak. No incluye `/bin/bash`: en el simulador y
  /// en una app de iPhone sobre Mac ese archivo existe sin que haya jailbreak.
  private static let jailbreakPaths = [
    "/Applications/Cydia.app",
    "/Applications/Sileo.app",
    "/var/jb",
    "/etc/apt",
    "/usr/sbin/sshd",
  ]

  /// Marcadores de imagenes de jailbreak (se comparan con el nombre de archivo).
  private static let rootImageMarkers = [
    "mobilesubstrate", "libhooker", "tweakinject", "ellekit",
  ]

  /// Marcadores de Frida (se comparan con el nombre de archivo).
  private static let hookingImageMarkers = ["frida", "fridagadget"]

  /// Calcula las senales y responde en la cola principal con `completion`.
  static func collect(completion: @escaping ([String]) -> Void) {
    DispatchQueue.global(qos: .userInitiated).async {
      let signals = collect()
      DispatchQueue.main.async { completion(signals) }
    }
  }

  /// Calcula las senales de forma sincrona.
  static func collect() -> [String] {
    var signals: [String] = []
    let simulated = isSimulatedOrOnMac()

    // Los archivos del anfitrion Mac no dicen nada sobre un jailbreak.
    let rooted = !simulated && (hasJailbreakPath() || canWriteOutsideSandbox())
    if rooted || hasLoadedImage(matching: rootImageMarkers) {
      signals.append("root")
    }
    if hasLoadedImage(matching: hookingImageMarkers) || fridaPortOpen() {
      signals.append("hooking")
    }
    if isBeingTraced() {
      signals.append("debugger")
    }
    if simulated {
      signals.append("emulator")
    }
    return signals
  }

  private static func isSimulatedOrOnMac() -> Bool {
    #if targetEnvironment(simulator)
      return true
    #else
      return ProcessInfo.processInfo.isiOSAppOnMac
    #endif
  }

  private static func hasJailbreakPath() -> Bool {
    for path in jailbreakPaths {
      var info = stat()
      if lstat(path, &info) == 0 { return true }
    }
    return false
  }

  /// En un iPhone sin jailbreak la sandbox niega esta escritura.
  private static func canWriteOutsideSandbox() -> Bool {
    let path = "/private/jailbreak_check"
    let descriptor = open(path, O_WRONLY | O_CREAT | O_EXCL, 0o600)
    if descriptor < 0 { return false }
    close(descriptor)
    unlink(path)
    return true
  }

  /// Busca marcadores solo en el nombre de archivo de cada imagen cargada,
  /// nunca en la ruta completa: las rutas de la app llevan UUID al azar.
  private static func hasLoadedImage(matching markers: [String]) -> Bool {
    let count = _dyld_image_count()
    var index: UInt32 = 0
    while index < count {
      if let cName = _dyld_get_image_name(index) {
        let path = String(cString: cName)
        let name = path.split(separator: "/").last.map(String.init) ?? path
        let lowered = name.lowercased()
        if markers.contains(where: { lowered.contains($0) }) { return true }
      }
      index += 1
    }
    return false
  }

  /// Conexion TCP no bloqueante a 127.0.0.1:27042 con 150 ms de espera.
  private static func fridaPortOpen() -> Bool {
    let descriptor = socket(AF_INET, SOCK_STREAM, 0)
    if descriptor < 0 { return false }
    defer { close(descriptor) }

    let flags = fcntl(descriptor, F_GETFL, 0)
    if flags < 0 || fcntl(descriptor, F_SETFL, flags | O_NONBLOCK) < 0 {
      return false
    }

    var address = sockaddr_in()
    address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
    address.sin_family = sa_family_t(AF_INET)
    address.sin_port = UInt16(27042).bigEndian
    address.sin_addr.s_addr = inet_addr("127.0.0.1")

    let status = withUnsafePointer(to: &address) { pointer in
      pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
        connect(descriptor, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
      }
    }
    if status == 0 { return true }
    if errno != EINPROGRESS { return false }

    var poller = pollfd(fd: descriptor, events: Int16(POLLOUT), revents: 0)
    if poll(&poller, 1, 150) <= 0 { return false }

    var failure: Int32 = 0
    var length = socklen_t(MemoryLayout<Int32>.size)
    if getsockopt(descriptor, SOL_SOCKET, SO_ERROR, &failure, &length) != 0 {
      return false
    }
    return failure == 0
  }

  /// `P_TRACED` en `kp_proc.p_flag` del propio proceso (sysctl).
  private static func isBeingTraced() -> Bool {
    var info = kinfo_proc()
    var size = MemoryLayout<kinfo_proc>.stride
    var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
    let status = mib.withUnsafeMutableBufferPointer {
      sysctl($0.baseAddress, UInt32($0.count), &info, &size, nil, 0)
    }
    if status != 0 { return false }
    let traced: Int32 = 0x0000_0800  // P_TRACED de sys/proc.h
    return (info.kp_proc.p_flag & traced) != 0
  }
}
