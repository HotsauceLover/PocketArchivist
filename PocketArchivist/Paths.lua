local _, archive = ...
local paths = {}
archive.Paths = paths

-- Only pair a material with its own gathering objects. A possible byproduct
-- or a container in objectDrops is insufficient evidence for a route.
local nodes = {
    -- Forever gathering objects, including the alternate Demonsage spawn.
    [248815]={566779}, [248821]={566786,657410}, [219514]={439810},
    [2770]={1731,2055,3763,103713,181248}, [2771]={1732,2054,3764,103711,181249},
    [2772]={1735,73939}, [3858]={2040,123310,150079,176645},
    [10620]={324,123848,150082,175404,176643,177388,180215},
    [2775]={1733,73940,105569}, [2776]={1734,73941,150080,181109},
    [7911]={2047,123309,150081,181108},
    [765]={1617,3725,657380}, [2447]={1618,3724,657382}, [2449]={1619,3726},
    [785]={1620,3727}, [2450]={1621,3729}, [2453]={1622,3730},
    [3355]={1623}, [3369]={1628}, [3356]={1624}, [3357]={2041},
    [3818]={2042}, [3820]={2045}, [3819]={2044}, [4625]={2866},
    [8831]={142140,180165}, [8836]={142141,176642}, [8838]={142142},
    [8839]={142143}, [8845]={142144}, [8846]={142145,176637},
    [13463]={176584}, [13464]={176583}, [13465]={176586},
    [13466]={176587,176641}, [13467]={176588}, [13468]={176589},
}
function paths.IsNode(item, object)
    for _, id in ipairs(nodes[item] or {}) do if object == id then return true end end
    return false
end

-- Fill missing direct herb links only in the farming index. Keep the
-- database's shared arrays intact and require matching localized names.
function paths.Sources(sources, db)
    if not nodes[sources.id] then return sources end
    local copy, found = {id=sources.id}, {}
    for i, group in ipairs(sources) do
        copy[i] = group
        if group.kind.field == "objectDrops" then
            for _, id in ipairs(group.ids) do found[id] = true end
        end
    end
    for _, id in ipairs(nodes[sources.id]) do
        if not found[id] and sources.name and db.Object.name(id) == sources.name then
            copy[#copy+1] = {kind={entity="Object", field="objectDrops"}, ids={id}}
        end
    end
    return copy
end

local function distance(a,b)
    return math.sqrt(((a[1]-b[1])*1.5)^2 + (a[2]-b[2])^2)
end
local function blend(a,b)
    return {a[1]*.75+b[1]*.25, a[2]*.75+b[2]*.25}
end
local function smooth(points, loop)
    local out = {}
    if not loop then out[1] = points[1] end
    for i=1,loop and #points or #points-1 do
        local a,b = points[i],points[i+1] or points[1]
        out[#out+1] = blend(a,b)
        out[#out+1] = blend(b,a)
    end
    if not loop then out[#out+1] = points[#points] end
    return out
end

function paths.Build(zone)
    -- Collapse duplicate records and nearby spawns into broad neighborhoods.
    local cells, list, seen = {}, {}, {}
    for _, s in ipairs(zone.sources) do
        if s.node and s.map == zone.map then
            for _, p in ipairs(s.spawns) do
                local x,y = p[1],p[2]
                if x and y and x>0 and x<100 and y>0 and y<100 then
                    local key = math.floor(x*100)*10000 + math.floor(y*100)
                    if not seen[key] then
                        seen[key] = true
                        local bin = math.floor(x/6)*20 + math.floor(y/9)
                        local c = cells[bin]
                        if not c then
                            c = {0,0,n=0,key=bin}
                            cells[bin],list[#list+1] = c,c
                        end
                        c.n = c.n+1
                        c[1],c[2] = c[1]+x,c[2]+y
                    end
                end
            end
        end
    end
    table.sort(list,function(a,b)
        if a.n == b.n then return a.key < b.key end
        return a.n > b.n
    end)
    local anchors = {}
    for _,c in ipairs(list) do
        c[1],c[2] = c[1]/c.n,c[2]/c.n
        local keep = true
        for _,a in ipairs(anchors) do if distance(a,c)<7 then keep=false break end end
        if keep then anchors[#anchors+1]=c end
        if #anchors>=32 then break end
    end
    -- Grow from dense groups. Minimize the extra distance of each insertion
    -- and never bridge large gaps just to force a circuit.
    local chosen, score = {}, 0
    for seed=1,math.min(#anchors,6) do
        local first = anchors[seed]
        local chain,used,total = {first},{[first]=true},first.n
        while #chain < 22 do
            local pick,slot,cost
            for _,a in ipairs(anchors) do
                if not used[a] then
                    for i=1,#chain+1 do
                        local l,r = chain[i-1],chain[i]
                        local u,v = l and distance(l,a) or 0,r and distance(r,a) or 0
                        local extra = u+v-(l and r and distance(l,r) or 0)
                        if math.max(u,v)<=21 and (not cost or extra<cost) then
                            pick,slot,cost=a,i,extra
                        end
                    end
                end
            end
            if not pick then break end
            table.insert(chain,slot,pick)
            used[pick],total=true,total+pick.n
        end
        if #chain>=4 and total>=8 and total>score then chosen,score=chain,total end
    end
    if #chosen==0 then return end
    -- Leave isolated short out-and-back turns to the gatherer.
    for i=#chosen-1,2,-1 do
        local a,b,c = chosen[i-1],chosen[i],chosen[i+1]
        local direct = distance(a,c)
        if #chosen>4 and direct<=21 and distance(a,b)+distance(b,c)>direct*1.65 then
            table.remove(chosen,i)
        end
    end
    local loop = distance(chosen[1],chosen[#chosen])<=20
    for i=1,3 do chosen=smooth(chosen,loop) end
    if loop then chosen[#chosen+1]=chosen[1] end
    return chosen
end

PocketArchivistPathMixin = CreateFromMixins(MapCanvasPinMixin or {})
local path = PocketArchivistPathMixin
function path:CheckMouseButtonPassthrough() end
function path:OnLoad()
    self:UseFrameLevelType("PIN_FRAME_LEVEL_WAYPOINT_LOCATION")
    self:SetIgnoreGlobalPinScale(true)
    self:EnableMouse(false)
    self.lines = {}
    self:SetSize(1,1)
end
function path:OnAcquired(points)
    self.points = points
    self:OnCanvasSizeChanged()
end
function path:OnCanvasSizeChanged()
    if not self.points then return end
    self:SetPosition(.5,.5)
    local canvas = self:GetMap():GetCanvas()
    local w,h = canvas:GetWidth()/100,canvas:GetHeight()/100
    for i=1,#self.points-1 do
        local line = self.lines[i]
        if not line then
            line = self:CreateLine(nil,"BACKGROUND")
            line:SetColorTexture(.53,.16,.78,.90)
            line:SetThickness(3)
            self.lines[i] = line
        end
        local a,b = self.points[i],self.points[i+1]
        line:SetStartPoint("CENTER",self,(a[1]-50)*w,(50-a[2])*h)
        line:SetEndPoint("CENTER",self,(b[1]-50)*w,(50-b[2])*h)
        line:Show()
    end
    for i=#self.points,#self.lines do self.lines[i]:Hide() end
end
