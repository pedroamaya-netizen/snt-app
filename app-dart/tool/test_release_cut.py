#!/usr/bin/env python3
#
# Tests de tool/release/cut_release.py contra repos de git reales (un remoto
# desnudo y sus clones en un directorio temporal).
#
#   python3 -m unittest discover -s tool -p 'test_*.py'    # o: make test-tools
#
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "release"))

from cut_release import CutError, cut  # noqa: E402
from gitutil import GitError, NotAllowed  # noqa: E402
from versioning import NothingToRelease  # noqa: E402

CHANGELOG = (
    "# Registro de versiones\n\nIntro.\n\n"
    "## [0.29.0+40] - 2026-12-08\n\nLa anterior.\n"
)
NOTE = "### Novedades\n- Factura general mixta.\n"

# Los tests no leen la configuracion de git de la maquina (hooks, firma, etc.).
ISOLATED_GIT = {
    "GIT_CONFIG_GLOBAL": os.devnull,
    "GIT_CONFIG_NOSYSTEM": "1",
    "GIT_AUTHOR_NAME": "Dev",
    "GIT_AUTHOR_EMAIL": "dev@test",
    "GIT_COMMITTER_NAME": "Dev",
    "GIT_COMMITTER_EMAIL": "dev@test",
}


def run(cwd, *args):
    return subprocess.run(
        ["git", *args], cwd=cwd, check=True, capture_output=True, text=True
    ).stdout.strip()


class CutReleaseTest(unittest.TestCase):
    def setUp(self):
        self._env = dict(os.environ)
        os.environ.update(ISOLATED_GIT)
        self._tmp = tempfile.TemporaryDirectory()
        root = Path(self._tmp.name)
        self.remote = root / "origin.git"
        run(root, "init", "-q", "--bare", "-b", "dev", str(self.remote))
        # GitLab acepta `-o ci.skip`; un remoto local solo si lo anuncia.
        run(self.remote, "config", "receive.advertisePushOptions", "true")

        seed = root / "seed"
        run(root, "clone", "-q", str(self.remote), str(seed))
        (seed / "pubspec.yaml").write_text("name: seniat\nversion: 0.29.0+40\n")
        (seed / "CHANGELOG.md").write_text(CHANGELOG)
        (seed / "changelog.d").mkdir()
        (seed / "changelog.d" / "README.md").write_text("# Notas\n")
        run(seed, "add", "-A")
        run(seed, "commit", "-qm", "chore(release): v0.29.0+40")
        run(seed, "tag", "-a", "v0.29.0+40", "-m", "v0.29.0+40")
        (seed / "changelog.d" / "factura.md").write_text(NOTE)
        run(seed, "add", "-A")
        run(seed, "commit", "-qm", "feat(invoicing): mixed invoice")
        run(seed, "commit", "-q", "--allow-empty", "-m", "fix: label")
        run(seed, "push", "-q", "--follow-tags", "origin", "HEAD:dev")

        # El clon del job: como en GitLab, en el commit del pipeline.
        self.repo = root / "job"
        run(root, "clone", "-q", str(self.remote), str(self.repo))
        self.sha = run(self.repo, "rev-parse", "HEAD")
        self.allowlist = root / "cortan.txt"
        self.allowlist.write_text("# quienes cortan\nana\n\nbeto\n")
        self.root = root

    def tearDown(self):
        self._tmp.cleanup()
        os.environ.clear()
        os.environ.update(self._env)

    def do_cut(self, user="ana", sha=None, force=False, push=True, before_push=None):
        return cut(
            self.repo, user, "Ana Pérez", self.allowlist, sha or self.sha,
            "2026-12-10", force, push, before_push,
        )

    def remote_tags(self):
        return run(self.remote, "tag", "-l").splitlines()

    def test_cut_creates_commit_tag_and_pushes(self):
        version = self.do_cut()
        self.assertEqual(str(version), "0.30.0+41")
        self.assertIn("v0.30.0+41", self.remote_tags())
        remote_dev = run(self.remote, "rev-parse", "dev")
        self.assertEqual(remote_dev, run(self.repo, "rev-parse", "HEAD"))
        self.assertEqual(run(self.remote, "rev-parse", "v0.30.0+41^{commit}"), remote_dev)
        self.assertEqual(
            run(self.remote, "log", "-1", "--format=%s%n%b", "dev").splitlines()[:2],
            ["chore(release): v0.30.0+41", "Cut-by: ana"],
        )
        self.assertEqual(run(self.remote, "log", "-1", "--format=%an", "dev"), "SeniatApp Release Bot")
        pubspec = run(self.remote, "show", "dev:pubspec.yaml")
        self.assertIn("version: 0.30.0+41", pubspec)
        files = run(self.remote, "ls-tree", "--name-only", "dev", "changelog.d/").splitlines()
        self.assertEqual(files, ["changelog.d/README.md"])
        changelog = run(self.remote, "show", "dev:CHANGELOG.md")
        self.assertIn("## [0.30.0+41] - 2026-12-10", changelog)
        self.assertIn("- Factura general mixta.", changelog)
        self.assertIn("Cortada por: Ana Pérez.", changelog)
        self.assertIn(
            "### Novedades", run(self.remote, "tag", "-l", "--format=%(contents)", "v0.30.0+41")
        )

    def test_user_not_in_allowlist_changes_nothing(self):
        with self.assertRaises(NotAllowed):
            self.do_cut(user="carla")
        self.assertEqual(run(self.repo, "rev-parse", "HEAD"), self.sha)
        self.assertEqual(run(self.repo, "status", "--porcelain"), "")

    def test_stale_pipeline_sha_fails(self):
        first = run(self.repo, "rev-list", "--max-parents=0", "HEAD")
        with self.assertRaises(CutError):
            self.do_cut(sha=first)
        self.assertEqual(self.remote_tags(), ["v0.29.0+40"])

    def test_dev_moves_before_push_leaves_no_remote_tag(self):
        other = self.root / "otro"
        run(self.root, "clone", "-q", str(self.remote), str(other))

        def someone_merges():
            run(other, "commit", "-q", "--allow-empty", "-m", "feat: otra cosa")
            run(other, "push", "-q", "origin", "HEAD:dev")

        with self.assertRaises(GitError):
            self.do_cut(before_push=someone_merges)
        self.assertEqual(self.remote_tags(), ["v0.29.0+40"])

    def test_tag_on_the_tip_fails_before_touching_files(self):
        # Un tag con el numero que tocaria no puede existir en otro commit: N
        # siempre supera al build de todos los tags. Si alguien taggeo la punta
        # a mano, esa es la ultima version y no hay nada nuevo que cortar.
        run(self.remote, "tag", "v0.30.0+41", "dev")
        with self.assertRaises(NothingToRelease):
            self.do_cut()
        self.assertEqual(run(self.repo, "rev-parse", "HEAD"), self.sha)
        self.assertEqual(run(self.repo, "status", "--porcelain"), "")

    def test_nothing_to_release_without_force(self):
        self.do_cut()
        self.sha = run(self.repo, "rev-parse", "HEAD")
        with self.assertRaises(NothingToRelease):
            self.do_cut()
        self.assertEqual(str(self.do_cut(force=True)), "0.30.1+42")

    def test_no_push_leaves_remote_untouched(self):
        self.do_cut(push=False)
        self.assertEqual(run(self.remote, "rev-parse", "dev"), self.sha)
        self.assertEqual(self.remote_tags(), ["v0.29.0+40"])
        self.assertIn("v0.30.0+41", run(self.repo, "tag", "-l").splitlines())

    def test_cut_works_from_a_shallow_clone(self):
        shallow = self.root / "shallow"
        run(self.root, "clone", "-q", "--depth", "1", f"file://{self.remote}", str(shallow))
        version = cut(
            shallow, "ana", "Ana Pérez", self.allowlist, self.sha, "2026-12-10", False, True,
        )
        self.assertEqual(str(version), "0.30.0+41")

    def test_failed_tag_push_is_resumed_by_the_next_cut(self):
        # La rama llega y el tag no (credencial sin permiso de tags, red): dev
        # queda con el chore(release) sin tag y sin pipeline (ci.skip).
        hook = self.remote / "hooks" / "pre-receive"
        hook.write_text(
            "#!/bin/sh\nwhile read old new ref; do\n"
            "  case $ref in refs/tags/*) echo 'tags no' >&2; exit 1;; esac\ndone\n"
        )
        hook.chmod(0o755)
        with self.assertRaises(GitError):
            self.do_cut()
        tip = run(self.remote, "rev-parse", "dev")
        self.assertEqual(
            run(self.remote, "log", "-1", "--format=%s", "dev"), "chore(release): v0.30.0+41"
        )
        self.assertNotIn("v0.30.0+41", self.remote_tags())

        # Arreglado el permiso, un pipeline nuevo de dev (en ese commit) corta
        # otra vez: completa el tag de esa version, no inventa la siguiente.
        hook.unlink()
        job = self.root / "job2"
        run(self.root, "clone", "-q", str(self.remote), str(job))
        version = cut(job, "beto", "Beto", self.allowlist, tip, "2026-12-11", False, True)
        self.assertEqual(str(version), "0.30.0+41")
        self.assertEqual(run(self.remote, "rev-parse", "dev"), tip)
        self.assertEqual(run(self.remote, "rev-parse", "v0.30.0+41^{commit}"), tip)
        message = run(self.remote, "tag", "-l", "--format=%(contents)", "v0.30.0+41")
        self.assertTrue(message.startswith("## [0.30.0+41] - 2026-12-10\n"))
        self.assertIn("Factura general mixta.", message)
        self.assertEqual(
            run(self.remote, "for-each-ref", "--format=%(taggername)", "refs/tags/v0.30.0+41"),
            "SeniatApp Release Bot",
        )

    def forge_release_tip(self, subject, version, extra=None, pubspec_tail=""):
        forger = self.root / "forger"
        run(self.root, "clone", "-q", str(self.remote), str(forger))
        (forger / "pubspec.yaml").write_text(f"name: seniat\nversion: {version}\n{pubspec_tail}")
        changelog = (forger / "CHANGELOG.md").read_text()
        (forger / "CHANGELOG.md").write_text(
            changelog.replace("## [0.29.0+40]", f"## [{version}] - 2026-12-10\n\nX.\n\n## [0.29.0+40]", 1)
        )
        if extra:
            (forger / extra).write_text("codigo\n")
        run(forger, "add", "-A")
        run(forger, "commit", "-qm", subject)
        run(forger, "push", "-q", "origin", "HEAD:dev")
        job = self.root / "job-forged"
        run(self.root, "clone", "-q", str(self.remote), str(job))
        return job, run(job, "rev-parse", "HEAD")

    def test_forged_release_tip_with_a_jump_is_not_tagged(self):
        job, tip = self.forge_release_tip("chore(release): v9.0.0+999", "9.0.0+999")
        with self.assertRaises(CutError):
            cut(job, "ana", "Ana", self.allowlist, tip, "2026-12-10", False, True)
        self.assertNotIn("v9.0.0+999", self.remote_tags())

    def test_forged_release_tip_with_code_is_not_tagged(self):
        job, tip = self.forge_release_tip(
            "chore(release): v0.30.0+41", "0.30.0+41", extra="backdoor.dart"
        )
        with self.assertRaises(CutError):
            cut(job, "ana", "Ana", self.allowlist, tip, "2026-12-10", False, True)
        self.assertNotIn("v0.30.0+41", self.remote_tags())

    def test_forged_release_tip_with_a_new_dependency_is_not_tagged(self):
        job, tip = self.forge_release_tip(
            "chore(release): v0.30.0+41", "0.30.0+41",
            pubspec_tail="dependencies:\n  malo: ^1.0.0\n",
        )
        with self.assertRaises(CutError):
            cut(job, "ana", "Ana", self.allowlist, tip, "2026-12-10", False, True)
        self.assertNotIn("v0.30.0+41", self.remote_tags())

    def test_forged_release_tip_adding_a_fragment_is_not_tagged(self):
        job, tip = self.forge_release_tip(
            "chore(release): v0.30.0+41", "0.30.0+41", extra="changelog.d/nueva.md"
        )
        with self.assertRaises(CutError):
            cut(job, "ana", "Ana", self.allowlist, tip, "2026-12-10", False, True)

    def test_cut_only_changes_the_version_line_of_the_pubspec(self):
        # El pubspec real tiene una linea en blanco despues de version:.
        pubspec = self.repo / "pubspec.yaml"
        pubspec.write_text("name: seniat\nversion: 0.29.0+40\n\nenvironment:\n  sdk: ^3.13.0\n")
        run(self.repo, "commit", "-qam", "chore: pubspec real")
        run(self.repo, "push", "-q", "origin", "HEAD:dev")
        self.do_cut(sha=run(self.repo, "rev-parse", "HEAD"))
        self.assertEqual(
            pubspec.read_text(), "name: seniat\nversion: 0.30.0+41\n\nenvironment:\n  sdk: ^3.13.0\n"
        )


if __name__ == "__main__":
    unittest.main()
