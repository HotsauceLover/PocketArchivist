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

local events = CreateFrame("Frame")
events:RegisterEvent("QUEST_LOG_UPDATE")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("QUEST_ACCEPTED")
events:RegisterEvent("QUEST_REMOVED")
events:SetScript("OnEvent", function(_, event)
    dirty = true
    if event ~= "QUEST_LOG_UPDATE" then collapsedSignature = nil end
    if archive.QueueBookRefresh then archive.QueueBookRefresh() end
end)
