#!/usr/bin/env python3
#
# Job promover-staging: avanza la rama staging hasta el tag de una version ya
# entregada a dev (spec §4). Solo fast-forward: staging no admite commits propios
# y nunca retrocede.
#
#   python3 tool/release/promote_staging.py --user "$GITLAB_USER_LOGIN" \
#     --allowlist tool/release/promueven-staging.txt --tag "$CI_COMMIT_TAG"
#
# Escribe staging.env con PREVIOUS_STAGING_TAG (el tag que tenia staging, vacio
# si no tenia ninguno): con el, qa_notes.py junta las versiones que staging se
# salto.
#
import argparse
import sys
from pathlib import Path

from gitutil import GitError, ensure_full_history, git, require_user
from versioning import parse_version


class PromoteError(Exception):
    """Esta version no se puede promover a staging."""


def _previous_tag(repo):
    try:
        return git(repo, "describe", "--tags", "--abbrev=0", "--match", "v*", "origin/staging")
    except GitError:
        return None


def promote(repo, user, allowlist, tag, push):
    """Avanza staging hasta `tag`; devuelve el tag que tenia antes (o None)."""
    repo = Path(repo)
    require_user(user, allowlist, "promover a staging")
    parse_version(tag)

    ensure_full_history(repo)
    git(repo, "fetch", "-q", "--tags", "origin", "+refs/heads/staging:refs/remotes/origin/staging")
    target = git(repo, "rev-parse", "--verify", f"refs/tags/{tag}^{{commit}}")
    staging = git(repo, "rev-parse", "origin/staging")
    if staging == target:
        raise PromoteError(f"staging ya esta en {tag}.")
    try:
        git(repo, "merge-base", "--is-ancestor", staging, target)
    except GitError:
        raise PromoteError(
            f"staging no es ancestro de {tag}: o tiene commits propios o ya va por una "
            "version mas nueva. staging solo avanza por fast-forward; revisalo a mano."
        ) from None

    previous = _previous_tag(repo)
    if push:
        git(repo, "push", "-q", "-o", "ci.skip", "origin", f"{target}:refs/heads/staging")
    return previous


def main(argv):
    parser = argparse.ArgumentParser(description="Promueve una version de dev a staging.")
    parser.add_argument("--repo", default=".")
    parser.add_argument("--user", required=True, help="usuario de GitLab que lanzo el job")
    parser.add_argument("--allowlist", required=True)
    parser.add_argument("--tag", required=True, help="tag vX.Y.Z+N a promover")
    parser.add_argument("--no-push", action="store_true")
    args = parser.parse_args(argv)

    previous = promote(args.repo, args.user, args.allowlist, args.tag, not args.no_push)
    Path(args.repo, "staging.env").write_text(
        f"PREVIOUS_STAGING_TAG={previous or ''}\n", encoding="utf-8"
    )
    print(f"staging avanzo de {previous or '(sin tag)'} a {args.tag}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
