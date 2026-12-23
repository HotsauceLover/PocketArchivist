# Pocket Archivist Test Bench 0.5.3

A developer-only desktop companion for Windows (Python 3.9+ with Tk), with
the same offline runner used in CI. It tests the actual addon Lua files
with controlled simulated WoW APIs and synthetic data. It does not run WoW,
read your game installation or modify your SavedVariables.

## Start on Windows

1. Extract the developer ZIP or the **repository source**. Keep the root folder, scripts, tests and testbench together.
2. If Python is not installed, install Python 3 for Windows with Tcl/Tk.
3. In Command Prompt, run `py -3 -m pip install lupa` once. If you use the
   `python` command instead, use `python -m pip install lupa`.
4. Double-click `testbench/Start-Test-Bench.cmd`, then **Run all checks**.
5. To verify an existing player package, choose **Check release ZIP…** and
   select the matching install ZIP. This runs the full suite and compares every
   file with the tested source. The check reads the ZIP without installing it.
6. Select a result to inspect the log. Use **In-game checks** to record real
   observations and **Export report** to save the results and notes as JSON.

Keep the Test Bench outside the WoW AddOns folder. The addon build excludes
all developer tools. To test a newer revision, use its matching project
source, not an old Test Bench against unrelated files. Only run trusted
project source. Nothing is uploaded by this tool.

## Command line and CI

From the repository root:

```sh
python3 testbench/runner.py --report test-report.json
python3 testbench/runner.py --candidate dist/PocketArchivist-1.1.3.zip --report candidate.json
```

The runner uses native Lua 5.1 + luac5.1 when available, otherwise Lupa's
Lua 5.1 implementation. Every Lua test runs in a separate process.
The two release checks use Unix tools (Bash, jq and unzip) and skip on Windows. GitHub Actions runs it with local HTTP stand-ins.
No release is created or sent by this test. The runner exits nonzero for
any failure, blocked check or skip; the GUI shows them separately.

The install ZIP is built in a temporary directory and discarded after
checking contents and integrity. The report records the addon version and
source fingerprint, test output, elapsed seconds and manual observations.
Manual entries are session-only until exported; no automatic pass is
inferred from a player note or a previous addon version.

## What changed in 0.5.3

Upgrade checks include 1.1.2 and both Hunting Grounds release candidates. The source selector check covers the hint at the end of the preview, the next page and the final source.

## What changed in 0.5.2

The item source check follows Copy from the section heading through the preview, a full page and a partial page. It verifies selection and focus for both keyboard shortcuts. Actual clipboard use still needs an in-game check.

## What changed in 0.5.1

- Check base gear names, dish ingredient links, saved recipe outputs and completed quest objectives.

## What changed in 0.5.0

- Verify the bundled snapshot, its attribution and ordinary loot counts offline.
- Exercise creature discovery on gear, small samples, Classic fallback, quest isolation and current-zone ordering.
- Before a planned data refresh, run `python3 scripts/refresh_drops.py --latest` or select a revision with `--commit SHA`. Review both changed files and run the suite. Ordinary builds use the checked-in pair. Restore both from the same prior revision to roll back.

## What changed in 0.4.1

- Check item acquisition labels, shared objectives on item pages, guidance levels and the display of missing drop rates.

## What changed in 0.4.0

- Check temporary map markers, persistent pins, source copying and returning to a sorted Farming page. Live map rendering and keyboard clipboard behavior still need in-game checks.

## What changed in 0.3.0

- Dungeon scenarios exercise quest acceptance, partial progress, completion, removal, same-name replacements and the guidance settings. A seeded sample checks multiple log orders and compares results with the expected objectives.

## What changed in 0.2.0

- The book tests load the addon's real Lua handlers against small simulated
  frames in `tests/support/client.lua`. They cover chat links, draft protection,
  Help and Back, keyboard selection on Mac and Windows, tooltip comparison,
  and wheel events over Farming and the Ledger. Single-page lists, private
  notes in Share and nested navigation are covered with synthetic entries.
- Nine player profiles cover class defaults, race voices, faction order,
  level boundaries and small-window sizing. Gear exercises 27 specializations
  and five PvP caps, including level-ups with manual overrides. Tailoring and Engineering exercise fixed recipes and bag updates.
- Upgrade fixtures load saved data from four earlier version states. They check
  account preferences, notes, bookmarks and character-specific goals and recipes.
- Broad search checks compare ordered results for up to 19,046 synthetic
  matches, including duplicate names and level ties.
- Performance checks count database reads, scan batches and scheduled work.
  The idle check advances the simulated clock by 60 seconds. Elapsed times in
  the report are test durations, not game FPS or CPU measurements.
- The routing test executes the edition decision with synthetic Git history
  and no credentials. The release test uses local substitutes for GitHub and
  CurseForge. Keep the hidden `.github/workflows` folder in the source tree.
- The ZIP checker rejects missing, extra, duplicate or altered files.
  A different compression format can yield matching files with a different
  ZIP hash. The report records both hashes and whether they are identical.

Add new independent Lua checks in `tests/`. Register each permanent check
in `LABELS` in `testbench/runner.py` so accidental deletion fails the run.

## Still checked in WoW

Rendering, sound playback, actual keyboard clipboard behavior, protected
actions, live QuestieDB coverage, terrain, addon conflicts and logout persistence
need the client. This suite checks button bounds and state, not pixel-level
overlap. The manual checklist stays separate from automated passes.
