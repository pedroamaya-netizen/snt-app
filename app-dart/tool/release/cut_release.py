#!/usr/bin/env python3
#
# Job cortar-version: corta vX.Y.Z+N del commit del pipeline de dev. Calcula la
# version, junta las notas de changelog.d/ en el CHANGELOG, hace el commit
# chore(release) y el tag en dev, y los empuja (primero la rama, despues el tag:
# si dev avanzo mientras tanto, el push de la rama se rechaza y el tag no llega
# al remoto). Ver docs/superpowers/specs/2026-12-09-ci-android-qa-releases-design.md.
#
#   python3 tool/release/cut_release.py --user "$GITLAB_USER_LOGIN" \
#     --user-name "$GITLAB_USER_NAME" --allowlist tool/release/cortan.txt \
#     --expected-sha "$CI_COMMIT_SHA"
#
import argparse
import os
import re
import sys
import tempfile
from datetime import datetime, timedelta, timezone
from pathlib import Path

from changelog import full_section, insert_section, render_section
from commits import RELEASE_PREFIX
from fragments import load_fragments
from gitutil import ensure_full_history, git, require_user
from versioning import next_version, parse_version

# Venezuela no tiene horario de verano desde 2016; no depende de tzdata.
CARACAS = timezone(timedelta(hours=-4))

_PUBSPEC_VERSION = re.compile(r"^version:[ \t]*(\S+)[ \t]*$", re.MULTILINE)


class CutError(Exception):
    """El corte no se puede hacer desde este commit."""


def _bot_identity():
    # Por entorno y no con `-c user.name`: GIT_AUTHOR_* y GIT_COMMITTER_* ganan
    # sobre la configuracion, y un runner que las traiga firmaria a nombre de otro.
    name = os.environ.get("RELEASE_BOT_NAME") or "SeniatApp Release Bot"
    email = os.environ.get("RELEASE_BOT_EMAIL") or "release-bot@noreply"
    return {
        "GIT_AUTHOR_NAME": name,
        "GIT_AUTHOR_EMAIL": email,
        "GIT_COMMITTER_NAME": name,
        "GIT_COMMITTER_EMAIL": email,
    }


def _untagged_release(repo):
    """Version del chore(release) de la punta si su tag no llego al remoto.

    Pasa cuando la rama se empujo y el tag no (permiso de tags, red). Ese commit
    no tiene pipeline (va con ci.skip), asi que se retoma desde uno lanzado a
    mano sobre dev, y el corte completa el tag en vez de cortar otra version.
    """
    subject = git(repo, "log", "-1", "--format=%s", "HEAD")
    if not subject.startswith(RELEASE_PREFIX):
        return None
    try:
        version = parse_version(subject[len(RELEASE_PREFIX):].strip())
    except ValueError:
        raise CutError(f"la punta de dev es un corte con un numero que no entiendo: {subject}") from None
    if git(repo, "ls-remote", "--tags", "origin", f"refs/tags/{version.tag}"):
        return None
    _check_resumable(repo, version)
    return version


# Lo unico que toca un corte: si la punta trae otra cosa, no lo hizo este script.
_RELEASE_FILES = ("CHANGELOG.md", "pubspec.yaml")


def _check_resumable(repo, version):
    """Rechaza un chore(release) que no pudo salir de cut(): el bot firmaria el tag.

    Quien puede fusionar en dev podria dejar en la punta un commit con ese asunto,
    con codigo o con un numero a su gusto. El corte real es un commit simple que
    solo toca el CHANGELOG, el pubspec y changelog.d/, con el build siguiente.
    """
    def refuse(why):
        raise CutError(f"la punta de dev dice ser el corte de {version.tag}, pero {why}; no se taggea.")

    if len(git(repo, "rev-list", "--parents", "-n", "1", "HEAD").split()) != 2:
        refuse("no es un commit simple")
    fields = git(repo, "diff-tree", "--no-commit-id", "--name-status", "--no-renames", "-r", "-z", "HEAD").split("\0")
    changes = list(zip(fields[0::2], fields[1::2]))
    # Un corte borra notas de changelog.d/; no las agrega ni las cambia.
    extra = [
        path for status, path in changes
        if path not in _RELEASE_FILES and not (path.startswith("changelog.d/") and status == "D")
    ]
    if extra:
        refuse(f"toca archivos que un corte no toca ({', '.join(extra[:3])})")
    # Del pubspec solo cambia la linea version: (las dependencias entran al build).
    before = git(repo, "show", "HEAD~1:pubspec.yaml")
    after = git(repo, "show", "HEAD:pubspec.yaml")
    if _PUBSPEC_VERSION.sub("version:", before, count=1) != _PUBSPEC_VERSION.sub("version:", after, count=1):
        refuse("cambia el pubspec mas alla de la version")
    tags = [parse_version(t) for t in git(repo, "tag", "-l", "v*").splitlines()]
    newest = max(tags, default=None, key=lambda v: (v.build, v.major, v.minor, v.patch))
    if newest is not None and (
        version.build != newest.build + 1
        or (version.major, version.minor, version.patch) < (newest.major, newest.minor, newest.patch)
    ):
        refuse(f"no sigue a {newest.tag}")
    pubspec = (repo / "pubspec.yaml").read_text(encoding="utf-8")
    if _PUBSPEC_VERSION.search(pubspec).group(1) != str(version):
        refuse("el pubspec dice otra version")


def _tag(repo, version, message_text, identity):
    with tempfile.NamedTemporaryFile("w", suffix=".md", delete=False, encoding="utf-8") as f:
        f.write(message_text)
        message = f.name
    try:
        git(repo, "tag", "-f", "-a", version.tag, "--cleanup=verbatim", "-F", message, env=identity)
    finally:
        os.unlink(message)


def _resume_tag(repo, version):
    changelog = (repo / "CHANGELOG.md").read_text(encoding="utf-8")
    _tag(repo, version, full_section(changelog, version), _bot_identity())
    git(repo, "push", "-q", "origin", f"refs/tags/{version.tag}")
    print(f"El corte de {version.tag} habia quedado sin tag en el remoto: tag completado.")


def cut(repo, user, user_name, allowlist, expected_sha, today, force, push, before_push=None):
    """Corta la version y devuelve su numero. No toca nada si algo falla antes del commit."""
    repo = Path(repo)
    require_user(user, allowlist, "cortar una version")

    ensure_full_history(repo)
    git(repo, "fetch", "-q", "--tags", "origin", "+refs/heads/dev:refs/remotes/origin/dev")
    tip = git(repo, "rev-parse", "origin/dev")
    head = git(repo, "rev-parse", "HEAD")
    if tip != expected_sha or head != expected_sha:
        raise CutError(
            "dev avanzo desde este pipeline: corta desde el pipeline del ultimo commit de dev."
        )

    pending = _untagged_release(repo)
    if pending is not None:
        if push:
            _resume_tag(repo, pending)
        return pending

    pubspec_path = repo / "pubspec.yaml"
    pubspec = pubspec_path.read_text(encoding="utf-8")
    current = parse_version(_PUBSPEC_VERSION.search(pubspec).group(1))
    last_tag = git(repo, "describe", "--tags", "--abbrev=0", "--match", "v*", "HEAD")
    subjects = git(repo, "log", "--no-merges", "--format=%s", f"{last_tag}..HEAD").splitlines()
    tags = git(repo, "tag", "-l", "v*").splitlines()
    max_tag_build = max((parse_version(t).build for t in tags), default=0)
    version = next_version(current, max_tag_build, subjects, force)
    if version.tag in tags:
        raise CutError(f"el tag {version.tag} ya existe; un tag no se mueve")

    notes_dir = repo / "changelog.d"
    fragments = load_fragments(notes_dir)
    section = render_section(version, today, user_name, fragments)
    changelog_path = repo / "CHANGELOG.md"
    changelog_path.write_text(
        insert_section(changelog_path.read_text(encoding="utf-8"), section), encoding="utf-8"
    )
    pubspec_path.write_text(
        _PUBSPEC_VERSION.sub(f"version: {version}", pubspec, count=1), encoding="utf-8"
    )
    if fragments:
        git(repo, "rm", "-q", "--", *(f"changelog.d/{f.name}" for f in fragments))
    git(repo, "add", "CHANGELOG.md", "pubspec.yaml")

    identity = _bot_identity()
    git(
        repo,
        "commit", "-q", "-m", f"chore(release): {version.tag}", "-m", f"Cut-by: {user}",
        env=identity,
    )
    _tag(repo, version, section, identity)

    if push:
        if before_push:
            before_push()
        git(repo, "push", "-q", "-o", "ci.skip", "origin", "HEAD:refs/heads/dev")
        git(repo, "push", "-q", "origin", f"refs/tags/{version.tag}")
    return version


def main(argv):
    parser = argparse.ArgumentParser(description="Corta una version de QA desde dev.")
    parser.add_argument("--repo", default=".")
    parser.add_argument("--user", required=True, help="usuario de GitLab que lanzo el job")
    parser.add_argument("--user-name", required=True, help="nombre para el CHANGELOG")
    parser.add_argument("--allowlist", required=True)
    parser.add_argument("--expected-sha", required=True, help="commit del pipeline")
    parser.add_argument("--force", action="store_true", help="cortar aunque no haya feat ni fix")
    parser.add_argument("--no-push", action="store_true")
    args = parser.parse_args(argv)

    today = datetime.now(CARACAS).strftime("%Y-%m-%d")
    version = cut(
        args.repo, args.user, args.user_name, args.allowlist, args.expected_sha,
        today, args.force, not args.no_push,
    )
    Path(args.repo, "release.env").write_text(f"RELEASE_TAG={version.tag}\n", encoding="utf-8")
    print(f"Version cortada: {version.tag}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
