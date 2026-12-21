#!/usr/bin/env python3
#
# Revisa config/<flavor>.json antes de compilar una entrega a QA.
#
# Los config no se versionan y `make bootstrap` los crea con USE_FAKE_AUTH en
# true para dev y sin el secreto HMAC, asi que se revisan antes de cada build en
# vez de confiar en que esten bien. AppConfig.validate() tambien los revisa,
# pero al arrancar la app: para entonces el build ya esta en TestFlight o en
# Firebase, y lo unico que ve QA es una app que se cierra.
#
#   python3 tool/check_qa_config.py staging    # lo llaman los build-*-release
#
import json
import sys

# Sin estos valores AppConfig.validate() cierra la app al arrancar.
REQUIRED = ("API_BASE_URL", "HMAC_CLIENT_ID", "HMAC_CLIENT_SECRET_SAIME", "BCS_ENVIRONMENT")

flavor = sys.argv[1]
path = f"config/{flavor}.json"

try:
    with open(path) as f:
        config = json.load(f)
except FileNotFoundError:
    sys.exit(f"Falta {path}: crealo con `make bootstrap` y completalo.")

problems = []
# Un FLAVOR de otro ambiente compila, pero AppConfig reporta un flavor distinto
# al nativo, y en dev habilitaria el login falso dentro de un build de staging.
if config.get("FLAVOR") != flavor:
    problems.append(f'FLAVOR es "{config.get("FLAVOR")}", tiene que ser "{flavor}"')
for key in ("USE_FAKE_AUTH", "DEMO_MODE"):
    if config.get(key):
        problems.append(f"{key} en true: una entrega a QA no lleva login falso ni modo demo")
for key in REQUIRED:
    if not config.get(key):
        problems.append(f"falta {key}: la app se cerraria al arrancar")

if problems:
    sys.exit(f"{path} no sirve para una entrega a QA:\n" + "\n".join(f"  - {p}" for p in problems))
