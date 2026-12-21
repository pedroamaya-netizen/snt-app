#!/usr/bin/env python3
#
# Tests de tool/release/changelog.py (seccion de la version desde changelog.d/).
#
#   python3 -m unittest discover -s tool -p 'test_*.py'    # o: make test-tools
#
import re
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "release"))

from changelog import (  # noqa: E402
    DEV_ONLY_SUFFIX,
    ChangelogError,
    insert_section,
    render_section,
    section_for,
    sections_between,
)
from fragments import Fragment  # noqa: E402
from versioning import Version, parse_version  # noqa: E402

V41 = Version(0, 30, 0, 41)
REPO = Path(__file__).resolve().parent.parent


def fragment(name, items, dev_only=False):
    return Fragment(name=name, dev_only=dev_only, items=items)


def body(section):
    """Lo que viene despues de las lineas de cabecera de la seccion."""
    return section.split("Cortada por: Ana.\n\n", 1)[1]


class RenderSectionTest(unittest.TestCase):
    def test_section_header(self):
        section = render_section(V41, "2026-12-10", "Ana", [fragment("a.md", {"Novedades": ["- X."]})])
        lines = section.splitlines()
        self.assertEqual(lines[0], "## [0.30.0+41] - 2026-12-10")
        self.assertEqual(lines[1], "")
        self.assertEqual(
            lines[2],
            "Entregada a dev al cortarla; a staging, cuando se promueve (la rama `staging` apunta a la última promovida).",
        )
        self.assertEqual(
            lines[3],
            "Android: `SeniatApp-<flavor>-v0.30.0+41.apk`. iOS: el mismo número, subido desde el Mac.",
        )
        self.assertEqual(lines[4], "Cortada por: Ana.")

    def test_merges_subsections_in_fixed_order(self):
        fragments = [
            fragment("a.md", {"Correcciones": ["- C1."], "Novedades": ["- N1."]}),
            fragment("b.md", {"Novedades": ["- N2."], "Cambios": ["- K1."]}),
        ]
        self.assertEqual(
            body(render_section(V41, "2026-12-10", "Ana", fragments)),
            "### Novedades\n- N1.\n- N2.\n\n### Cambios\n- K1.\n\n### Correcciones\n- C1.\n",
        )

    def test_renumbers_que_probar_across_fragments(self):
        fragments = [
            fragment("a.md", {"Qué probar": ["1. Uno."]}),
            fragment("b.md", {"Qué probar": ["1. Dos.", "2. Tres."]}),
        ]
        self.assertEqual(
            body(render_section(V41, "2026-12-10", "Ana", fragments)),
            "### Qué probar\n1. Uno.\n2. Dos.\n3. Tres.\n",
        )

    def test_continuation_lines_kept(self):
        fragments = [fragment("a.md", {"Qué probar": ["1. Entrar a Facturar\n   y tocar Nueva."]})]
        self.assertEqual(
            body(render_section(V41, "2026-12-10", "Ana", fragments)),
            "### Qué probar\n1. Entrar a Facturar\n   y tocar Nueva.\n",
        )

    def test_dev_only_fragment_items_get_suffix(self):
        fragments = [fragment("a.md", {"Novedades": ["- Factura\n  mixta."]}, dev_only=True)]
        self.assertEqual(
            body(render_section(V41, "2026-12-10", "Ana", fragments)),
            f"### Novedades\n- Factura\n  mixta.{DEV_ONLY_SUFFIX}\n",
        )
        self.assertEqual(DEV_ONLY_SUFFIX, " _(solo dev)_")

    def test_no_fragments_says_no_visible_changes(self):
        self.assertEqual(
            body(render_section(V41, "2026-12-10", "Ana", [])), "Sin cambios visibles para QA.\n"
        )


class ChangelogFileTest(unittest.TestCase):
    """Contra el CHANGELOG.md real, que cambia en cada corte.

    Por eso la version mas nueva se lee del archivo y no se fija: fijada, el
    primer corte real dejaba el test en rojo.
    """

    def setUp(self):
        self.changelog = (REPO / "CHANGELOG.md").read_text(encoding="utf-8")
        self.intro = self.changelog.split("\n## [", 1)[0] + "\n"
        self.latest_heading = re.search(r"^## \[([^\]]+)\] - .*$", self.changelog, re.MULTILINE)
        self.latest = parse_version(self.latest_heading.group(1))

    def test_insert_goes_before_latest_version(self):
        newer = Version(self.latest.major, self.latest.minor + 1, 0, self.latest.build + 1)
        section = render_section(newer, "2026-12-10", "Ana", [])
        result = insert_section(self.changelog, section)
        self.assertTrue(result.startswith(self.intro + section))
        self.assertIn("\n" + self.latest_heading.group(0) + "\n", result)

    def test_insert_rejects_existing_version(self):
        section = render_section(self.latest, "2026-12-10", "Ana", [])
        with self.assertRaises(ChangelogError):
            insert_section(self.changelog, section)


THREE = (
    "# Registro\n\nIntro.\n\n"
    "## [0.3.0+3] - 2026-12-03\n\nTres.\n\n"
    "## [0.2.0+2] - 2026-12-02\n\nDos.\n\n"
    "## [0.1.0+1] - 2026-12-01\n\nUno.\n"
)


class SectionsTest(unittest.TestCase):
    def test_section_for(self):
        self.assertEqual(section_for(THREE, Version(0, 2, 0, 2)).strip(), "Dos.")
        with self.assertRaises(ChangelogError):
            section_for(THREE, Version(0, 9, 0, 9))

    def test_sections_between(self):
        v1, v2, v3 = Version(0, 1, 0, 1), Version(0, 2, 0, 2), Version(0, 3, 0, 3)
        self.assertEqual(
            [(v, text.strip()) for v, text in sections_between(THREE, v1, v3)],
            [(v3, "Tres."), (v2, "Dos.")],
        )
        self.assertEqual(
            [(v, text.strip()) for v, text in sections_between(THREE, None, v3)], [(v3, "Tres.")]
        )


if __name__ == "__main__":
    unittest.main()
