# Pocket Archivist Test Bench 0.1.0

A developer-only desktop companion for Windows (Python 3.9+ with Tk), with
the same offline runner used in CI. It tests the actual addon Lua files
with controlled simulated WoW APIs and synthetic data. It does not run WoW,
read your game installation or modify your SavedVariables.

## Start on Windows

1. Download and extract the **repository source**, not the installable
   addon release. Keep the root folder, scripts, tests and testbench together.
2. If Python is not installed, install Python 3 for Windows with Tcl/Tk.
3. In Command Prompt, run `py -3 -m pip install lupa` once. If you use the
   `python` command instead, use `python -m pip install lupa`.
4. Double-click `testbench/Start-Test-Bench.cmd`, then **Run all checks**.
5. Select a result to inspect the log. Use **In-game checks** to record real
   observations and **Export report** to save the results and notes as JSON.

Keep the Test Bench outside the WoW AddOns folder. The addon build excludes
all developer tools. To test a newer revision, use its matching project
source, not an old Test Bench against unrelated files. Only run trusted
project source. Nothing is uploaded by this tool.

## Command line and CI

From the repository root:

```sh
python3 testbench/runner.py --report test-report.json
```

The runner uses native Lua 5.1 + luac5.1 when available, otherwise Lupa's
Lua 5.1 implementation. Every Lua test runs in a separate process.
The offline release script needs Unix tools (bash, jq, unzip, etc.) and
is skipped on Windows. GitHub Actions runs it with local HTTP stand-ins.
No release is created or sent by this test. The runner exits nonzero for
any failure, blocked check or skip; the GUI shows them separately.

The install ZIP is built in a temporary directory and discarded after
checking contents and integrity. The report records the addon version and
source fingerprint, test output, elapsed seconds and manual observations.
Manual entries are session-only until exported; no automatic pass is
inferred from a player note or a previous addon version.

## Scope

Automated checks cover the existing regression tests (journal, notebook,
welcome, guidance, faction, sharing, dependency contract, pins, cloth and
paths), a large synthetic 800-source scan, repeated path calculations and
packaging. New Lua regression files under `tests/` are picked up
automatically. No new test suite is shipped to players.

This is **not** a full game emulator or a live QuestieDB integration suite.
Fixture tests cannot verify actual Forever database coverage, terrain,
rendering, sound playback, protected combat actions, addon conflicts,
client FPS or memory. Real-client checks and the separate database audit
remain necessary. A green offline run is evidence of regression coverage,
not a claim that every game feature works.
