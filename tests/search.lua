-- Compare the complete order, including ties, across both sides of the
-- small-result threshold and at uneven run lengths. Exercise both clocks.
local ids, names, levels = {}, {}, {}
local catalog = {
    Exists = function(id) return names[id] ~= nil end,
    GetAllIds = function() return ids end,
    name = function(id) return names[id] end,
    class = function() return 4 end,
    requiredLevel = function(id) return levels[id] end,
}
function GetLibQuestieDB() return {Item=catalog, Quest=catalog, Object=catalog, Npc=catalog} end
local a = {}
assert(loadfile("PocketArchivist/Archive.lua"))("PocketArchivist", a)
assert(a.Connect())
local function rank(id)
    local name = names[id]:lower()
    return name == "s" and 1 or (name:sub(1,1) == "s" and 2 or 3)
end
for _, n in ipairs({0,1,255,256,257,511,512,513,1000,4097,19046}) do
    local expected = {}
    ids = {}
    for id=1,n do
        ids[id] = n+1-id
        expected[id] = id
        names[id] = id % 23 == 0 and "s" or ((id % 3 == 0 and "Silk " or "Coarse ") .. (id % 71))
        levels[id] = id % 13
    end
    table.sort(expected, function(l, r)
        if rank(l) ~= rank(r) then return rank(l) < rank(r) end
        if levels[l] ~= levels[r] then return levels[l] > levels[r] end
        local a, b = names[l]:lower(), names[r]:lower()
        return a < b or (a == b and l < r)
    end)
    local ticks = 0
    if n % 2 == 1 then
        debugprofilestop = function() ticks = ticks+1 return ticks end
    else debugprofilestop = nil end
    local step = a.NewSearch("level:19 S", "Item")
    local result, calls = nil, 0
    repeat
        calls = calls+1
        assert(calls < 5000, n)
        result = step()
    until result
    assert(#result == n)
    if n > 256 then assert(calls > 1) end
    for j, id in ipairs(expected) do assert(result[j].id == id, n .. " / " .. j) end
end
local cancel = a.NewSearch("s", "Item")
assert(cancel() == nil)
local direct = a.NewSearch("#121", "Item")()
assert(#direct == 1 and direct[1].id == 121)
print("Broad searches match the reference order and a new lookup can supersede pending work")
