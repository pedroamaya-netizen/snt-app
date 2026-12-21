#!/usr/bin/env python3
#
# Notas de Firebase App Distribution para QA, en texto plano, desde el
# CHANGELOG (plantilla de «Formato del CHANGELOG y notas» en docs/releases.md).
#
#   python3 tool/release/qa_notes.py --flavor dev --tag "$CI_COMMIT_TAG" --out notas-qa.txt
#   python3 tool/release/qa_notes.py --flavor staging --tag "$CI_COMMIT_TAG" \
#     --previous-tag "$PREVIOUS_STAGING_TAG" --out notas-qa.txt
#
# dev lleva la seccion de su version. staging junta las versiones desde la que
# tenia (exclusive) hasta esta, sin los items «solo dev» ni las subsecciones que
# quedan vacias. Sin datos de prueba: esos van por el canal privado de QA.
#
import argparse
import re
import sys
from pathlib import Path

from changelog import DEV_ONLY_SUFFIX, NO_CHANGES, sections_between
from versioning import parse_version

_SUBSECTION = re.compile(r"^### (.+)$")
_ITEM = re.compile(r"^(\d+\. |- )")

_APP = {"dev": "SeniatApp", "staging": "SeniatApp Staging"}


def _parse(body):
    """[(titulo, [item])] de una seccion; descarta la cabecera previa al primer ###."""
    blocks = []
    for line in body.splitlines():
        heading = _SUBSECTION.match(line)
        if heading:
            blocks.append((heading.group(1), []))
        elif not blocks or not line.strip():
            continue
        elif _ITEM.match(line) or not blocks[-1][1]:
            blocks[-1][1].append(line)
        else:
            blocks[-1][1][-1] += "\n" + line
    return blocks


def _plain(text):
    """Sin marcas de Markdown: Firebase muestra las notas como texto."""
    return text.replace(DEV_ONLY_SUFFIX, " (solo dev)").replace("**", "").replace("`", "")


def _render(body, keep_dev_only):
    lines = []
    for title, items in _parse(body):
        if not keep_dev_only:
            items = [i for i in items if not i.endswith(DEV_ONLY_SUFFIX)]
        if not items:
            continue
        if title == "Qué probar":
            items = [_ITEM.sub(f"{n}. ", item, count=1) for n, item in enumerate(items, 1)]
        lines.append(title + "\n" + "\n".join(_plain(i) for i in items) + "\n")
    return "\n".join(lines) if lines else NO_CHANGES


def _number(version):
    return f"{version.major}.{version.minor}.{version.patch} ({version.build})"


def qa_notes(changelog, flavor, tag, previous_tag):
    """Notas de la entrega de `tag` al ambiente `flavor` (dev o staging)."""
    if flavor not in _APP:
        raise ValueError(f"flavor sin notas de QA: {flavor}")
    version = parse_version(tag)
    number = _number(version)
    header = (
        f"SeniatApp {number}, ambiente {flavor}\n"
        "\n"
        "Instalar:\n"
        f"• iOS: el mismo número en TestFlight ({_APP[flavor]}), lo sube Ezequiel.\n"
        "  Puede llegar después que el APK.\n"
        "• Android: Firebase App Distribution, app App Tester o correo de invitación.\n"
        "  Si no deja actualizar, desinstalar la anterior y reinstalar.\n"
        "\n"
    )
    if flavor == "staging":
        header += "Solo funciona desde Venezuela o con la VPN.\n\n"
        previous = parse_version(previous_tag) if previous_tag else None
        body = "\n".join(
            f"Versión {_number(v)}\n" + _render(text, keep_dev_only=False)
            for v, text in sections_between(changelog, previous, version)
        )
    else:
        body = _render(sections_between(changelog, None, version)[0][1], keep_dev_only=True)
    footer = (
        f"\nPara reportar: versión {number}, plataforma, modelo, usuario o cédula usada,\n"
        "pasos exactos y captura o video, por el canal privado de QA.\n"
    )
    return header + body + footer


def main(argv):
    parser = argparse.ArgumentParser(description="Arma las notas de QA de una entrega.")
    parser.add_argument("--flavor", required=True, choices=sorted(_APP))
    parser.add_argument("--tag", required=True)
    parser.add_argument("--previous-tag", default="")
    parser.add_argument("--changelog", default="CHANGELOG.md")
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)

    changelog = Path(args.changelog).read_text(encoding="utf-8")
    notes = qa_notes(changelog, args.flavor, args.tag, args.previous_tag or None)
    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(notes, encoding="utf-8")
    print(notes)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
