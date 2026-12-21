#!/usr/bin/env python3
#
# Tests de tool/release/qa_notes.py (notas de Firebase desde el CHANGELOG).
#
#   python3 -m unittest discover -s tool -p 'test_*.py'    # o: make test-tools
#
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "release"))

from qa_notes import qa_notes  # noqa: E402


def section(version, body):
    return (
        f"## [{version}] - 2026-12-10\n\n"
        "Entregada a dev al cortarla; a staging, cuando se promueve (la rama `staging` apunta a la última promovida).\n"
        f"Android: `SeniatApp-<flavor>-v{version}.apk`. iOS: el mismo número, subido desde el Mac.\n"
        "Cortada por: Ana.\n\n" + body + "\n"
    )


CHANGELOG = (
    "# Registro de versiones\n\nIntro.\n\n"
    + section("0.30.0+43", "### Novedades\n- **Cobrar** en dos pasos.\n")
    + section(
        "0.30.0+42",
        "### Novedades\n"
        "- Facturar sin cédula\n  para «Cliente». _(solo dev)_\n"
        "- Aviso de `clave` vencida.\n\n"
        "### Cambios\n- Menú de Facturar. _(solo dev)_\n\n"
        "### Qué probar\n1. Abrir Facturar. _(solo dev)_\n2. Cambiar la clave vencida.\n",
    )
    + section("0.30.0+41", "### Correcciones\n- Solo para dev. _(solo dev)_\n")
    + section("0.29.0+40", "### Novedades\n- Lo de la anterior.\n")
)

REPORT = (
    "Para reportar: versión 0.30.0 (43), plataforma, modelo, usuario o cédula usada,\n"
    "pasos exactos y captura o video, por el canal privado de QA.\n"
)


class DevNotesTest(unittest.TestCase):
    def test_dev_notes_have_header_and_section(self):
        notes = qa_notes(CHANGELOG, "dev", "v0.30.0+43", None)
        self.assertTrue(notes.startswith("SeniatApp 0.30.0 (43), ambiente dev\n\nInstalar:\n"))
        self.assertIn("• iOS: el mismo número en TestFlight (SeniatApp), lo sube Ezequiel.", notes)
        self.assertIn("• Android: Firebase App Distribution", notes)
        self.assertIn("Novedades\n- Cobrar en dos pasos.\n", notes)
        self.assertNotIn("VPN", notes)
        self.assertNotIn("Cortada por", notes)
        self.assertNotIn("Facturar sin cédula", notes)
        self.assertTrue(notes.endswith(REPORT))

    def test_dev_notes_keep_dev_only_items_as_plain_text(self):
        notes = qa_notes(CHANGELOG, "dev", "v0.30.0+42", None)
        self.assertIn("- Facturar sin cédula\n  para «Cliente». (solo dev)\n", notes)
        self.assertIn("- Aviso de clave vencida.\n", notes)
        self.assertNotIn("_(", notes)


class StagingNotesTest(unittest.TestCase):
    def test_staging_notes_join_skipped_versions(self):
        notes = qa_notes(CHANGELOG, "staging", "v0.30.0+43", "v0.29.0+40")
        self.assertTrue(notes.startswith("SeniatApp 0.30.0 (43), ambiente staging\n"))
        self.assertLess(notes.index("Versión 0.30.0 (43)"), notes.index("Versión 0.30.0 (42)"))
        self.assertLess(notes.index("Versión 0.30.0 (42)"), notes.index("Versión 0.30.0 (41)"))
        self.assertNotIn("Lo de la anterior", notes)

    def test_staging_notes_drop_dev_only_items_and_empty_subsections(self):
        notes = qa_notes(CHANGELOG, "staging", "v0.30.0+42", "v0.30.0+41")
        self.assertNotIn("solo dev", notes)
        self.assertNotIn("Facturar sin cédula", notes)
        self.assertNotIn("para «Cliente»", notes)
        self.assertNotIn("Cambios", notes)
        self.assertIn("Novedades\n- Aviso de clave vencida.\n", notes)
        self.assertIn("Qué probar\n1. Cambiar la clave vencida.\n", notes)

    def test_staging_version_left_empty_says_so(self):
        notes = qa_notes(CHANGELOG, "staging", "v0.30.0+41", "v0.29.0+40")
        self.assertIn("Versión 0.30.0 (41)\nSin cambios visibles para QA.\n", notes)

    def test_staging_header_mentions_vpn(self):
        notes = qa_notes(CHANGELOG, "staging", "v0.30.0+43", "v0.30.0+42")
        self.assertIn("Solo funciona desde Venezuela o con la VPN.", notes)
        self.assertIn("TestFlight (SeniatApp Staging)", notes)

    def test_first_staging_promotion_has_only_its_section(self):
        notes = qa_notes(CHANGELOG, "staging", "v0.30.0+43", None)
        self.assertIn("Versión 0.30.0 (43)", notes)
        self.assertNotIn("Versión 0.30.0 (42)", notes)


if __name__ == "__main__":
    unittest.main()
