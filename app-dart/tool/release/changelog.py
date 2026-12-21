#!/usr/bin/env python3
#
# Seccion de una version en CHANGELOG.md, armada con las notas de changelog.d/,
# y lectura de secciones ya publicadas (para las notas de QA). El formato es el
# de «Formato del CHANGELOG y notas» en docs/releases.md.
#
import re

from fragments import SUBSECTIONS
from versioning import parse_version

# Marca fija de los items que solo existen en dev; las notas de staging la usan
# para dejarlos afuera.
DEV_ONLY_SUFFIX = " _(solo dev)_"

NO_CHANGES = "Sin cambios visibles para QA.\n"

_HEADING = re.compile(r"^## \[([^\]]+)\] - \d{4}-\d{2}-\d{2}$", re.MULTILINE)
_NUMBERED = re.compile(r"^(\d+\. |- )")


class ChangelogError(Exception):
    """El CHANGELOG no tiene la forma esperada para esta operacion."""


def _render_item(item, dev_only, number):
    if number is not None:
        item = _NUMBERED.sub(f"{number}. ", item, count=1)
    return item + DEV_ONLY_SUFFIX if dev_only else item


def render_section(version, date, cut_by, fragments):
    """Seccion completa de la version, con titulo y cabecera."""
    header = (
        f"## [{version}] - {date}\n"
        "\n"
        "Entregada a dev al cortarla; a staging, cuando se promueve (la rama `staging` apunta a la última promovida).\n"
        f"Android: `SeniatApp-<flavor>-v{version}.apk`. iOS: el mismo número, subido desde el Mac.\n"
        f"Cortada por: {cut_by}.\n"
        "\n"
    )
    blocks = []
    for title in SUBSECTIONS:
        numbered = title == "Qué probar"
        lines = []
        for fragment in fragments:
            for item in fragment.items.get(title, []):
                number = len(lines) + 1 if numbered else None
                lines.append(_render_item(item, fragment.dev_only, number))
        if lines:
            blocks.append(f"### {title}\n" + "\n".join(lines) + "\n")
    return header + ("\n".join(blocks) if blocks else NO_CHANGES)


def _sections(changelog):
    """(version, cuerpo) de cada seccion, en el orden del archivo (la mas nueva primero)."""
    headings = list(_HEADING.finditer(changelog))
    for i, heading in enumerate(headings):
        end = headings[i + 1].start() if i + 1 < len(headings) else len(changelog)
        yield parse_version(heading.group(1)), changelog[heading.end():end].strip("\n") + "\n"


def insert_section(changelog, section):
    """Pone la seccion antes de la version mas nueva, despues de la introduccion."""
    version = parse_version(_HEADING.match(section).group(1))
    if any(v == version for v, _ in _sections(changelog)):
        raise ChangelogError(f"el CHANGELOG ya tiene la seccion de {version}")
    first = _HEADING.search(changelog)
    cut = first.start() if first else len(changelog)
    return changelog[:cut] + section + "\n" + changelog[cut:]


def section_for(changelog, version):
    """Cuerpo de la seccion de una version, sin su titulo."""
    for v, text in _sections(changelog):
        if v == version:
            return text
    raise ChangelogError(f"el CHANGELOG no tiene la seccion de {version}")


def full_section(changelog, version):
    """Seccion de una version con su titulo, como la escribio render_section."""
    for heading in _HEADING.finditer(changelog):
        if parse_version(heading.group(1)) == version:
            return heading.group(0) + "\n\n" + section_for(changelog, version)
    raise ChangelogError(f"el CHANGELOG no tiene la seccion de {version}")


def sections_between(changelog, after, upto):
    """Secciones de `upto` hacia atras, sin incluir `after` (None: solo `upto`)."""
    result = []
    collecting = False
    for v, text in _sections(changelog):
        if v == upto:
            collecting = True
        if not collecting:
            continue
        if after is not None and v == after:
            return result
        result.append((v, text))
        if after is None:
            return result
    if not collecting:
        raise ChangelogError(f"el CHANGELOG no tiene la seccion de {upto}")
    raise ChangelogError(f"el CHANGELOG no tiene la seccion de {after}")
