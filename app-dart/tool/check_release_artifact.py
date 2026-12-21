#!/usr/bin/env python3
#
# Revisa el binario de una entrega (APK o .xcarchive) antes de entregarlo o
# subirlo, y corta si encuentra algo que no puede salir de la maquina.
#
# Es la version automatica de la verificacion que se hizo a mano tras el
# pentest de 2026-11 (docs/security-hardening-2026-11.md, secciones 4 y 5):
# textos demo o de depuracion en libapp.so / App.framework, artefactos de
# depuracion en el APK, componentes exportados sin permiso, firma debug o con
# un certificado que no esta en android/app/signing-certs.json, dex que no
# paso por R8 y un binario que no es del flavor del canal al que va
# (SEG-APP-009-02, SEG-APP-005-04 y SEG-APP-008-02). Solo usa la stdlib.
#   python3 tool/check_release_artifact.py --flavor staging --version 0.25.0+36 \
#       ../releases/app-contribuyente-mobile/v0.25.0+36/SeniatApp-staging-v0.25.0+36.apk
#
# Acepta un .apk o un .xcarchive (lo que sube upload-ipa-<flavor>). Deja el
# informe en <artefacto>.check.txt y sale con 1 si hay algun error. Lo llaman
# los targets de entrega y de subida del Makefile.
#
import argparse
import json
import os
import plistlib
import re
import subprocess
import sys
import urllib.parse
import zipfile
from pathlib import Path, PurePosixPath
from typing import NamedTuple


class Finding(NamedTuple):
    """Un hallazgo del chequeo. `level` es "error" (corta) o "warning"."""

    level: str
    message: str


EXPECTED_IDS = {
    "dev": "com.dlink.seniat.dev",
    "staging": "com.dlink.seniat.staging",
    "prod": "com.dlink.seniat",
}

# Credenciales y textos del codigo demo que encontro el pentest o que se
# quitaron despues (SEG-MOV-006-01). No pueden estar en ningun flavor.
FORBIDDEN_EVERYWHERE = (
    "Seniat2025",
    "v123456783",
    "cualquier captcha",
    "bypass de emulador",
    "entorno comprobado",
    "emulatorLivenessBypassEnabledProvider",
    "Demo: usuario",
    "msalas1985",
    # Destino de la sesion senuelo de FakePasswordRecoveryRepository.
    "usu********@correo.com",
    "Mariana Salas",
    "Demo: use",
)

# El atajo de «Saltar verificacion» de dev: legitimo en dev, prohibido fuera.
DEV_ONLY = ("force-identity-verified", "test-support", "Saltar verificaci")

# Rastros de la maquina que compila (SEG-APP-010-01). En Android es error: los
# APK salen de una ruta neutra. En iOS es aviso: el IPA todavia se compila
# desde el repo. "/builds/" es la carpeta de los runners de GitLab. Se compara
# con mayusculas a proposito: "3dlinkweb" en minusculas esta legitimamente en el
# binario (URLs del SDK de Apacuana), y la ruta del runner ya la marca "/builds/".
BUILD_MACHINE = ("/Users/", "3DLINK", "/builds/")

# Metadatos de Kotlin que el pentest encontro en el APK (SEG-APP-009-01).
DEBUG_ENTRIES = ("DebugProbesKt.bin", "kotlin-tooling-metadata.json")

# Unicos componentes que pueden estar exportados sin permiso.
EXPORT_ALLOWED = ("com.dlink.seniat.MainActivity",)


def scan_binary(data, flavor, platform, label):
    """Busca textos prohibidos en el binario Dart (`libapp.so` o `App`)."""
    found = []
    for text in FORBIDDEN_EVERYWHERE:
        if text.encode() in data:
            found.append(Finding("error", f"{label}: contiene «{text}» (codigo demo)"))
    if flavor != "dev":
        for text in DEV_ONLY:
            if text.encode() in data:
                found.append(
                    Finding("error", f"{label}: contiene «{text}», que solo puede ir en dev")
                )
    level = "error" if platform == "android" else "warning"
    for text in BUILD_MACHINE:
        if text.encode() in data:
            found.append(
                Finding(level, f"{label}: contiene «{text}» (ruta de la maquina que compila)")
            )
    return found


def check_apk_entries(names):
    """Revisa la lista de archivos del APK."""
    found = []
    for name in names:
        if PurePosixPath(name).name in DEBUG_ENTRIES:
            found.append(Finding("error", f"el APK incluye {name} (artefacto de depuracion)"))
    if not any(_is_libapp(name) for name in names):
        found.append(
            Finding("error", "el APK no tiene lib/<abi>/libapp.so: no se pudo revisar el codigo Dart")
        )
    return found


def _is_libapp(name):
    parts = PurePosixPath(name).parts
    return len(parts) == 3 and parts[0] == "lib" and parts[2] == "libapp.so"


# R8 y D8 dejan en cada dex un marcador ~~R8{...} / ~~D8{...} con un JSON que
# dice como se compilo. Los de backend "cf" vienen de bibliotecas que ya
# llegaron reducidas y aparecen tambien en un build sin R8: no cuentan.
_DEX_MARKER = re.compile(rb"~~(D8|R8|L8)(\{[^}]*\})")
# Linea de clase del mapping de R8: `original -> renombrada:`. Los miembros van
# indentados y no coinciden.
_APP_CLASS_LINE = re.compile(r"^(com\.dlink\.seniat\.\S+) -> (\S+):$")


def check_dex(dex_files):
    """Exige que cada classes*.dex haya pasado por R8 en modo release (SEG-APP-008-02).

    `dex_files` mapea el nombre de la entrada del APK a su contenido.
    """
    if not dex_files:
        return [Finding("error", "el APK no tiene classes.dex: no se pudo revisar si paso por R8")]
    found = []
    for name in sorted(dex_files):
        if not _has_r8_release_marker(dex_files[name]):
            found.append(
                Finding(
                    "error",
                    f"{name} no paso por R8 en modo release: "
                    "el codigo Java/Kotlin no esta reducido ni ofuscado",
                )
            )
    return found


def _has_r8_release_marker(data):
    return bool(_r8_release_map_ids(data))


def _r8_release_map_ids(data):
    """pg-map-id de los marcadores R8 de dex en modo release que trae un dex."""
    ids = set()
    for match in _DEX_MARKER.finditer(data):
        if match.group(1) != b"R8":
            continue
        try:
            marker = json.loads(match.group(2))
        except ValueError:
            continue
        if marker.get("backend") == "dex" and marker.get("compilation-mode") == "release":
            ids.add(marker.get("pg-map-id"))
    return ids


def check_mapping(mapping, dex_files):
    """Exige que el mapping.txt guardado sea el de este APK.

    R8 escribe el mismo pg_map_id en la cabecera del mapping y en el marcador del
    dex. Sin esta comparacion, un mapping viejo que quedo en la carpeta de build
    se copiaria a la entrega sin error, y los stack traces se leerian mal.

    Ademas exige que alguna clase de la app aparezca renombrada: con
    `-dontobfuscate` R8 igual corre en modo release y marca el dex, pero cada
    clase queda con su nombre (`x -> x:`).
    """
    try:
        with open(mapping, encoding="utf-8", errors="replace") as f:
            map_id = None
            renamed = False
            in_header = True
            for line in f:
                if in_header and line.startswith("#"):
                    key, _, value = line[1:].partition(":")
                    if key.strip() == "pg_map_id":
                        map_id = value.strip()
                    continue
                in_header = False
                match = _APP_CLASS_LINE.match(line)
                if match and match.group(1) != match.group(2):
                    renamed = True
                    break
    except OSError:
        return [Finding("error", f"falta el mapping de R8 de este APK: {mapping}")]
    dex_ids = set()
    for data in dex_files.values():
        dex_ids |= _r8_release_map_ids(data)
    if not map_id or map_id not in dex_ids:
        return [
            Finding(
                "error",
                f"el mapping.txt no corresponde a este APK (pg_map_id {map_id or 'ausente'}): "
                "es de otro build",
            )
        ]
    if not renamed:
        return [
            Finding(
                "error",
                "R8 no ofusco: ninguna clase de com.dlink.seniat aparece renombrada en el "
                "mapping (¿-dontobfuscate en las reglas?)",
            )
        ]
    return []


def _is_dex(name):
    return re.fullmatch(r"classes\d*\.dex", name) is not None


def load_api_hosts(config_dir):
    """Lee el host de `API_BASE_URL` de cada `config/<flavor>.json` que exista.

    Solo devuelve el host: el resto del config (el secreto HMAC, por ejemplo)
    no sale de esta funcion ni llega al informe.
    """
    hosts = {}
    for flavor in EXPECTED_IDS:
        path = config_dir / f"{flavor}.json"
        if path.is_file():
            url = json.loads(path.read_text()).get("API_BASE_URL", "")
            # hostname y no netloc: netloc incluye usuario y clave si la URL
            # los trae, y esto termina en el informe.
            hosts[flavor] = urllib.parse.urlparse(url).hostname or ""
    return hosts


def check_endpoint(data, flavor, hosts):
    """Comprueba que el binario apunte a la API de su flavor y no a la de otro."""
    own = hosts.get(flavor, "")
    if not own:
        return [
            Finding(
                "error",
                f"no se puede verificar el endpoint: falta API_BASE_URL en config/{flavor}.json",
            )
        ]
    found = []
    if own.encode() not in data:
        found.append(Finding("error", f"el binario no contiene la API de {flavor} ({own})"))
    for other in sorted(EXPECTED_IDS):
        if other == flavor:
            continue
        host = hosts.get(other, "")
        if not host:
            found.append(
                Finding(
                    "warning",
                    f"no se reviso la API de {other}: falta API_BASE_URL en config/{other}.json",
                )
            )
        elif host == own:
            # Un config copiado de otro flavor: no hay forma de saber a que
            # ambiente apunta el binario.
            found.append(
                Finding(
                    "error",
                    f"{flavor} y {other} usan el mismo host ({own}): "
                    "no se puede verificar el endpoint",
                )
            )
        elif host.encode() in data:
            found.append(Finding("error", f"el binario contiene la API de {other} ({host})"))
    return found


def check_badging(text, flavor, version):
    """Revisa paquete, version y `debuggable` con la salida de `aapt2 dump badging`."""
    found = []
    expected_name, expected_code = version.split("+")
    package = _badging_attr(text, "name")
    if package != EXPECTED_IDS[flavor]:
        found.append(
            Finding(
                "error",
                f"el paquete es {package}, y para {flavor} tiene que ser {EXPECTED_IDS[flavor]}",
            )
        )
    name = _badging_attr(text, "versionName")
    if name != expected_name:
        found.append(Finding("error", f"versionName es {name}, se esperaba {expected_name}"))
    code = _badging_attr(text, "versionCode")
    if code != expected_code:
        found.append(Finding("error", f"versionCode es {code}, se esperaba {expected_code}"))
    if re.search(r"^application-debuggable", text, re.MULTILINE):
        found.append(Finding("error", "el APK es debuggable"))
    return found


def _badging_attr(text, attr):
    match = re.search(rf"^package:.*? {attr}='([^']*)'", text, re.MULTILINE)
    return match.group(1) if match else None


_COMPONENTS = ("activity", "activity-alias", "service", "receiver", "provider")
_ELEMENT = re.compile(r"^\s*E: (\S+)")
_ATTR = re.compile(r"^\s*A: http://schemas\.android\.com/apk/res/android:(\w+)\([^)]*\)=(.*)$")


def check_manifest(xmltree):
    """Revisa el manifest fusionado (`aapt2 dump xmltree --file AndroidManifest.xml`)."""
    application = {}
    components = []
    current = None
    for line in xmltree.splitlines():
        element = _ELEMENT.match(line)
        if element:
            kind = element.group(1)
            if kind == "application":
                current = application
            elif kind in _COMPONENTS:
                current = {"kind": kind}
                components.append(current)
            else:
                # Un intent-filter es hijo del ultimo componente abierto.
                if kind == "intent-filter" and components:
                    components[-1]["intent_filter"] = True
                current = None
            continue
        attr = _ATTR.match(line)
        if attr and current is not None:
            current[attr.group(1)] = attr.group(2).strip()

    found = []
    if not _is_false(application.get("allowBackup", "")):
        found.append(Finding("error", "allowBackup no esta en false"))
    for key in ("usesCleartextTraffic", "debuggable"):
        if key in application and not _is_false(application[key]):
            found.append(Finding("error", f"{key} no esta en false"))
    for component in components:
        name = _quoted(component.get("name", "?"))
        # Sin `exported` explicito, un componente con intent-filter queda
        # exportado (asi era antes de targetSdk 31): se trata como exportado.
        if "exported" in component:
            # Solo un false literal cierra el componente: una referencia a un
            # recurso (@bool/...) se resuelve al instalar.
            exported = not _is_false(component["exported"])
        else:
            exported = component.get("intent_filter", False)
        if exported and "permission" not in component and name not in EXPORT_ALLOWED:
            found.append(
                Finding("error", f"{component['kind']} {name} esta exportado sin permiso")
            )
    return found


def _is_false(value):
    return value == "false" or value.endswith(")0x0")


def _quoted(value):
    match = re.match(r'"([^"]*)"', value)
    return match.group(1) if match else value


# Solo lineas de firmante: `Signer #N ...` o, con rotacion v3.1 (apksigner 36),
# `Signer (minSdkVersion=N, maxSdkVersion=M) ...`. Una linea «Source Stamp Signer»
# no cuenta.
_CERT_DIGEST = re.compile(
    r"^Signer (?:#\d+|\(minSdkVersion=\d+, maxSdkVersion=\d+\)) "
    r"certificate SHA-256 digest: ([0-9a-fA-F:]+)\s*$",
    re.MULTILINE,
)
_CERT_FORMAT = re.compile(r"[0-9a-f]{64}")


def normalize_cert(value):
    """Huella SHA-256 en minusculas y sin `:` ni espacios, para comparar."""
    return re.sub(r"[:\s]", "", value).lower()


def load_signing_certs(path):
    """Lee `android/app/signing-certs.json`: huellas permitidas por flavor.

    Es la misma lista que lee Gradle para la comprobacion en runtime, asi que
    una entrega y la app aceptan exactamente los mismos certificados.
    """
    data = json.loads(Path(path).read_text())
    if not isinstance(data, dict):
        raise ValueError(f"{path} tiene que ser un objeto JSON con una lista por flavor")
    certs = {}
    for flavor in EXPECTED_IDS:
        values = data.get(flavor)
        if not isinstance(values, list) or not values:
            raise ValueError(f"{path} no tiene huellas para el flavor {flavor}")
        normalized = {normalize_cert(str(v)) for v in values}
        for cert in sorted(normalized):
            # Un SHA-1 (40 hex) o un valor pegado a medias dejaria pasar el
            # chequeo y bloquearia a todos los usuarios de Play.
            if not _CERT_FORMAT.fullmatch(cert):
                raise ValueError(
                    f"{path}: la huella '{cert}' del flavor {flavor} no es un "
                    "SHA-256 (64 caracteres hexadecimales)"
                )
        certs[flavor] = normalized
    return certs


def check_signature(returncode, output, allowed):
    """Revisa la salida de `apksigner verify --print-certs`.

    Exige que algun firmante este en `allowed` (basta uno: asi una rotacion de
    llave no rompe la entrega). Si ya fallo la verificacion o la firma es
    debug, no se repite el error con la lista.
    """
    found = []
    if returncode != 0:
        found.append(Finding("error", "apksigner no pudo verificar la firma del APK"))
    if "CN=Android Debug" in output:
        found.append(Finding("error", "el APK esta firmado con la clave debug"))
    if found:
        return found
    digests = [normalize_cert(d) for d in _CERT_DIGEST.findall(output)]
    if not any(d in allowed for d in digests):
        seen = ", ".join(digests) or "ninguna"
        found.append(
            Finding(
                "error",
                f"el certificado de firma del APK no esta en android/app/signing-certs.json "
                f"(huella encontrada: {seen})",
            )
        )
    return found


def check_ios_plists(archive_info, app_info, flavor, version):
    """Revisa el `Info.plist` del archive y el de la app."""
    found = []
    props = archive_info.get("ApplicationProperties", {})
    bundle = props.get("CFBundleIdentifier")
    if bundle != EXPECTED_IDS[flavor]:
        found.append(
            Finding(
                "error",
                f"el bundle id es {bundle}, y para {flavor} tiene que ser {EXPECTED_IDS[flavor]}",
            )
        )
    expected_name, expected_code = version.split("+")
    if props.get("CFBundleShortVersionString") != expected_name:
        found.append(
            Finding(
                "error",
                f"CFBundleShortVersionString es {props.get('CFBundleShortVersionString')}, "
                f"se esperaba {expected_name}",
            )
        )
    if props.get("CFBundleVersion") != expected_code:
        found.append(
            Finding(
                "error",
                f"CFBundleVersion es {props.get('CFBundleVersion')}, se esperaba {expected_code}",
            )
        )
    if app_info.get("NSAppTransportSecurity", {}).get("NSAllowsArbitraryLoads"):
        found.append(Finding("error", "Info.plist declara NSAllowsArbitraryLoads"))
    return found


def find_build_tools(env, home):
    """Devuelve la carpeta de build-tools mas nueva que tenga aapt2 y apksigner."""
    roots = [env.get("ANDROID_HOME"), env.get("ANDROID_SDK_ROOT"), home / "Library/Android/sdk"]
    for root in roots:
        if not root:
            continue
        versions = sorted(
            (d for d in Path(root, "build-tools").glob("*")
             if (d / "aapt2").exists() and (d / "apksigner").exists()),
            key=lambda d: [int(p) if p.isdigit() else 0 for p in re.split(r"[.-]", d.name)],
        )
        if versions:
            return versions[-1]
    raise SystemExit(
        "Faltan los build-tools del SDK de Android (aapt2 y apksigner): "
        "instalalos o define ANDROID_HOME."
    )


def check_apk(apk, flavor, version, hosts, run_tool, allowed, mapping=None):
    """Corre todas las reglas de Android sobre un APK.

    `run_tool` recibe el comando con el nombre de la herramienta ("aapt2" o
    "apksigner") en la primera posicion y devuelve (codigo, salida). `allowed`
    son las huellas SHA-256 de firma permitidas para el flavor.
    """
    found = []
    with zipfile.ZipFile(apk) as z:
        names = z.namelist()
        found += check_apk_entries(names)
        dex_files = {n: z.read(n) for n in names if _is_dex(n)}
        found += check_dex(dex_files)
        if mapping is not None:
            found += check_mapping(mapping, dex_files)
        for name in sorted(n for n in names if _is_libapp(n)):
            data = z.read(name)
            found += scan_binary(data, flavor, "android", "libapp.so")
            found += check_endpoint(data, flavor, hosts)
    _, badging = run_tool(["aapt2", "dump", "badging", str(apk)])
    found += check_badging(badging, flavor, version)
    _, xmltree = run_tool(["aapt2", "dump", "xmltree", "--file", "AndroidManifest.xml", str(apk)])
    found += check_manifest(xmltree)
    code, certs = run_tool(["apksigner", "verify", "--print-certs", str(apk)])
    found += check_signature(code, certs, allowed)
    return _unique(found)


def check_xcarchive(archive, flavor, version, hosts):
    """Corre las reglas de iOS sobre el .xcarchive que sube upload-ipa-<flavor>."""
    app = archive / "Products/Applications/Runner.app"
    found = []
    try:
        archive_info = plistlib.loads((archive / "Info.plist").read_bytes())
        app_info = plistlib.loads((app / "Info.plist").read_bytes())
    except (OSError, plistlib.InvalidFileException) as e:
        return [Finding("error", f"no se pudo leer el Info.plist del archive: {e}")]
    found += check_ios_plists(archive_info, app_info, flavor, version)
    binary = app / "Frameworks/App.framework/App"
    if not binary.is_file():
        found.append(Finding("error", "el archive no tiene App.framework/App: no se pudo revisar el codigo Dart"))
        return found
    data = binary.read_bytes()
    found += scan_binary(data, flavor, "ios", "App.framework/App")
    found += check_endpoint(data, flavor, hosts)
    return _unique(found)


def _unique(findings):
    return list(dict.fromkeys(findings))


def render_report(artifact, flavor, version, findings):
    """Arma el informe de texto que queda junto al artefacto."""
    errs = [f.message for f in findings if f.level == "error"]
    warns = [f.message for f in findings if f.level == "warning"]
    lines = [
        "Chequeo del binario de entrega (tool/check_release_artifact.py)",
        f"Artefacto: {Path(artifact).name}",
        f"Flavor: {flavor} ({EXPECTED_IDS[flavor]})  Version: {version}",
        "",
        f"Errores ({len(errs)}):",
        *(f"  - {m}" for m in errs or ["ninguno"]),
        f"Avisos ({len(warns)}):",
        *(f"  - {m}" for m in warns or ["ninguno"]),
        "",
        "Resultado: APTO" if not errs else f"Resultado: NO APTO ({len(errs)} errores)",
    ]
    return "\n".join(lines) + "\n"


DEFAULT_SIGNING_CERTS = Path(__file__).resolve().parent.parent / "android/app/signing-certs.json"


def main(argv, run_tool=None, env=os.environ, home=Path.home(), config_dir=Path("config")):
    """Revisa el artefacto, escribe `<artefacto>.check.txt` y devuelve 0 o 1."""
    parser = argparse.ArgumentParser(description="Revisa el binario de una entrega.")
    parser.add_argument("--flavor", required=True, choices=sorted(EXPECTED_IDS))
    parser.add_argument("--version", required=True, help="X.Y.Z+N, como en pubspec.yaml")
    parser.add_argument(
        "--mapping", type=Path, help="mapping.txt de R8 que se guarda con el APK (solo Android)"
    )
    parser.add_argument(
        "--signing-certs",
        type=Path,
        default=DEFAULT_SIGNING_CERTS,
        help="JSON con las huellas de firma permitidas por flavor (solo Android)",
    )
    parser.add_argument("artifact", type=Path)
    args = parser.parse_args(argv)
    if not re.fullmatch(r"\d+\.\d+\.\d+\+\d+", args.version):
        raise SystemExit(f"--version tiene que ser X.Y.Z+N, no {args.version}")

    artifact = args.artifact
    hosts = load_api_hosts(config_dir)
    if artifact.suffix == ".apk" and artifact.is_file():
        if run_tool is None:
            tools = find_build_tools(env, home)

            def run_tool(cmd):
                done = subprocess.run([str(tools / cmd[0]), *cmd[1:]], capture_output=True, text=True)
                return done.returncode, done.stdout + done.stderr

        try:
            allowed = load_signing_certs(args.signing_certs)[args.flavor]
        except (OSError, ValueError) as e:
            raise SystemExit(f"No se pudo leer la lista de certificados de firma: {e}")
        findings = check_apk(
            artifact, args.flavor, args.version, hosts, run_tool, allowed, args.mapping
        )
    elif artifact.suffix == ".xcarchive" and artifact.is_dir():
        findings = check_xcarchive(artifact, args.flavor, args.version, hosts)
    else:
        raise SystemExit(f"{artifact} no es un .apk ni un .xcarchive existente")

    report = render_report(artifact, args.flavor, args.version, findings)
    Path(f"{artifact}.check.txt").write_text(report)
    print(report, end="")
    return 1 if any(f.level == "error" for f in findings) else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
