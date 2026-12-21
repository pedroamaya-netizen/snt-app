#!/usr/bin/env python3
#
# Notas para QA de cada MR: un archivo por MR en changelog.d/ (ver su README).
# Al cortar una version, tool/release/cut_release.py las junta en la seccion
# del CHANGELOG. Un archivo por MR, y no una seccion compartida dentro del
# CHANGELOG, para que dos MRs no choquen en las mismas lineas.
#
import re
from dataclasses import dataclass, field
from pathlib import Path

# Las mismas subsecciones de docs/releases.md, en el orden en que salen.
SUBSECTIONS = ("Novedades", "Cambios", "Correcciones", "Qué probar", "Problemas conocidos")

# Archivos de changelog.d/ que no son notas.
IGNORED = frozenset({"README.md", "_template.md"})

DEV_ONLY_HEADER = "solo: dev"

_ITEM = re.compile(r"^(- |\d+\. )")
# Item vacio de la plantilla, aunque el editor le haya borrado el espacio final.
_EMPTY_ITEM = re.compile(r"^(-|\d+\.)\s*$")
_HEADING = re.compile(r"^###\s+(.*?)\s*$")
_COMMENT = re.compile(r"<!--.*?-->", re.DOTALL)


class FragmentError(Exception):
    """Un fragmento con un formato que no se puede juntar en el CHANGELOG."""


@dataclass
class Fragment:
    name: str
    dev_only: bool
    # Subseccion -> items, cada uno con sus lineas de continuacion.
    items: dict = field(default_factory=dict)


def parse_fragment(name, text):
    """Lee un fragmento. Lanza FragmentError con el nombre del archivo."""
    lines = _COMMENT.sub("", text).splitlines()
    dev_only = False
    while lines and not lines[0].strip():
        lines.pop(0)
    if lines and lines[0].strip() == DEV_ONLY_HEADER:
        dev_only = True
        lines.pop(0)

    items = {}
    current = None
    for line in lines:
        if not line.strip():
            continue
        heading = _HEADING.match(line)
        if heading:
            title = heading.group(1)
            if title not in SUBSECTIONS:
                raise FragmentError(
                    f"{name}: subseccion «{title}» desconocida; "
                    f"las permitidas son: {', '.join(SUBSECTIONS)}"
                )
            current = title
            items.setdefault(current, [])
            continue
        if current is None:
            raise FragmentError(
                f"{name}: hay texto antes de la primera subseccion («{line.strip()}»); "
                f"todo va dentro de una de: {', '.join(SUBSECTIONS)}"
            )
        if _EMPTY_ITEM.match(line):
            continue
        if _ITEM.match(line):
            # Un item vacio («- » o «1. ») es lo que deja la plantilla en una
            # subseccion que no se lleno: no es una nota.
            if _ITEM.sub("", line).strip():
                items[current].append(line.rstrip())
        elif line[:1].isspace() and items[current]:
            items[current][-1] += "\n" + line.rstrip()
        else:
            raise FragmentError(
                f"{name}: «{line.strip()}» no es un item; cada item empieza con «- » o «1. »"
            )

    items = {title: entries for title, entries in items.items() if entries}
    if not items:
        raise FragmentError(f"{name}: no tiene ningun item")
    return Fragment(name=name, dev_only=dev_only, items=items)


def load_fragments(directory):
    """Lee los fragmentos de changelog.d/, ordenados por nombre de archivo."""
    paths = sorted(
        p for p in Path(directory).glob("*.md") if p.name not in IGNORED
    )
    return [parse_fragment(p.name, p.read_text(encoding="utf-8")) for p in paths]
