-- Synthetic data keeps the assertions stable as the dated file is refreshed.
local a = {}
local names = {[1]="Medicine Staff of the Tiger",[2]="An Heirloom",[3]="A blade",[4]="A stone",[4306]="Silk Cloth"}
local mobs = {[10]="Wolf",[11]="Crab",[12]="Boar",[13]="Owl",[14]="Bear",[15]="Dungeon boss"}
local known = {10,12,13}
local function empty() return {} end
local function absent() end
local function catalog(rows)
    return {
        Exists=function(id) return rows[id] ~= nil end, name=function(id) return rows[id] end,
        GetAllIds=function()
            local ids = {}
            for k in pairs(rows) do ids[#ids+1] = k end
            return ids
        end,
        zoneID=function(id) return id==15 and 718 or 1 end,
        spawns=function(id)
            if id==15 then return {[718]={{-1,-1}}} end
            if id==10 then return {[1]={{20,30}},[2]={{40,50}}} end
            return {[1]={{id,12}}}
        end,
    }
end
local i = catalog(names)
i.objectDrops=function(id) return id==1 and {10} or {} end
i.npcDrops=function(id) return id==1 and known or {} end
i.vendors, i.itemDrops, i.questRewards, i.relatedQuests = empty, empty, empty, empty
i.requiredLevel=function() return 14 end
i.startQuest=absent
i.class=function(id) return id==2 and 12 or 2 end
local db={Item=i,Npc=catalog(mobs),Object=catalog({[10]="Chest"}),Quest=catalog({})}
db.Support={Get=function(key)
    if key=="ZoneDB" then return {private={areaIdToUiMapId={[1]=101,[2]=102}}} end
    return {wowheadData=[[
return {
    [1] = {
        [10] = 85,
        [12] = 99,
    },
    [4306] = {
        [10] = 65,
        [11] = 15,
    },
}
]]}
end}
function GetLibQuestieDB() return db end
function CreateFromMixins() return {} end
C_Map={GetAreaInfo=function(id) return id==718 and "Dungeon" or "Field" end,
    GetBestMapForUnit=function() return 102 end,GetMapInfo=function(id) return {name="Map "..id} end}
for _,file in ipairs({"Archive","Drops","Cloth","Paths","Pins"}) do
    assert(loadfile("PocketArchivist/"..file..".lua"))("PocketArchivist",a)
end
a.Connect()
a.ActiveLinks=empty
a.dropDate="2026-12-20"
a.dropRows={
    [1]="10,10,40,45,50 11,2,2,2,2 14,1,50,50,50 15,3,20,20,20 999,3,4,4,4",
    [2]="10,9,10,10,10",
    [3]="15,3,20,20,20",
    [4]="999,4,4,4,4",
    [4306]="10,3,20,20,20",
}
local rows = a.dropRows
a.dropRows = nil
assert(not a.ReadEntry("Item",1).farmSources.reports)
a.dropRows = rows
assert(a.Drops.Label({rate=.01,sample=1100}):find("Forever <0.1%",1,true))
assert(a.Drops.Label({rate=99.99,sample=12000}):find("Forever >99.9%",1,true))
local page = a.ReadEntry("Item",1)
assert(page.blocks[1].body:find(a.dropDate,1,true))
local src = page.farmSources
assert(#known==3 and src.count==7 and #src[2].ids==6)
local text = a.SourceText(src,1,7,false,true,{})
assert(text:find("Chest") and text:find("Reported from") and text:find("Dungeon boss"))
assert(not text:find("999") and not text:find("%-1%.0"))
assert(not a.SourceText(src,1,1):find("Forever"))
assert(a.SourceText(src,2,2):find("Forever ~22.5% · 40 looted",1,true))
assert(not src.reports[10].extra and src.reports[11].extra)
assert(src.reports[11].few and src.reports[14].few and not src.reports[10].few)
assert(not a.ReadEntry("Item",2).farmSources.reports)
assert(a.ReadEntry("Item",4).farmSources.count==0)
local unmapped=a.ReadEntry("Item",3).farmSources
assert(unmapped.count==1 and a.SourceText(unmapped,1,1):find("15%%"))
local index=a.Pins.FarmIndex(unmapped)
index:Scan(40)
assert(#index.zones==0)
a.ApplyGuidance(page,1)
assert(#page.blocks==1 and page.blocks[1].body:find("Creature drops") and not page.blocks[1].body:find("Wolf"))
local helpful=a.ReadEntry("Item",1)
a.ApplyGuidance(helpful,2)
for _,b in ipairs(helpful.blocks) do assert(not b.body:find("20%.0, 30%.0")) end

local farm=a.Pins.FarmIndex(src)
farm:Scan(40)
farm.byRate=true
local sorted,all,has=a.Pins.FarmChoices(farm,3)
assert(has and #all==6 and #sorted==2 and sorted[1].current and sorted[1].map==102)
assert(sorted[2].rate==22.5 and sorted[2].report==src.reports[10])
for j,id in ipairs({10,11,14,12,13}) do assert(sorted[2].sources[j].creatureID==id) end
local list=sorted[2].sources
assert(farm:Describe(list[1]):find("Forever ~22.5%",1,true))
assert(farm:Describe(list[2]):find("Few reports"))
assert(farm:Describe(list[3]):find("1 drop"))
assert(farm:Describe(list[4]):find("Classic"))
assert(farm:Describe(list[5]):find("unknown"))
local objects=a.Pins.FarmChoices(farm,2)
assert(#objects==2)
for _,zone in ipairs(objects) do assert(not zone.sources[1].report) end
farm.byRate=false
assert(a.Pins.FarmChoices(farm,3)[2].sources[2].creatureID==12)
local cloth=a.Pins.FarmIndex(a.ReadEntry("Item",4306).farmSources)
cloth:Scan(40)
local merged=a.Pins.FarmChoices(cloth,3)
assert(#merged[2].sources==2 and merged[2].sources[2].creatureID==11)
assert(cloth:Describe(merged[2].sources[2]):find("Classic"))
print("Quest isolation, container collisions, unmapped loot, sampled sorting and cloth fallback passed")

local function search(query)
    local step = a.NewSearch(query,"Item")
    local result
    repeat result=step() until result
    return result
end
local alias=search("level:19 Medicine Staff of Power")
assert(#alias==1 and alias[1].id==1 and alias[1].title=="Medicine Staff")
assert(a.ReadEntry("Item",1,alias[1].title).title=="Medicine Staff")
assert(#search("Medicine Staff of the Beast")==1)
assert(#search("level:10 Medicine Staff of Power")==0)
assert(#search("Medicine Staff of Victory")==0)
names[5]="Medicine Staff of the Bear"
assert(#search("Medicine Staff of Power")==0)
names[6]="Medicine Staff of Power"
assert(search("Medicine Staff of Power")[1].id==6)
print("Base gear lookup, eligibility, ambiguous stems and exact names passed")
