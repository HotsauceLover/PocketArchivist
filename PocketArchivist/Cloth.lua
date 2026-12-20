local _, archive = ...
local cloth = {}
archive.Cloth = cloth
local materials = {[2589]=true,[2592]=true,[4306]=true,[4338]=true,[14047]=true}
local lastData, lastItem, lastReport

-- Read just the requested item's numeric rows. Never execute database text.
local function reports(db, item)
    if type(item) ~= "number" or not (db and db.Support and db.Support.Get) then return end
    local ok, module = pcall(db.Support.Get, "QuestieClassicItemDrops")
    local raw = ok and type(module)=="table" and module.wowheadData
    if type(raw)~="string" then return end
    -- Bound the cache to one item, including misses on repeated page turns.
    if raw == lastData and item == lastItem then return lastReport end
    lastData, lastItem, lastReport = raw, item, nil
    local _,start = raw:find("\n    ["..item.."] = {",1,true)
    if not start then return end
    local finish = raw:find("\n    },",start+1,true)
    if not finish or finish-start>65536 then return end
    local block = raw:sub(start+1,finish-1)
    if block:find("{",1,true) then return end
    local ids, rates = {}, {}
    for id, rate in block:gmatch("\n        %[(%d+)%] = ([%d.]+),") do
        local npc, value = tonumber(id), tonumber(rate)
        if npc > 0 and value and value > 0 and value <= 100 and not rates[npc] then
            ids[#ids+1] = npc
            rates[npc] = value
        end
    end
    lastReport = {ids=ids, rates=rates}
    return lastReport
end

function cloth.ReportedRate(db, item, npc)
    local report = reports(db, item)
    return report and report.rates[npc]
end

function cloth.Sources(sources,db)
    if not materials[sources.id] then return sources end
    local reported
    for _,group in ipairs(sources) do
        if group.kind.field=="npcDrops" and #group.ids>0 then
            if not group.reportsOnly then return sources,true end
            reported = {}
            for _,id in ipairs(group.ids) do reported[id] = true end
        end
    end
    local report=reports(db,sources.id)
    local ids=report and report.ids
    if not ids or #ids==0 then return sources,true end
    if reported then
        local remaining = {}
        for _,id in ipairs(ids) do
            if not reported[id] then remaining[#remaining+1] = id end
        end
        if #remaining == 0 then return sources,true end
        ids = remaining
    end
    local result={}
    for i,g in ipairs(sources) do result[i]=g end
    result[#result+1]={kind={entity="Npc",field="npcDrops"},ids=ids,classic=true}
    return result,true,true
end

-- Count distinct spawn positions in overlapping neighborhoods. Repeated
-- records and several NPCs at one coordinate should not inflate density.
function cloth.Areas(zone)
    local seen, bins, list = {},{},{}
    for _,s in ipairs(zone.sources) do
        if s.category==3 and s.map==zone.map then
            for _,p in ipairs(s.spawns) do
                local x,y=p[1],p[2]
                if x and y and x>0 and y>0 and x<100 and y<100 then
                    local key=math.floor(x*100)*10000+math.floor(y*100)
                    if not seen[key] then
                        seen[key]=true
                        local col,row=math.floor(x/2.5),math.floor(y/3.75)
                        for i=col,col+1 do
                            for j=row,row+1 do
                                local k=i*32+j
                                local b=bins[k]
                                if not b then
                                    b={key=k,n=0,x=0,y=0}
                                    bins[k],list[#list+1]=b,b
                                end
                                b.n=b.n+1
                                b.x,b.y=b.x+x,b.y+y
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(list,function(a,b)
        if a.n==b.n then return a.key<b.key end
        return a.n>b.n
    end)
    local areas={}
    for _,b in ipairs(list) do
        if b.n<4 then break end
        local x,y=b.x/b.n,b.y/b.n
        local distinct=true
        for _,a in ipairs(areas) do
            if ((x-a.x)*1.5)^2+(y-a.y)^2<8^2 then distinct=false break end
        end
        if distinct then
            areas[#areas+1]={x=x,y=y,radius=4,map=zone.map}
            if #areas==6 then break end
        end
    end
    if #areas>0 then return areas end
end
