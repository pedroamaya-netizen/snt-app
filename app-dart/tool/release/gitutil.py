#!/usr/bin/env python3
#
# git y permisos para los jobs de entrega (cortar y promover).
#
# Los permisos van en listas versionadas (tool/release/cortan.txt y
# promueven-staging.txt), no en GitLab: la Community Edition solo limita ramas y
# tags por rol, no por persona. Mismo patron que pro-releasers.txt del backend.
#
import os
import subprocess
from pathlib import Path


class GitError(Exception):
    """Un comando de git fallo; el mensaje trae su stderr."""


class NotAllowed(Exception):
    """Quien lanzo el job no esta en la lista de esa accion."""


def git(repo, *args, env=None):
    """Corre `git -C repo ...` y devuelve su salida sin espacios al final.

    `env` agrega variables al entorno heredado (por ejemplo, la identidad del bot).
    """
    result = subprocess.run(
        ["git", "-C", str(repo), *args],
        capture_output=True,
        text=True,
        env={**os.environ, **env} if env else None,
    )
    if result.returncode != 0:
        raise GitError(f"git {' '.join(args)}: {result.stderr.strip()}")
    return result.stdout.rstrip()


def ensure_full_history(repo):
    """Completa un clon superficial (GitLab clona con profundidad 20).

    Sin la historia completa, merge-base y describe no ven los commits mas alla
    del borde y responden como si no hubiera ancestro ni tag.
    """
    if git(repo, "rev-parse", "--is-shallow-repository") == "true":
        git(repo, "fetch", "-q", "--unshallow", "--tags", "origin")


def load_allowlist(path):
    """Un usuario de GitLab por linea; ignora lineas vacias y comentarios (#)."""
    users = set()
    for line in Path(path).read_text(encoding="utf-8").splitlines():
        line = line.split("#", 1)[0].strip()
        if line:
            users.add(line)
    return users


def require_user(user, allowlist, action):
    """Lanza NotAllowed si `user` no esta en la lista. Falla cerrado si esta vacia."""
    if user not in load_allowlist(allowlist):
        raise NotAllowed(
            f"{user or '(sin usuario)'} no puede {action}: no esta en {allowlist}. "
            "Para sumarlo, un MR que lo agregue a esa lista."
        )
