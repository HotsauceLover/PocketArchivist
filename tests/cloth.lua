local a={}
assert(loadfile("PocketArchivist/Cloth.lua"))("PocketArchivist",a)
local c=a.Cloth
local sources={id=2589}
local db={Support={Get=function() error("missing") end}}
assert(c.Sources(sources,db)==sources)
db.Support.Get=function() return {wowheadData=[[
return {
    [2589] = {
        [40] = 45.7,
        [41] = 0,
    },
    [2592] = {
        [42] = 50,
    },
}
]]} end
local result,cloth,classic=c.Sources(sources,db)
assert(cloth and classic and #sources==0 and #result[1].ids==1 and result[1].ids[1]==40)
sources[1]={kind={field="npcDrops"},ids={11}}
assert(c.Sources(sources,db)==sources)
local points={{50,50},{50,50},{51,50},{50,51},{0,0},{92,93}}
local zone={map=1,sources={{map=1,category=3,spawns=points}}}
assert(not c.Areas(zone))
points[#points+1]={51,51}
assert(#c.Areas(zone)==1)
zone.sources[1].category=2
assert(not c.Areas(zone))
print("Cloth fallback, native priority and distinct creature clusters passed")

assert(c.ReportedRate(db,2589,40)==45.7)
assert(not c.ReportedRate(db,2589,41))
assert(not c.ReportedRate(db,2592,40))
assert(c.ReportedRate(db,2592,42)==50)
assert(not c.ReportedRate(db,999,42))
db.Support.Get=function() return {wowheadData=[[
return {
    [2592] = {
        [42] = 101,
        [43] = 1.2.3,
    },
}
]]} end
assert(not c.ReportedRate(db,2592,42) and not c.ReportedRate(db,2592,43))
assert(not c.ReportedRate({},2592,42))
