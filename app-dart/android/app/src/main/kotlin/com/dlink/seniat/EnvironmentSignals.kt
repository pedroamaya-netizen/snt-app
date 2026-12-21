package com.dlink.seniat

import android.os.Debug
import java.io.File
import java.net.InetSocketAddress
import java.net.Socket

/**
 * Senales del entorno de ejecucion (SEG-APP-003-01): root, hooking, depurador
 * y emulador. Devuelve solo los cuatro textos que espera Dart: `root`,
 * `hooking`, `debugger` y `emulator`.
 *
 * La lectura de cada fuente va separada de la decision, que son funciones
 * puras sobre el texto leido (mismo estilo que SigningCertificateCheck). Cada
 * chequeo corre en su propio runCatching: un fallo cuenta como sin senal y
 * nunca corta a los demas. No escribe nada en el log ni devuelve rutas.
 *
 * Bloquea el hilo que la llama (lee archivos y abre un socket): llamarla
 * fuera del hilo principal.
 */
object EnvironmentSignals {
    const val ROOT = "root"
    const val HOOKING = "hooking"
    const val DEBUGGER = "debugger"
    const val EMULATOR = "emulator"

    private const val FRIDA_PORT = 27042
    private const val CONNECT_TIMEOUT_MS = 150

    private val suDirectories = listOf(
        "/system/bin",
        "/system/xbin",
        "/sbin",
        "/su/bin",
        "/system/sbin",
        "/vendor/bin",
        "/data/local/xbin",
    )
    private val magiskPaths = listOf("/data/adb/magisk", "/sbin/.magisk")

    // Marcadores que se buscan dentro del nombre de archivo (ultimo segmento
    // de la ruta). "frida" cubre tambien frida-gadget; "gadget" suelto se
    // descarta porque solo coincide con librerias legitimas.
    private val fileNameMarkers = listOf("frida", "gum-js", "xposedbridge")

    // Marcadores cortos: solo un segmento igual o un archivo lib<marcador>*.
    // Nunca subcadena: las rutas de instalacion llevan texto aleatorio.
    private val exactMarkers = listOf("lspd", "edxp")
    private val threadMarkers = listOf("gum-js-loop", "pool-frida")

    /** Separador de columnas en /proc; se arma una vez, no por linea. */
    private val whitespace = Regex("\\s+")

    /**
     * Funcion pura: alguna linea de /proc/self/maps mapea un archivo de una
     * herramienta de hooking. Solo mira la ruta (columna 6), nunca el resto
     * de la linea, y la parte en segmentos por '/'.
     */
    fun mapsShowHooking(maps: Sequence<String>): Boolean {
        return maps.any { line ->
            val columns = line.trim().split(whitespace, limit = 6)
            if (columns.size < 6) return@any false
            val segments = columns[5].lowercase().split('/')
            val fileName = segments.last()
            fileNameMarkers.any { fileName.contains(it) } ||
                exactMarkers.any { marker ->
                    segments.any { it == marker } ||
                        fileName.startsWith("lib$marker")
                }
        }
    }

    /** Funcion pura: algun hilo del proceso tiene nombre de Frida. */
    fun threadNamesShowHooking(names: List<String>): Boolean {
        return names.any { name ->
            val clean = name.trim().lowercase()
            threadMarkers.any { clean.contains(it) }
        }
    }

    /** Funcion pura: valor de la linea "TracerPid:" de /proc/self/status. */
    fun tracerPid(status: String): Int? {
        val line = status.lineSequence()
            .firstOrNull { it.startsWith("TracerPid:") } ?: return null
        return line.substringAfter(':').trim().toIntOrNull()
    }

    /**
     * Funcion pura: hay un socket en escucha (st == "0A") en `port` segun el
     * texto de /proc/net/tcp o tcp6. La columna local_address es
     * "direccion:puerto" con el puerto en hex.
     */
    fun tcpListening(tcp: String, port: Int): Boolean {
        val wanted = port.toString(16).uppercase()
        return tcp.lineSequence().any { line ->
            val columns = line.trim().split(whitespace)
            if (columns.size < 4) return@any false
            val local = columns[1]
            val state = columns[3]
            state == "0A" &&
                local.substringAfterLast(':', "").uppercase().trimStart('0') ==
                wanted.trimStart('0')
        }
    }

    /** Reune las senales activas. Bloquea: no llamar desde el hilo principal. */
    fun collect(isEmulator: Boolean): List<String> {
        val signals = mutableListOf<String>()
        if (runCatching { rootDetected() }.getOrDefault(false)) signals.add(ROOT)
        if (runCatching { hookingDetected() }.getOrDefault(false)) signals.add(HOOKING)
        if (runCatching { debuggerDetected() }.getOrDefault(false)) signals.add(DEBUGGER)
        if (isEmulator) signals.add(EMULATOR)
        return signals
    }

    private fun rootDetected(): Boolean {
        // Cada comprobacion va en su propio try: un fallo de la reflexion al
        // leer propiedades no descarta un su o un Magisk ya detectados.
        val suFound = runCatching {
            suDirectories.any { File(it, "su").exists() }
        }.getOrDefault(false)
        val magiskFound = runCatching {
            magiskPaths.any { File(it).exists() }
        }.getOrDefault(false)
        val propsRisky = runCatching {
            systemProperty("ro.debuggable") == "1" ||
                systemProperty("ro.secure") == "0"
        }.getOrDefault(false)
        return suFound || magiskFound || propsRisky
    }

    /** Lee una propiedad del sistema por reflexion, sin lanzar procesos. */
    private fun systemProperty(key: String): String {
        val clazz = Class.forName("android.os.SystemProperties")
        val get = clazz.getMethod("get", String::class.java)
        return (get.invoke(null, key) as? String).orEmpty()
    }

    private fun hookingDetected(): Boolean {
        val inMaps = runCatching {
            File("/proc/self/maps").useLines { mapsShowHooking(it) }
        }.getOrDefault(false)
        val inThreads = runCatching {
            val names = File("/proc/self/task").listFiles().orEmpty().mapNotNull {
                runCatching { File(it, "comm").readText() }.getOrNull()
            }
            threadNamesShowHooking(names)
        }.getOrDefault(false)
        val xposed = runCatching {
            Class.forName("de.robv.android.xposed.XposedBridge")
            true
        }.getOrDefault(false)
        val port = runCatching { fridaPortOpen() }.getOrDefault(false)
        return inMaps || inThreads || xposed || port
    }

    /**
     * Desde Android 10 la app no puede leer /proc/net/tcp. Si no hay nada que
     * leer se prueba una conexion local corta: si se establece, algo escucha.
     */
    private fun fridaPortOpen(): Boolean {
        val tables = listOf("/proc/net/tcp", "/proc/net/tcp6").mapNotNull { path ->
            runCatching { File(path).readText() }.getOrNull()
        }
        val readable = tables.any { table -> table.lines().count { it.isNotBlank() } > 1 }
        if (readable) return tables.any { tcpListening(it, FRIDA_PORT) }
        return Socket().use { socket ->
            socket.connect(InetSocketAddress("127.0.0.1", FRIDA_PORT), CONNECT_TIMEOUT_MS)
            true
        }
    }

    private fun debuggerDetected(): Boolean {
        val attached = runCatching {
            Debug.isDebuggerConnected() || Debug.waitingForDebugger()
        }.getOrDefault(false)
        val traced = runCatching {
            val pid = tracerPid(File("/proc/self/status").readText())
            pid != null && pid != 0
        }.getOrDefault(false)
        return attached || traced
    }
}
