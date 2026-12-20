-- Offline checks for the Forever area table and spoiler limits.
function CreateFromMixins() return {} end
local zones = {private = {
    areaIdToUiMapId = "return {\n [1] = 1426, -- Dun Morogh\n [2] = 999,\n [3] = 1432,\n}",
    areaIdToUiMapIdOverride = "return {\n [718] = 279,\n}",
}}
local archive = {Connect = function()
    return {Support = {Get = function(key) assert(key == "ZoneDB") return zones end}}
end}
C_Map = {GetMapInfo = function(id)
    if id ~= 999 then return {name = "Map " .. id} end
end}
assert(loadfile("PocketArchivist/Cloth.lua"))("PocketArchivist", archive)
assert(loadfile("PocketArchivist/Paths.lua"))("PocketArchivist", archive)
assert(loadfile("PocketArchivist/Pins.lua"))("PocketArchivist", archive)
local pins = archive.Pins
local book = {selected = 1, level = 1, blocks = {}, points = {
    {zone = 1, label = "Pick up", x = 45, y = 25},
    {zone = 1, label = "Turn in", x = 45, y = 25},
    {zone = 2, label = "Missing map", x = 45, y = 25},
    {zone = 718, label = "Legacy", x = 45, y = 25},
    {zone = 3, label = "Area only"},
    {zone = 3, label = "Invalid", x = -1, y = -1},
}}
assert(#pins.Choices(book) == 0)
book.level = 2
local rows = pins.Choices(book)
assert(#rows == 2 and not rows[1].x and rows[1].label == "Map 1426")
book.level = 3
rows = pins.Choices(book)
assert(#rows == 1 and rows[1].label == "Pick up / Turn in" and rows[1].map == 1426)
book.blocks[1] = {section = {}, points = {{zone = 3, x = 45, y = 25, label = "Source"}}}
rows = pins.Choices(book)
assert(#rows == 2 and rows[1].map == 1432)
book.blocks[1].section = nil
assert(#pins.Choices(book) == 1)
print("Zone resolution, guidance, source visibility and duplicate pins passed")

-- A concentration of nearby points must not crowd out a distant habitat.
local spawns = {{-1,-1}, {12,30}, {12,30}}
for i=1,20 do spawns[#spawns+1] = {12+i/100,30} end
spawns[#spawns+1] = {85,91}
local block = {section = {}, points = {
    {zone = 1, label = "Mob", x = 12, y = 30, spawns = spawns, line = 2},
    {zone = 1, label = "Merchant", x = 14, y = 35, line = 3},
}}
book.blocks, book.points = {block}, {}
rows = pins.Choices(book)
assert(#rows == 9 and #block.pinLines[2] == 8 and #block.pinLines[3] == 1)
assert(rows[1].x == 12 and rows[2].x == 85 and rows[2].compact and not rows[9].compact)
book.level = 2
assert(#pins.Choices(book) == 1 and not next(block.pinLines))
print("Grouped spawn samples, line assignment and guidance passed")

book.level = 3
local source = block.points[1]
source.habitat = "npcDrops:100"
source.spawns = {{12,30},{12,30},{13,30},{13,30},{85,91},{-1,-1}}
assert(#pins.Choices(book) == 4 and not block.pinLines[2].hasArea)
table.insert(source.spawns, {12,31})
assert(#pins.Choices(book) == 5)
local group = block.pinLines[2]
assert(group.hasArea and #group == 2 and group[1].radius and group[2].x == 85)
C_Map.GetBestMapForUnit = function() return 1432 end
assert(pins.PlayerArea({[1]={}, [3]={}}) == 3)
book.level = 2
assert(#pins.Choices(book) == 1 and not next(block.pinLines))
print("Cluster threshold, individual outliers, exact samples and current zone passed")

-- The same pooled map objects must accept either color without being recreated.
local settings = {level=2, voice="off"}
archive.Guide = {Settings=function() return settings end}
function CreateColor(...) return {...} end
local low, high, fill
local diamond = {gem={SetGradient=function(_,_,a,b) low,high=a,b end},
    SetScalingLimits=function() end, SetPosition=function() end}
local patch = {fill={SetColorTexture=function(_,...) fill={...} end}, OnCanvasSizeChanged=function() end}
local function paint()
    PocketArchivistMapPinMixin.OnAcquired(diamond, {x=30,y=10})
    PocketArchivistAreaMixin.OnAcquired(patch, {})
end
assert(pins.Color()=="amethyst")
paint()
assert(low[3]>low[1] and high[3]==1 and fill[3]>fill[2] and fill[4]==.32)
pins.SetColor("teal")
paint()
assert(settings.mapColor=="teal" and low[1]==0 and high[2]==1 and fill[2]==.79)
pins.SetColor("unknown")
assert(pins.Color()=="teal")
pins.SetColor("amethyst")
paint()
assert(fill[3]==.92 and settings.voice=="off" and settings.level==2)
print("Amethyst default, teal restoration and pooled marker colors passed")

-- Farming ignores non-farmable methods and visits more than the two preview zones.
local reads = 0
local farmDB = {
    Object = {name=function() return "Herb" end, spawns=function()
        reads = reads + 1
        return {[1]={{1,5}}, [2]={{5,7}}, [3]={{-1,-1},{24,30},{25,30},{26,30}}, [718]={{10,10}}}
    end},
    Npc = {name=function() return "Creature" end, spawns=function()
        reads = reads + 1
        return {[3]={{20,25}}}
    end}
}
archive.Connect = function() return farmDB end
local vendor = {kind={field="vendors",entity="Npc"},ids={1}}
local empty = pins.FarmIndex({vendor})
empty:Scan(10)
assert(empty.done and #empty.zones==0 and reads==0)
local index = pins.FarmIndex({vendor,
    {kind={field="objectDrops",entity="Object"},ids={2}},
    {kind={field="npcDrops",entity="Npc"},ids={3}}})
index:Scan(24,true)
assert(reads==1 and not index.done)
index:Scan(40)
local choices = index:Sort()
assert(index.done and reads==2 and #choices==2 and choices[1].current)
local sources = choices[1].sources
assert(#sources==2 and sources[1].label=="Herb" and sources[2].label=="Creature")
local areas = pins.FarmRows(sources[1])
assert(areas.hasArea and areas[1].map==1432 and areas[1].x==24)
local single = pins.FarmRows(sources[2])
assert(#single==1 and not single.hasArea and single[1].x==20)
C_Map.GetBestMapForUnit = function() return nil end
assert(index:Sort()[1].map==1426 and not choices[2].current)
print("Farming eligibility, incremental search, zone order, patches and isolated sources passed")

local objects, gathering = pins.FarmChoices(index, 2)
local creatures, drops = pins.FarmChoices(index, 3)
local _, all = pins.FarmChoices(index, 1)
assert(#objects==2 and #gathering==2 and #creatures==1 and #drops==1 and #all==3)
local calls, visible = 0, {}
local sample = pins.FarmRows
pins.FarmRows = function(source) calls=calls+1 return sample(source) end
MapCanvasDataProviderMixin = {}
PocketArchivistMapPinMixin.SetPosition = function() end
local provider
WorldMapFrame = {
    map=1426, IsShown=function() return true end,
    GetMapID=function(self) return self.map end,
    AddDataProvider=function(self,p)
        provider=p
        p.GetMap=function() return self end
    end,
    AcquirePin=function(self,_,row) assert(row.map==self.map) visible[row.key]=row end,
    RemoveAllPinsByTemplate=function() visible={} end
}
book.kind="Item"
pins.FarmToggle(book,all)
assert(calls==1 and next(visible) and pins.FarmPinned(book,all))
provider:RefreshAllData()
assert(calls==1)
WorldMapFrame.map=1432
provider:RefreshAllData()
assert(calls==3)
pins.FarmToggle(book,drops)
assert(pins.FarmPinned(book,gathering) and not pins.FarmPinned(book,all))
pins.FarmToggle(book,objects[1].sources)
assert(not pins.FarmPinned(book,gathering) and pins.FarmPinned(book,objects[2].sources))
pins.Clear()
assert(not pins.Any() and not next(visible))
print("Filtered scopes, current-map-only sampling, cache and bulk removal passed")

-- Look up rates only for the displayed item's own mapped creature IDs.
local reports = 0
farmDB.Support = {Get=function(key)
    assert(key=="QuestieClassicItemDrops")
    reports=reports+1
    return {wowheadData=[[
return {
    [321] = {
        [3] = 34.1344,
        [4] = 0.001,
        [5] = 99.999,
        [6] = 100,
        [7] = 25,
    },
}
]]}
end}
local farm = pins.FarmIndex({id=321,{kind={field="npcDrops",entity="Npc"},ids={3,4,5,6,8}}})
farm:Scan(40)
local z = pins.FarmChoices(farm,3)[1]
assert(z.hasCreatures and #z.sources==5 and reports==0)
for i,expected in ipairs({"34.1%","<0.1%",">99.9%","100%"}) do
    assert(farm:Describe(z.sources[i])==expected.." reported in Classic · 1 pin")
end
assert(farm:Describe(z.sources[5])=="Drop rate unknown · 1 pin")
local missing={sources={z.sources[5],gathering[1]}}
assert(farm:HasRates(z) and not farm:HasRates(missing))
assert(farm:Describe(z.sources[5],true)=="1 pin")
assert(farm:Describe(gathering[1],true)=="World object")
assert(farm:Describe(z.sources[5])=="Drop rate unknown · 1 pin")
assert(farm:Describe(gathering[1])=="World object")
local direct = pins.FarmIndex({npc=true,{kind={field="npcDrops",entity="Npc"},ids={3}}})
direct:Scan(40)
assert(direct:Describe(direct.zones[1].sources[1])=="Recorded creature spawns · 1 pin")
print("Lazy item and NPC matching, missing rates, rounding and NPC isolation passed")

-- A current zone with no rate outranks even a guaranteed Classic report.
-- Sorting must preserve both the default order and the original pin scope.
local original = z.sources
local function zone(map, ids)
    local sources = {}
    for i, id in ipairs(ids) do
        sources[i]={category=3,creatureID=id,label="Creature "..id,sourceKey="npc:"..id}
    end
    return {map=map,label="Zone "..map,sources=sources}
end
farm.zones = {zone(1,{8}),zone(2,{3,4}),zone(3,{8}),zone(4,{6,5,3}),zone(5,{3})}
C_Map.GetBestMapForUnit = function() return 3 end
farm.byRate=true
local ranked, scope = pins.FarmChoices(farm,3)
assert(#scope==8 and #ranked==5)
for i,id in ipairs({3,4,2,5,1}) do assert(ranked[i].map==id) end
assert(ranked[1].current and not ranked[1].rate and ranked[2].rate==100)
assert(ranked[3].rate==34.1344 and ranked[4].rate==ranked[3].rate)
assert(pins.FarmChoices(farm,1)[2].map==1)
farm.byRate=false
assert(pins.FarmChoices(farm,3)[2].map==1)
farm.zones={{map=3,label="Here",sources=original}}
farm.byRate=true
pins.FarmToggle(book,{original[1]})
local sorted = pins.FarmChoices(farm,3)[1]
assert(pins.FarmPinned(book,{sorted.sources[3]}))
pins.FarmToggle(book,{sorted.sources[3]})
assert(not pins.FarmPinned(book,{original[1]}))
for i,id in ipairs({6,5,3,4,8}) do assert(sorted.sources[i].creatureID==id) end
assert(original[1].creatureID==3 and sorted.sources[3]==original[1])
assert(not pins.FarmChoices(direct,3)[1].rate)
print("Current zone, highest creature rate, missing reports, ties and reversible sorting passed")

-- Exercise the real provider and close hook with a second entry already marked.
pins.Clear()
local map=WorldMapFrame
function map:HookScript(event,fn) assert(event=="OnHide" and not self.close) self.close=fn end
function map:IsShown() return self.open end
function OpenWorldMap(id) map.map=id map.open=true end
function InCombatLockdown() return false end
function archive.QueueBookRefresh() book.queued=true end
function book:Show() self.shown=true end
function book:Hide() self.shown=false end
book.selected=321
pins.FarmToggle(book,{original[1]})
local old = pins.FarmRows(original[1])[1]
local dialog={farm=true,number=2}
function dialog:IsShown() return true end
function dialog:Display(n) assert(n==2) self.returned=true end
book.mapDialog=dialog
book.selected=987
local temp={map=old.map,key=old.key,x=old.x,y=old.y}
local area={map=old.map,key="patch",x=12,y=20,radius=3}
pins.Open(book,{temp,area})
assert(visible.patch.preview and visible[old.key].preview and not temp.preview)
assert(not book.shown and book.viewingMap and not pins.MarkedOn(book,old.map))
map.open=false map.close()
assert(book.shown and dialog.returned and not next(visible))
book.selected=321
assert(pins.FarmPinned(book,{original[1]}))
pins.Open(book,{{map=old.map}})
assert(visible[old.key] and not visible[old.key].preview and not visible.patch)
book.mapDialog=nil
pins.Clear()
pins.Open(book,{area})
assert(not pins.Any() and visible.patch.preview)
map.open=false map.close()
assert(not pins.Any() and book.queued and not next(visible))
print("Temporary pins and areas clear on map close and retain other entries' markings")
