local addonName, archive = ...
local db
local lower = strlower or string.lower

function archive.Connect()
    if db then return db end
    if type(GetLibQuestieDB) == "function" then
        local ok, candidate = pcall(GetLibQuestieDB, 6, addonName)
        if ok and type(candidate) == "table" then
            for _, kind in ipairs({"Quest", "Item", "Npc", "Object"}) do
                if type(candidate[kind]) ~= "table" or type(candidate[kind].Exists) ~= "function" then
                    return
                end
            end
            db = candidate
        end
    end
    return db
end

function archive.Trim(text)
    return (text or ""):match("^%s*(.-)%s*$")
end

local function rankedBefore(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    if a.requiredLevel ~= b.requiredLevel then return a.requiredLevel > b.requiredLevel end
    if a.key ~= b.key then return a.key < b.key end
    return a.id < b.id
end

-- For broad lookups, group matches by rank, descending equip level and
-- name prefix. Sorting each group separately lets a new keystroke interrupt
-- the work. Nothing is cached after the lookup.
local function incrementalSort(rows)
    local groups, keys = {}, {}
    local index, nextGroup, output = 1, 1, 0
    return function(start)
        if index <= #rows then
            local last = math.min(index + 799, #rows)
            while index <= last do
                local row = rows[index]
                -- Level filters admit 0..999. Within a lookup either every
                -- match has a required level, or none do.
                local key = ("%d%03d%s"):format(row.rank, 999 - (row.requiredLevel or 0), row.key:sub(1, 5))
                local group = groups[key]
                if not group then
                    group = {}
                    groups[key], keys[#keys + 1] = group, key
                end
                group[#group + 1] = row
                index = index + 1
                if start and index <= #rows and index % 40 == 0 and debugprofilestop() - start >= 2 then return end
            end
            if index <= #rows then return end
            table.sort(keys)
            return
        end

        local last = output + 800
        while nextGroup <= #keys do
            local group = groups[keys[nextGroup]]
            if #group > 1 then table.sort(group, rankedBefore) end
            for _, row in ipairs(group) do
                output = output + 1
                rows[output] = row
            end
            nextGroup = nextGroup + 1
            if output >= last or (start and debugprofilestop() - start >= 2) then return end
        end
        return rows
    end
end

local equipmentSlots = {
    head = {HEAD = true},
    neck = {NECK = true},
    shoulder = {SHOULDER = true},
    back = {CLOAK = true},
    chest = {CHEST = true, ROBE = true},
    wrist = {WRIST = true},
    hands = {HAND = true},
    waist = {WAIST = true},
    legs = {LEGS = true},
    feet = {FEET = true},
    ring = {FINGER = true},
    trinket = {TRINKET = true},
    weapon = {WEAPON = true, WEAPONMAINHAND = true, WEAPONOFFHAND = true, ["2HWEAPON"] = true},
    offhand = {SHIELD = true, HOLDABLE = true, WEAPONOFFHAND = true},
    ranged = {RANGED = true, RANGEDRIGHT = true, THROWN = true, RELIC = true},
}
local slotAliases = {cloak = "back", shoulders = "shoulder", gloves = "hands",
    belt = "waist", boots = "feet", rings = "ring", trinkets = "trinket"}

-- QuestieDB may name one random variant while the player owns another.
-- Only fall back on a complete equipment stem and recognized suffixes on both names.
local suffixes = {
    ["the tiger"]=true, ["the beast"]=true, ["the eagle"]=true, ["the whale"]=true,
    ["the gorilla"]=true, ["the boar"]=true, ["the monkey"]=true, ["the bear"]=true,
    ["the owl"]=true, ["the falcon"]=true, ["the wolf"]=true, power=true, healing=true,
    agility=true, strength=true, stamina=true, intellect=true, spirit=true,
}
local function equipmentStem(key)
    local base, suffix = key:match("^(.+) of (.+)$")
    if base and suffixes[suffix] then return base end
end

-- Keep literal catalog names searchable. Confirm a base title only for
-- displayed items, without requesting item loads during the catalog scan.
function archive.ItemTitle(id, title)
    if type(title) ~= "string" then return title end
    local stem = equipmentStem(lower(title))
    if not stem then return title end
    local class = db and db.Item.class and db.Item.class(id)
    if class ~= 2 and class ~= 4 then return title end
    if id == 4575 and stem == "medicine staff" then return title:sub(1,#stem), true end
    if C_Item and C_Item.GetItemNameByID then
        local ok, base = pcall(C_Item.GetItemNameByID, id)
        if ok and type(base) == "string" and lower(base) == stem then return base, true end
    end
    return title
end

-- Each open search owns its cursor. Replacing it on a keystroke cancels the old scan.
-- QuestieDB owns the full ID list and the name cache. Keep only actual matches here.
function archive.NewSearch(text, kind)
    local catalog = db[kind or "Quest"]
    local query = lower(archive.Trim(text))
    local guideKey = kind == "Item" and query:match("^guide:(%S*)$")
    if guideKey then
        local guide = archive.GearGuides and archive.GearGuides[guideKey]
        if not guide then return nil, nil, "Use guide:pve, guide:pvp or guide:hybrid." end
        local function guideSearch()
            local results = {}
            for _, pick in ipairs(guide.picks) do
                local title = catalog.Exists(pick.id) and catalog.name(pick.id)
                if title and title ~= "" then
                    results[#results + 1] = {id = pick.id, title = title}
                end
            end
            return results
        end
        return guideSearch, nil, nil, nil, guide.title
    end
    local cap, slot
    if kind == "Item" then
        -- Filters may be in either order. The remaining text is the name or ID.
        while true do
            local filter, value, rest = query:match("^(%a+):(%S*)%s*(.*)$")
            if filter == "level" then
                local number = tonumber(value:match("^%d+$") or "")
                if cap or not number or number < 1 or number > 999 then
                    return nil, nil, "Use one level filter, such as level:19."
                end
                cap = number
            elseif filter == "slot" then
                local name = slotAliases[value] or value
                if slot or not equipmentSlots[name] then
                    return nil, nil, "Use one slot. See /pa commands."
                end
                slot = name
            else
                break
            end
            query = rest
        end
    end
    local instantItemInfo = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if slot and not instantItemInfo then
        return nil, nil, "Equipment slot information is unavailable."
    end
    local function matchesSlot(id)
        if not slot then return true end
        local _, _, _, equipLocation = instantItemInfo(id)
        local key = equipLocation and equipLocation:match("^INVTYPE_(.+)$")
        return key and equipmentSlots[slot][key]
    end
    local numericID = tonumber(query:match("^#?(%d+)$"))
    local stem = kind == "Item" and catalog.class and equipmentStem(query)
    local alternate, ambiguous
    local ids
    if numericID then
        ids = catalog.Exists(numericID) and {numericID} or {}
    elseif query ~= "" or cap or slot then
        ids = catalog.GetAllIds()
    else
        ids = {}
    end

    local index, matches, sort = 1, {}
    local function scan()
        local start = debugprofilestop and debugprofilestop()
        if sort then return sort(start) end
        -- Let warm lookups do more work within the same two-millisecond budget.
        local last = math.min(index + (start and 799 or 199), #ids)
        while index <= last do
            local id = ids[index]
            local title = catalog.name(id)
            if title and title ~= "" then
                local key = lower(title)
                local pos = numericID and 1 or key:find(query, 1, true)
                local variant = not pos and stem and key:sub(1,#stem) == stem and equipmentStem(key) == stem
                if pos or variant then
                    local class = (cap or variant) and catalog.class and catalog.class(id)
                    local gear = class == 2 or class == 4
                    local requiredLevel
                    if cap and gear then requiredLevel = catalog.requiredLevel(id) end
                    local withinCap = not cap or (type(requiredLevel) == "number"
                        and requiredLevel >= 0 and requiredLevel <= cap)
                    if withinCap and matchesSlot(id) then
                        if pos then
                            local rank = (numericID or key == query) and 1 or pos == 1 and 2 or 3
                            matches[#matches + 1] = {id=id, title=title, key=key, rank=rank, requiredLevel=requiredLevel}
                        elseif gear then
                            if alternate then ambiguous = true end
                            alternate = {id=id, title=title:sub(1,#stem), key=stem, rank=3, requiredLevel=requiredLevel}
                        end
                    end
                end
            end
            index = index + 1
            if start and index % 20 == 0 and debugprofilestop() - start >= 2 then break end
        end
        if index > #ids then
            if #matches == 0 and alternate and not ambiguous then matches[1] = alternate end
            if #matches > 256 then
                sort = incrementalSort(matches)
                return
            end
            table.sort(matches, rankedBefore)
            return matches
        end
    end
    return scan, cap, nil, slot
end


local function areaName(id)
    if not id or id <= 0 then return nil end
    return (C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(id)) or ("Area " .. id)
end

-- QuestieDB's item class, independent of name and use in an objective.
local function questTag(id)
    if db.Item.class and db.Item.class(id) == 12 then return "(Quest Item)" end
end

function archive.Summary(id, kind)
    if (kind == "Item" or kind == "Npc") and not db[kind].Exists(id) then return "#" .. id end
    local parts = {}
    local level, area
    if kind == "Item" then
        level = db.Item.requiredLevel(id)
        if level and level > 0 then parts[1] = "Requires level " .. level end
        parts[#parts + 1] = questTag(id)
    elseif kind == "Npc" then
        level = db.Npc.minLevel(id)
        local high = db.Npc.maxLevel(id)
        if level and level > 0 then
            parts[1] = "Level " .. level .. (high and high > level and ("–" .. high) or "")
        end
        area = areaName(db.Npc.zoneID(id))
    elseif db.Quest.Exists(id) then
        level = db.Quest.questLevel(id)
        if level and level > 0 then parts[1] = "Level " .. level end
        area = areaName(db.Quest.zoneOrSort(id))
    end
    if area then parts[#parts + 1] = area end
    parts[#parts + 1] = "#" .. id
    return table.concat(parts, "  ·  ")
end

-- QuestieDB returns area IDs and zone-local percentages. A (-1, -1) spawn means
-- the entity is known in this area, with no point to report (common for instances).
-- Keep numeric coordinates alongside the displayed lines. Never parse player text.
local function location(spawns, fallbackArea, questArea, points, label)
    local function record(zone, x, y)
        if points and zone and zone > 0 then
            points[#points + 1] = {zone = zone, label = label, x = x, y = y}
        end
    end
    local areas = {}
    for zone in pairs(spawns or {}) do
        if type(zone) == "number" and zone > 0 then areas[#areas + 1] = zone end
    end
    table.sort(areas, function(a, b)
        if a == b then return false end
        if a == questArea then return true end
        if b == questArea then return false end
        return a < b
    end)
    if #areas == 0 then record(fallbackArea) return areaName(fallbackArea) end

    local spots = {}
    for i = 1, math.min(2, #areas) do
        local zone = areas[i]
        local detail = areaName(zone)
        local px, py
        for _, point in ipairs(spawns[zone]) do
            local x, y = point[1], point[2]
            if x and y and x >= 0 and y >= 0 and x <= 100 and y <= 100 then
                px, py = x, y
                detail = ("%s (%.1f, %.1f)"):format(detail, x, y)
                break
            end
        end
        record(zone, px, py)
        spots[#spots + 1] = detail
    end
    return table.concat(spots, "  /  ")
end

local function entityName(entity, id, fallback)
    return entity.name(id) or (fallback .. " #" .. id)
end

local function placeOf(entity, id, area, points, label, line, source)
    local first = points and #points + 1
    local spawns = entity.spawns(id)
    if source and not area and archive.Pins then area = archive.Pins.PlayerArea(spawns) end
    local text = location(spawns, entity.zoneID(id), area, points, label)
    if points then
        for i = first, #points do
            local point = points[i]
            point.line = line or 1
            if point.x and (entity == db.Npc or entity == db.Object) then
                point.spawns = spawns[point.zone]
                if source == "npcDrops" or source == "objectDrops" or source == "objective" then
                    point.habitat = source .. ":" .. id
                end
            end
        end
    end
    return text
end

local function at(name, place)
    if place then return name .. " — " .. place end
    return name
end

local function tidy(s)
    if type(s) ~= "string" then return "" end
    return archive.Trim((s:gsub("%$[Bb]", "\n"):gsub("\r", "")))
end

-- Original English clues keyed by quest and objective. QuestieDB supplies names,
-- item sources and coordinates at runtime. Landmark references are in README.txt.
local fieldNotes = {
    [99162] = {
        [286358] = "West of Misty Pine Refuge, find the fallen tree spanning the frozen stream. Look underneath it for the mountaineer.",
        [286359] = "Southeast of Misty Pine Refuge, take the trail toward Vagash’s cave. Look for the mountaineer at the cart along the climb.",
        [286360] = "Head south from Misty Pine Refuge into the Tundrid Hills. Look for the cart in the open valley and the mountaineer beside it.",
    },
}

local collectionHints = {
    [96403] = {
        "Keep an eye out for small treasures as you explore.",
        "Pick up heirlooms as you go. There are more near the end of the dungeon.",
        "Check along the walls and around tables and chairs. If you still need heirlooms, search the vaults in the final room, the Reliquary of Kings.",
    },
}

local questNotes = {
    [959] = "Enter the Wailing Caverns cave southwest of the Crossroads. Search the short side passages near the first fork, before the dungeon portal. Mad Magglish uses stealth, so walk into the alcoves to find him. Loot the 99-Year-Old Port from him.",
    [1486] = "Head to Lushwater Oasis southwest of the Crossroads. Look for the skull-shaped entrance to Wailing Caverns. Deviate creatures in the entrance tunnels and inside the dungeon can drop hides. Deviate Vipers also help with Deviate Eradication while you still need both hides and viper kills.",
    [6981] = "Speak to Sputtervalve in Ratchet first. Then take the shard to Falla Sagewind near Wailing Caverns. Their map positions are listed below.",
}

local function addBlock(page, heading, body, share)
    if body and body ~= "" then
        local section = {heading = heading, body = body, share = share, level = page.level or 1}
        page.blocks[#page.blocks + 1] = section
        return section
    end
end

-- Only named, supported records get links. Keep directions plain for the copy dialog.
local function link(kind, id, name)
    if kind == "Object" or not id or id <= 0 or not db[kind].Exists(id) then return name end
    return ("|cff174e60|Hpa:%s:%d|h%s|h|r"):format(kind, id, name)
end

local function contacts(refs, area, points, role)
    local lines = {}
    for group, kind in ipairs({"Npc", "Object", "Item"}) do
        local entity = db[kind]
        for _, id in ipairs(refs and refs[group] or {}) do
            local plain = entityName(entity, id, kind)
            local name = link(kind, id, plain)
            local place = kind ~= "Item" and placeOf(entity, id, area, points, role .. " · " .. plain, #lines + 1)
            if kind == "Item" then name = "Use " .. name end
            lines[#lines + 1] = at(name, place)
        end
    end
    return table.concat(lines, "\n")
end

local previewSize = 2
local creatureDrop = {field = "npcDrops", entity = "Npc", verb = "Drops from"}
local sourceKinds = {
    {field = "objectDrops", entity = "Object", verb = "Look for"},
    creatureDrop,
    {field = "vendors", entity = "Npc", verb = "Sold by"},
    {field = "itemDrops", entity = "Item", verb = "Found in"},
    {field = "questRewards", entity = "Quest", verb = "Reward from"},
}

local function sourcesForItem(id, name, area, note)
    local sources = {id = id, name = name, area = area, note = note, count = 0}
    for _, kind in ipairs(sourceKinds) do
        local ids = db.Item[kind.field](id)
        if ids and #ids > 0 then
            sources[#sources + 1] = {kind = kind, ids = ids}
            sources.count = sources.count + #ids
        end
    end
    return sources
end

-- Bring the next method forward once. The same ordinal always identifies
-- the same record in the preview, expanded pages, Copy and Share. Leave
-- QuestieDB's arrays untouched and never enumerate an entire drop list.
local function sourceAt(sources, ordinal)
    if sources[2] and ordinal > 1 and ordinal <= #sources[1].ids + 1 then
        if ordinal == 2 then return sources[2].kind, sources[2].ids[1] end
        return sources[1].kind, sources[1].ids[ordinal - 1]
    end
    for _, group in ipairs(sources) do
        if ordinal <= #group.ids then return group.kind, group.ids[ordinal] end
        ordinal = ordinal - #group.ids
    end
end

function archive.SourceText(sources, first, last, omitNote, linked, points)
    local lines, seen = {}, {}
    if sources.note and not omitNote then lines[1] = sources.note end
    for number = first, math.min(last, sources.count) do
        local kind, id = sourceAt(sources, number)
        local entity = db[kind.entity]
        local name = entityName(entity, id, kind.entity)
        local label = name == sources.name and name or (sources.name .. " · " .. name)
        local start = points and #points + 1
        local place = entity.spawns and placeOf(entity, id, sources.area, points, label, #lines + 1, kind.field)
        local report = kind == creatureDrop and sources.reports and sources.reports[id]
        local text = place
        if kind.entity ~= "Object" or name ~= sources.name or not place then
            if linked then name = link(kind.entity, id, name) end
            local verb = report and report.extra and "Reported from" or kind.verb
            text = at(verb .. " " .. name, place)
            if report then text = text .. " · " .. archive.Drops.Label(report) end
        end
        -- Merge repeated directions within a method, retaining every map
        -- point on its visible line. Raw source IDs stay available by ordinal.
        local key = kind.field .. ":" .. text
        if not seen[key] then
            lines[#lines + 1] = text
            seen[key] = #lines
        elseif points then
            for j = start, #points do points[j].line = seen[key] end
        end
    end
    return table.concat(lines, "\n")
end

function archive.ShareDirections(label, detail)
    detail = detail:gsub("|cff174e60|Hpa:%a+:%d+|h(.-)|h|r", "%1")
    return label .. " — " .. detail:gsub("\n", "  ")
end

local function targetBlock(page, label, detail, note)
    if detail == "" then detail = "Location unrecorded." end
    local block = addBlock(page, label, detail, archive.ShareDirections(label, detail))
    block.note = note
    block.copyLabel = label
    return block
end

local function targetLabel(name, custom, icon)
    local label = tidy(custom)
    if label ~= "" then return label end
    return icon == 5 and ("Speak to " .. name) or name
end

local function objectives(page, id, area)
    local groups = db.Quest.objectives(id) or {}
    local notes = fieldNotes[id]
    for group, kind in ipairs({"Npc", "Object", "Item"}) do
        local entity = db[kind]
        for _, row in ipairs(groups[group] or {}) do
            local target = row[1]
            local name = entityName(entity, target, kind)
            local label = targetLabel(name, row[2], row[3])
            local note = notes and notes[target]
            if kind == "Item" then
                local sources = sourcesForItem(target, name, area, note)
                local points = {}
                local section = targetBlock(page, label, archive.SourceText(sources, 1, previewSize, false, true, points), note)
                section.points = points
                section.sourcePreview = true
                section.tag = questTag(target)
                section.linkedHeading = link(kind, target, label)
                if sources.count > previewSize then section.sources = sources end
            else
                local points = {}
                local place = placeOf(entity, target, area, points, label, 1, "objective")
                local section = targetBlock(page, label, note and at(note, place) or place or "", note)
                section.points = points
                section.linkedHeading = link(kind, target, label)
            end
        end
    end

    local rep = groups[4]
    if rep and rep[1] then
        local info = C_Reputation and C_Reputation.GetFactionDataByID and C_Reputation.GetFactionDataByID(rep[1])
        local faction = info and info.name or ("Faction #" .. rep[1])
        addBlock(page, "Reputation", faction .. (rep[2] and (" · " .. rep[2] .. " required") or ""))
    end
    for _, row in ipairs(groups[5] or {}) do
        local lines, points = {}, {}
        for i, target in ipairs(row[1] or {}) do
            if i > 3 then break end
            lines[#lines + 1] = at(link("Npc", target, entityName(db.Npc, target, "NPC")), placeOf(db.Npc, target, area, points, entityName(db.Npc, target, "NPC"), i))
        end
        local name = row[2] and entityName(db.Npc, row[2], "NPC") or "Quest target"
        local label = targetLabel(name, row[3], row[4])
        local section = targetBlock(page, label, table.concat(lines, "\n"))
        section.points = points
        section.linkedHeading = link("Npc", row[2], label)
    end
    for _, row in ipairs(groups[6] or {}) do
        local spell = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(row[1])
        local text = tidy(row[2])
        if text == "" then text = spell or ("Spell #" .. row[1]) end
        if row[3] and row[3] > 0 then text = text .. "\nUse " .. link("Item", row[3], entityName(db.Item, row[3], "item")) end
        addBlock(page, "Spell objective", text)
    end
    local trigger = db.Quest.triggerEnd(id)
    if trigger then
        local text = tidy(trigger[1])
        local place = location(trigger[2], nil, area, page.points, "Quest event")
        addBlock(page, "Quest event", text ~= "" and at(text, place) or place)
    end
    for _, extra in ipairs(db.Quest.extraObjectives(id) or {}) do
        local text = tidy(extra[3])
        if text ~= "" then addBlock(page, "Quest clue", at(text, location(extra[1], nil, area, page.points, "Quest clue"))) end
    end
end

local function whileHere(page, kind, id)
    local matches = archive.Overlaps and archive.Overlaps(kind, id)
    if not matches then return end
    if kind == "Npc" then
        local text = ("This creature may help with %d unfinished quests in your log."):format(#matches)
        addBlock(page, "While you're here", text).level = 2
        return
    end
    -- Keep identical examples together, especially when an item page
    -- lists both the collection quest and the related kill quest.
    local lines = {"You may make progress on these quests together."}
    local groups, byTargets = {}, {}
    for _, quest in ipairs(matches) do
        local key = table.concat(quest.creatures, ",")
        local group = byTargets[key]
        if not group then
            group = {quests={}, creatures=quest.creatures}
            byTargets[key] = group
            groups[#groups+1] = group
        end
        group.quests[#group.quests+1] = link("Quest", quest.id, quest.title)
    end
    for _, group in ipairs(groups) do
        local names = {}
        for _, npc in ipairs(group.creatures) do
            names[#names+1] = link("Npc", npc, entityName(db.Npc, npc, "Creature"))
        end
        lines[#lines+1] = table.concat(group.quests, " + ") .. " · " .. table.concat(names, ", ")
    end
    addBlock(page, "While you're here", table.concat(lines, "\n")).level = 2
    return matches
end

function archive.ReadQuest(id, savedTitle)
    local quest = db.Quest
    local listed = quest.Exists(id)
    local title = listed and quest.name(id) or (C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id))
    local page = {title = title or savedTitle or ("Quest #" .. id), meta = archive.Summary(id), blocks = {}, points = {},
        url = "https://www.wowhead.com/forever/quest=" .. id}
    local progress = archive.QuestProgress and archive.QuestProgress(id)
    if progress then
        addBlock(page, "Your progress", progress)
    elseif C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(id) then
        page.meta = page.meta .. "  ·  Completed"
    end
    if not listed then
        addBlock(page, "Quest record", "QuestieDB has no field entry for this quest yet.")
        return page
    end
    local area = quest.zoneOrSort(id)
    local goal = {}
    for _, line in ipairs(quest.objectivesText(id) or {}) do
        local text = tidy(line)
        if text ~= "" then goal[#goal + 1] = text end
    end
    addBlock(page, "Objective", table.concat(goal, "\n"))
    local hints = collectionHints[id]
    if hints then
        local block = addBlock(page, "Field notes", hints[3], archive.ShareDirections(page.title, hints[3]))
        block.hints = hints
    end
    page.level = 3
    if questNotes[id] then
        addBlock(page, "Field notes", questNotes[id], archive.ShareDirections(page.title, questNotes[id]))
    end
    page.level = 2
    whileHere(page, "Quest", id)
    objectives(page, id, area)
    local function contactBlock(role, refs)
        local points = {}
        local block = addBlock(page, role, contacts(refs, area, points, role))
        if block then block.points = points end
    end
    contactBlock("Pick up", quest.startedBy(id))
    contactBlock("Turn in", quest.finishedBy(id))

    page.level = 1
    local rewards = db.Support.Get("QuestXP")
    local xp = rewards and rewards.db and rewards.db[id]
    if xp and xp[2] and xp[2] > 0 then addBlock(page, "Listed reward", xp[2] .. " XP") end
    page.level = 3
    if hints then
        addBlock(page, "Sources", "Vault landmarks from Wowhead’s Forever dungeon guide and player reports. Quest and item records from QuestieDB.")
    elseif fieldNotes[id] or questNotes[id] then
        addBlock(page, "Sources", "Landmarks reported by Forever players. Quest data and map positions from QuestieDB.")
    end
    if #page.blocks == 0 then addBlock(page, "Quest record", "Further details are available through the Wowhead link when published.") end
    return page
end

local function questList(page, heading, ids)
    local names = {}
    for _, id in ipairs(ids or {}) do
        if id > 0 then names[#names + 1] = link("Quest", id, entityName(db.Quest, id, "Quest")) end
    end
    addBlock(page, heading, table.concat(names, "\n"))
end

function archive.ReadEntry(kind, id, savedTitle, query)
    if kind == "Quest" then return archive.ReadQuest(id, savedTitle) end
    if not db[kind].Exists(id) then
        return {title = savedTitle or (kind .. " #" .. id), meta = "#" .. id,
            url = "https://www.wowhead.com/forever/" .. lower(kind) .. "=" .. id,
            blocks = {{heading = "Field guide", body = "QuestieDB has no field entry for this ID."}}}
    end
    local title = entityName(db[kind], id, kind)
    local page = {title = title, meta = archive.Summary(id, kind), blocks = {}, points = {},
        url = "https://www.wowhead.com/forever/" .. lower(kind) .. "=" .. id}
    local related = archive.ActiveLinks(kind, id)
    if #related > 0 then
        local shared = kind == "Item" and whileHere(page, kind, id)
        local shown, names, all = {}, {}, {}
        for _, quest in ipairs(shared or {}) do shown[quest.id] = true end
        for i, quest in ipairs(related) do
            all[i] = link("Quest", quest.id, quest.title)
            if not shown[quest.id] then names[#names+1] = all[i] end
        end
        local log = addBlock(page, "In your quest log", table.concat(names, "\n"))
        if shared then
            if log then log.gentleBody = table.concat(all, "\n")
            else page.gentleLog = table.concat(all, "\n") end
        end
    end
    if kind == "Item" then
        local stem = equipmentStem(lower(title))
        local display, confirmed = archive.ItemTitle(id, title)
        if confirmed or (stem and savedTitle and lower(savedTitle) == stem) then
            title = confirmed and display or savedTitle
            page.title, page.meta = title, page.meta .. "  ·  Base item"
        end
        local sources = sourcesForItem(id, title)
        if archive.Drops then archive.Drops.Attach(sources, db, creatureDrop) end
        page.farmSources = sources
        local showBracketNote = false
        local requested = lower(archive.Trim(query)):match("^guide:(%S+)$")
        for _, key in ipairs({"pve", "pvp", "hybrid"}) do
            local guide = (not requested or requested == key) and archive.GearGuides and archive.GearGuides[key]
            for _, pick in ipairs(guide and guide.picks or {}) do
                if pick.id == id then
                    addBlock(page, guide.title, pick.text .. "\n" .. guide.reference).level = 1
                    showBracketNote = showBracketNote or key == "pvp" or key == "hybrid"
                    break
                end
            end
        end
        if showBracketNote then
            local section = addBlock(page, "Staying in your PvP bracket?",
                "|cff174e60|Hpa:MarksWarning|hMarks of Honor and experience|h|r")
            section.level = 1
            section.marksWarning = true
        end
        local plans = archive.Recipes and archive.Recipes.Materials and archive.Recipes.Materials(id) or {}
        for _, plan in ipairs(plans) do
            local lines = {}
            for _, row in ipairs(plan.rows) do
                lines[#lines+1] = row.goal .. " × " .. link("Item", row.id, row.title)
            end
            local heading = "Materials needed · One craft"
            if #plans > 1 then heading = heading .. " · " .. plan.name end
            addBlock(page, heading, table.concat(lines, "\n")).level = 2
        end
        local usedIn = archive.Recipes and archive.Recipes.UsedIn(id) or {}
        if #usedIn > 0 then
            local links = {}
            for _, recipe in ipairs(usedIn) do
                links[#links + 1] = ("|cff174e60|Hpa:Recipe:%d|h%s|h|r"):format(
                    recipe.recipeID, recipe.name:gsub("|", "||"))
            end
            addBlock(page, "Used In · Remembered recipes", table.concat(links, "\n")).level = 1
        end
        -- Keep vendor lists accessible even when hundreds of creatures drop an item.
        local order = {objectDrops=1, vendors=2, questRewards=3, itemDrops=4, npcDrops=5}
        table.sort(sources, function(a,b) return order[a.kind.field] < order[b.kind.field] end)
        local acquisition = archive.Acquisition and archive.Acquisition(id)
        if not acquisition and plans[1] and plans[1].name then
            acquisition = "Made with a recipe you know"
        end
        if sources.count > 0 then
            local methods = {objectDrops = "World objects", npcDrops = "Creature drops", vendors = "Vendors",
                itemDrops = "Inside another item", questRewards = "Quest rewards"}
            local hints, counts = {acquisition}, {acquisition}
            for _, group in ipairs(sources) do
                local method = methods[group.kind.field]
                hints[#hints + 1] = method
                if group.added then
                    local direct = #group.ids - group.added
                    if direct > 0 then counts[#counts+1] = method .. " (" .. direct .. ")" end
                    counts[#counts+1] = "Reported creatures (" .. group.added .. ")"
                else
                    counts[#counts+1] = method .. " (" .. #group.ids .. ")"
                end
            end
            local summary = table.concat(counts, " · ")
            if sources.reports then
                local class = db.Item.class and db.Item.class(id)
                if stem and (class == 2 or class == 4) then
                    summary = summary .. "\nReports cover the base item across random bonuses."
                end
                summary = summary .. "\nForever Drop Tables · " .. archive.dropDate .. " · Instance rates may run high."
            end
            addBlock(page, "Recorded sources", summary).level = 2
            page.sourceHint = table.concat(hints, " · ")
            page.level = 2
        end
        local points = {}
        local block = targetBlock(page, "Where to get it", sources.count > 0 and archive.SourceText(sources, 1, previewSize, false, true, points) or acquisition or "The Archive has yet to record a source.")
        block.points = points
        block.sourcePreview = true
        if sources.count == 0 then
            if acquisition then
                block.copyLabel = title
                block.share = archive.ShareDirections(title, acquisition)
            else
                block.share = nil
            end
        end
        if sources.count > previewSize then block.sources = sources end
        page.level = 2
        local starts = db.Item.startQuest(id)
        if starts and starts > 0 then questList(page, "Starts a quest", {starts}) end
        questList(page, "Related quests", db.Item.relatedQuests(id))
    else
        whileHere(page, "Npc", id)
        page.farmSources = {npc = true, {kind = {field = "npcDrops", entity = "Npc"}, ids = {id}}}
        addBlock(page, "Role", db.Npc.subName(id))
        local points = {}
        local place = placeOf(db.Npc, id, nil, points, title)
        local block = addBlock(page, "Where to find them", place or "Location unrecorded.", place and archive.ShareDirections(title, place))
        block.points = points
        block.copyLabel = title
        page.level = 2
        questList(page, "Gives quests", db.Npc.questStarts(id))
        questList(page, "Accepts turn-ins", db.Npc.questEnds(id))
    end
    return page
end

-- Reduce a fresh entry before handing it to the book. Full source controls
-- (including the single-source copy picker) belong to clear directions.
function archive.ApplyGuidance(page, level)
    if level == 3 then return end
    local visible, nextLevel = {}, nil
    local function offer(n)
        if not nextLevel or n < nextLevel then nextLevel = n end
    end
    if level == 1 and page.sourceHint then
        visible[1] = {heading = "Source types", body = page.sourceHint}
    end
    if level == 1 and page.gentleLog then
        visible[#visible+1] = {heading = "In your quest log", body = page.gentleLog}
    end
    for _, block in ipairs(page.blocks) do
        local minimum = block.level or 1
        if block.note and block.body == block.note then minimum = 3 end
        if minimum > level then
            offer(minimum)
        else
            local body = level == 1 and block.gentleBody or block.body
            if block.hints then
                body = block.hints[level]
                offer(level + 1)
            end
            if block.note then
                body = body:sub(#block.note + 1):gsub("^ — ", ""):gsub("^\n", "")
            end
            -- Match only the decimal pair produced by location().
            if minimum == 2 or block.copyLabel then
                body = body:gsub(" %(%d+%.%d, %d+%.%d%)", "")
            end
            -- Two distinct points can read identically once coordinates are hidden.
            if block.sourcePreview then
                local first, second = body:match("^([^\n]+)\n([^\n]+)$")
                if first and first == second then
                    body = first
                    for _, point in ipairs(block.points) do point.line = 1 end
                end
            end
            if body ~= block.body or block.sources then offer(3) end
            block.sources = nil
            block.body = body
            if block.share then block.share = archive.ShareDirections(block.copyLabel or block.heading, body) end
            if body ~= "" then visible[#visible + 1] = block end
        end
    end
    page.blocks = visible
    return nextLevel
end
