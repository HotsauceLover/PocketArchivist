-- Synthetic data, not actual spawn records. Exercise large farming lists,
-- bounded incremental reads and map geometry without a WoW client.
function CreateFromMixins() return {} end
local archive = {}
local reads = 0
local coords = {}
for x=5,95,5 do
    for y=5,95,5 do coords[#coords+1]={x,y} end
end
coords[#coords+1]={-1,101}
coords[#coords+1]=coords[1]
local db = {
    Support={Get=function() return {private={areaIdToUiMapId={[1]=1426,[2]=1432}}} end},
    Npc={name=function(id) return "Creature "..id end,
         spawns=function() reads=reads+1 return {[1]=coords,[2]=coords} end},
    Object={name=function() return "Copper Vein" end}
}
archive.Connect=function() return db end
C_Map={GetMapInfo=function(id) return {name="Map "..id} end}
for _,file in ipairs({"Cloth","Paths","Pins"}) do
    assert(loadfile("PocketArchivist/"..file..".lua"))("PocketArchivist",archive)
end
local ids={}
for i=1,800 do ids[i]=i end
local index=archive.Pins.FarmIndex({{kind={field="npcDrops",entity="Npc"},ids=ids}})
local ticks=0
repeat
    local previous=reads
    index:Scan(24)
    assert(reads-previous<=24)
    ticks=ticks+1
    assert(ticks<=35,"Index did not complete")
until index.done
assert(reads==800 and #index.zones==2)
assert(#index.zones[1].sources==800 and #index.zones[2].sources==800)
local zone={map=1426,sources={{map=1426,node=true,spawns=coords,category=2}}}
local path=assert(archive.Paths.Build(zone))
assert(#path>=4 and #path<=177)
for i=1,10 do
    local again=assert(archive.Paths.Build(zone))
    assert(#again==#path)
    for j,p in ipairs(again) do
        assert(p[1]>0 and p[1]<100 and p[2]>0 and p[2]<100)
        assert(p[1]==path[j][1] and p[2]==path[j][2])
    end
end
zone.sources[1].category=3
-- Dense distinct points, not merely a sparse evenly spaced node grid.
local creatures={}
for x=10,80,10 do
    for dx=0,3 do
        creatures[#creatures+1]={x+dx/10,20+dx/10}
    end
end
zone.sources[1].spawns=creatures
local areas=assert(archive.Cloth.Areas(zone))
assert(#areas<=6)
print("800 creature sources across two maps; incremental scan, repeatable path and bounded areas passed")
-- A completed farm index must not revisit the database on later frames.
for i=1,100 do index:Scan(24) end
assert(reads==800 and #index.zones==2,"Completed index repeated database work")
print(("Scan budget: %d reads in %d batches, zero additional reads after completion"):format(reads,ticks))
