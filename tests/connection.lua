local a={}
assert(loadfile("PocketArchivist/Archive.lua"))("PocketArchivist",a)
GetLibQuestieDB=nil
assert(not a.Connect())
GetLibQuestieDB=function() error("unsupported contract") end
assert(not a.Connect())
GetLibQuestieDB=function() return {Quest={}} end
assert(not a.Connect())
local db={}
for _,kind in ipairs({"Quest","Item","Npc","Object"}) do db[kind]={Exists=function() return true end} end
GetLibQuestieDB=function(version) assert(version==6) return db end
assert(a.Connect()==db)
GetLibQuestieDB=function() error("must reuse connection") end
assert(a.Connect()==db)
print("Missing, incompatible and cached database connections passed")
