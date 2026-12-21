#!/usr/bin/env python3
#
# Tests de tool/release/promote_staging.py contra repos de git reales (un
# remoto desnudo y sus clones en un directorio temporal).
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

from gitutil import NotAllowed  # noqa: E402
from promote_staging import PromoteError, promote  # noqa: E402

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


class PromoteTest(unittest.TestCase):
    def setUp(self):
        self._env = dict(os.environ)
        os.environ.update(ISOLATED_GIT)
        self._tmp = tempfile.TemporaryDirectory()
        root = Path(self._tmp.name)
        self.remote = root / "origin.git"
        run(root, "init", "-q", "--bare", "-b", "dev", str(self.remote))
        run(self.remote, "config", "receive.advertisePushOptions", "true")

        # dev: primera version (sin tag) -> +40 -> +41 -> +42; staging en +40.
        self.seed = root / "seed"
        run(root, "clone", "-q", str(self.remote), str(self.seed))
        run(self.seed, "commit", "-q", "--allow-empty", "-m", "feat: primera version")
        self.first = run(self.seed, "rev-parse", "HEAD")
        for build in (40, 41, 42):
            run(self.seed, "commit", "-q", "--allow-empty", "-m", f"chore(release): v0.30.0+{build}")
            run(self.seed, "tag", "-a", f"v0.30.0+{build}", "-m", f"v0.30.0+{build}")
        run(self.seed, "push", "-q", "--follow-tags", "origin", "HEAD:dev")
        run(self.seed, "push", "-q", "origin", "v0.30.0+40^{commit}:refs/heads/staging")

        # El clon del job: como en GitLab, en el commit del tag.
        self.repo = root / "job"
        run(root, "clone", "-q", str(self.remote), str(self.repo))
        run(self.repo, "checkout", "-q", "--detach", "v0.30.0+42")
        self.allowlist = root / "promueven.txt"
        self.allowlist.write_text("# quienes promueven\nana\n")

    def tearDown(self):
        self._tmp.cleanup()
        os.environ.clear()
        os.environ.update(self._env)

    def staging(self):
        return run(self.remote, "rev-parse", "staging")

    def tag_commit(self, tag):
        return run(self.remote, "rev-parse", f"{tag}^{{commit}}")

    def do_promote(self, user="ana", tag="v0.30.0+42", push=True):
        return promote(self.repo, user, self.allowlist, tag, push)

    def test_promote_fast_forwards_staging_and_reports_previous(self):
        self.assertEqual(self.do_promote(), "v0.30.0+40")
        self.assertEqual(self.staging(), self.tag_commit("v0.30.0+42"))

    def test_promote_refuses_when_staging_diverged(self):
        run(self.seed, "checkout", "-q", "-b", "staging", "origin/staging")
        run(self.seed, "fetch", "-q", "origin")
        run(self.seed, "reset", "-q", "--hard", "origin/staging")
        run(self.seed, "commit", "-q", "--allow-empty", "-m", "fix: hotfix directo en staging")
        run(self.seed, "push", "-q", "origin", "HEAD:staging")
        before = self.staging()
        with self.assertRaises(PromoteError):
            self.do_promote()
        self.assertEqual(self.staging(), before)

    def test_promote_refuses_when_already_there(self):
        self.do_promote()
        with self.assertRaises(PromoteError):
            self.do_promote()

    def test_promote_refuses_an_older_version(self):
        self.do_promote()
        with self.assertRaises(PromoteError):
            self.do_promote(tag="v0.30.0+41")
        self.assertEqual(self.staging(), self.tag_commit("v0.30.0+42"))

    def test_first_promotion_without_previous_tag(self):
        run(self.seed, "push", "-q", "--force", "origin", f"{self.first}:refs/heads/staging")
        self.assertIsNone(self.do_promote())
        self.assertEqual(self.staging(), self.tag_commit("v0.30.0+42"))

    def test_promote_user_not_allowed(self):
        with self.assertRaises(NotAllowed):
            self.do_promote(user="beto")
        self.assertEqual(self.staging(), self.tag_commit("v0.30.0+40"))

    def test_no_push_leaves_staging_untouched(self):
        self.assertEqual(self.do_promote(push=False), "v0.30.0+40")
        self.assertEqual(self.staging(), self.tag_commit("v0.30.0+40"))

    def test_promote_works_from_a_shallow_clone(self):
        # GitLab clona con profundidad 20 por defecto: el ancestro de staging
        # queda fuera del clon y merge-base no lo encuentra.
        shallow = self.repo.parent / "shallow"
        run(self.repo.parent, "clone", "-q", "--depth", "1", f"file://{self.remote}", str(shallow))
        run(shallow, "checkout", "-q", "--detach", "v0.30.0+42")
        self.assertEqual(promote(shallow, "ana", self.allowlist, "v0.30.0+42", True), "v0.30.0+40")
        self.assertEqual(self.staging(), self.tag_commit("v0.30.0+42"))


if __name__ == "__main__":
    unittest.main()
