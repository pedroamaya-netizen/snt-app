#!/usr/bin/env python3
#
# Numero de la proxima version, con la tabla «Numero de version» de
# docs/releases.md (antes de produccion, 0.x):
#   - algun feat            -> 0.(Y+1).0
#   - algun fix o perf      -> 0.Y.(Z+1)
#   - solo cambios internos -> nada que entregar, salvo que se fuerce (0.Y.(Z+1))
# N (build) = el mayor entre el del pubspec y el de los tags, mas uno.
#
import re
from dataclasses import dataclass

from commits import commit_type, is_release

_VERSION = re.compile(r"^v?(\d+)\.(\d+)\.(\d+)\+(\d+)$")


class NothingToRelease(Exception):
    """No hay cambios que QA pueda ver desde la ultima version."""


@dataclass(frozen=True)
class Version:
    major: int
    minor: int
    patch: int
    build: int

    def __str__(self):
        return f"{self.major}.{self.minor}.{self.patch}+{self.build}"

    @property
    def tag(self):
        return f"v{self}"


def parse_version(text):
    """Lee X.Y.Z+N o vX.Y.Z+N. Lanza ValueError si no tiene esa forma."""
    match = _VERSION.match(text.strip())
    if not match:
        raise ValueError(f"«{text}» no es una version X.Y.Z+N")
    return Version(*(int(part) for part in match.groups()))


def next_version(current, max_tag_build, subjects, force):
    """La version que sigue a `current` segun los commits desde la ultima."""
    types = {commit_type(s) for s in subjects if not is_release(s)}
    build = max(current.build, max_tag_build) + 1
    if "feat" in types:
        return Version(current.major, current.minor + 1, 0, build)
    if types & {"fix", "perf"} or force:
        return Version(current.major, current.minor, current.patch + 1, build)
    raise NothingToRelease(
        "No hay commits feat, fix ni perf desde la ultima version: QA no veria nada nuevo. "
        "Para cortar igual, lanza el job con FORZAR=1."
    )
