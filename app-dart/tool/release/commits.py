#!/usr/bin/env python3
#
# Tipos de commit convencionales (feat, fix, ...). Los usan el control de notas
# de los MR (check_mr_note.py) y el calculo de la version (versioning.py).
#
import re

_CONVENTIONAL = re.compile(r"^([A-Za-z]+)(\([^)]*\))?!?:\s")

# Tipos que QA puede ver: piden nota y suben la version.
VISIBLE_TYPES = frozenset({"feat", "fix", "perf"})

RELEASE_PREFIX = "chore(release):"


def commit_type(subject):
    """Tipo convencional en minusculas, o None si el asunto no lo es."""
    match = _CONVENTIONAL.match(subject)
    return match.group(1).lower() if match else None


def is_release(subject):
    """El commit de una entrega anterior (chore(release): vX.Y.Z+N)."""
    return subject.startswith(RELEASE_PREFIX)


def needs_note(subjects):
    """True si algun commit trae un cambio que QA puede ver."""
    return any(
        commit_type(s) in VISIBLE_TYPES for s in subjects if not is_release(s)
    )
