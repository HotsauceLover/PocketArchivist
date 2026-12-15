-- Small offline regression test. Only the active character and a few data rows are simulated.
local archive = {}
local event
function CreateFrame()
    return {RegisterEvent = function() end, SetScript = function(_, _, handler) event = handler end}
end
local db = {
    Quest = {
        Exists = function() return true end,
        name = function(id) return id == 1486 and "Deviate Hides" or "Deviate Eradication" end,
        objectives = function(id)
            if id == 1486 then return {[3] = {{6443}}} end
            return {{{5755}}}
        end,
        startedBy = function() return {} end,
        finishedBy = function() return {} end
    },
    Item = {npcDrops = function() return {5755, 5755} end, vendors = function() return {} end}
}
-- Supply the entity contract checked by Archive.Connect.
for _,kind in ipairs({"Quest","Item","Npc","Object"}) do
    db[kind]=db[kind] or {}
    db[kind].Exists=db[kind].Exists or function() return true end
end
function GetLibQuestieDB() return db end
local ids, held, ready = {1486, 1487}, 6, false
C_QuestLog = {
    GetNumQuestLogEntries = function() return #ids + 1, #ids end,
    GetInfo = function(i)
        if i == 1 then return {isHeader = true} end
        return {questID = ids[i - 1], title = db.Quest.name(ids[i - 1])}
    end,
    IsOnQuest = function(id) for _, active in ipairs(ids) do if active == id then return true end end end,
    ReadyForTurnIn = function() return ready end,
    GetQuestObjectives = function()
        return {{text = "Deviate Hide", numFulfilled = held, numRequired = 20}}
    end
}
assert(loadfile("PocketArchivist/Archive.lua"))("PocketArchivist", archive)
assert(loadfile("PocketArchivist/Journal.lua"))("PocketArchivist", archive)
assert(#archive.ActiveQuests() == 2)
assert(archive.QuestProgress(1486) == "Deviate Hide (6/20)")
assert(#archive.ActiveLinks("Npc", 5755) == 2)
assert(#archive.ActiveLinks("Item", 6443) == 1)
held = 13
event(nil, "QUEST_LOG_UPDATE")
assert(archive.QuestProgress(1486) == "Deviate Hide (13/20)")
ready = true
assert(archive.QuestProgress(1486) == "Ready for turn-in")
ids = {1487}
event(nil, "QUEST_REMOVED")
assert(not archive.QuestProgress(1486) and #archive.ActiveLinks("Npc", 5755) == 1)
assert(#archive.ActiveLinks("Item", 6443) == 0)
print("Journal progress and shared item/NPC objectives passed")
