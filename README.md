# Pocket Archivist

**v1.1.1 — Before the Gates** · WoW Forever · Requires QuestieDB

An in-game field guide for any class in WoW Forever. Find quest landmarks and turn-ins, look up item sources, browse gear by level and slot, and keep notes or crafting goals. Pocket Archivist uses QuestieDB for reference data and your in-game quest log for progress.

**Help → Sources** explains how Pocket Archivist uses QuestieDB and Wowhead. Copy a website address there to visit the projects or report a data issue.

## The Tradesman's Ledger

Keep a per-character materials list. Try `/pa item 4306`, choose **Ledger**, set a total Silk Cloth target and save. Open `/pa ledger` to compare your goals with your bags. Click a material to find its sources. Bank contents are excluded.

Select a recipe in the open Professions window and type `/pa recipe`
or choose Recipe in the Ledger. Enter the number of crafts to preview
required totals and bag shortages. Apply keeps the larger of each current
goal and the recipe total. Repeating a recipe does not add it twice.
Use Cancel to leave goals unchanged. Recipes with variable ingredients
or required choices can still be tracked by setting individual goals.

Open Ledger from Farming to set a goal for the item you are viewing.
Suggested Paths now recognize Heavy Thorium Ore, Demonsage and Moonroot.

Preview a learned recipe to remember it on this character. Its materials link back to the recipe under Used In. Reopen it to calculate another batch with live bag counts. Completed material goals show Ready.

## Before the Gates

Try `/pa item level:19 slot:ring` to browse a slot for a level cap you choose. Choose 19, 29, 39, 49 or 60, or type a custom cap. Add a name after the filters to narrow the search. Slots include head, neck, shoulder, back, chest, wrist, hands, waist, legs, feet, ring, trinket, weapon, offhand and ranged. The filter uses recorded level requirements. Check each item's tooltip for class, faction and other restrictions.

The first curated PvE and PvP guides cover selected Warlock slots. Use `/pa item guide:pve` for early dungeons or `/pa item guide:pvp` for level 19. Each pick explains its purpose and links to the same item sources as a regular search. Recommendations were checked against the live Wowhead Forever item entries for 1.60.1.

## In development · Between Battles

Open **Gear** beside **Quests**, **Items**, and **NPCs**. Choose a class, specialization, and PvE level or PvP bracket cap. **Copy search** selects the phrase for Ctrl+C or Command+C on Mac. Paste it into Wowhead or a web search to find gear references.

Try `/pa item guide:hybrid` for an Alliance Warlock leveling from 20 to 29 while playing PvP. Start with quest rewards, then look for useful drops when you run Shadowfang Keep or Gnomeregan. Each pick explains when to pursue it and whether it leans toward dungeon play or helps in both.

## Install

Install the Forever build of QuestieDB. Download the **PocketArchivist** add-on ZIP and extract its PocketArchivist folder into `World of Warcraft/_forever_/Interface/AddOns/`. For an update, replace the existing PocketArchivist files and restart the game. [Latest release](https://github.com/HotsauceLover/PocketArchivist/releases/latest) · [QuestieDB on CurseForge](https://www.curseforge.com/wow/addons/questiedb)

| In game | Opens |
| --- | --- |
| `/pa` | Your current quests |
| **?** | Guidance settings and shortcuts to Help pages |
| `/pa help` | The full introduction |
| `/pa updates` | Release notes and the automatic update page setting |
| Book icon beside Back in the native quest details | The selected quest |
| `/pa 99162` | Treacherous Cold |
| `/pa item Deviate Hide` | Item sources and active quest connections |
| `/pa npc Deviate Viper` | The creature entry |
| Hover and press your lookup key | The item or NPC under the mouse |
| `/pa center` | The book at the center of the screen |

Choose the hover shortcut under **Options → Keybindings → Pocket Archivist**. The add-on assigns no default key. [Player guide](PocketArchivist/README.txt)

Your first visit with each faction has its own welcome. Your guidance settings follow you across characters. Choose **Open the Archive** to go to your quests, or close the book to dismiss it. Meaningful updates get a single page covering the editions you missed. Routine fixes get a chat line. In the **?** menu, you can turn off automatic update pages.

Choose **A gentle reminder**, **A helpful reference** or **Clear directions** in Help. **I'm stuck** and **More detail** reveal what is available for one entry. Following a link starts at your usual level. Back restores what you revealed.

Choose **Farming** beside Share on an item page. Your current zone comes first when available. Farming keeps your usual guidance preference.

In Farming, choose All Sources, Gathering (world objects), or Creatures. Pin one source, Pin All in a zone, or Pin All Zones for the filtered list. View map opens your selection. Unpin removes a selection. Clear map removes all archive markings.

In **Clear directions**, choose **Show area** for clusters of nearby creature or gathering records. Translucent shading estimates likely search areas. **Pin** marks isolated locations. The book samples up to eight points per listed zone. **Map → View map** opens your selections. You can still choose exact points in **Map**. **Pin all** is available for lists of up to 32 locations.

Item pages summarize sources by type and favor your current zone when available. Coverage depends on QuestieDB. A recorded location does not guarantee an available node or a drop.

Archive pins are gold diamonds with amethyst centers. **Help → Appearance** previews both map colors. Choose **Original teal** to switch all your characters’ pins and search areas back to teal. **Map** opens a zone directly or offers a continent and zone picker. **Show Area** opens the source’s zone. Use **Farming** to mark sources and browse recorded creature spawns. Shift-click an archive pin to remove it. **Clear** or `/pa clearpins` clears the set. Pins stay for the session until you clear them or pin a different entry.

Scroll to the end of **Help → Release notes** for the earliest editions and *A Word from the Archivist*.

Click a teal name in an entry to follow a quest, item, or NPC. Back retraces
up to 32 links and restores your place, including expanded source lists.
Starting a new search or closing the book clears this trail.

**Notebook** reopens the last eight entries you looked up on this character. Use **Bookmark** to keep a page or **Add note** to write a short reminder on a quest, item, or NPC. Bookmarks and notes are available to your other characters. The **Notes** tab also lists entries you wrote on without bookmarking them.

## Banners of the Archive

The Introduction button switches between faction stories without marking a visit for the other faction. Your first visit under each banner has its own greeting. Use Help > Sound to change book sounds, greetings and optional farewells. Choose separate greeting and farewell voices or keep the detected race. Selecting multiple voices mixes them across visits. The map keeps its own sounds. No recordings are bundled.

## A Page Between Friends

Choose Share at the top of an entry. Prev and Next browse individual details, including directions beyond your current guidance level. For long source lists, expand the sources and browse to the page you want first. My note selects only the current entry’s personal note. Whisper starts with a blank recipient. Enter the full player name or choose another destination. Click Channel repeatedly to cycle through joined channels. Open in chat prepares a draft. Check the destination, edit the message, then press Enter to send or Escape to cancel. Copy also works for longer passages. No addon is needed to receive the message.

## What guides the Archive

A question in General Chat can be the start of an evening’s adventure. Even when the answer is a click away, there’s still a reason to ask a passing stranger.

- **Discovery** — Leave room to find the trail yourself.
- **Agency** — Choose how much help you want, one question at a time.
- **Individuality** — Keep your own account of the places you’ve been and what you’ve learned.
- **Fellowship** — Make it easy to lend another adventurer a hand, in your own words.

These principles guide [how we review new features](CONTRIBUTING.md).

## License

Copyright (C) 2026 HotsauceLover. Pocket Archivist is licensed under the GNU General Public License, version 3 (GPL-3.0-only). [Full license](LICENSE)

## Suggested Path

Open Farming on an ore or herb, select a zone under All Sources or Gathering, then choose Suggested Path and View map. Pocket Archivist draws one amethyst path at a time using nearby groups of QuestieDB gathering sites. Sparse or isolated records may have no path. Terrain, cave access and live spawns are unknown. Hide Path keeps your pins. Clear map removes both.

## Suggested Areas

For Linen, Wool, Silk, Mageweave and Runecloth, open Farming and choose a zone under Creatures. Choose Suggested Areas and View map where enough creature locations are recorded. Hide Areas keeps your pins. When direct creature drops are missing, Farming uses Classic Wowhead reports supplied by QuestieDB alongside Forever spawn records. Drops may differ in Forever.
