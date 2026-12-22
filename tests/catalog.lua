-- Real Archive search/entry logic with deliberately small fake QuestieDB tables.
local archive={}
local function nothing() end
local function list() return {} end
local function number(n) return function() return n end end
local function catalog(names)
    local ids={}
    for id in pairs(names) do ids[#ids+1]=id end
    return {
        Exists=function(id) return names[id]~=nil end,
        GetAllIds=function() return ids end,
        name=function(id) return names[id] end,
        zoneID=number(1), spawns=function() return {[1]={{12,34}}} end
    }
end
local names={[1]="Copper Ore",[2]="Copper Bar",[3]="Crate of Copper"}
for i=4,1000 do names[i]="Other material "..i end
local db={Item=catalog(names),Quest=catalog({[11]="A parcel"}),
          Npc=catalog({[21]="Scout",[22]="Merchant"}),Object=catalog({}),
          Support={Get=nothing}}
local i,q,n=db.Item,db.Quest,db.Npc
i.requiredLevel=number(0)
i.objectDrops=list
i.npcDrops=function() return {21} end
i.vendors=function() return {22} end
i.itemDrops=list
i.questRewards=list
i.startQuest=nothing
i.relatedQuests=function() return {11} end
q.questLevel=number(20)
q.zoneOrSort=number(1)
q.objectivesText=function() return {"Find a parcel."} end
q.objectives=list
q.startedBy=function() return {{21}} end
q.finishedBy=function() return {{22}} end
q.triggerEnd=nothing
q.extraObjectives=list
n.minLevel=number(20)
n.maxLevel=number(22)
n.subName=function() return "Merchant" end
n.questStarts=function() return {11} end
n.questEnds=list
function GetLibQuestieDB() return db end
assert(loadfile("PocketArchivist/Archive.lua"))("PocketArchivist",archive)
assert(archive.Connect()==db)
archive.ActiveLinks=list
local function search(text, kind)
    local step=archive.NewSearch(text,kind)
    for count=1,10 do
        local matches=step()
        if matches then return matches,count end
    end
    error("Catalog scan never finished")
end
local matches,ticks=search("  COPPER  ","Item")
assert(#matches==3 and ticks==5 and matches[1].id==2 and matches[3].id==3)
assert(search("copper ore","Item")[1].id==1)
assert(search("#1","Item")[1].id==1)
assert(#search("#9999","Item")==0 and #search("","Item")==0)
assert(search("scout","Npc")[1].id==21 and search("parcel","Quest")[1].id==11)
local item=archive.ReadEntry("Item",1)
assert(item.title=="Copper Ore" and item.farmSources.count==2)
assert(item.url:match("/forever/item=1$"))
assert(item.blocks[2].body:find("Sold by",1,true))
local npc=archive.ReadEntry("Npc",21)
assert(npc.title=="Scout" and npc.url:match("/forever/npc=21$"))
assert(npc.blocks[2].points[1].x==12)
local quest=archive.ReadEntry("Quest",11)
assert(quest.title=="A parcel" and quest.blocks[1].body=="Find a parcel.")
assert(quest.url:match("/forever/quest=11$"))
for _,kind in ipairs({"Item","Npc","Quest"}) do
    local missing=archive.ReadEntry(kind,9999,"Saved title")
    assert(missing.title=="Saved title" and missing.blocks[1].body:find("no field entry"))
end
print("1,000-record incremental search, ranking, typed IDs, entry details and unknown records passed")

names[1], names[2], names[3], names[4], names[5] =
    "Sturdy cloak", "Cloak of the watcher", "Cloak pattern", "Cloak of the hill", "Cloak of the river"
i.class = function(id) return ({[1]=4,[2]=4,[3]=9,[4]=4,[5]=4})[id] end
i.requiredLevel = function(id) return ({[1]=15,[2]=19,[3]=10,[4]=20})[id] end
local gear = search("LEVEL:19 cloak", "Item")
assert(#gear==2 and gear[1].id==2 and gear[2].id==1)
assert(#search("level:19", "Item")==2)
assert(#search("level:19 #4", "Item")==0 and search("level:20 #4", "Item")[1].id==4)
local invalid, _, message = archive.NewSearch("level:0 cloak","Item")
assert(not invalid and message)
assert(#search("cloak", "Item")==5)

local slots = {[1]="INVTYPE_FINGER",[2]="INVTYPE_FINGER",[4]="INVTYPE_ROBE"}
local nativeCalls = 0
C_Item = {GetItemInfoInstant=function(id)
    nativeCalls = nativeCalls + 1
    return id, nil, nil, slots[id]
end}
assert(#search("slot:ring", "Item")==2)
assert(#search("slot:rings level:19", "Item")==2)
assert(search("level:18 slot:ring sturdy", "Item")[1].id==1)
assert(#search("level:19 slot:chest", "Item")==0)
assert(search("level:20 slot:chest", "Item")[1].id==4)
assert(#search("slot:back", "Item")==0)
local calls = nativeCalls
assert(#search("level:19 cloak", "Item")==2 and nativeCalls==calls)
assert(not archive.NewSearch("slot:bogus", "Item"))
assert(not archive.NewSearch("slot:ring slot:feet", "Item"))
C_Item = nil
assert(not archive.NewSearch("slot:ring", "Item"))
assert(#search("cloak", "Item")==5)

assert(loadfile("PocketArchivist/Gear.lua"))("PocketArchivist",archive)
local leveled = {[4385]=0,[11288]=13,[5198]=17,[5201]=17,[1156]=17,[6324]=23}
for id, level in pairs(leveled) do names[id] = "Gear " .. id end
i.requiredLevel = function(id) return leveled[id] end
assert(#search("guide:pve","Item")==4 and #search("GUIDE:PVP","Item")==3)
for _, row in ipairs(search("guide:pvp","Item")) do assert(i.requiredLevel(row.id)<=19) end
assert(not archive.NewSearch("guide:unknown","Item"))
local shared = archive.ReadEntry("Item",5201)
local found = {}
for _, block in ipairs(shared.blocks) do found[block.heading] = block.body end
assert(found[archive.GearGuides.pve.title] and found[archive.GearGuides.pvp.title])
names[5201] = nil
assert(#search("guide:pve","Item")==3)

for _, id in ipairs({2933, 7001, 6324, 3748, 9454}) do names[id] = "Gear " .. id end
local hybrid = search("guide:hybrid", "Item")
assert(#hybrid == 5 and hybrid[1].id == 2933 and hybrid[5].id == 9454)
local hybridEntry = archive.ReadEntry("Item", 6324)
local guideBlocks = {}
for _, block in ipairs(hybridEntry.blocks) do guideBlocks[block.heading] = true end
assert(guideBlocks[archive.GearGuides.pve.title] and guideBlocks[archive.GearGuides.hybrid.title])

local function checkContext(id, query, selected, warning)
    local page = archive.ReadEntry("Item", id, nil, query)
    local headings, marks = {}, false
    for _, b in ipairs(page.blocks) do
        headings[b.heading] = true
        if b.marksWarning then marks = true end
    end
    for key, guide in pairs(archive.GearGuides) do
        assert((headings[guide.title] == true) == (key == selected), query .. " / " .. key)
    end
    assert(marks == warning)
end
names[5201] = "Gear 5201"
checkContext(5201, " GUIDE:PVE ", "pve", false)
checkContext(5201, "guide:pvp", "pvp", true)
checkContext(6324, "guide:pve", "pve", false)
checkContext(6324, "guide:hybrid", "hybrid", true)
print("Shared items use the selected gear guide and the appropriate bracket warning")

-- A method beyond the two-line preview must remain reachable in both the
-- quest and the item book, without modifying the provider's original arrays.
local veins = {}
for index=1,28 do veins[index]=index end
db.Object.name=function(id) return "Vein "..id end
i.objectDrops=function() return veins end
i.vendors=list
q.objectives=function() return {[3]={{1}}} end
local function section(page,heading)
    for _,block in ipairs(page.blocks) do
        if block.heading==heading then return block end
    end
    error("Missing "..heading)
end
for _,block in ipairs({section(archive.ReadQuest(11),names[1]),
                      section(archive.ReadEntry("Item",1),"Where to get it")}) do
    local sources=block.sources
    assert(sources.count==29 and block.body:find("Vein 1") and block.body:find("Scout"))
    assert(block.points[1].line==1 and block.points[2].line==2)
    assert(archive.SourceText(sources,2,2,true):find("Drops from Scout"))
    local full=archive.SourceText(sources,1,24,true).."\n"..archive.SourceText(sources,25,29,true)
    local row=0
    for line in full:gmatch("[^\n]+") do
        row=row+1
        assert(line==archive.SourceText(sources,row,row,true))
        if row~=2 then assert(tonumber(line:match("Vein (%d+)"))==(row==1 and 1 or row-1)) end
    end
    assert(row==29 and #veins==28 and veins[2]==2)
end

names[1], names[2]="Dwarven Heirloom","Heirloom Axe"
i.class=function(id) return id==1 and 12 or 2 end
i.requiredLevel=number(0)
i.objectDrops=function() return {31,32} end
i.npcDrops=list
db.Object.name=function() return names[1] end
C_Map={GetAreaInfo=function() return "The Hall of Thanes" end}
db.Object.spawns=function() return {[1]={{-1,-1}}} end
q.Exists=function() return true end
q.name=function() return "Important Heirlooms" end
local heir=archive.ReadEntry("Item",1)
assert(heir.title==names[1] and heir.meta:find("(Quest Item)",1,true))
assert(not archive.Summary(2,"Item"):find("Quest Item"))
assert(heir.farmSources.count==2 and section(heir,"Where to get it").body=="The Hall of Thanes")
for level=1,3 do
    local page=archive.ReadQuest(96403)
    local block=section(page,names[1])
    assert(block.tag=="(Quest Item)" and block.linkedHeading:find("|Hpa:Item:1|hDwarven Heirloom|h",1,true))
    assert(block.body=="The Hall of Thanes" and #block.points==2)
    assert(block.points[2].line==1 and not block.points[2].x)
    local nextLevel=archive.ApplyGuidance(page,level)
    assert(nextLevel==(level<3 and level+1 or nil))
    local note=section(page,"Field notes")
    assert(note.body:find(({"small treasures","near the end","Reliquary of Kings"})[level],1,true))
    if level<3 then assert(not note.share:find("vaults")) end
end
db.Object.spawns=function(id) return {[1]={{id,34}}} end
local page=archive.ReadQuest(96403)
local block=section(page,names[1])
assert(block.body:find("31.0") and block.body:find("32.0") and block.points[2].line==2)
archive.ApplyGuidance(page,2)
assert(block.body=="The Hall of Thanes" and block.points[2].line==1 and not block.share:find("32.0"))
print("Source alternatives, paging, duplicate lines, quest tags and graded collection hints passed")

-- Only checked IDs can add a profession. Never infer it from an English
-- name or let it change the number of selectable database sources.
assert(loadfile("PocketArchivist/Acquisition.lua"))("PocketArchivist",archive)
i.objectDrops,i.npcDrops,i.vendors,i.relatedQuests=list,list,list,list
i.class=function(id) return id==1467 and 12 or 7 end
for id, method in pairs({[2996]="Tailoring",[6291]="fishing",[6290]="Cooking",
        [2770]="Mining",[2840]="Smelted",[1251]="First Aid",[2318]="Skinning",
        [6370]="Alchemy",[4359]="Engineering",[2447]="Herbalism"}) do
    names[id]="Translated name"
    local entry=archive.ReadEntry("Item",id)
    local b=section(entry,"Where to get it")
    assert(b.body:find(method,1,true) and b.share:find(method,1,true))
    assert(entry.farmSources.count==0 and #b.points==0)
end
for id,name in pairs({[1467]="Spotted Sunfish",[4575]="Medicine Staff",[15926]="Spellbinder Orb",
        [17062]="Recipe: Mithril Head Trout",[99999]="Raw Brilliant Smallfish"}) do
    names[id]=name
    local b=section(archive.ReadEntry("Item",id),"Where to get it")
    assert(not b.share and b.body:find("yet to record"))
end
i.npcDrops=function() return {21} end
i.vendors=function() return {22} end
local mixed=archive.ReadEntry("Item",6291)
assert(mixed.farmSources.count==2 and section(mixed,"Recorded sources").body:find("fishing"))
assert(section(mixed,"Where to get it").body:find("Scout"))
archive.ApplyGuidance(mixed,1)
assert(section(mixed,"Source types").body:find("fishing") and mixed.blocks[1].body:find("Vendors"))

archive.ActiveLinks=function() return {{id=11,title="Direct"}} end
archive.Overlaps=function() return {{id=11,title="Direct",creatures={21}},{id=12,title="Other",creatures={21}}} end
for level=1,3 do
    local entry=archive.ReadEntry("Item",6291)
    archive.ApplyGuidance(entry,level)
    local text=""
    for _,b in ipairs(entry.blocks) do text=text..b.heading..b.body end
    local _,hits=text:gsub("pa:Quest:11|","")
    local _,creatureHits=text:gsub("pa:Npc:21|","")
    if level>1 then assert(creatureHits==2) end -- one example plus the drop source
    assert(hits==1 and (text:find("While you're here",1,true)~=nil)==(level>1))
    assert((text:find("pa:Quest:12|",1,true)~=nil)==(level>1))
end
print("Profession notes, mixed sources and graded shared item links passed")
archive.ActiveLinks=list
i.npcDrops,i.vendors=list,list
assert(loadfile("PocketArchivist/Recipes.lua"))("PocketArchivist",archive)
local heading="Materials needed · One craft"
for cooked,raw in pairs({[6290]=6291,[4592]=6289,[4593]=6308,[5095]=6361,[8364]=8365}) do
    names[cooked],names[raw]="Translated meal","Translated catch"
    local entry=archive.ReadEntry("Item",cooked)
    archive.ApplyGuidance(entry,2)
    local materials=section(entry,heading)
    assert(materials.body:find("1 × ",1,true) and materials.body:find("pa:Item:"..raw.."|hTranslated catch",1,true))
    assert(entry.farmSources.count==0)
    local function noPlan(e)
        for _,b in ipairs(e.blocks) do assert(b.heading~=heading) end
    end
    noPlan(archive.ReadEntry("Item",raw))
    local gentle=archive.ReadEntry("Item",cooked)
    archive.ApplyGuidance(gentle,1)
    noPlan(gentle)
end
archive.Recipes.Remember({recipeID=7751,outputItemID=6290,name="Different recipe",
    reagentSlotSchematics={{quantityRequired=2,reagents={{itemID=6291}}}}})
local page=archive.ReadEntry("Item",6290)
assert(section(page,heading).body:find("2 ×",1,true))
local n=0
for _,block in ipairs(page.blocks) do if block.heading==heading then n=n+1 end end
assert(n==1)
names[4575]="Medicine Staff of the Tiger"
i.class=function(id) return id==6290 and 0 or 2 end
assert(archive.ReadEntry("Item",4575).title=="Medicine Staff")
assert(archive.ItemTitle(5,"Sword of Power")=="Sword of Power")
C_Item={GetItemNameByID=function(id) return "Sword" end}
assert(archive.ItemTitle(5,"Sword of Power")=="Sword")
assert(archive.ItemTitle(6290,"Sword of Power")=="Sword of Power")
assert(archive.ItemTitle(6,"Blade of Power")=="Blade of Power")
C_Item.GetItemNameByID=function() error("unavailable") end
assert(archive.ItemTitle(5,"Sword of Power")=="Sword of Power")
print("Direct gear titles, all five meals, guidance and recipe precedence passed")
