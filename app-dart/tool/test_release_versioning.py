#!/usr/bin/env python3
#
# Tests de tool/release/versioning.py (tabla «Numero de version» de docs/releases.md).
#
#   python3 -m unittest discover -s tool -p 'test_*.py'    # o: make test-tools
#
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "release"))

from versioning import NothingToRelease, Version, next_version, parse_version  # noqa: E402

CURRENT = Version(0, 29, 0, 40)


def bump(subjects, max_tag_build=40, force=False):
    return str(next_version(CURRENT, max_tag_build, subjects, force))


class VersionTest(unittest.TestCase):
    def test_parse_and_format(self):
        self.assertEqual(parse_version("0.29.0+40"), CURRENT)
        self.assertEqual(parse_version("v0.29.0+40"), CURRENT)
        self.assertEqual(str(CURRENT), "0.29.0+40")
        self.assertEqual(CURRENT.tag, "v0.29.0+40")

    def test_parse_rejects_garbage(self):
        with self.assertRaises(ValueError):
            parse_version("0.29+40")


class NextVersionTest(unittest.TestCase):
    def test_feat_bumps_minor(self):
        self.assertEqual(bump(["feat(x): a", "fix: b"]), "0.30.0+41")

    def test_fix_bumps_patch(self):
        self.assertEqual(bump(["fix: b"]), "0.29.1+41")

    def test_perf_bumps_patch(self):
        self.assertEqual(bump(["perf: b"]), "0.29.1+41")

    def test_breaking_is_minor_before_1_0(self):
        self.assertEqual(bump(["feat!: a"]), "0.30.0+41")

    def test_internal_only_raises_unless_forced(self):
        with self.assertRaises(NothingToRelease):
            bump(["chore: a", "docs: b"])
        self.assertEqual(bump(["chore: a", "docs: b"], force=True), "0.29.1+41")

    def test_no_commits_raises_unless_forced(self):
        with self.assertRaises(NothingToRelease):
            bump([])
        self.assertEqual(bump([], force=True), "0.29.1+41")

    def test_release_commits_are_ignored(self):
        with self.assertRaises(NothingToRelease):
            bump(["chore(release): v0.29.0+40"])

    def test_build_takes_max_of_pubspec_and_tags(self):
        self.assertEqual(bump(["fix: b"], max_tag_build=45), "0.29.1+46")

    def test_non_conventional_subject_counts_as_internal(self):
        with self.assertRaises(NothingToRelease):
            bump(["Update file"])


if __name__ == "__main__":
    unittest.main()
