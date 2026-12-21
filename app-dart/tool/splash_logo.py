#!/usr/bin/env python3
#
# Genera lib/core/widgets/splash_logo_data.g.dart con las piezas del logo
# sintesis del SENIAT para que el splash las anime por separado.
#
# Por que datos y no el SVG: la ventana de "La puerta" agranda las S hasta 34
# veces y una imagen ya no quedaria nitida. Y por que no `path_parsing`: solo
# llega a la app como dependencia de flutter_svg, y agregar un paquete para
# leer seis comandos no se justifica.
#
# Uso:
#
#     python3 tool/splash_logo.py
#
# La fuente es el SVG oficial de assets/logos. El orden de sus trazos importa:
# las seis letras, las ocho estrellas y las tres S (roja, azul, amarilla).

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets" / "logos" / "seniat-sintesis-positivo.svg"
OUTPUT = ROOT / "lib" / "core" / "widgets" / "splash_logo_data.g.dart"


def commands(d):
    """Pasa un trazo a comandos absolutos M, L, C y Z."""
    tokens = re.findall(r"[A-Za-z]|-?\d*\.?\d+(?:e-?\d+)?", d)
    index, x, y = 0, 0.0, 0.0
    letters, values = [], []

    def number():
        nonlocal index
        index += 1
        return float(tokens[index - 1])

    command = None
    while index < len(tokens):
        if tokens[index].isalpha():
            command = tokens[index]
            index += 1
        if command in "ML":
            x, y = number(), number()
            letters.append(command)
            values += [x, y]
        elif command == "H":
            x = number()
            letters.append("L")
            values += [x, y]
        elif command == "V":
            y = number()
            letters.append("L")
            values += [x, y]
        elif command == "C":
            points = [number() for _ in range(6)]
            x, y = points[4], points[5]
            letters.append("C")
            values += points
        elif command == "Z":
            letters.append("Z")
        else:
            raise SystemExit(f"Comando de trazo no soportado: {command}")
    return "".join(letters), values


def piece(d):
    letters, values = commands(d)
    numbers = ", ".join(f"{value:g}" if value % 1 else f"{value:.1f}" for value in values)
    return f"  ('{letters}', <double>[{numbers}]),\n"


def gradient(svg, name):
    block = re.search(rf'<linearGradient id="{name}"(.*?)</linearGradient>', svg, re.S).group(1)
    coordinates = [re.search(rf'{axis}="([^"]+)"', block).group(1) for axis in ("x1", "y1", "x2", "y2")]
    stops = re.findall(r'<stop(?: offset="([^"]+)")?(?: stop-color="([^"]+)")?', block)
    offsets = ", ".join(str(float(offset or 0)) for offset, _ in stops)
    colors = ", ".join(f"0xFF{color[1:].upper()}" for _, color in stops)
    return (
        f"  (<double>[{', '.join(coordinates)}], <double>[{offsets}], <int>[{colors}]),\n"
    )


def main():
    svg = SOURCE.read_text()
    paths = re.findall(r'<path d="([^"]+)"', svg)
    if len(paths) != 17:
        raise SystemExit(f"Se esperaban 17 trazos y hay {len(paths)}")

    output = [
        "// GENERADO por tool/splash_logo.py desde el SVG oficial. No editar a mano.\n\n",
        "/// Letras de \"seniat\": comandos (M, L, C, Z) y coordenadas.\n",
        "const splashLogoLetters = <(String, List<double>)>[\n",
        *[piece(d) for d in paths[:6]],
        "];\n\n/// Las ocho estrellas bajo el nombre.\n",
        "const splashLogoStars = <(String, List<double>)>[\n",
        *[piece(d) for d in paths[6:14]],
        "];\n\n/// Las tres S: amarilla, azul y roja.\n",
        "const splashLogoEsses = <(String, List<double>)>[\n",
        piece(paths[16]), piece(paths[15]), piece(paths[14]),
        "];\n\n/// Degradado de cada S: extremos, paradas y colores.\n",
        "const splashLogoGradients = <(List<double>, List<double>, List<int>)>[\n",
        gradient(svg, "paint2_linear_2025_586"),
        gradient(svg, "paint1_linear_2025_586"),
        gradient(svg, "paint0_linear_2025_586"),
        "];\n",
    ]
    OUTPUT.write_text("".join(output))
    print(f"Escrito {OUTPUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
