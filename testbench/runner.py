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
VERSION = "0.5.3"
LABELS = {
    "navigation": "Character defaults, page controls and Ledger navigation",
    "search": "Incremental sorting, cancellation and result order",
    "gear": "Gear searches, 27 specializations and five PvP brackets",
    "players": "Class, race, level, faction and window bounds",
    "chat": "Chat links, update notices and unsaved notes",
    "dialogs": "Keyboard copying, popup navigation and pending searches",
    "sourcecopy": "Item source selection, keyboard focus and pagination",
    "interaction": "Item tooltips, farming return, source copying and idle work",
    "upgrade": "Saved settings and character data after upgrades",
    "professions": "Ledger bag changes, Tailoring and Engineering",
    "ledger": "Material goals and inventory progress",
    "recipes": "Recipe outputs, fixed materials and import validation",
    "catalog": "Quest, item and NPC catalog lookups",
    "overlap": "Dungeon progress, overlapping objectives and same-name links",
    "journal": "Quest progress and linked objectives",
    "notebook": "Notes, bookmarks and character history",
    "guide": "Welcome, updates and guidance preferences",
    "banners": "Alliance, Horde and racial greetings",
    "connection": "Missing or incompatible QuestieDB",
    "share": "Sharing and private drafts",
    "drops": "Forever reports, source coverage, small samples and mixed sorting",
    "pins": "Map pins, filters and farming areas",
    "cloth": "Cloth source fallback and clusters",
    "paths": "Suggested paths and coordinate limits",
    "stress": "Large farming lists and repeated calculations",
}
MANUAL = [
    "Help and Gear layout, chat clicks, keyboard copying and audio",
    "Map zoom, fog, map changes, path traversal and clearing",
    "Open a Farming source on page two, close the map and check the sort, zone and page",
    "Use Copy beside Show sources, then Next in the pop-up. Paste one source into unsent chat and compare it with the first row.",
    "Actual logout/reload: notes, bookmarks and preferences",
    "Combat, other addons and normal gameplay responsiveness",
    "Follow Brilliant Smallfish to its raw ingredient and Back. Preview a learned recipe and check its output page.",
    "Check Forever estimates, small samples, Classic fallback, zone order and map return",
    "Look up a random gear drop and a quest item. Check source attribution under Help",
    "Check While you're here on an item while both shared objectives are unfinished. Finish one and check the hint clears.",
]


def identity():
    toc = (ROOT / "PocketArchivist/PocketArchivist.toc").read_text(encoding="utf-8")
    version = next(line.split(":", 1)[1].strip() for line in toc.splitlines()
                   if line.startswith("## Version:"))
    digest = hashlib.sha256()
    files = list((ROOT / "PocketArchivist").glob("*"))
    for path in sorted(p for p in files if p.is_file() and p.name != "LICENSE"):
        digest.update(path.name.encode() + b"\0" + path.read_bytes() + b"\0")
    digest.update((ROOT / "LICENSE").read_bytes())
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


def verify(path):
    """Require exactly the installed manifest payload, including the shipped license."""
    folder = ROOT / "PocketArchivist"
    toc = folder / "PocketArchivist.toc"
    lines = toc.read_text(encoding="utf-8").splitlines()
    names = [line.strip().replace(chr(92), "/") for line in lines
             if line.strip() and not line.lstrip().startswith("#")]
    expected = {"PocketArchivist/" + n: folder / n for n in
                names + ["PocketArchivist.toc", "Bindings.xml", "README.txt", "DROP-DATA.txt"]}
    expected["PocketArchivist/LICENSE"] = ROOT / "LICENSE"
    with zipfile.ZipFile(path) as z:
        if len(z.namelist()) != len(set(z.namelist())):
            raise ValueError("Duplicate archive paths")
        difference = set(z.namelist()) ^ set(expected)
        if difference:
            raise ValueError(f"Missing or unexpected paths: {sorted(difference)}")
        for info in z.infolist():
            name = info.filename
            source = expected[name]
            if (len(name.split("/")) != 2 or "testbench" in name.lower()
                    or info.external_attr >> 28 == 10):
                raise ValueError(f"Invalid install entry: {name}")
            if info.file_size != source.stat().st_size or z.read(info) != source.read_bytes():
                raise ValueError(f"Content differs from the tested source: {name}")
    return hashlib.sha256(path.read_bytes()).hexdigest()


def package(candidate=None):
    with tempfile.TemporaryDirectory(prefix="pa-test-") as directory:
        check = execute("Install ZIP", [sys.executable, str(ROOT / "scripts/build.py"),
                                       "--out", directory])
        if check["status"] != "PASS":
            return check
        try:
            archive, = Path(directory).glob("*.zip")
            sha = verify(archive)
            check["output"] = (f"{archive.name} | {archive.stat().st_size} bytes\n"
                               f"SHA-256: {sha}\nAll install files match source. Developer tools excluded.")
            check["sha256"] = sha
            if candidate is not None:
                candidate_sha = verify(candidate)
                check["candidate_sha256"] = candidate_sha
                check["output"] += f"\n{candidate.name} matches the tested files."
                check["identical_build"] = candidate_sha == sha
                check["output"] += (" Byte-identical build." if candidate_sha == sha
                                    else " ZIP encoding or metadata differs.")
        except Exception as exc:
            check.update(status="FAIL", output=str(exc))
        return check


def run(on_result=lambda row: None, candidate=None):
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
        workflow = execute("Offline release workflow", ["bash", "tests/release.sh"])
        if workflow["status"] == "PASS":
            workflow["output"] = ("Local simulation only. No uploads. Verified packaging, Forever version, "
                                  "QuestieDB dependency, invalid targets, rejection and timeout handling, "
                                  "retry protection, tag and asset conflicts.")
        add(workflow)
    if os.name == "nt" or not shutil.which("bash"):
        add(result("Release routing", "SKIP", "Requires Bash on Unix or GitHub Actions."))
    else:
        add(execute("Release routing", [sys.executable, "tests/routing.py"]))
    add(execute("Snapshot validation and attribution", [sys.executable, "tests/snapshot.py"]))
    add(package(candidate))
    if identity() != (version, digest):
        add(result("Source consistency", "FAIL", "Addon source changed during the run"))
    return dict(testbench_version=VERSION, version=version, source_sha256=digest, runtime=engine,
                timestamp=datetime.now(timezone.utc).isoformat(), checks=rows,
                manual=[dict(task=t, status="NOT TESTED", note="") for t in MANUAL])


def successful(report):
    return bool(report["checks"]) and all(r["status"] == "PASS" for r in report["checks"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", type=Path, help="Write machine-readable JSON")
    parser.add_argument("--candidate", type=Path, help="Compare an existing install ZIP to tested files")
    args = parser.parse_args()
    report = run(lambda r: print(f'{r["status"]:7} {r["name"]}', flush=True), args.candidate)
    if args.report:
        args.report.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    for row in report["checks"]:
        print(f'\n{row["status"]}: {row["name"]}\n{row["output"]}')
    print("\nReal-client verification is separate.")
    return 0 if successful(report) else 1


if __name__ == "__main__":
    sys.exit(main())
