# v1.1.2 — Between Battles

Private review, December 18, 2026. The original candidate stays intact. The manifest still identifies v1.1.2, so a character that already saw this edition may need to open `/pa updates` manually.

## What changed for players

- A selected gear guide only displays its own advice. Items 5201 and 6324 previously mixed PvE and PvP advice. Ordinary item lookups keep all relevant references.
- Single-page lists hide unused navigation. The selected Farming zone has one Open map button. Individual pins, zone controls and existing shortcuts remain available.
- Ledger and Recent show the character’s name when available. Bookmarks and notes stay account-wide. Reopening Gear after a level-up respects a level or bracket the player chose manually.
- Commands, Sources and Release notes have more space for reading. The three guidance choices are still in Help and the full introduction. The changelog retains all beta notes.

## Checks

All 26 offline Test Bench checks passed against the packaged build, including upgrade data from four prior versions, keyboard selection, nine class profiles, 27 specializations, five brackets and 50 simulated release-routing cases. Test Bench verified the 19 files against source and reproduced the ZIP byte for byte. The package grew by 824 bytes. Dependencies, bindings and saved-variable declarations are unchanged.

Thirteen additional scenarios passed in a separate simulated WoW client with QuestieDB Forever 1.1.15. They covered the command and chat shortcuts, the example and its Back trail, item comparisons, warnings and sound selection, character goals, farming, map selection and wheel handling. All eleven gathering and cloth samples returned mapped sources. After twenty repeated visits, no book or page scan remained active during sixty simulated idle seconds.

## Search tradeoff

Ten searches against the original and review builds returned matching counts and ordered item, quest or NPC ID fingerprints. With a warmed database, “Silk Cloth” and “Copper Ore” each took 31 update calls instead of 121. The first “silk” scan took 306 in both builds. A one-letter “s” matched 19,046 items. Spreading the sort across updates increased total calls from 121 to 226 while removing the large final sort from a single update. A replacement query cancels the previous work. These are simulator observations. They do not predict frame rate on a player’s PC.

## What still needs the client

The simulator can verify state and button handlers. Judge font spacing, the weight of the pages, audible playback, actual responsiveness and interactions with other addons in WoW Forever. No external release or upload was run.

Install ZIP SHA-256 `e90532b86d2fda40e9cef291d4e5e9eed1f4d24d6121f57f8ddd630376e7e287`

---

# v1.0.0 — The First Edition

All 14 offline Test Bench checks passed. The local package and the GitHub Actions build produced the same ZIP checksum.

A separate audit used the Forever build of QuestieDB 1.1.15 (contract 6) with simulated WoW APIs. The Archive retained the saved guidance level during a simulated upgrade from v0.9.9. Farming returned sources for all 11 materials listed in the previous review. Copper Ore returned 791 mapped source-zone entries and Runecloth returned 155. After 20 repeated visits and 60 seconds of simulated idle time, no book or page scan remained scheduled.

In-game verification still covers terrain, actual drops, rendering, combat interactions, saved data across logout and client performance.

[Release](https://github.com/HotsauceLover/PocketArchivist/releases/tag/v1.0.0) · [Build and submission](https://github.com/HotsauceLover/PocketArchivist/actions/runs/50133499177)

# v0.9.9 offline review

Reviewed using QuestieDB Forever 1.1.13, the Lua 5.1 unit suite and an offline client API harness. This harness does not run the game or measure game FPS, client CPU use or addon-attributed memory.

## Findings resolved

- Catch a rejected QuestieDB API contract and reject incomplete entity contracts. The existing installation guidance remains available. Missing required dependencies are also handled by the client's addon loader.
- Cancel the hidden farming probe when the player dismisses the book.
- Include connection, cloth and path regression tests in GitHub Actions.

## Coverage

Passed unit checks for journal progress, bookmarks, UTF-8 notes, guidance, character greetings, faction visits, sharing, map selection, source filters, cloth fallbacks and path eligibility.

Exercised all five cloths plus Copper, Mithril, Thorium, Mountain Silversage, Plaguebloom and Black Lotus through the real database. The largest list was Copper with 791 mapped source-zone entries. Incremental indexing completed within 19 harness updates. Runecloth returned 155 entries, Thorium 386 and Mountain Silversage 197.

Repeated book opens and closures, clearing areas and paths, followed by 60 seconds of simulated idle time completed without addon errors. No book search or farming probe remained scheduled. Post-collection total harness memory declined during that window. This observation cannot establish addon-specific memory usage or rule out long-session leaks.

Code review confirms bounded map marker sampling, at most six cloth areas, at most 32 path anchors and 22 chosen path points before smoothing. Source lists are indexed in batches and markers generated for the displayed map. Combat blocks map opening and defers automatic welcome/update pages. Protected action behavior still requires the real client.

## Remaining real-client checks

- UI alignment, map zoom and route traversal.
- Combat and interactions with other installed addons.
- Notes and preference retention across reload and logout.
- Client responsiveness, long sessions and addon-specific memory.
- Higher-level farming accuracy, which remains unverified by a level-20 tester.

Offline checks passed. Gameplay compatibility and performance remain subject to these in-game observations.
