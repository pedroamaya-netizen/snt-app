#!/usr/bin/env python3
#
# Job nota-qa: todo MR con un cambio que QA puede ver (feat, fix o perf) trae su
# nota en changelog.d/ (ver changelog.d/README.md). Ademas valida el formato de
# cada nota nueva o modificada, para que el corte de la version no falle despues.
#
#   python3 tool/release/check_mr_note.py --base "$CI_MERGE_REQUEST_DIFF_BASE_SHA"
#
import argparse
import os
import subprocess
import sys
from pathlib import PurePosixPath

from commits import needs_note
from fragments import IGNORED, FragmentError, load_fragments, parse_fragment

NOTES_DIR = "changelog.d"
SKIP_LABEL = "sin-nota-qa"

# Estados de `git diff --name-status` que cuentan como nota escrita en este MR.
# Un archivo borrado o solo renombrado no es una nota nueva.
WRITTEN = frozenset({"A", "M"})


def _is_fragment(path):
    p = PurePosixPath(path)
    return p.parent.as_posix() == NOTES_DIR and p.suffix == ".md" and p.name not in IGNORED


def check(subjects, changes, labels, read):
    """Errores del MR; una lista vacia significa que pasa."""
    errors = []
    written = [path for status, path in changes if status in WRITTEN and _is_fragment(path)]
    for path in written:
        try:
            parse_fragment(path, read(path))
        except FragmentError as error:
            errors.append(str(error))

    if needs_note(subjects) and not written and SKIP_LABEL not in labels:
        errors.append(
            "Este MR trae un cambio que QA puede ver (feat, fix o perf) y no agrega "
            f"una nota en {NOTES_DIR}/. Escribela siguiendo {NOTES_DIR}/README.md, "
            f"o ponle al MR la etiqueta «{SKIP_LABEL}» si QA no va a ver el cambio. "
            "Con la etiqueta, lanza un pipeline nuevo (Run pipeline): «Retry» no la ve."
        )
    return errors


def _git(*args):
    return subprocess.run(
        ["git", *args], check=True, capture_output=True, text=True
    ).stdout


def _resolve_base(base):
    """SHA del commit base, o None si `base` no nombra un commit.

    Sin esto, una base vacia deja el rango en `..HEAD` (vacio) y el MR pasa sin
    revisar nada; y una que empiece con `-` llegaria a git como opcion.
    """
    if not base or base.startswith("-"):
        return None
    result = subprocess.run(
        ["git", "rev-parse", "--verify", "--quiet", f"{base}^{{commit}}"],
        capture_output=True,
        text=True,
    )
    return result.stdout.strip() if result.returncode == 0 else None


def _changes(base):
    # -z: las rutas llegan tal cual, sin las comillas y escapes con que git
    # muestra un nombre con acentos.
    fields = _git("diff", "-z", "--name-status", f"{base}...HEAD").split("\0")
    pairs = []
    i = 0
    while i < len(fields) and fields[i]:
        status = fields[i]
        # En un renombre o copia (R100, C75) vienen la ruta vieja y la nueva;
        # cuenta la nueva.
        width = 2 if status[0] in "RC" else 1
        pairs.append((status, fields[i + width]))
        i += width + 1
    return pairs


def main(argv):
    parser = argparse.ArgumentParser(description="Exige la nota para QA de un MR.")
    parser.add_argument("--base", required=True, help="commit base del MR")
    args = parser.parse_args(argv)

    base = _resolve_base(args.base)
    if base is None:
        print(f"- --base {args.base!r} no es un commit de este repo; no se puede revisar el MR.")
        return 1

    subjects = _git("log", "--no-merges", "--format=%s", f"{base}..HEAD").splitlines()
    labels = {
        label.strip()
        for label in os.environ.get("CI_MERGE_REQUEST_LABELS", "").split(",")
        if label.strip()
    }

    def read(path):
        with open(path, encoding="utf-8") as f:
            return f.read()

    errors = check(subjects, _changes(base), labels, read)
    # Todas las notas del arbol, no solo las nuevas: un renombre con cambios
    # (R0xx) no cuenta como nota pero el corte igual lo va a leer.
    if os.path.isdir(NOTES_DIR):
        try:
            load_fragments(NOTES_DIR)
        except FragmentError as error:
            # Si ya salio por la nota nueva, check() lo nombro con la ruta.
            name, _, detail = str(error).partition(": ")
            if not any(e == f"{NOTES_DIR}/{name}: {detail}" for e in errors):
                errors.append(str(error))
    if errors:
        print("\n".join(f"- {e}" for e in errors))
        return 1
    print("Nota para QA: en orden.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
