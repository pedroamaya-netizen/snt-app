#!/usr/bin/env python3
#
# Tests de tool/check_release_artifact.py. Solo stdlib (unittest):
#
#   python3 -m unittest discover -s tool -p 'test_*.py'    # o: make test-tools
#
import contextlib
import io
import json
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

# tool/ no es un paquete: se importa el script agregando su carpeta al path.
sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_release_artifact as cra  # noqa: E402


OFFICIAL_CERT = "af1190ec918c338b9eb30c1e5cafe49d189414a7437b6448a1d87dfa616faedb"
FOREIGN_CERT = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"


def signer_output(digest, number=1):
    """Linea de `apksigner verify --print-certs` con la huella del firmante."""
    return f"Signer #{number} certificate SHA-256 digest: {digest}"


def errors(findings):
    return [f for f in findings if f.level == "error"]


# Marcadores con la forma real que R8 y D8 escriben en el dex (copiados del APK
# release de staging y del debug de dev). Los "cf" vienen de bibliotecas ya
# reducidas y aparecen tambien en un build sin R8.
R8_DEX = b'~~R8{"backend":"dex","compilation-mode":"release","has-checksums":false,"min-api":26,"pg-map-id":"b29c","r8-mode":"full","version":"9.1.31"}'
R8_CF = b'~~R8{"backend":"cf","compilation-mode":"release","has-checksums":false,"pg-map-id":"d139","r8-mode":"full","version":"8.13.19"}'
D8_DEX = b'~~D8{"backend":"dex","compilation-mode":"debug","has-checksums":true,"min-api":26,"version":"9.1.31"}'
# Linea de mapping de una clase de la app que R8 renombro, como en el APK real.
RENAMED_APP_CLASS = "com.dlink.seniat.BarcodeScanChannel -> tk:\n"


class BinaryRulesTest(unittest.TestCase):
    def test_demo_credentials_fail_in_every_flavor(self):
        found = cra.scan_binary(b"x Seniat2025* y", "dev", "android", "lib")
        self.assertEqual(len(errors(found)), 1)
        self.assertIn("Seniat2025", found[0].message)

    def test_dev_only_texts_pass_in_dev(self):
        data = b"force-identity-verified test-support"
        self.assertEqual(cra.scan_binary(data, "dev", "android", "lib"), [])

    def test_dev_only_texts_fail_outside_dev(self):
        data = b"force-identity-verified test-support"
        found = cra.scan_binary(data, "staging", "android", "lib")
        self.assertEqual(len(errors(found)), 2)

    def test_build_machine_path_is_error_on_android(self):
        found = cra.scan_binary(b"/Users/ezequiel/3DLINK", "dev", "android", "lib")
        self.assertEqual(len(errors(found)), 2)

    def test_gitlab_build_path_is_an_error_on_android(self):
        data = b"x /builds/3dlinkweb/seniat/app/lib/main.dart y"
        found = cra.scan_binary(data, "dev", "android", "lib")
        self.assertTrue(any(f.level == "error" and "/builds/" in f.message for f in found))

    def test_vendor_domain_in_sdk_url_is_clean(self):
        # El SDK de Apacuana trae sus URLs en 3dlinkweb.com: no son una ruta de
        # la maquina. Las rutas de GitLab las detecta "/builds/".
        data = b"x https://api.dev.apacuana.3dlinkweb.com y"
        self.assertEqual(cra.scan_binary(data, "dev", "android", "lib"), [])

    def test_neutral_path_is_clean(self):
        data = b"x /tmp/seniatapp-build/app/lib/x.dart y"
        self.assertEqual(cra.scan_binary(data, "dev", "android", "lib"), [])

    def test_build_machine_path_is_warning_on_ios(self):
        found = cra.scan_binary(b"/Users/ezequiel/3DLINK", "dev", "ios", "App")
        self.assertEqual(len(found), 2)
        self.assertTrue(all(f.level == "warning" for f in found))

    def test_debug_entries_fail(self):
        found = cra.check_apk_entries(
            ["lib/arm64-v8a/libapp.so", "DebugProbesKt.bin", "kotlin-tooling-metadata.json"]
        )
        self.assertEqual(len(errors(found)), 2)

    def test_apk_without_libapp_fails(self):
        found = cra.check_apk_entries(["classes.dex"])
        self.assertEqual(len(errors(found)), 1)
        self.assertIn("libapp.so", found[0].message)

    def test_clean_apk_entries_pass(self):
        found = cra.check_apk_entries(["lib/arm64-v8a/libapp.so", "classes.dex"])
        self.assertEqual(found, [])

    def test_dex_from_r8_release_passes(self):
        self.assertEqual(cra.check_dex({"classes.dex": b"x" + R8_CF + R8_DEX + b"x"}), [])

    def test_dex_from_d8_fails(self):
        found = cra.check_dex({"classes.dex": D8_DEX + R8_CF})
        self.assertEqual(len(errors(found)), 1)
        self.assertIn("classes.dex", found[0].message)
        self.assertIn("R8", found[0].message)

    def test_dex_with_only_library_cf_marker_fails(self):
        self.assertEqual(len(errors(cra.check_dex({"classes.dex": R8_CF}))), 1)

    def test_dex_r8_debug_mode_fails(self):
        debug = R8_DEX.replace(b'"release"', b'"debug"')
        self.assertEqual(len(errors(cra.check_dex({"classes.dex": debug}))), 1)

    def test_dex_one_without_r8_fails(self):
        found = cra.check_dex({"classes.dex": R8_DEX, "classes2.dex": D8_DEX})
        self.assertEqual(len(errors(found)), 1)
        self.assertIn("classes2.dex", found[0].message)

    def test_apk_without_dex_fails(self):
        self.assertEqual(len(errors(cra.check_dex({}))), 1)

    def write_mapping(self, pg_map_id, classes=RENAMED_APP_CLASS):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        mapping = Path(tmp.name) / "mapping.txt"
        header = "# compiler: R8\n# min_api: 26\n"
        if pg_map_id:
            header += f"# pg_map_id: {pg_map_id}\n"
        mapping.write_text(header + classes)
        return mapping

    def test_mapping_of_same_build_passes(self):
        found = cra.check_mapping(self.write_mapping("b29c"), {"classes.dex": R8_DEX})
        self.assertEqual(found, [])

    def test_mapping_of_other_build_fails(self):
        found = cra.check_mapping(self.write_mapping("d139"), {"classes.dex": R8_DEX})
        self.assertEqual(len(errors(found)), 1)
        self.assertIn("mapping", found[0].message)

    def test_missing_mapping_fails(self):
        found = cra.check_mapping(Path("/no/existe/mapping.txt"), {"classes.dex": R8_DEX})
        self.assertEqual(len(errors(found)), 1)

    def test_mapping_without_renamed_app_classes_fails(self):
        # -dontobfuscate: R8 corre en modo release y marca el dex, pero cada
        # clase queda con su nombre.
        found = cra.check_mapping(
            self.write_mapping(
                "b29c",
                "com.dlink.seniat.MainActivity -> com.dlink.seniat.MainActivity:\n"
                "com.dlink.seniat.BarcodeScanChannel -> com.dlink.seniat.BarcodeScanChannel:\n"
                "a.B -> c:\n",
            ),
            {"classes.dex": R8_DEX},
        )
        self.assertEqual(len(found), 1)
        self.assertIn("ofusc", found[0].message)

    def test_member_lines_do_not_count_as_renamed_classes(self):
        found = cra.check_mapping(
            self.write_mapping(
                "b29c",
                "com.dlink.seniat.MainActivity -> com.dlink.seniat.MainActivity:\n"
                "    void configureFlutterEngine(io.flutter.embedding.engine.FlutterEngine) -> a\n",
            ),
            {"classes.dex": R8_DEX},
        )
        self.assertEqual(len(found), 1)

    def test_mapping_without_pg_map_id_fails(self):
        found = cra.check_mapping(self.write_mapping(None), {"classes.dex": R8_DEX})
        self.assertEqual(len(errors(found)), 1)

    def test_is_dex_only_matches_root_classes(self):
        self.assertTrue(cra._is_dex("classes.dex"))
        self.assertTrue(cra._is_dex("classes12.dex"))
        self.assertFalse(cra._is_dex("assets/classes.dex"))
        self.assertFalse(cra._is_dex("classesX.dex"))


STAGING_HOST = "apiq.seniat.gob.ve"
DEV_HOST = "d1swf0axwk3b0j.cloudfront.net"
PROD_HOST = "api.ejemplo.com"
HOSTS = {"staging": STAGING_HOST, "dev": DEV_HOST, "prod": PROD_HOST}

BADGING_DEV = "package: name='com.dlink.seniat.dev' versionCode='36' versionName='0.25.0'"

# Formato real de `aapt2 dump xmltree --file AndroidManifest.xml` (v0.25.0+36).
_A = "A: http://schemas.android.com/apk/res/android:"
MANIFEST_OK = f"""\
    E: application (line=40)
      {_A}allowBackup(0x01010280)=false
      {_A}usesCleartextTraffic(0x010104ec)=false
        E: activity (line=100)
          {_A}name(0x01010003)="com.dlink.seniat.MainActivity" (Raw: "com.dlink.seniat.MainActivity")
          {_A}exported(0x01010010)=true
            E: intent-filter (line=120)
        E: activity (line=136)
          {_A}name(0x01010003)="net.erroba.bcssdk.FaceVerifyActivity" (Raw: "net.erroba.bcssdk.FaceVerifyActivity")
          {_A}exported(0x01010010)=false
        E: receiver (line=182)
          {_A}name(0x01010003)="com.google.firebase.iid.FirebaseInstanceIdReceiver" (Raw: "com.google.firebase.iid.FirebaseInstanceIdReceiver")
          {_A}permission(0x01010006)="com.google.android.c2dm.permission.SEND" (Raw: "com.google.android.c2dm.permission.SEND")
          {_A}exported(0x01010010)=true
"""


class MetadataRulesTest(unittest.TestCase):
    def test_endpoint_of_own_flavor_passes(self):
        data = b"https://apiq.seniat.gob.ve/api"
        self.assertEqual(cra.check_endpoint(data, "staging", HOSTS), [])

    def test_endpoint_of_other_flavor_fails(self):
        data = f"{STAGING_HOST} {DEV_HOST}".encode()
        found = cra.check_endpoint(data, "staging", HOSTS)
        self.assertEqual(len(errors(found)), 1)
        self.assertIn("dev", found[0].message)

    def test_missing_own_endpoint_fails(self):
        found = cra.check_endpoint(b"nada", "staging", HOSTS)
        self.assertEqual(len(errors(found)), 1)

    def test_missing_own_config_is_error(self):
        found = cra.check_endpoint(b"nada", "staging", {"dev": DEV_HOST})
        self.assertEqual(len(errors(found)), 1)
        self.assertIn("no se puede verificar", found[0].message)

    def test_equal_host_in_two_flavors_fails(self):
        # Un staging.json copiado de dev.json: no se puede saber a que
        # ambiente apunta el binario, asi que no puede dar APTO.
        hosts = {"staging": "a.b", "dev": "a.b", "prod": PROD_HOST}
        found = cra.check_endpoint(b"a.b", "staging", hosts)
        self.assertEqual(len(errors(found)), 1)
        self.assertIn("dev", found[0].message)

    def test_missing_other_config_is_warning(self):
        hosts = {"staging": "a.b", "prod": ""}
        found = cra.check_endpoint(b"a.b", "staging", hosts)
        self.assertEqual(errors(found), [])
        warnings = [f.message for f in found if f.level == "warning"]
        self.assertEqual(len(warnings), 2)
        self.assertTrue(any("dev" in w for w in warnings))
        self.assertTrue(any("prod" in w for w in warnings))

    def test_load_api_hosts_drops_userinfo(self):
        with tempfile.TemporaryDirectory() as tmp:
            Path(tmp, "staging.json").write_text(
                json.dumps({"API_BASE_URL": "https://user:pw-secreto@apiq.seniat.gob.ve/api"})
            )
            self.assertEqual(cra.load_api_hosts(Path(tmp)), {"staging": STAGING_HOST})

    def test_load_api_hosts_reads_only_host(self):
        with tempfile.TemporaryDirectory() as tmp:
            Path(tmp, "staging.json").write_text(
                json.dumps(
                    {
                        "API_BASE_URL": "https://apiq.seniat.gob.ve/api",
                        "HMAC_CLIENT_SECRET_SAIME": "s3cr3t",
                    }
                )
            )
            self.assertEqual(cra.load_api_hosts(Path(tmp)), {"staging": STAGING_HOST})

    def test_badging_wrong_package_fails(self):
        found = cra.check_badging(BADGING_DEV, "staging", "0.25.0+36")
        self.assertEqual(len(errors(found)), 1)

    def test_badging_wrong_version_fails(self):
        found = cra.check_badging(BADGING_DEV, "dev", "0.26.0+37")
        self.assertEqual(len(errors(found)), 2)

    def test_badging_debuggable_fails(self):
        text = BADGING_DEV + "\napplication-debuggable\n"
        found = cra.check_badging(text, "dev", "0.25.0+36")
        self.assertEqual(len(errors(found)), 1)

    def test_manifest_real_shape_passes(self):
        self.assertEqual(cra.check_manifest(MANIFEST_OK), [])

    def test_manifest_exported_without_permission_fails(self):
        text = MANIFEST_OK.replace(
            'FaceVerifyActivity")\n' f"          {_A}exported(0x01010010)=false",
            'FaceVerifyActivity")\n' f"          {_A}exported(0x01010010)=true",
        )
        self.assertNotEqual(text, MANIFEST_OK)
        found = cra.check_manifest(text)
        self.assertEqual(len(errors(found)), 1)
        self.assertIn("FaceVerifyActivity", found[0].message)

    def test_manifest_intent_filter_without_exported_fails(self):
        # Sin `exported` explicito, un componente con intent-filter queda
        # exportado (comportamiento previo a targetSdk 31): falla cerrado.
        text = MANIFEST_OK + (
            "        E: service (line=200)\n"
            f'          {_A}name(0x01010003)="com.example.Leaky" (Raw: "com.example.Leaky")\n'
            "            E: intent-filter (line=201)\n"
        )
        found = cra.check_manifest(text)
        self.assertEqual(len(errors(found)), 1)
        self.assertIn("com.example.Leaky", found[0].message)

    def test_manifest_component_without_exported_or_filter_passes(self):
        text = MANIFEST_OK + (
            "        E: service (line=200)\n"
            f'          {_A}name(0x01010003)="com.example.Private" (Raw: "com.example.Private")\n'
        )
        self.assertEqual(cra.check_manifest(text), [])

    def test_manifest_exported_resource_reference_fails(self):
        # `@bool/...` se resuelve al instalar: no se puede dar por false.
        text = MANIFEST_OK.replace(
            'FaceVerifyActivity")\n' f"          {_A}exported(0x01010010)=false",
            'FaceVerifyActivity")\n' f"          {_A}exported(0x01010010)=@0x7f050001",
        )
        self.assertNotEqual(text, MANIFEST_OK)
        found = cra.check_manifest(text)
        self.assertEqual(len(errors(found)), 1)
        self.assertIn("FaceVerifyActivity", found[0].message)

    def test_manifest_cleartext_resource_reference_fails(self):
        text = MANIFEST_OK.replace(
            "usesCleartextTraffic(0x010104ec)=false", "usesCleartextTraffic(0x010104ec)=@0x7f050002"
        )
        self.assertEqual(len(errors(cra.check_manifest(text))), 1)

    def test_manifest_allow_backup_true_fails(self):
        text = MANIFEST_OK.replace("allowBackup(0x01010280)=false", "allowBackup(0x01010280)=true")
        self.assertEqual(len(errors(cra.check_manifest(text))), 1)

    def test_manifest_cleartext_true_fails(self):
        text = MANIFEST_OK.replace(
            "usesCleartextTraffic(0x010104ec)=false", "usesCleartextTraffic(0x010104ec)=true"
        )
        self.assertEqual(len(errors(cra.check_manifest(text))), 1)

    def test_debug_signature_fails(self):
        output = "Signer #1 certificate DN: C=US, O=Android, CN=Android Debug"
        self.assertEqual(len(errors(cra.check_signature(0, output, {OFFICIAL_CERT}))), 1)

    def test_unverified_signature_fails(self):
        found = cra.check_signature(1, "DOES NOT VERIFY", {OFFICIAL_CERT})
        self.assertEqual(len(errors(found)), 1)

    def test_official_cert_passes(self):
        found = cra.check_signature(0, signer_output(OFFICIAL_CERT), {OFFICIAL_CERT})
        self.assertEqual(found, [])

    def test_foreign_cert_fails(self):
        found = errors(cra.check_signature(0, signer_output(FOREIGN_CERT), {OFFICIAL_CERT}))
        self.assertEqual(len(found), 1)
        self.assertIn(FOREIGN_CERT, found[0].message)
        self.assertIn("signing-certs.json", found[0].message)

    def test_cert_normalization(self):
        spaced = " ".join(f"{OFFICIAL_CERT[i:i + 2].upper()}:" for i in range(0, 64, 2))
        self.assertEqual(cra.normalize_cert(spaced), OFFICIAL_CERT)

    def test_any_signer_in_list_passes(self):
        output = signer_output(FOREIGN_CERT) + "\n" + signer_output(OFFICIAL_CERT, number=2)
        self.assertEqual(cra.check_signature(0, output, {OFFICIAL_CERT}), [])

    def test_load_signing_certs_normalizes_and_reads_flavors(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "certs.json"
            path.write_text(json.dumps({f: [OFFICIAL_CERT.upper()] for f in cra.EXPECTED_IDS}))
            certs = cra.load_signing_certs(path)
        self.assertEqual(certs["prod"], {OFFICIAL_CERT})

    def test_load_signing_certs_missing_flavor_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "certs.json"
            path.write_text(json.dumps({"dev": [OFFICIAL_CERT], "staging": [OFFICIAL_CERT]}))
            with self.assertRaises(ValueError) as ctx:
                cra.load_signing_certs(path)
        self.assertIn("prod", str(ctx.exception))

    def test_load_signing_certs_empty_list_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "certs.json"
            path.write_text(json.dumps({f: [OFFICIAL_CERT] for f in ("dev", "staging")} | {"prod": []}))
            with self.assertRaises(ValueError):
                cra.load_signing_certs(path)

    def _write_certs(self, tmp, data):
        path = Path(tmp) / "certs.json"
        path.write_text(json.dumps(data))
        return path

    def test_load_signing_certs_sha1_fails_naming_flavor(self):
        sha1 = "da39a3ee5e6b4b0d3255bfef95601890afd80709"
        with tempfile.TemporaryDirectory() as tmp:
            data = {f: [OFFICIAL_CERT] for f in cra.EXPECTED_IDS} | {"staging": [sha1]}
            path = self._write_certs(tmp, data)
            with self.assertRaises(ValueError) as ctx:
                cra.load_signing_certs(path)
        self.assertIn("staging", str(ctx.exception))
        self.assertIn(sha1, str(ctx.exception))

    def test_load_signing_certs_non_hex_fails(self):
        bad = "z" * 64
        with tempfile.TemporaryDirectory() as tmp:
            data = {f: [OFFICIAL_CERT] for f in cra.EXPECTED_IDS} | {"prod": [bad]}
            path = self._write_certs(tmp, data)
            with self.assertRaises(ValueError) as ctx:
                cra.load_signing_certs(path)
        self.assertIn("prod", str(ctx.exception))

    def test_load_signing_certs_list_root_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = self._write_certs(tmp, [OFFICIAL_CERT])
            with self.assertRaises(ValueError):
                cra.load_signing_certs(path)

    def test_source_stamp_digest_is_not_a_signer(self):
        output = (
            signer_output(FOREIGN_CERT)
            + "\nSource Stamp Signer certificate SHA-256 digest: "
            + OFFICIAL_CERT
        )
        found = errors(cra.check_signature(0, output, {OFFICIAL_CERT}))
        self.assertEqual(len(found), 1)

    def test_v31_rotation_signer_line_is_accepted(self):
        output = (
            "Signer (minSdkVersion=33, maxSdkVersion=2147483647) "
            f"certificate SHA-256 digest: {OFFICIAL_CERT}"
        )
        self.assertEqual(cra.check_signature(0, output, {OFFICIAL_CERT}), [])

    def test_ios_bundle_and_version(self):
        archive_info = {
            "ApplicationProperties": {
                "CFBundleIdentifier": "com.dlink.seniat.dev",
                "CFBundleShortVersionString": "0.25.0",
                "CFBundleVersion": "36",
            }
        }
        found = cra.check_ios_plists(archive_info, {}, "staging", "0.25.0+36")
        self.assertEqual(len(errors(found)), 1)
        self.assertIn("com.dlink.seniat.dev", found[0].message)

    def test_ios_arbitrary_loads_fails(self):
        archive_info = {
            "ApplicationProperties": {
                "CFBundleIdentifier": "com.dlink.seniat.dev",
                "CFBundleShortVersionString": "0.25.0",
                "CFBundleVersion": "36",
            }
        }
        app_info = {"NSAppTransportSecurity": {"NSAllowsArbitraryLoads": True}}
        found = cra.check_ios_plists(archive_info, app_info, "dev", "0.25.0+36")
        self.assertEqual(len(errors(found)), 1)


BADGING_STAGING = (
    "package: name='com.dlink.seniat.staging' versionCode='36' versionName='0.25.0'"
)


def fake_tools(args):
    """Stub de `run_tool`: responde como aapt2 y apksigner con un APK sano."""
    if args[0] == "apksigner":
        return 0, "Signer #1 certificate DN: CN=3dlink, OU=3dlink\n" + signer_output(OFFICIAL_CERT)
    if args[1:3] == ["dump", "badging"]:
        return 0, BADGING_STAGING
    return 0, MANIFEST_OK


class CliTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.config = self.root / "config"
        self.config.mkdir()
        self.certs = self.root / "signing-certs.json"
        self.certs.write_text(json.dumps({f: [OFFICIAL_CERT] for f in cra.EXPECTED_IDS}))
        (self.config / "staging.json").write_text(
            json.dumps(
                {
                    "API_BASE_URL": f"https://{STAGING_HOST}/api",
                    "HMAC_CLIENT_SECRET_SAIME": "s3cr3t-valor",
                }
            )
        )

    def tearDown(self):
        self.tmp.cleanup()

    def make_apk(self, *extra, dex=R8_DEX):
        apk = self.root / "SeniatApp-staging-v0.25.0+36.apk"
        with zipfile.ZipFile(apk, "w") as z:
            z.writestr("lib/arm64-v8a/libapp.so", f"x https://{STAGING_HOST}/api x")
            z.writestr("classes.dex", dex)
            for name in extra:
                z.writestr(name, "debug")
        return apk

    def run_main(self, artifact, *extra):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = cra.main(
                [
                    "--flavor", "staging", "--version", "0.25.0+36",
                    "--signing-certs", str(self.certs), *extra, str(artifact),
                ],
                run_tool=fake_tools,
                config_dir=self.config,
            )
        report = Path(f"{artifact}.check.txt").read_text()
        return code, report, out.getvalue()

    def test_fake_apk_with_debug_probes_fails(self):
        code, report, _ = self.run_main(self.make_apk("DebugProbesKt.bin"))
        self.assertEqual(code, 1)
        self.assertIn("DebugProbesKt.bin", report)

    def test_fake_apk_without_r8_fails(self):
        code, report, _ = self.run_main(self.make_apk(dex=D8_DEX))
        self.assertEqual(code, 1)
        self.assertIn("classes.dex", report)

    def test_fake_apk_with_stale_mapping_fails(self):
        stale = self.root / "mapping.txt"
        stale.write_text("# compiler: R8\n# pg_map_id: d139\n")
        code, report, _ = self.run_main(self.make_apk(), "--mapping", str(stale))
        self.assertEqual(code, 1)
        self.assertIn("mapping", report)

    def test_fake_apk_with_its_mapping_passes(self):
        mapping = self.root / "mapping.txt"
        mapping.write_text("# compiler: R8\n# pg_map_id: b29c\n" + RENAMED_APP_CLASS)
        code, _, _ = self.run_main(self.make_apk(), "--mapping", str(mapping))
        self.assertEqual(code, 0)

    def test_fake_apk_with_foreign_cert_fails(self):
        self.certs.write_text(json.dumps({f: [FOREIGN_CERT] for f in cra.EXPECTED_IDS}))
        code, report, _ = self.run_main(self.make_apk())
        self.assertEqual(code, 1)
        self.assertIn(OFFICIAL_CERT, report)

    def test_clean_fake_apk_passes(self):
        code, report, _ = self.run_main(self.make_apk())
        self.assertEqual(code, 0)
        self.assertIn("Resultado: APTO", report)

    def test_report_never_contains_config_secret(self):
        _, report, stdout = self.run_main(self.make_apk("DebugProbesKt.bin"))
        self.assertNotIn("s3cr3t-valor", report)
        self.assertNotIn("s3cr3t-valor", stdout)

    def test_missing_build_tools_exits(self):
        with self.assertRaises(SystemExit) as ctx:
            cra.find_build_tools({}, self.root)
        self.assertIn("aapt2", str(ctx.exception.code))

    def test_unknown_artifact_type_exits(self):
        other = self.root / "algo.zip"
        other.write_text("zip")
        with self.assertRaises(SystemExit):
            cra.main(
                ["--flavor", "staging", "--version", "0.25.0+36", str(other)],
                run_tool=fake_tools,
                config_dir=self.config,
            )


if __name__ == "__main__":
    unittest.main()
