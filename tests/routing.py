"""Run only the workflow's edition decision in a temporary checkout with fake history."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import textwrap

workflow = Path(".github/workflows/release.yml").read_text(encoding="utf-8")
decision = workflow.split("id: edition\n", 1)[1].split("        run: |\n", 1)[1]
script = textwrap.dedent(decision.split("\n      - ", 1)[0])
if "needs.build.outputs.curseforge == 'true'" not in workflow:
    raise RuntimeError("Missing CurseForge upload guard")
history = Path(".github/workflows/release-history.yml").read_text(encoding="utf-8")
if '"--latest"' in history or "--latest=true" in history:
    raise RuntimeError("The history job must never promote an old release")


def check(version, expected, event="push", message="", ref="refs/heads/main",
          publish="false", promote="false", previous="1.1.1"):
    toc.write_text(f"## Version: {version}\n")
    output.write_text("")
    env = dict(PATH=tmp + os.pathsep + os.environ["PATH"], GITHUB_REF=ref,
               GITHUB_REF_TYPE="tag" if ref.startswith("refs/tags/") else "branch",
               GITHUB_REF_NAME=ref.split("/")[-1], GITHUB_EVENT_NAME=event,
               MESSAGE=message, PREVIOUS=previous, PUBLISH=publish,
               PROMOTE_CURSEFORGE=promote, GITHUB_OUTPUT=str(output))
    result = subprocess.run(["bash", "-ec", script], cwd=tmp, env=env, timeout=5)
    wanted = "" if expected in (None, "error") else f"tag=v{version}\ncurseforge={expected}\n"
    if (result.returncode != 0) != (expected == "error") or output.read_text() != wanted:
        raise RuntimeError(f"Unexpected routing for {event} {ref} {version} {message}: {output.read_text()!r}")


with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    output = root / "output"
    toc = root / "PocketArchivist/PocketArchivist.toc"
    toc.parent.mkdir()
    (root / "scripts").mkdir()
    shutil.copy("scripts/curseforge-target.sh", root / "scripts")
    git = root / "git"
    git.write_text('#!/bin/sh\necho "## Version: $PREVIOUS"\n')
    git.chmod(0o755)
    check("1.1.2", None)
    check("1.1.2", "true", message="Release v1.1.2")
    check("1.1.2", "true", ref="refs/tags/v1.1.2")
    check("1.1.2", "error", ref="refs/tags/v1.1.1")
    check("1.1.2", None, event="pull_request", message="Release v1.1.2")
    check("1.1.2", None, event="workflow_dispatch", publish="true", ref="refs/heads/dev")
    for n in range(1, 12):
        beta = f"1.1.2-beta.{n}"
        check(beta, "true" if n in (8, 9) else "false")
        check(beta, None, previous=beta)
        check(beta, None, message="Backfill v1.1.2 GitHub prereleases")
        check(beta, "true" if n >= 8 else "false", event="workflow_dispatch", publish="true", promote="true")
print("50 release decisions passed with simulated refs, events, version changes and promotions.")
