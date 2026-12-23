# Pocket Archivist

**Stable v1.1.3 — Hunting Grounds** · WoW Forever · Requires QuestieDB

An in-game field guide for any class in WoW Forever. Find quest landmarks and turn-ins, look up item sources, browse gear by level and slot, and keep notes or crafting goals. Pocket Archivist uses QuestieDB for reference data and your in-game quest log for progress.

## Install

Install the Forever build of QuestieDB. Download the **PocketArchivist** add-on ZIP and extract its PocketArchivist folder into `World of Warcraft/_forever_/Interface/AddOns/`. For an update, replace the existing PocketArchivist files and restart the game. [Latest release](https://github.com/HotsauceLover/PocketArchivist/releases/latest) · [QuestieDB on CurseForge](https://www.curseforge.com/wow/addons/questiedb)

| In game | Opens |
| --- | --- |
| `/pa` | Your current quests |
| **?** | Guidance settings and shortcuts to Help pages |
| `/pa commands` | Examples to select and copy |
| `/pa help` | The full introduction |
| `/pa updates` | Release notes and the automatic update page setting |
| Book icon beside Back in the native quest details | The selected quest |
| `/pa 99162` | Treacherous Cold |
| `/pa item Deviate Hide` | Item sources and active quest connections |
| `/pa npc Deviate Viper` | The creature entry |
| Hover and press your lookup key | The item or NPC under the mouse |
| `/pa center` | The book at the center of the screen |

Set the hover shortcut under **Options → Keybindings → Pocket Archivist**. The add-on assigns no default key. [Player guide](PocketArchivist/README.txt)

Your first visit with each faction has its own welcome. Your guidance settings follow you across characters. Choose **Open the Archive** to go to your quests, or close the book to dismiss it. Meaningful updates get a single page covering the editions you missed. Routine fixes get a chat line. In the **?** menu, you can turn off automatic update pages.

Choose **A gentle reminder**, **A helpful reference** or **Clear directions** in **?**. **I'm stuck** and **More detail** reveal what is available for one entry. Following a link starts at your usual level. Back restores what you revealed.

## Gear and item comparisons

Hover over an item in the list or its name on the page to compare it with equipped gear.

- **Gear** builds a Wowhead search for any class or specialization. It starts with your class and level. Choose PvE for a level or PvP for a bracket (19, 29, 39, 49 or 60). As you level, the defaults follow you. Values you choose stay put for the session.
- **Items** searches the installed catalog. Try `/pa item level:19 slot:ring`. You can add a name after the filters. Check the tooltip for other restrictions. **? → Commands** lists the slots.
- The first curated examples cover Warlocks. Try `/pa item guide:pve` for early dungeons, `/pa item guide:pvp` for level 19, or `/pa item guide:hybrid` for Alliance characters at levels 20–29. A guide shows its own advice. A regular lookup shows all the guides that mention the item.

If you’re staying in a PvP bracket, check the XP reward before turning in Marks of Honor. To try the comparison tooltip, choose **Show me** in **Release notes**, then **Back**.

## Maps and farming

**Map** opens a zone or lets you choose a continent and zone. Your current zone comes first when it has a match. **Open map** or **Show area** beside a source previews recorded locations in gold. **Pin** keeps them after closing the map.

**Farming** on an item or NPC page lets you mark recorded sources. Choose **Sources** for a zone, **Pin** for one source, **Pin All** for a zone or **Pin All Zones** for the filtered list. Choose **Copy** beside a source for its name and a recorded coordinate. **View zone** shows your markings for this entry or previews the current page if there are none in the zone. Closing the map restores your Farming page and clears gold previews.

## Hunting Grounds

Try `/pa item Wool Cloth`. Open **Farming → Creatures** and choose **Sources** for a zone. Compare sample sizes before you travel. A rare creature can have a high drop rate and still be hard to find.

- **While you're here** highlights creatures shared by unfinished quests at the two higher guidance levels. Follow a linked name on a quest, needed item or NPC page.
- **Professions** · Selected materials, fish and crafted goods now identify their professions. Existing links to creatures, vendors and other sources stay available. In Farming, a single note covers zones where all drop rates are unknown.
- **Item sources** · Source previews show different ways to collect an item when available. On the item page, click **Copy** beside **Show sources**, then **Next** in the pop-up to select one source on that page. To go beyond the preview, choose **Done → Show sources** and reopen **Copy**. Press Ctrl+C or Command+C on Mac. QuestieDB’s item class determines the **(Quest Item)** label. Look up **Important Heirlooms** and ask for more detail to reveal the vault hint.
- **Materials needed** · At A helpful reference or Clear directions, open Brilliant Smallfish and click Raw Brilliant Smallfish. Five fish dishes include ingredient links. Preview a learned recipe with `/pa recipe` to remember its fixed ingredients when the client identifies the result. Quantities are for one craft.
- **Random bonuses** · Search for Medicine Staff, a specific bonus or item 4575. The book shows the base name when confirmed. Drop estimates cover all bonuses together.
- **Creature drops** · See reported sources on item pages, including creatures with no precise map position. Gear reports cover the base item. **Farming → Creatures → Sources** shows estimates, looted sample sizes and map markings. Forever counts come with PA. QuestieDB provides the locations and separately labeled Classic estimates.
- **Sort by drop %** · Your zone stays first. Other zones use the first ranked creature in each zone. Rates sort within each group, starting with Forever, then small Forever samples (one drop or fewer than 10 looted corpses), Classic and unknown. A rate follows the creature across zones. Empty corpses can go uncounted in dungeons and raids, raising their estimates.
- **Suggested Path** connects clusters of recorded gathering sites for ore and herbs. You may need to go around cliffs or find a cave entrance.
- **Suggested Areas** shows groups of creature locations on NPC pages and under **Farming → Creatures → Sources** for items. Where Forever drops are missing, the Archive pairs Classic Wowhead reports supplied by QuestieDB with Forever spawn locations. Drops can differ.
- **Hide Path** or **Hide Areas** leaves your pins in place. Shift-click a diamond to remove it. **Clear map** or `/pa clearpins` removes Pocket Archivist markings. They also clear when you mark another entry, reload or log out.

Choose your marker color under **? → Appearance**. Locations are recorded examples. Counts tell you how many sources are in the database. Live spawns and drop rates can vary.

## The Tradesman's Ledger

Try `/pa item 4306`, choose **Ledger**, and enter how much Silk Cloth you want in your bags. Use `/pa ledger` to see what this character still needs. Bank contents are excluded. Select any material to look up its sources.

Select a learned recipe in Professions, leave the window open and type `/pa recipe`. Enter the number of crafts to preview your totals. **Apply** keeps the larger of each existing goal and the recipe total. A repeated preview won’t double your goals. Follow **Used In** from an ingredient to reopen a remembered recipe.

## Your notebook and the people you meet

Follow linked names to related entries. **Back** retraces up to 32 links and restores expanded source lists. Starting a new search or closing the book clears this trail.

**Notebook → Recent** lists your last eight lookups on this character. **Bookmark** and **Add note** keep pages and personal reminders across your characters.

Use **Share** to select one detail. Choose **My note** only if you want to share a personal note. **Open in chat** prepares a draft. Review the recipient and message, then press Enter to send or Escape to cancel. The recipient can read it in ordinary chat.

## Banners of the Archive

Each faction has its own welcome. The introduction button lets you read the other faction’s story without marking a visit. In **? → Sound**, choose greeting and farewell voices or keep your character’s voice. Pick several to mix them across visits. The map keeps its own sounds. The addon uses the game’s recordings.

**? → Sources** credits QuestieDB, Forever Drop Tables and Wowhead and offers addresses to visit the projects or report a data issue. Scroll to the end of **Release notes** for the earliest editions and *A Word from the Archivist*. The [changelog](CHANGELOG.md) includes the individual beta changes.

## What guides the Archive

A question in General Chat can be the start of an evening’s adventure. Even when the answer is a click away, there’s still a reason to ask a passing stranger.

- **Discovery** — Leave room to find the trail yourself.
- **Agency** — Choose how much help you want, one question at a time.
- **Individuality** — Keep your own account of the places you’ve been and what you’ve learned.
- **Fellowship** — Make it easy to lend another adventurer a hand, in your own words.

These principles guide [how we review new features](CONTRIBUTING.md).

## Community loot data

[Forever Drop Tables contributors](https://github.com/valcheffnet/DropTables) publish the counts. Pocket Archivist pools the group sizes and indexes positive ordinary loot reports by item and creature under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). [Snapshot date, pinned source, import notices and changes](PocketArchivist/DROP-DATA.txt) include Blackthornes Farmer, Efficient Games and Everloot. To contribute new loot observations, follow [their collection and sharing instructions](https://github.com/valcheffnet/DropTables#adding-your-drops-to-the-shared-database).

## Code license

Copyright (C) 2026 HotsauceLover. Pocket Archivist is licensed under the GNU General Public License, version 3 (GPL-3.0-only). [Full license](LICENSE)
