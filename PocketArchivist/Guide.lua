local _, archive = ...
local guide = {}
archive.Guide = guide

-- Keep releases in publication order. Only editions with a page open the book automatically.
guide.releases = {
    {version = "0.1.0", name = "The First Page", text = "Search for quests by name or ID, even after turn-in. Read objectives, find quest givers and copy directions or a Wowhead link."},
    {version = "0.2.0", name = "Ink Meets Parchment", text = "Open a quest from the book icon in the quest log. Expand item sources and page through longer lists."},
    {version = "0.3.0", name = "The Archive Opens", page = true, text = "Look up quests, items, and people. Quest pages include live objectives and selected landmark directions."},
    {version = "0.4.0", name = "A Scholar's Curiosity", page = true, text = "Reopen recent lookups in the Notebook. Bookmarks and personal notes are shared across your characters."},
    {version = "0.5.0", name = "Between the Lines", page = true, text = "Revisit the introduction and release notes through Help. Choose whether future update pages open automatically."},
    {version = "0.5.1", name = "A Blot of Ink", text = "The welcome and returning greeting now include your character's first name and surname."},
    {version = "0.6.0", name = "A Familiar Face", page = true, text = "Click teal names to follow quests, items, and people. Back returns you to your place, including expanded sources."},
    {version = "0.7.0", name = "A Guiding Hand", page = true, text = "Choose how much each entry shows at first. Use I'm stuck or More detail to reveal more on that page. Change your starting choice anytime in Help."},
    {version = "0.8.0", name = "The Cartographer's Quill", page = true, text = "Use Map to open an area or place map pins with Clear directions. Shift-click a pin to remove it. Clear pins removes all your archive markers."},
    {version = "0.8.1", name = "A Touch of Teal", text = "Look for gold diamonds with teal centers on the map. Scroll through every release in Help to find a word from the Archivist."},
    {version = "0.8.2", name = "Through the Fog", text = "Teal pins now appear above explored terrain and fog so the map no longer covers them."},
    {version = "0.8.3", name = "A Point of Interest", page = true, text = "In Clear directions, pin or unpin a source directly in the book. A number on the button shows how many recorded locations it marks. Choose Map then View pins to see your selections."},
    {version = "0.9.0", name = "Beyond the Quest Log", page = true, text = "Check item sources by type. In Clear directions, choose Show area beside a source to shade nearby records in teal. Open Map → View map to see them or pick individual pins. Clear removes your archive markings."},
    {version = "0.9.1", name = "A Page Between Friends", page = true, text = "A question beside the road might lead to an evening’s adventure. May these pages help you find your way, and perhaps, on occasion, help another find theirs.\n\nUse Share on an entry to choose a detail or your own note. Pick a destination, then Open in chat. Add a few words of your own before pressing Enter."},
    {version = "0.9.2", name = "Banners of the Archive", page = true, text = "Each faction has its own introduction. Open Help to read the other banner’s story. Under Sound, choose when the Archivist speaks and whether you hear the book open, close and turn its pages."},
    {version = "0.9.3", name = "Between Two Banners", page = true, text = "Two banners fly over Azeroth, yet knowledge knows no allegiance.\nWhere crimson meets sapphire, the Archivist leaves a mark of amethyst.\n\nGold-edged pins and shaded search areas now use amethyst under both banners. Choose Original teal in Help → Appearance to bring back the earlier colors."},
    {version = "0.9.4", name = "Fields of Plenty", page = true, text = "A pressed leaf marks the page. In the margin, a gatherer has drawn a little map.\n\nChoose Farming beside Share on an item page. Pick a zone and a source to see recorded locations on the map. Your current zone comes first when available. Clear map removes all Pocket Archivist markings. Your guidance preference stays the same."},
    {version = "0.9.5", name = "An Atlas Unfurled", page = true, text = "The Archivist unfolds a map. A second sheet slips out, then a third.\n\nIn Farming, choose All Sources, Gathering (world objects), or Creatures. Pin one source, Pin All in a zone, or Pin All Zones for the filtered list. View map opens your selection. Unpin removes a selection. Clear map removes all archive markings."},
    {version = "0.9.6", name = "The Beaten Path", page = true, text = "Many have walked these roads before. The journey remains your own.\n\nOpen Farming on an ore or herb, choose a zone, then select Suggested Path and View map. An amethyst line connects groups of recorded gathering sites where enough are known. Hide Path leaves your pins in place."},
    {version = "0.9.7", name = "A Common Thread", page = true, text = "A scrap of linen marks a well-worn page.\n\nLook up cloth, open Farming and choose a zone. Select Suggested Areas and View map to see where creatures gather. Hide Areas keeps your pins. Classic drop reports are marked because drops may differ in Forever."},
    {version = "0.9.8", name = "In the Margins", text = "Visit Help → Sources to meet the contributors behind the Archive, learn how farming suggestions are drawn and copy links to their projects."},
    {version = "0.9.9", name = "The Final Proof", text = "Improved handling of unavailable QuestieDB contracts. Closing the Archive now cancels any remaining farming search."},
    {version = "1.0.0", name = "The First Edition", page = true, text = "What began as a handful of notes has grown into a little book of its own. Thank you for helping fill its first pages.\n\nOpen an item and choose Farming to explore its sources. Keep a discovery in your Notebook, or use Share to pass a tip to a fellow traveler.\n\nThe adventure is still yours."},
    {version = "1.1.0-beta.1", name = "The Tradesman's Ledger", page = true, text = "Open an item and choose Ledger to set a material goal for this character. Use /pa ledger to see what you have in your bags and how much you still need. Click a material to look up its sources."},
    {version = "1.1.0-beta.2", name = "The Tradesman's Ledger", text = "Select a recipe in Professions and type /pa recipe to preview materials for a batch. Apply keeps larger goals. Open the Ledger from Farming. Suggested Paths now recognize Heavy Thorium Ore, Demonsage and Moonroot."},
    {version = "1.1.0-beta.3", name = "The Tradesman's Ledger", text = "Preview a learned recipe to remember it on this character. Its materials link back to the recipe under Used In. Reopen it to calculate another batch with live bag counts. Completed material goals show Ready."},
    {version = "1.1.0", name = "The Tradesman's Ledger", page = true, text = "The Archivist has set aside a few pages for the workbench.\n\nSelect a learned recipe in Professions and leave that window open. Type /pa recipe, enter how many times you plan to craft it, then choose Apply to save material goals. The Ledger shows what you have in your bags and what you still need.\n\nLater, open an ingredient and follow its Used In link to revisit the recipe, or choose Farming to look for sources."},
    {version = "1.1.1-beta.1", name = "Before the Gates", text = "Search items with level:19 to find weapons and armor with recorded requirements at or below level 19. Add a name to narrow the results. Other equip restrictions still apply."},
    {version = "1.1.1-beta.2", name = "Before the Gates", text = "Use /pa item level:19 slot:ring to search for rings up to level 19. Use 19, 29, 39, 49 or 60, or type your own cap. Add an item name after the filters to narrow the results."},
    {version = "1.1.1-beta.3", name = "Before the Gates", text = "Use /pa item guide:pve for early Warlock dungeon gear or /pa item guide:pvp for level-19 Warlock PvP gear. Open a pick to see why it fits and follow its existing sources or Wowhead link."},
    {version = "1.1.1-beta.4", name = "Before the Gates", text = "Scroll inside Map or Farming to page through the open list. The book stays on the same entry. Both panels have opaque backgrounds. Map actions distinguish locations from sources, and item pages with no recorded sources keep the Wowhead link and hide the empty Copy action."},
    {version = "1.1.1-beta.5", name = "Before the Gates", text = "Map opens the zone directly when there is one, or offers a continent and zone picker with the current zone first when relevant. Farming handles map markings. NPC pages support Farming with recorded creature locations and Suggested Areas where enough spawns are known. Help tabs have more space and the Introduction uses available Forever faction art."},
    {version = "1.1.1-beta.6", name = "Before the Gates", text = "Help keeps the opposite faction introduction available from every manual tab. Introduction returns to your own faction. Corner crests sit on a single parchment page. Sound offers separate greeting and farewell voice selections under each faction, with your faction first."},
    {version = "1.1.1-beta.7", name = "Before the Gates", text = "The question-mark Help menu gives quick access to the three guidance levels and the existing Help pages. The Introduction uses one button to switch factions. Sound is opaque and shows the automatically selected race in each voice column."},
    {version = "1.1.1-beta.8", name = "Before the Gates", text = "Help shortcuts open in their own panels over your current entry. Closing them leaves the entry where you were reading. With Greet me on every visit selected, a farewell no longer suppresses the next greeting."},
    {version = "1.1.1-beta.9", name = "Before the Gates", text = "Text pop-ups for directions and links now have a Copy button that selects the current text. Press Ctrl+C or Command+C to copy it."},
    {version = "1.1.1", name = "Before the Gates", page = true, text = "A few pages for the road to your next dungeon or battleground.\n\nTry /pa item level:19 slot:ring to browse gear, or use /pa item guide:pve and /pa item guide:pvp for the first Warlock guides.\n\nMap opens your chosen zone. Farming keeps the marking tools and can now show creature spawns from NPC pages. The question mark opens Help without losing your place. Choose your greeting and farewell voices in Sound."},
    {version = "1.1.2-beta.1", name = "Between Battles", text = "Try /pa item guide:hybrid for an Alliance Warlock leveling from 20 to 29 while playing PvP. Start with quest rewards, then look for useful drops when you run Shadowfang Keep or Gnomeregan. Each pick explains when to pursue it and whether it leans toward dungeon play or helps in both."},
    {version = "1.1.2-beta.2", name = "Between Battles", text = "Hover an item in the results or over its name on the detail page to see its game tooltip. The game compares equipped gear when a matching slot is available."},
    {version = "1.1.2-beta.3", name = "Between Battles", text = "PvP and Hybrid gear entries link to a Marks of Honor warning. Opening it plays the native Warsong Gulch flag pickup cue for your faction if book sounds are on."},
    {version = "1.1.2-beta.4", name = "Between Battles", text = "The Marks of Honor warning focuses on the XP a turn-in can award. Check the quest reward and your XP bar before turning in marks if you plan to stay in your bracket."},
    {version = "1.1.2-beta.5", name = "Between Battles", text = "The Marks of Honor section has a View warning button on the right. It opens the same pop-up as the blue link."},
    {version = "1.1.2-beta.6", name = "Between Battles", text = "Open Commands from the question-mark menu or type /pa commands for a copyable index of lookups, gear, crafting and book controls. Show me in Release notes opens the Hybrid gear list and highlights the first item to try its tooltip. Back returns to the notes."},
    {version = "1.1.2-beta.7", name = "Between Battles", text = "Command Copy opens a focused text box above the cheat sheet. If the client requires keyboard copying, use Ctrl+C or Command+C while the command is selected."},
    {version = "1.1.2-beta.8", name = "Between Battles", text = "Fixed the blocked-action warning introduced in beta 7. WoW reserves direct clipboard access for the Blizzard UI. Copy now selects the text for Ctrl+C or Command+C on Mac."},
    {version = "1.1.2-beta.9", name = "Between Battles", text = "Open Gear beside Quests, Items and NPCs to make a Wowhead search for any Forever class or specialization. Choose PvE and enter your level, or choose PvP and pick 19, 29, 39, 49 or 60. Use Copy search and the keyboard shortcut shown, then paste the phrase into Wowhead or a web search."},
    {version = "1.1.2-beta.10", name = "Between Battles", text = "The welcome message in chat links to the Archive and the command cheat sheet. Update messages link to Release Notes and the command cheat sheet. You can also type /pa updates or /pa commands."},
    {version = "1.1.2", name = "Between Battles", page = true, text = "Gear starts with your class and level. Choose a specialization and a PvE level or PvP bracket to prepare a Wowhead search.\n\nShow me opens an Alliance Warlock example. Hover over an item to compare it, then choose Back to return here. If you’re staying in a bracket, check the XP reward before turning in Marks of Honor.\n\nFor shortcuts, open Commands from the ? menu or type /pa commands."},
    {version = "1.1.3-beta.1", name = "Hunting Grounds", text = "Open Farming on an item, choose Creatures and open a zone’s Sources. Compare reported Classic drop rates with the pins and areas for each creature. Rates may differ in Forever. Pin a source and choose Open map to see its recorded locations."},
    {version = "1.1.3-beta.2", name = "Hunting Grounds", text = "Source previews show two different ways to collect an item when possible. Repeated directions share a line. Look for (Quest Item) beside objectives and in item details. Try /pa 96403 for a hint about Important Heirlooms that follows your guidance setting."},
    {version = "1.1.3-beta.3", name = "Hunting Grounds", text = "Along the way points out creatures shared by active quests. Open a quest or creature and choose A helpful reference or Clear directions. Follow a teal name to look closer. Hints clear as you finish the work."},
    {version = "1.1.3-beta.4", name = "Hunting Grounds", text = "In Farming, choose Creatures and check Sort by drop % to keep your zone first and compare the highest reported creature rate in each zone. Classic estimates can differ in Forever. Open Sources to see each creature and try Suggested Areas where locations cluster."},
    {version = "1.1.3-beta.5", name = "Hunting Grounds", text = "Open a source on the map to preview it in gold. Close the map to return to the same Farming page. Pin keeps a location marked. Copy beside a Farming source selects its name and a recorded coordinate."},
    {version = "1.1.3-beta.6", name = "Hunting Grounds", text = "Look for While you're here on quests, items and creatures that help with more than one unfinished quest. Choose A helpful reference or Clear directions to see it. Selected materials, fish and crafted items now name their professions. In Farming, choose Creatures to compare reported rates."},
    {version = "1.1.3-beta.7", name = "Hunting Grounds", text = "Look up an item to see creatures other players have looted, including gear with random bonuses. In Farming, choose Creatures and open Sources to compare estimated rates and sample sizes. Your zone stays first. Visit Help → Sources for credits and limitations."},
    {version = "1.1.3-beta.8", name = "Hunting Grounds", text = "Look up Brilliant Smallfish and follow its raw ingredient. Materials needed shows one craft for five fish dishes and learned recipes you preview with a known output. Medicine Staff opens under its base name. While you're here appears only while both quests still need the shared target."},
    {version = "1.1.3-beta.9", name = "Hunting Grounds", text = "Creature reports now use the December 23 Forever snapshot. To copy one item source, click Copy beside Show sources, then Next in the pop-up. Press Ctrl+C or Command+C on Mac."},
    {version = "1.1.3", name = "Hunting Grounds", page = true, text = "Hunting for a drop? Try /pa item Wool Cloth. Open Farming, choose Creatures, then Sources for a zone. Compare estimates with the number of corpses looted. Dungeon rates can run high. Your zone comes first when it has a match.\n\nPreview an area in gold or pin it for later. Close the map to return to your list.\n\nWhile you're here points out creatures that count toward two unfinished quests. Look for it at A helpful reference or Clear directions. For a cooking example, follow the raw ingredient on Brilliant Smallfish."},
}

guide.closingTitle = "A Word from the Archivist"
guide.closing = [[There is a certain magic in losing one's way. A forgotten trail may lead to an unexpected discovery or a tale worth recounting over a pint at the nearest inn.

Yet even the most seasoned adventurer may forget a name, mistake a crossroads, or stand before three remarkably similar caves, each fitting the description of a particularly unhelpful dwarf.

It was with such occasions in mind that these pages were bound.

Whether you seek a gentle reminder, a familiar landmark, or a more certain path, read as little or as much as you wish.

The archive is here when you need it.
The adventure is still yours.]]

guide.passage = [[Every journey leaves something forgotten.

A name overheard at an inn. A path beyond the ridge. A promise made before the road grew long.

These pages hold what memory lets slip—and leave room for what you discover.

Open them when you need a familiar landmark. Leave a note for your next visit. The road remains yours.]]

guide.instructions = [[Start with a quest in your log, or look up a name or ID. Follow a linked name and use Back to retrace your steps. Leave yourself a note or bookmark a page for later.

Map opens a zone. Farming lets you mark sources. Hover over an item to compare it with your gear.

The ? menu lets you choose how much help you see. Open Commands there for searches, gear and crafting.]]

local function settings()
    if type(PocketArchivistGuide) ~= "table" then PocketArchivistGuide = {} end
    return PocketArchivistGuide
end

guide.Settings = settings

guide.levels = {"A gentle reminder", "A helpful reference", "Clear directions"}
guide.descriptions = {
    "Start with objectives, general areas and item source types.",
    "Include names, quest connections and nearby areas.",
    "Show all available details, including coordinates and landmark notes.",
}

function guide.Level()
    local s = settings()
    if not guide.levels[s.level] then
        -- Keep the familiar full view on upgrade. Save the initial choice before acknowledgement.
        s.level = type(s.seenVersion) == "string" and 3 or 2
    end
    return s.level
end

function guide.SetLevel(level)
    if guide.levels[level] then settings().level = level end
end

local function releaseIndex(version)
    if type(version) ~= "string" then return 0 end
    for i, release in ipairs(guide.releases) do
        if release.version == version then return i end
    end
    -- A newer installation may already have recorded a version this copy does not know.
    return math.huge
end

function guide.FirstVisit()
    return releaseIndex(settings().seenVersion) == 0
end

function guide.CharacterName()
    local name, surname = UnitName("player")
    if not (issecretvalue and issecretvalue(name)) and type(name) == "string" and name ~= "" and name ~= UNKNOWNOBJECT then
        if not (issecretvalue and issecretvalue(surname)) and type(surname) == "string" and surname ~= "" then
            local names = Constants and Constants.CharacterNameSeparatorConsts
            local separator = names and names.CHARACTERNAME_SURNAME_SEPARATOR or " "
            name = name .. separator .. surname
        end
        return name
    end
end

function guide.Greeting()
    local first = guide.FirstVisit()
    local name = guide.CharacterName()
    if name then
        local race = archive.Banners and archive.Banners.Race()
        if race then
            if not first and archive.Banners.Visited() then return "Welcome back, " .. name .. "." end
            if race[1] == "What do you require" then return race[1] .. ", " .. name .. "?" end
            return race[1] .. ", " .. name .. "!"
        end
        return (first and "A book for your travels, %s." or "Welcome back, %s."):format(name)
    end
    return first and "A book for your travels." or "Welcome back."
end

function guide.AutoUpdates()
    return settings().autoUpdates ~= false
end

function guide.SetAutoUpdates(enabled)
    settings().autoUpdates = enabled == true
end

function guide.ReleaseText(onlyNew)
    local first = onlyNew and releaseIndex(settings().seenVersion) + 1 or 1
    local entries, summarized = {}, {}
    for i = #guide.releases, first, -1 do
        local release = guide.releases[i]
        local prerelease = release.version:match("^(%d+%.%d+%.%d+)%-")
        -- Keep every version for upgrade detection. Once the edition has its
        -- own summary, omit its superseded previews from the reading page.
        if not prerelease then summarized[release.version] = true end
        if not prerelease or not summarized[prerelease] then
            entries[#entries + 1] = release.version .. (release.name and " — " .. release.name or "") .. "\n" .. release.text
        end
    end
    return table.concat(entries, "\n\n")
end

function guide.Acknowledge(view)
    guide.Level()
    if archive.Banners then archive.Banners.Mark() end
    local s = settings()
    local seen = releaseIndex(s.seenVersion)
    if ((view == "welcome" and seen == 0) or (view == "updates" and seen > 0)) and seen < #guide.releases then
        s.seenVersion = guide.releases[#guide.releases].version
    end
end

function archive.Chat(message)
    print("|cffcda75ePocket Archivist:|r " .. message)
end

local chatActions = {
    open = {label = "Open the Archive", command = "/pa", run = function() archive.OpenArchive() end},
    updates = {label = "Release notes", command = "/pa updates", run = function() archive.ShowGuide("updates") end},
    commands = {label = "Commands", command = "/pa commands", run = function() archive.ShowGuide("commands") end},
}
local chatLinkPrefix = "addon:PocketArchivist:"
local chatLinks = EventRegistry and type(EventRegistry.RegisterCallback) == "function"
if chatLinks then
    EventRegistry:RegisterCallback("SetItemRef", function(_, link, _, mouseButton)
        if mouseButton ~= "LeftButton" or type(link) ~= "string"
            or link:sub(1, #chatLinkPrefix) ~= chatLinkPrefix then return end
        local action = chatActions[link:sub(#chatLinkPrefix + 1)]
        if action then action.run() end
    end, guide)
end

local function chatLink(key)
    local action = chatActions[key]
    if not chatLinks then return "|cffffdc91" .. action.command .. "|r" end
    return ("|cffffdc91|H%s%s|h[%s]|h|r"):format(chatLinkPrefix, key, action.label)
end

local function pendingPage(seen)
    if seen == 0 then return "welcome" end
    if guide.AutoUpdates() then
        for i = seen + 1, #guide.releases do
            if guide.releases[i].page then return "updates" end
        end
    end
end

local events = CreateFrame("Frame")
local inWorld, loading, queued, finished
local function check()
    queued = false
    if not inWorld or loading or InCombatLockdown() then return end
    local s = settings()
    local seen = releaseIndex(s.seenVersion)
    local latest = #guide.releases
    local firstSide = archive.Banners and archive.Banners.NewSide()
    if seen < latest or firstSide then
        if seen < latest and releaseIndex(s.announcedVersion) < latest then
            if seen == 0 then
                archive.Chat("A few pages for the road ahead. " .. chatLink("open"))
                print("  " .. chatLink("commands"))
            else
                archive.Chat("Updated to " .. guide.releases[latest].version .. ". "
                    .. chatLink("updates") .. " · " .. chatLink("commands"))
            end
            s.announcedVersion = guide.releases[latest].version
        end
        local view = pendingPage(seen)
        if firstSide and not view then
            if seen < latest then s.seenVersion = guide.releases[latest].version end
            view = "welcome"
        end
        if view then
            if not archive.ShowGuide(view, true) then return end -- The open book will retry when closed.
        else
            -- A disabled automatic page is not a visit to the archive.
            s.seenVersion = guide.releases[latest].version
        end
    end
    finished = true
    events:UnregisterAllEvents()
end

function guide.CheckWhenReady()
    if finished or queued or not inWorld or loading then return end
    queued = true
    C_Timer.After(0.2, check)
end

for _, event in ipairs({"PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD", "LOADING_SCREEN_ENABLED",
                        "LOADING_SCREEN_DISABLED", "PLAYER_REGEN_ENABLED"}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" then inWorld = true
    elseif event == "PLAYER_LEAVING_WORLD" then inWorld = false
    elseif event == "LOADING_SCREEN_ENABLED" then loading = true
    elseif event == "LOADING_SCREEN_DISABLED" then loading = false end
    guide.CheckWhenReady()
end)
