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
