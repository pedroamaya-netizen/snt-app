#!/usr/bin/env python3
#
# Genera lib/core/theme/lucide_icons.g.dart con los iconos Lucide que usa la
# app, tomados de la version EXACTA del diseno (el prototipo de Figma Make usa
# lucide-react 0.487.0).
#
# Por que no el paquete lucide_icons_flutter: trae Lucide 1.x, y entre esa
# version y la 0.487 cambiaron el dibujo de 14 de los 46 iconos del diseno.
# Aca se guarda el SVG de cada icono tal cual y lo pinta flutter_svg.
#
# Uso:
#
#     make lucide-icons
#
# Para agregar un icono: sumar su nombre de Lucide (el del archivo SVG, en
# kebab-case: "circle-check", "building-2") a tool/lucide_icons.txt y volver a
# correr. Los nombres estan en https://lucide.dev, pero ojo: la web muestra la
# version actual; si un nombre no existe en la 0.487.0 el script lo avisa.

import json
import sys
import urllib.request
from pathlib import Path

VERSION = "0.487.0"
SOURCE = f"https://unpkg.com/lucide-static@{VERSION}/icon-nodes.json"
ROOT = Path(__file__).resolve().parent.parent
NAMES = ROOT / "tool" / "lucide_icons.txt"
OUTPUT = ROOT / "lib" / "core" / "theme" / "lucide_icons.g.dart"


def identifier(name: str) -> str:
    head, *rest = name.split("-")
    return head + "".join(part.capitalize() for part in rest)


def markup(nodes: list) -> str:
    parts = []
    for tag, attrs in nodes:
        rendered = " ".join(
            f'{key}="{value}"' for key, value in attrs.items() if key != "key"
        )
        parts.append(f"<{tag} {rendered}/>")
    return "".join(parts)


def dart_string(text: str) -> str:
    escaped = text.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$")
    return f"'{escaped}'"


def main() -> int:
    names = sorted(
        {line.strip() for line in NAMES.read_text().splitlines() if line.strip()}
    )
    with urllib.request.urlopen(SOURCE) as response:
        nodes = json.load(response)

    missing = [name for name in names if name not in nodes]
    if missing:
        print(f"No existen en Lucide {VERSION}: {', '.join(missing)}", file=sys.stderr)
        return 1

    lines = [
        f"// GENERADO por tool/lucide_icons.py desde lucide-static@{VERSION}.",
        "// No editar a mano: agregar el nombre a tool/lucide_icons.txt y correr",
        "// `make lucide-icons`.",
        "",
        "import 'package:seniat/core/theme/app_icon_data.dart';",
        "",
        f"/// Iconos Lucide {VERSION}, la version del diseno. Se pintan con",
        "/// `AppIcon`.",
        "abstract final class LucideIcons {",
    ]
    for name in names:
        lines.append(f"  /// `{name}`")
        lines.append(
            f"  static const {identifier(name)} = AppIconData("
            f"'{name}', {dart_string(markup(nodes[name]))});"
        )
    lines.append("}")
    OUTPUT.write_text("\n".join(lines) + "\n")
    print(f"{len(names)} iconos en {OUTPUT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
