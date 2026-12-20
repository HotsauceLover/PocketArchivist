local _, archive = ...
local roster, relations = {}, nil
local dirty, collapsedSignature = true, nil

local function readRoster()
    if not dirty then return roster end
    local db = archive.Connect()
    if not (db and C_QuestLog and C_QuestLog.GetNumQuestLogEntries) then return roster end
    dirty = false
    local count, total = C_QuestLog.GetNumQuestLogEntries()
    local entries, seen = {}, {}
    local collapsed = false
    local function add(id, title)
        if not id or id <= 0 or seen[id] then return end
        seen[id] = true
        entries[#entries + 1] = {id = id, title = title or db.Quest.name(id) or ("Quest #" .. id)}
    end
    for i = 1, count or 0 do
        local info = C_QuestLog.GetInfo(i)
        if info then
            if info.isHeader then
                collapsed = collapsed or info.isCollapsed
            elseif info.isHidden or info.isInternalOnly then
                if info.questID then seen[info.questID] = true end
            else
                add(info.questID, info.title)
            end
        end
    end
    if collapsed and total and #entries < total and C_QuestLog.IsOnQuest then
        for _, old in ipairs(roster) do
            if C_QuestLog.IsOnQuest(old.id) then add(old.id, old.title) end
        end
        -- Discover collapsed sections without changing the player's native log. Only
        -- revisit the catalogue when the visible roster or quest membership changes.
        if #entries < total then
            local key = {tostring(total)}
            for _, entry in ipairs(entries) do key[#key + 1] = tostring(entry.id) end
            local signature = table.concat(key, ",")
            if signature ~= collapsedSignature then
                collapsedSignature = signature
                for _, id in ipairs(db.Quest.GetAllIds()) do
                    if not seen[id] and C_QuestLog.IsOnQuest(id) then add(id) end
                    if #entries >= total then break end
                end
            end
        end
    else
        collapsedSignature = nil
    end
    if #entries == #roster then
        local same = true
        for i, entry in ipairs(entries) do
            if roster[i].id ~= entry.id or roster[i].title ~= entry.title then same = false break end
        end
        if same then return roster end
    end
    roster, relations = entries, nil
    return roster
end

archive.ActiveQuests = readRoster

function archive.QuestProgress(id)
    if not (C_QuestLog and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(id)) then return end
    if C_QuestLog.ReadyForTurnIn and C_QuestLog.ReadyForTurnIn(id) then return "Ready for turn-in" end
    local lines = {}
    for _, objective in ipairs(C_QuestLog.GetQuestObjectives(id) or {}) do
        local text = archive.Trim(objective.text)
        local needed, held = objective.numRequired, objective.numFulfilled
        if needed and held and needed > 1 and not text:find("%d+%s*/%s*%d+") then
            text = ("%s (%d/%d)"):format(text, held, needed)
        end
        if text ~= "" then
            lines[#lines + 1] = objective.finished and (text .. "  [Done]") or text
        end
    end
    return #lines > 0 and table.concat(lines, "\n") or "In your quest log"
end

-- Only index relationships for the character's current quests. Frozen until the
-- roster changes, this index also serves item and creature tooltips while the book is closed.
function archive.ActiveLinks(kind, id)
    local active = readRoster()
    if not relations then
        relations = {Item = {}, Npc = {}}
        local db = archive.Connect()
        if not db then relations = nil return {} end
        for _, quest in ipairs(active) do
            if db.Quest.Exists(quest.id) then
                local function link(group, target)
                    if not target or target <= 0 then return end
                    local matches = relations[group][target]
                    if not matches then matches = {} relations[group][target] = matches end
                    if matches[#matches] ~= quest then matches[#matches + 1] = quest end
                end
                local groups = db.Quest.objectives(quest.id) or {}
                for _, row in ipairs(groups[1] or {}) do link("Npc", row[1]) end
                for _, row in ipairs(groups[5] or {}) do
                    for _, npc in ipairs(row[1] or {}) do link("Npc", npc) end
                    link("Npc", row[2])
                end
                for _, row in ipairs(groups[3] or {}) do
                    local item = row[1]
                    link("Item", item)
                    for _, npc in ipairs(db.Item.npcDrops(item) or {}) do link("Npc", npc) end
                    for _, npc in ipairs(db.Item.vendors(item) or {}) do link("Npc", npc) end
                end
                for _, row in ipairs(groups[6] or {}) do link("Item", row[3]) end
                local start = db.Quest.startedBy(quest.id) or {}
                local finish = db.Quest.finishedBy(quest.id) or {}
                for _, npc in ipairs(start[1] or {}) do link("Npc", npc) end
                for _, npc in ipairs(finish[1] or {}) do link("Npc", npc) end
                for _, item in ipairs(start[3] or {}) do link("Item", item) end
            end
        end
    end
    return relations[kind][id] or {}
end

-- Store the objective behind each creature. Progress can change while the
-- roster stays the same, so only the database side lives across log updates.
local function creatureObjectives(db, questID)
    local groups = db.Quest.objectives(questID) or {}
    local rows = {}
    local function add(ids, entity, target, item)
        if ids and #ids > 0 then
            rows[#rows + 1] = {ids = ids, item = item, name = target and entity.name(target)}
        end
    end
    for _, row in ipairs(groups[1] or {}) do
        if row[3] ~= 5 then add({row[1]}, db.Npc, row[1]) end
    end
    for _, row in ipairs(groups[5] or {}) do
        if row[4] ~= 5 then add(row[1], db.Npc, row[2]) end
    end
    for _, row in ipairs(groups[3] or {}) do
        add(db.Item.npcDrops(row[1]), db.Item, row[1], row[1])
    end
    return rows
end

local function finished(row)
    return row.finished or (row.numRequired and row.numRequired > 0 and
        row.numFulfilled and row.numFulfilled >= row.numRequired)
end

-- Native log order can differ from database group order. After partial
-- completion only keep targets identifiable in an unfinished objective.
local function stillNeeded(objectives, name)
    local partial = false
    for _, row in ipairs(objectives) do
        if finished(row) then partial = true end
    end
    if not partial then return true end
    if not name or name == "" then return false end
    local match = false
    for _, row in ipairs(objectives) do
        local text = row.text or ""
        local start, stop = text:find(name, 1, true)
        if start and (start == 1 or not text:sub(start-1,start-1):match("%w"))
            and not text:sub(stop+1,stop+1):match("%w") then
            if finished(row) then return false end
            match = true
        end
    end
    return match
end

local targets, previous, overlaps = {}, {}, {}
local progressDirty = true

local function indexCreatures(pending)
    local byNpc, shared, byItem = {}, {}, {}
    for _, entry in ipairs(pending) do
        if entry.row.item then byItem[entry.row.item] = entry.row.ids end
        for _, npc in ipairs(entry.row.ids) do
            if npc > 0 then
                local matches = byNpc[npc] or {}
                if matches[#matches] ~= entry.quest then
                    matches[#matches+1] = entry.quest
                    if #matches == 2 then shared[#shared+1] = npc end
                end
                byNpc[npc] = matches
            end
        end
    end
    return {Npc=byNpc, Quest={}, Item={}, sources=byItem, shared=shared}
end

-- Keep the index for progress changes such as 6/20 to 7/20. Rebuild it
-- only when the set of unfinished objectives or quest identities changes.
local function refreshOverlaps(active)
    local db = archive.Connect()
    local pending = {}
    for _, quest in ipairs(active) do
        local id = quest.id
        if db.Quest.Exists(id) and not (C_QuestLog.ReadyForTurnIn and C_QuestLog.ReadyForTurnIn(id)) then
            targets[id] = targets[id] or creatureObjectives(db, id)
            local objectives = C_QuestLog.GetQuestObjectives(id) or {}
            for _, row in ipairs(targets[id]) do
                if stillNeeded(objectives, row.name) then
                    pending[#pending+1] = {quest=quest, row=row}
                end
            end
        end
    end
    local changed = #pending ~= #previous or not overlaps.Npc
    for i, entry in ipairs(pending) do
        if changed or entry.quest ~= previous[i].quest or entry.row ~= previous[i].row then
            changed = true
            break
        end
    end
    if changed then
        previous = pending
        overlaps = indexCreatures(pending)
    end
    progressDirty = false
end

local function relatedQuests(id, item)
    local found, rows = {}, {}
    for _, npc in ipairs(overlaps.shared) do
        local matches = overlaps.Npc[npc]
        local mine = false
        if item then
            -- Only an unfinished collection objective counts. A quest
            -- starter or another objective on the same quest isn't enough.
            mine = item[npc]
        else
            for _, quest in ipairs(matches) do
                if quest.id == id then mine = true break end
            end
        end
        if mine then
            for _, quest in ipairs(matches) do
                if quest.id ~= id then
                    local pair = found[quest.id]
                    if not pair then
                        pair = {id=quest.id, title=quest.title, creatures={}}
                        found[quest.id] = pair
                        rows[#rows+1] = pair
                    end
                    if #pair.creatures < 4 then pair.creatures[#pair.creatures+1] = npc end
                end
            end
        end
    end
    return rows
end

function archive.Overlaps(kind, id)
    if kind ~= "Npc" and kind ~= "Quest" and kind ~= "Item" then return end
    local active = readRoster()
    if #active < 2 then return end
    if kind == "Quest" and not C_QuestLog.IsOnQuest(id) then return end
    if progressDirty then refreshOverlaps(active) end
    if kind == "Npc" then
        local matches = overlaps.Npc[id]
        if matches and #matches > 1 then return matches end
        return
    end
    if kind == "Item" then
        local rows = overlaps.Item[id]
        if not rows then
            local sources = overlaps.sources[id]
            if not sources then return end
            local eligible = {}
            for _, npc in ipairs(sources) do eligible[npc] = true end
            rows = relatedQuests(nil, eligible)
            overlaps.Item[id] = rows
        end
        if #rows > 0 then return rows end
        return
    end
    local rows = overlaps.Quest[id] or relatedQuests(id)
    overlaps.Quest[id] = rows
    if #rows > 0 then return rows end
end

local events = CreateFrame("Frame")
events:RegisterEvent("QUEST_LOG_UPDATE")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("QUEST_ACCEPTED")
events:RegisterEvent("QUEST_REMOVED")
events:SetScript("OnEvent", function(_, event)
    dirty = true
    progressDirty = true
    if event ~= "QUEST_LOG_UPDATE" then
        targets, previous, overlaps = {}, {}, {}
        collapsedSignature = nil
    end
    if archive.QueueBookRefresh then archive.QueueBookRefresh() end
end)
