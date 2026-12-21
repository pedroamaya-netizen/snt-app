#!/usr/bin/env python3
#
# Tests de tool/release/fragments.py (notas para QA de cada MR, en changelog.d/).
#
#   python3 -m unittest discover -s tool -p 'test_*.py'    # o: make test-tools
#
import sys
import tempfile
import unittest
from pathlib import Path

# tool/release no es un paquete: se importa agregando su carpeta al path.
sys.path.insert(0, str(Path(__file__).resolve().parent / "release"))

import fragments  # noqa: E402
from fragments import FragmentError, parse_fragment  # noqa: E402


class ParseFragmentTest(unittest.TestCase):
    def test_parses_subsections_in_order(self):
        text = (
            "### Cambios\n"
            "- El boton Facturar se movio arriba.\n"
            "\n"
            "### Novedades\n"
            "- Factura general mixta.\n"
            "- Libro de compras.\n"
        )
        fragment = parse_fragment("factura.md", text)
        self.assertEqual(fragment.name, "factura.md")
        self.assertFalse(fragment.dev_only)
        self.assertEqual(
            fragment.items,
            {
                "Cambios": ["- El boton Facturar se movio arriba."],
                "Novedades": ["- Factura general mixta.", "- Libro de compras."],
            },
        )
        self.assertEqual(
            fragments.SUBSECTIONS,
            ("Novedades", "Cambios", "Correcciones", "Qué probar", "Problemas conocidos"),
        )

    def test_dev_only_header(self):
        fragment = parse_fragment("f.md", "solo: dev\n\n### Novedades\n- Algo.\n")
        self.assertTrue(fragment.dev_only)
        self.assertEqual(fragment.items, {"Novedades": ["- Algo."]})

    def test_continuation_lines_stay_with_item(self):
        text = "### Novedades\n- Primera linea\n  segunda linea\n- Otro\n"
        fragment = parse_fragment("f.md", text)
        self.assertEqual(
            fragment.items["Novedades"], ["- Primera linea\n  segunda linea", "- Otro"]
        )

    def test_numbered_items(self):
        text = "### Qué probar\n1. Entrar a Facturar.\n2. Tocar Nueva factura.\n"
        fragment = parse_fragment("f.md", text)
        self.assertEqual(
            fragment.items["Qué probar"], ["1. Entrar a Facturar.", "2. Tocar Nueva factura."]
        )

    def test_rejects_unknown_subsection(self):
        with self.assertRaises(FragmentError) as ctx:
            parse_fragment("raro.md", "### Otros\n- Algo.\n")
        self.assertIn("raro.md", str(ctx.exception))
        self.assertIn("Otros", str(ctx.exception))

    def test_rejects_text_before_first_subsection(self):
        with self.assertRaises(FragmentError) as ctx:
            parse_fragment("f.md", "Un parrafo suelto.\n### Novedades\n- Algo.\n")
        self.assertIn("f.md", str(ctx.exception))

    def test_rejects_empty_fragment(self):
        with self.assertRaises(FragmentError):
            parse_fragment("vacio.md", "### Novedades\n\n### Cambios\n")

    def test_html_comments_from_the_template_are_ignored(self):
        text = (
            "<!-- Borra las subsecciones que no apliquen.\n"
            "     Ver changelog.d/README.md. -->\n"
            "### Novedades\n"
            "- Algo.\n"
            "### Cambios\n"
        )
        fragment = parse_fragment("f.md", text)
        self.assertEqual(fragment.items, {"Novedades": ["- Algo."]})


    def test_empty_items_left_from_the_template_are_dropped(self):
        template = (Path(__file__).resolve().parent.parent / "changelog.d" / "_template.md")
        text = template.read_text(encoding="utf-8").replace(
            "### Novedades\n- \n", "### Novedades\n- Algo nuevo.\n"
        )
        fragment = parse_fragment("copia.md", text)
        self.assertEqual(fragment.items, {"Novedades": ["- Algo nuevo."]})

    def test_empty_items_with_trailing_spaces_trimmed_are_dropped(self):
        # Un editor que borra los espacios al final deja «-» y «1.» pelados.
        text = "### Novedades\n- Algo.\n### Cambios\n-\n### Qué probar\n1.\n"
        fragment = parse_fragment("a.md", text)
        self.assertEqual(fragment.items, {"Novedades": ["- Algo."]})

    def test_untouched_template_is_empty(self):
        template = (Path(__file__).resolve().parent.parent / "changelog.d" / "_template.md")
        with self.assertRaises(FragmentError):
            parse_fragment("copia.md", template.read_text(encoding="utf-8"))


class LoadFragmentsTest(unittest.TestCase):
    def test_load_ignores_readme_and_template(self):
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            (directory / "README.md").write_text("# Como escribir notas\n")
            (directory / "_template.md").write_text("### Novedades\n")
            (directory / "b-tema.md").write_text("### Cambios\n- B.\n")
            (directory / "a-tema.md").write_text("### Novedades\n- A.\n")
            loaded = fragments.load_fragments(directory)
        self.assertEqual([f.name for f in loaded], ["a-tema.md", "b-tema.md"])
        self.assertEqual(fragments.IGNORED, frozenset({"README.md", "_template.md"}))


if __name__ == "__main__":
    unittest.main()
