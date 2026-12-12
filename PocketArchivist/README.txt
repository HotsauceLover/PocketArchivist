Pocket Archivist 0.2.0
WoW Forever quest field guide

Installation

1. Download QuestieDB for Forever. Version 1.1.13 was used to test this release.
   https://github.com/Questie/QuestieDB/releases/download/v1.1.13/QuestieDB-1.1.13-Forever.zip
2. Open each ZIP and copy the PocketArchivist and QuestieDB folders into
   World of Warcraft\_forever_\Interface\AddOns\
   The following two files should then exist:
   AddOns\PocketArchivist\PocketArchivist.toc
   AddOns\QuestieDB\QuestieDB_Forever.toc
3. Restart WoW Forever. At character selection, open AddOns and enable both.

Updating from 0.1.0

Copy the PocketArchivist folder over your existing one, then type /reload
in game. Your existing QuestieDB installation supplies the quest data.

Using the book

In the Map & Quest Log, left-click a quest title to see its details. Click
the book icon beside Back to open that quest in Pocket Archivist. Shift-click
still uses WoW's usual quest tracking controls.

Type /pa to open or close the book. Search by any part of a quest name or by
quest ID. /pa treach and /pa 99162 both find Treacherous Cold, even after
turn-in. You can also use /pocketarchivist.

Select a quest on the left. Scroll the right page for the objectives, places,
quest giver and turn-in. Each available position is a percentage across and
down the named zone map. The book shows a few example locations for targets
with many spawns. Completed appears when WoW reports completion for the quest.

Item objectives show the first two known sources. Click Show sources (with
the total on the button) to expand the list, or Show fewer to collapse it.
Lists longer than 24 have Prev and Next controls inside the objective.

Choose Copy beside an objective to select its displayed directions, or Wowhead link to
select the quest URL. Press Ctrl+C on Windows or Command+C on macOS. You can
then paste the directions into chat or the URL into your browser.

Data and field notes

QuestieDB supplies the searchable catalog, objectives, sources and positions
from its installed Forever database. Pocket Archivist reads it on demand.
Available details vary by quest. This version searches quest titles and IDs.
Item and NPC names appear within the quest details.

Treacherous Cold includes three original English field notes, one per rifle.
The landmarks are based on reports from Goldenpineapple and 123user on Wowhead.
The map coordinates are from QuestieDB. Compare the clues with the terrain
in Dun Morogh.
https://www.wowhead.com/forever/quest=99162/treacherous-cold#comments
