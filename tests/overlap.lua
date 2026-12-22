-- Simulate log changes while the actual book stays open.
local sim = dofile("tests/support/client.lua")()
local a = sim.archive
local roster, ready, progress = {}, {}, {}
local groups = {
    [1486] = {[3]={{6443}}},
    [1487] = {{{5755}, {3636}}},
    [1200] = {[3]={{5881}}},
    [6561] = {[3]={{5881}}},
    [99] = {{{5755,nil,5}}},
    [100] = {[5]={{{5755,3636},5755}}},
}
local function empty() return {} end
local function name(id)
    if id==1200 or id==6561 then return "Blackfathom Villainy" end
    return "Quest "..id
end
local reads = 0
local db = {
    Quest={Exists=function(id) return groups[id]~=nil end, name=name,
        objectives=function(id) return groups[id] end,
        startedBy=function() return {{5755}} end, finishedBy=empty},
    Npc={name=function(id) return id==5755 and "Deviate Viper" or "Deviate Ravager" end},
    Item={name=function() return "Deviate Hide" end, vendors=function() return {5755} end,
        npcDrops=function(id)
            reads=reads+1
            if id==5881 then return {4832} end
            return {5755,3636,5755}
        end}
}
a.Connect=function() return db end
C_QuestLog={
    GetNumQuestLogEntries=function() return #roster,#roster end,
    GetInfo=function(i) return {questID=roster[i],title=name(roster[i])} end,
    IsOnQuest=function(id)
        for _,active in ipairs(roster) do if active==id then return true end end
        return false
    end,
    ReadyForTurnIn=function(id) return ready[id] end,
    GetQuestObjectives=function(id) return progress[id] or {} end,
}
assert(loadfile("PocketArchivist/Journal.lua"))("PocketArchivist",a)
local function change(ids,event)
    roster=ids
    for _,frame in ipairs(sim.frames) do
        if frame.events[event] then frame:fire("OnEvent",event) end
    end
    sim:advance(.3)
end
local function hint(id) return a.Overlaps("Npc",id) end
change({1486},"QUEST_LOG_UPDATE")
assert(not hint(5755))
change({1486,1487,99},"QUEST_ACCEPTED")
assert(#hint(5755)==2 and #hint(3636)==2 and not a.Overlaps("Quest",99))
assert(#a.Overlaps("Quest",1487)[1].creatures==2)
local pair=assert(a.Overlaps("Item",6443))
assert(#pair==2 and #pair[1].creatures==2 and not a.Overlaps("Item",5881))
local before=reads
progress[1487]={{text="Deviate Viper slain",finished=true},{text="Deviate Ravager slain"}}
change(roster,"QUEST_LOG_UPDATE")
assert(not hint(5755) and #hint(3636)==2 and reads==before)
assert(a.Overlaps("Item",6443)[1].creatures[1]==3636)
ready[1486]=true
change(roster,"QUEST_LOG_UPDATE")
assert(not hint(3636) and not a.Overlaps("Quest",1487))
assert(not a.Overlaps("Item",6443) and not a.Overlaps("Quest",1486))
change({1487},"QUEST_REMOVED")
assert(not hint(3636))
ready, progress={},{}
change({100,1486},"QUEST_ACCEPTED")
assert(#hint(5755)==2)

-- The desktop widget fixture uses a minimal page, while the real Book
-- determines whether the selected page needs refreshing.
local renderCount=0
function a.ReadEntry(kind,id)
    renderCount=renderCount+1
    local links=a.ActiveLinks(kind,id)
    return {title="Creature",meta=tostring(links[1] and links[1].id),blocks={},points={}}
end
change({1200},"QUEST_LOG_UPDATE")
sim:slash("/pa npc 4832")
sim:advance(.5)
local book=PocketArchivistBook
assert(book.meta:GetText()=="1200")
change({6561},"QUEST_LOG_UPDATE")
assert(book.meta:GetText()=="6561")
local rendered=renderCount
change({6561},"QUEST_LOG_UPDATE")
assert(rendered==renderCount)
change({1486,1487},"QUEST_ACCEPTED")
sim:slash("/pa npc 5755")
sim:advance(.4)
rendered=renderCount
ready[1486]=true
change(roster,"QUEST_LOG_UPDATE")
assert(renderCount>rendered)
-- Reproducible sampling with an independent oracle for direct objectives.
local seed=137
local function roll(limit)
    seed=seed*16807%2147483647
    return seed%limit+1
end
for round=1,80 do
    local ids,expected={},{}
    for j=1,12 do
        local id=10000+roll(8000)
        if not groups[id] then
            local npc=roll(7)
            groups[id]={{{npc}}}
            ids[#ids+1]=id
            ready[id]=roll(3)==1
            if not ready[id] then expected[npc]=(expected[npc] or 0)+1 end
        end
    end
    change(ids,"QUEST_ACCEPTED")
    for npc=1,7 do
        local count=expected[npc] or 0
        assert(#(hint(npc) or {})==(count>1 and count or 0))
    end
end
print("Quest changes, partial objectives, link refresh and 80 seeded logs passed")

-- Two large source lists with one shared creature. Count cache rebuilds
-- via result identity across ordinary counter updates.
local first, second = {}, {}
for npc=1,1000 do
    first[npc]=npc
    second[npc]=npc+999
end
groups[41]={[3]={{71}}}
groups[42]={[3]={{72}}}
db.Item.npcDrops=function(id) return id==71 and first or second end
change({41,42},"QUEST_ACCEPTED")
local rows=assert(a.Overlaps("Quest",41))
assert(#rows==1 and #rows[1].creatures==1 and rows[1].creatures[1]==1000)
for held=1,19 do
    progress[41]={{text="Hide",numFulfilled=held,numRequired=20}}
    change(roster,"QUEST_LOG_UPDATE")
    assert(a.Overlaps("Quest",41)==rows)
end
progress[41][1].numFulfilled=20
change(roster,"QUEST_LOG_UPDATE")
assert(not hint(1000))
print("2,000 source records, cached counter advances and final objective removal passed")
