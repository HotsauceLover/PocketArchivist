local _, archive = ...
local drops = {}
archive.Drops = drops

-- Decode only the selected item. The index holds one string per item, with
-- positive ordinary loot counts pooled across group sizes during packaging.
-- Never feed an inferred relationship back into quest objectives.
function drops.Attach(sources, db, kind)
    local item = sources.id
    local raw = archive.dropRows and archive.dropRows[item]
    if not raw or (db.Item.class and db.Item.class(item) == 12) then return end
    local group, known = nil, {}
    for _, candidate in ipairs(sources) do
        if candidate.kind.field == "npcDrops" then
            group = candidate
            for _, npc in ipairs(group.ids) do known[npc] = true end
            break
        end
    end

    local observations, added = {}, {}
    for id, found, opened, lootable, kills in raw:gmatch("(%d+),(%d+),(%d+),(%d+),(%d+)") do
        local npc = tonumber(id)
        if db.Npc.Exists(npc) then
            local sample, count = tonumber(opened), tonumber(found)
            observations[npc] = {
                rate = 100 * (tonumber(lootable) / tonumber(kills)) * (count / sample),
                sample = sample, count = count, few = sample < 10 or count == 1,
                extra = not known[npc],
            }
            if not known[npc] then added[#added+1] = npc end
        end
    end
    if not next(observations) then return end
    sources.reports = observations
    if #added == 0 then return end
    if group then
        -- QuestieDB owns the original array. Keep its order and all other methods.
        local combined = {}
        for i, npc in ipairs(group.ids) do combined[i] = npc end
        for _, npc in ipairs(added) do combined[#combined+1] = npc end
        group.ids = combined
    else
        group = {kind = kind, ids = added, reportsOnly = true}
        sources[#sources+1] = group
    end
    group.added = #added
    sources.count = sources.count + #added
end

function drops.Label(report)
    local chance = archive.Pins.RateText(report.rate)
    if chance:match("^%d") then chance = "~" .. chance end
    local text = "Forever " .. chance .. " · " .. report.sample .. " looted"
    if report.few then
        text = text .. (report.count == 1 and " · 1 drop" or " · Few reports")
    end
    return text
end
