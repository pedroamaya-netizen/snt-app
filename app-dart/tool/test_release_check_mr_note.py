#!/usr/bin/env python3
#
# Tests de tool/release/check_mr_note.py (job nota-qa) y tool/release/commits.py.
#
#   python3 -m unittest discover -s tool -p 'test_*.py'    # o: make test-tools
#
import contextlib
import io
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent / "release"))

from check_mr_note import check, main  # noqa: E402
from commits import commit_type, needs_note  # noqa: E402

VALID = "### Novedades\n- Algo nuevo.\n"


def reader(files):
    """`read` de check(): devuelve el contenido de un archivo del arbol."""
    return lambda path: files[path]


class CommitsTest(unittest.TestCase):
    def test_commit_type(self):
        self.assertEqual(commit_type("feat(invoicing): add x"), "feat")
        self.assertEqual(commit_type("Fix: algo"), "fix")
        self.assertEqual(commit_type("feat!: breaking"), "feat")
        self.assertIsNone(commit_type("Update file"))

    def test_breaking_marker_counts_as_feat(self):
        self.assertTrue(needs_note(["feat!: a"]))
        self.assertTrue(needs_note(["fix(x)!: b"]))

    def test_release_commit_is_ignored(self):
        self.assertFalse(needs_note(["chore(release): v0.30.0+41"]))


class CheckTest(unittest.TestCase):
    def test_feat_without_fragment_fails(self):
        errors = check(["feat(x): a"], [("M", "lib/main_dev.dart")], set(), reader({}))
        self.assertEqual(len(errors), 1)
        self.assertIn("changelog.d/README.md", errors[0])
        self.assertIn("sin-nota-qa", errors[0])

    def test_feat_with_added_fragment_passes(self):
        files = {"changelog.d/tema.md": VALID}
        self.assertEqual(
            check(["feat: a"], [("A", "changelog.d/tema.md")], set(), reader(files)), []
        )

    def test_feat_with_modified_fragment_passes(self):
        files = {"changelog.d/tema.md": VALID}
        self.assertEqual(
            check(["fix: a"], [("M", "changelog.d/tema.md")], set(), reader(files)), []
        )

    def test_deleted_or_renamed_fragment_does_not_count(self):
        for status in ("D", "R100"):
            with self.subTest(status=status):
                errors = check(["feat: a"], [(status, "changelog.d/tema.md")], set(), reader({}))
                self.assertEqual(len(errors), 1)

    def test_readme_or_template_does_not_count(self):
        files = {"changelog.d/README.md": "# x\n", "changelog.d/_template.md": VALID}
        changes = [("M", "changelog.d/README.md"), ("M", "changelog.d/_template.md")]
        errors = check(["feat: a"], changes, set(), reader(files))
        self.assertEqual(len(errors), 1)

    def test_only_internal_types_pass_without_fragment(self):
        subjects = [
            "chore: a", "docs: b", "test: c", "refactor: d", "ci: e", "build: f", "style: g",
        ]
        self.assertEqual(check(subjects, [("M", "lib/x.dart")], set(), reader({})), [])

    def test_missing_note_message_says_retry_does_not_see_the_label(self):
        # CI_MERGE_REQUEST_LABELS se fija al crear el pipeline.
        [error] = check(["feat: a"], [], set(), reader({}))
        self.assertIn("pipeline nuevo", error)

    def test_perf_needs_a_note(self):
        self.assertEqual(len(check(["perf: a"], [], set(), reader({}))), 1)

    def test_label_skips_the_requirement(self):
        self.assertEqual(check(["feat: a"], [], {"sin-nota-qa"}, reader({})), [])

    def test_invalid_fragment_reports_parse_error(self):
        files = {"changelog.d/tema.md": "### Otros\n- x\n"}
        errors = check(["docs: a"], [("A", "changelog.d/tema.md")], {"sin-nota-qa"}, reader(files))
        self.assertEqual(len(errors), 1)
        self.assertIn("Otros", errors[0])


# El CLI de prueba no lee la configuracion de git de la maquina.
ISOLATED_GIT = {
    "GIT_CONFIG_GLOBAL": os.devnull,
    "GIT_CONFIG_NOSYSTEM": "1",
    "GIT_AUTHOR_NAME": "Dev",
    "GIT_AUTHOR_EMAIL": "dev@test",
    "GIT_COMMITTER_NAME": "Dev",
    "GIT_COMMITTER_EMAIL": "dev@test",
    "CI_MERGE_REQUEST_LABELS": "",
}


class CliTest(unittest.TestCase):
    """main() contra un repo de verdad: la base del MR y las rutas que da git."""

    def setUp(self):
        patcher = mock.patch.dict(os.environ, ISOLATED_GIT)
        patcher.start()
        self.addCleanup(patcher.stop)
        self.repo = Path(tempfile.mkdtemp())
        self.git("init", "-q", "-b", "dev")
        self.git("commit", "-q", "--allow-empty", "-m", "chore: base")
        self.base = self.git("rev-parse", "HEAD")
        cwd = os.getcwd()
        os.chdir(self.repo)
        self.addCleanup(os.chdir, cwd)

    def git(self, *args):
        return subprocess.run(
            ["git", *args], cwd=self.repo, check=True, capture_output=True, text=True
        ).stdout.strip()

    def main(self, *argv):
        with contextlib.redirect_stdout(io.StringIO()) as out:
            code = main(list(argv))
        return code, out.getvalue()

    def test_empty_base_fails_instead_of_checking_nothing(self):
        self.git("commit", "-q", "--allow-empty", "-m", "feat: a")
        code, out = self.main("--base", "")
        self.assertEqual(code, 1)
        self.assertIn("--base", out)

    def test_unknown_base_fails(self):
        self.git("commit", "-q", "--allow-empty", "-m", "feat: a")
        code, out = self.main("--base=--all")
        self.assertEqual(code, 1)
        self.assertIn("--base", out)

    def test_fragment_with_non_ascii_name_counts(self):
        notes = self.repo / "changelog.d"
        notes.mkdir()
        (notes / "facturación.md").write_text(VALID, encoding="utf-8")
        self.git("add", ".")
        self.git("commit", "-q", "-m", "feat: a")
        self.assertEqual(self.main("--base", self.base), (0, "Nota para QA: en orden.\n"))

    def test_renamed_fragment_does_not_count_and_others_still_parse(self):
        notes = self.repo / "changelog.d"
        notes.mkdir()
        (notes / "vieja.md").write_text(VALID, encoding="utf-8")
        self.git("add", ".")
        self.git("commit", "-q", "-m", "docs: nota previa")
        base = self.git("rev-parse", "HEAD")
        self.git("mv", "changelog.d/vieja.md", "changelog.d/nueva.md")
        (notes / "otra.md").write_text("### Otros\n- x\n", encoding="utf-8")
        self.git("add", ".")
        self.git("commit", "-q", "-m", "feat: a")
        code, out = self.main("--base", base)
        self.assertEqual(code, 1)
        # La nota nueva se valida (y falla por la subseccion) aunque venga
        # despues del renombre en la salida de git.
        self.assertIn("Otros", out)

    def test_broken_fragment_renamed_with_edits_fails_the_mr(self):
        # git lo ve como R0xx, que no cuenta como nota; igual tiene que estar
        # bien escrito, o el corte de la version falla despues.
        notes = self.repo / "changelog.d"
        notes.mkdir()
        (notes / "vieja.md").write_text("### Novedades\n" + "- Linea larga de la nota.\n" * 8)
        self.git("add", ".")
        self.git("commit", "-q", "-m", "docs: nota previa")
        base = self.git("rev-parse", "HEAD")
        self.git("mv", "changelog.d/vieja.md", "changelog.d/nueva.md")
        with open(notes / "nueva.md", "a", encoding="utf-8") as f:
            f.write("texto suelto\n")
        self.git("add", ".")
        self.git("commit", "-q", "-m", "docs: renombre")
        self.assertIn("R0", self.git("diff", "--name-status", f"{base}...HEAD"))
        code, out = self.main("--base", base)
        self.assertEqual(code, 1)
        self.assertIn("nueva.md", out)

    def test_new_broken_fragment_is_reported_once(self):
        notes = self.repo / "changelog.d"
        notes.mkdir()
        (notes / "tema.md").write_text("### Otros\n- x\n", encoding="utf-8")
        self.git("add", ".")
        self.git("commit", "-q", "-m", "feat: a")
        code, out = self.main("--base", self.base)
        self.assertEqual(code, 1)
        self.assertEqual(out.count("Otros"), 1)


if __name__ == "__main__":
    unittest.main()
