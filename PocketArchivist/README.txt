Pocket Archivist 1.1.3 — Hunting Grounds
An in-game field guide for WoW Forever

Use the question mark for guidance settings, introduction, release notes,
sources, commands, appearance and sound. Each shortcut opens over the current entry.

Install or update

Exit WoW, open the release ZIP, and copy PocketArchivist to
World of Warcraft\_forever_\Interface\AddOns\
Replace the old PocketArchivist files when updating. The new key bindings
load when the client starts. Keep QuestieDB enabled alongside Pocket Archivist.
Offline checks covered QuestieDB Forever 1.1.15 and 1.1.16.
https://www.curseforge.com/wow/addons/questiedb

Open the book

? > Introduction lets you read the other faction’s story without
marking a visit. Your first visit under each banner has its own greeting.
Use ? > Sound to change book sounds, greetings and optional farewells.
Sound choices follow your account. Quick visits skip overlapping voices.
The map keeps its own sounds. No recordings are bundled.

/pa                      Your quest log. Use it again to close the book.
/pa help                 Reread the welcome for your current character.
/pa commands             Select and copy commands.
/pa updates              Read release notes or change automatic update pages.
/pa 99162                A quest by ID, including after turn-in.
/pa item Deviate Hide    Item sources and connections to your active quests.
/pa npc Deviate Viper    Creature locations and quests involving that NPC.
/pa hover                Look up the item or NPC under your mouse.
/pa clearpins            Clear Pocket Archivist map markings.
/pa center               Recenter the book.

The Quests, Items and NPCs tabs each accept a partial name or an ID. An
empty quest search returns to your log. Click the book beside Back on a
quest's Map & Quest Log detail page for a direct lookup. Shift-click retains
the game's tracking behavior. Drag the book to move it. Its position is
saved when you log out or reload.

Choosing how much help to show

Use /pa help to set one starting level for all your characters.
A gentle reminder shows objectives, broad areas or item source types.
A helpful reference adds names, source previews and quest connections.
Clear directions includes available coordinates, field notes and full lists.
New installs start at A helpful reference. Upgrades keep your choice.
I'm stuck and More detail reveal the next available information on this
entry. Back restores that view. Personal notes and Wowhead stay available.

Gear and item comparisons

Gear starts with your class and level. Pick a specialization or keep Any spec.
For PvE, enter a level. For PvP, choose 19, 29, 39, 49 or 60. The next time
you visit Gear after leveling up, the defaults follow you. A level or bracket
you choose yourself stays put for this session.

Choose Copy search, press Ctrl+C or Command+C on Mac, then paste the phrase
into Wowhead or a web search. To look in your installed item catalog instead,
try /pa item level:19 slot:ring. Add a name after the filters to narrow the
results. See ? > Commands for the list of slots. Check the tooltip for any
other restrictions.

Hover an item in the list or its name on the page to compare equipped gear.
Release notes > Show me opens an example. Back takes you to the notes.

These first examples cover selected Warlock items.
/pa item guide:pve       Early dungeon gear.
/pa item guide:pvp       Level 19 battleground gear.
/pa item guide:hybrid    Alliance leveling and PvP at levels 20–29.

Each guide shows its own advice. Look up an item by name or ID to read all
its guide entries. If you're staying in a bracket, check the XP reward before
turning in Marks of Honor.

Map and Farming

Map opens a single zone directly or lets you choose a continent and zone.
Your current zone comes first when it has a match. With Clear directions,
Open map or Show area beside a source previews its locations in gold.
Pin keeps those markings in your chosen color after the map closes.

For materials, open an item such as Silk Cloth or Copper Ore and choose
Farming. Filter by All Sources, Gathering (world objects) or Creatures.
Farming on an NPC page shows that creature’s recorded locations.

Choose Sources to see a zone's list. Pin marks one source. Pin All marks
the zone across pages. Pin All Zones covers the filtered list. When only
one choice is available, use its own button. Copy selects one source with
a recorded coordinate for Ctrl+C or Command+C. View zone shows your markings
for this entry or previews this page if none are marked in the zone.
Close the map to return to the same Farming page. The mouse wheel changes pages
in the open list. Your usual guidance setting stays the same.

Ore and herbs · Suggested Path draws one route through clusters of recorded
sites. Heavy Thorium Ore, Demonsage and Moonroot are included. Sparse records
may have no route. Terrain, caves and live spawns can vary.

Creature drops · Item pages include reports for creatures without coordinates.
Gear reports apply to the base item across random bonuses. In Farming >
Creatures > Sources, Forever shows an estimated chance per kill and the
number of looted corpses in the sample. Rates follow the creature across
zones. Empty corpses can go uncounted in dungeons and raids, raising the
estimate. Coverage varies. Classic rates from QuestieDB are labeled separately.

Sort by drop % keeps your zone first. Each zone uses its first ranked
creature. Rates sort within groups, starting with Forever, then smaller
samples (one drop or fewer than 10 looted corpses), Classic and unknown.
Uncheck to restore the original order. Pin a source and choose View zone
to see isolated pins and shaded groups. A rare spawn can have a high rate.

Suggested Areas shades clusters on NPC pages and in Creatures > Sources.
Try Creatures for Linen, Wool, Silk, Mageweave or Runecloth. If direct drops
are missing, Farming pairs Classic Wowhead reports supplied by QuestieDB
with Forever creature locations. Drops may differ in Forever. Source counts
describe database entries. They cannot predict drop rates or live spawns.

Hide Path and Hide Areas keep your pins. Shift-click a diamond to remove it.
Clear map or /pa clearpins removes all Pocket Archivist markings. Marking
another entry, reloading or logging out also clears your selection.
? > Appearance changes the color of your pins and areas across characters.

The Tradesman's Ledger

Open an item, choose Ledger and enter the total quantity you want in your bags.
Press Save or Enter. Use /pa ledger to review this character's list.
Click an item to see its sources or choose Edit to change its target.
Remove clears the goal only. Counts exclude the bank. A dash means the
game could not provide a count. Completed goals stay until removed.

Select a recipe in the open Professions window and type /pa recipe
or choose Recipe in the Ledger. Enter the number of crafts to preview
required totals and bag shortages. Apply keeps the larger of each current
goal and the recipe total. Repeating a recipe does not add it twice.
Use Cancel to leave goals unchanged. Recipes with variable ingredients
or required choices can still be tracked by setting individual goals.

Open Ledger from Farming to set a goal for the item you are viewing.

Materials needed shows one craft at A helpful reference or Clear directions.
Follow an ingredient to its item page and choose Back to return. This works
for five fish dishes and for learned recipes previewed with /pa recipe when
the game supplies the output item ID and fixed materials. Preview older saved
recipes again to add that link. Separate methods keep their own quantities.

Preview a learned recipe to remember it on this character. Its materials link back to the recipe under Used In. Reopen it to calculate another batch with live bag counts. Completed material goals show Ready.

Welcome and release notes

The book opens to a welcome page on your first login after installation or
an upgrade from an older edition without the welcome. Open the Archive takes
you to your quests. Clicking the X or pressing Escape dismisses the welcome
for all your characters. Choose ? > Introduction to read it again.

Read the edition summaries back to 0.1.0 in ? > Release notes
or type /pa updates. A Word from the Archivist follows the first edition.

After a significant update, one page covers the changes since your last
edition. Routine fixes appear in chat. Automatic pages wait until loading
and combat have ended and the book is free. To use chat announcements alone,
uncheck Show update pages automatically in the question mark menu. Close a Help pop-up to return to your entry.

Click a teal name in an entry to follow a quest, item, or NPC. Back retraces
up to 32 links and restores your place, including expanded source lists.
Starting a new search or closing the book clears this trail.

Your notebook

Click Notebook at the top of the book. Recent keeps the last eight entries
you explicitly opened on this character. Click a result, press Enter on a
search, or use a direct lookup such as /pa 99162. Bookmarking a page or
saving a note also counts. Choose a notebook row to reopen that entry.
Back to index returns to your search.

Use Bookmark at the foot of an entry to keep it. Use Add note to write a
one-line reminder of up to 200 characters, then press Enter or click Save.
Your note appears at the top of the entry. To remove it, choose Edit note,
clear the text, and click Remove note. Cancel or Escape discards an edit.
Bookmarks and notes are saved independently and shared across your characters.

Tooltips and objectives

In Options > Keybindings, find Pocket Archivist and bind “Look up hovered
item or NPC” to a free key. Hover a bag item or creature and press it.
The tooltip lists up to two related active quests, with a count for any
others. Without a binding, it shows the exact slash command to look it up.

While you're here appears at A helpful reference and Clear directions when
unfinished objectives share a creature. Look on the quest, creature or
needed item page. Open a teal name for details. At A gentle reminder,
choose I'm stuck to reveal connections for this entry.

Selected item pages list a profession alongside recorded sources. These
notes use individual item IDs, so a catch, a cooked dish and its recipe
can have different sources. Coverage is partial. A profession alone does
not supply coordinates or a drop rate. In Farming, choose Creatures to
compare reported rates. One note covers a zone with no rate estimates.

Medicine Staff uses the base name for all its random bonuses.
https://www.wowhead.com/forever/item=4575/medicine-staff

Cooking references from ForeverDB, checked December 22, 2026
https://www.foreverdb.app/en/forever/spells/7751/brilliant-smallfish
https://www.foreverdb.app/en/forever/spells/7753/longjaw-mud-snapper
https://www.foreverdb.app/en/forever/spells/7755/bristle-whisker-catfish
https://www.foreverdb.app/en/forever/spells/7827/rainbow-fin-albacore
https://www.foreverdb.app/en/forever/spells/20916/mithril-headed-trout

Profession references for this edition
Wowhead Forever profession guides, item records and profession lists
https://www.wowhead.com/forever/profession-leveling-guides/tailoring
https://www.wowhead.com/forever/guide/professions/mining/overview-leveling
https://www.wowhead.com/forever/guide/professions/skinning/overview-leveling
Fishing and cooking references from Icy Veins and WoW-professions
https://www.icy-veins.com/wow-forever/fishing/
https://www.wow-professions.com/forever/fishing-and-cooking-leveling-guide

Active quest pages show counts and turn-in readiness from your character's
log. Field notes supply written landmark directions on selected quests.
QuestieDB supplies names and example locations. A zone without coordinates
means the database has no exact point for that source.

The preview shows two ways to obtain an item when available. Identical
directions for the same method share a line. Counts still refer to records.
(Quest Item) follows the item class in QuestieDB. Try Important Heirlooms
to see how the field note changes as you ask for more detail.

Click Show sources to expand the two-source preview. Longer lists have up to
24 sources per page. Use Wowhead link for the entry URL.
On the item page, click Copy beside Show sources or Show fewer. The pop-up
starts with the displayed directions. Click Next in the pop-up to select one
source. The preview stops at the second source. Choose Done, then Show
sources to expand the list. For a later page, choose Done, use Next in
the book, then open Copy again.
The text is selected for you. Press Ctrl+C or Command+C on Mac.
Use Select to highlight the text again if you click elsewhere.

A Page Between Friends

Choose Share at the top of an entry. Prev and Next browse individual
details, including directions beyond your current guidance level. For long
source lists, expand the sources and browse to the page you want first.
My note selects only the current entry’s personal note. Whisper starts
with a blank recipient. Enter the full player name or choose another
destination. Click Channel repeatedly to cycle through joined channels.
Open in chat prepares a draft. Check the destination, edit the message,
then press Enter to send or Escape to cancel. Copy also works for longer
passages. No addon is needed to receive the message.

Data and credits

Forever Drop Tables contributors, https://github.com/valcheffnet/DropTables
Pocket Archivist pools and indexes reported creature loot by item.
DropData.lua is licensed under CC BY-SA 4.0. See DROP-DATA.txt for the
snapshot date, changes and notices for Blackthornes Farmer, Efficient Games
and Everloot. https://creativecommons.org/licenses/by-sa/4.0/

Pocket Archivist reads the installed QuestieDB Forever database on demand.
It uses built-in game artwork. The English field notes are original summaries.
Treacherous Cold's rifle landmarks draw on player reports by Goldenpineapple
and 123user. Further references for the Wailing Caverns notes appear below.

The Important Heirlooms hints draw on Wowhead’s Hall of Thanes dungeon
guide and 123user’s report on the quest page.
https://www.wowhead.com/forever/guide/hall-of-thanes-dungeon-overview-location-rewards
https://www.wowhead.com/forever/quest=96403/important-heirlooms#comments

https://www.wowhead.com/forever/quest=99162/treacherous-cold#comments
https://www.wowhead.com/forever/quest=959/trouble-at-the-docks#comments
https://willocompanion.com/articles/trouble-at-the-docks-quest
https://playermanual.com/games/world-of-warcraft/forever/dungeons-raids/wailing-caverns/
https://www.wowhead.com/forever/quest=6981/the-glowing-shard

Code license

Copyright (C) 2026 HotsauceLover. Pocket Archivist is licensed under version 3
of the GNU General Public License. The full text is in the accompanying LICENSE file.
