"""Pocket Archivist's offline regression runner (also used by CI)."""
import argparse
from datetime import datetime, timezone
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time
import zipfile

ROOT = Path(__file__).resolve().parents[1]
HERE = Path(__file__).resolve().parent
LABELS = {
    "catalog": "Quest, item and NPC catalog lookups",
    "journal": "Quest progress and linked objectives",
    "notebook": "Notes, bookmarks and character history",
    "guide": "Welcome, updates and guidance preferences",
    "banners": "Alliance, Horde and racial greetings",
    "connection": "Missing or incompatible QuestieDB",
    "share": "Sharing and private drafts",
    "pins": "Map pins, filters and farming areas",
    "cloth": "Cloth source fallback and clusters",
    "paths": "Suggested paths and coordinate limits",
    "stress": "Large farming lists and repeated calculations",
}
MANUAL = [
    "Welcome, Help and Sources layout; sounds and links",
    "Map zoom, fog, map changes, path traversal and clearing",
    "Actual logout/reload: notes, bookmarks and preferences",
    "Combat, other addons and normal gameplay responsiveness",
    "Higher-level gathering and cloth locations in WoW Forever",
]


def identity():
    toc = (ROOT / "PocketArchivist/PocketArchivist.toc").read_text(encoding="utf-8")
    version = next(line.split(":", 1)[1].strip() for line in toc.splitlines()
                   if line.startswith("## Version:"))
    digest = hashlib.sha256()
    files = list((ROOT / "PocketArchivist").glob("*"))
    for path in sorted(p for p in files if p.is_file() and p.name != "LICENSE"):
        digest.update(path.name.encode() + b"\0" + path.read_bytes() + b"\0")
    return version, digest.hexdigest()


def runtime():
    lua = shutil.which("lua5.1")
    compiler = shutil.which("luac5.1")
    if lua and compiler:
        return "Lua 5.1", [lua], [compiler, "-p"]
    try:
        if importlib.util.find_spec("lupa.lua51"):
            command = [sys.executable, str(HERE / "lua_worker.py")]
            return "Lupa / Lua 5.1", command + ["run"], command + ["syntax"]
    except ImportError:
        pass
    return "Unavailable", None, None


def result(name, status, output="", seconds=0):
    return dict(name=name, status=status, output=output, seconds=round(seconds, 3))


def execute(name, command, timeout=120):
    start = time.monotonic()
    try:
        proc = subprocess.run(command, cwd=ROOT, capture_output=True, text=True,
                              encoding="utf-8", errors="replace", timeout=timeout,
                              env={**os.environ, "PYTHONIOENCODING": "utf-8"},
                              creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
        return result(name, "PASS" if proc.returncode == 0 else "FAIL",
                      (proc.stdout + proc.stderr).strip(), time.monotonic()-start)
    except subprocess.TimeoutExpired:
        return result(name, "FAIL", f"Timed out after {timeout}s", time.monotonic()-start)
    except OSError as exc:
        return result(name, "BLOCKED", str(exc), time.monotonic()-start)


def package():
    with tempfile.TemporaryDirectory(prefix="pa-test-") as directory:
        check = execute("Install ZIP", [sys.executable, str(ROOT / "scripts/build.py"),
                                       "--out", directory])
        if check["status"] != "PASS":
            return check
        try:
            archive, = Path(directory).glob("*.zip")
            with zipfile.ZipFile(archive) as z:
                assert z.testzip() is None, "ZIP CRC check failed"
                assert all(n.startswith("PocketArchivist/") for n in z.namelist())
                assert "PocketArchivist/PocketArchivist.toc" in z.namelist()
                assert "PocketArchivist/LICENSE" in z.namelist()
                assert not any("testbench" in n or "/tests/" in n for n in z.namelist())
            check["output"] = (f"{archive.name} | {archive.stat().st_size} bytes\n"
                               f"SHA-256: {hashlib.sha256(archive.read_bytes()).hexdigest()}\n"
                               "ZIP integrity passed; developer tools excluded.")
        except Exception as exc:
            check.update(status="FAIL", output=str(exc))
        return check


def run(on_result=lambda row: None):
    version, digest = identity()
    engine, lua, syntax = runtime()
    rows = []

    def add(row):
        rows.append(row)
        on_result(row)

    files = sorted((ROOT / "PocketArchivist").glob("*.lua"))
    if not syntax:
        add(result("Lua syntax", "BLOCKED", "Install Lupa: python -m pip install lupa"))
    else:
        checks = [execute(p.name, syntax + [p.relative_to(ROOT).as_posix()]) for p in files]
        status = "PASS" if checks and all(c["status"] == "PASS" for c in checks) else "FAIL"
        add(result("Lua syntax", status, "\n".join(
            f'{c["status"]}: {c["name"]} {c["output"]}' for c in checks),
            sum(c["seconds"] for c in checks)))

    tests = {p.stem: p for p in (ROOT / "tests").glob("*.lua")}
    # Do not silently pass if a known regression test disappears.
    for key in list(LABELS) + sorted(tests.keys() - LABELS.keys()):
        name = LABELS.get(key, key)
        if key not in tests:
            add(result(name, "FAIL", f"Missing test: tests/{key}.lua"))
        elif not lua:
            add(result(name, "BLOCKED", "Lua 5.1 runtime unavailable"))
        else:
            add(execute(name, lua + [tests[key].relative_to(ROOT).as_posix()]))
    required = ("bash", "jq", "python3", "unzip", "cmp", "mktemp")
    if os.name == "nt" or not all(shutil.which(p) for p in required):
        add(result("Offline release workflow", "SKIP",
                   "Requires a Unix shell and utilities. GitHub Actions runs this check."))
    else:
        add(execute("Offline release workflow", ["bash", "tests/release.sh"]))
    add(package())
    if identity() != (version, digest):
        add(result("Source consistency", "FAIL", "Addon source changed during the run"))
    return dict(testbench_version="0.1.0", version=version, source_sha256=digest, runtime=engine,
                timestamp=datetime.now(timezone.utc).isoformat(), checks=rows,
                manual=[dict(task=t, status="NOT TESTED", note="") for t in MANUAL])


def successful(report):
    return bool(report["checks"]) and all(r["status"] == "PASS" for r in report["checks"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", type=Path, help="Write machine-readable JSON")
    args = parser.parse_args()
    report = run(lambda r: print(f'{r["status"]:7} {r["name"]}', flush=True))
    if args.report:
        args.report.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    for row in report["checks"]:
        print(f'\n{row["status"]}: {row["name"]}\n{row["output"]}')
    print("\nReal-client verification is separate.")
    return 0 if successful(report) else 1


if __name__ == "__main__":
    sys.exit(main())
