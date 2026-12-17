function CreateFromMixins() return {} end
local archive = {}
assert(loadfile("PocketArchivist/Paths.lua"))("PocketArchivist",archive)
local p = archive.Paths
assert(p.IsNode(2770,1731) and not p.IsNode(2770,1735))
assert(not p.IsNode(4306,1731))
local coords={{15,15},{24,15},{34,15},{44,15},{54,15},{64,15},{74,15},{84,15}}
local s={map=1,spawns=coords}
local z={map=1,sources={s}}
assert(not p.Build(z))
s.node=true
z.map=2
assert(not p.Build(z))
z.map=1
local a=p.Build(z)
assert(a and #a<=177)
coords[9]={1,97}
coords[10]={-1,-1}
coords[11]=coords[1]
local b=p.Build(z)
assert(#a==#b)
for i,q in ipairs(b) do assert(q[1]==a[i][1] and q[2]==15) end
s.spawns={{10,10},{11,11},{11,11},{12,12},{95,95}}
assert(not p.Build(z))
local herbs={id=13465,name="Mountain Silversage"}
local out=p.Sources(herbs,{Object={name=function(id) assert(id==176586) return herbs.name end}})
assert(#herbs==0 and #out==1 and out[1].ids[1]==176586)
print("Suggested path eligibility, bounds, gaps and direct herb links passed")
assert(p.IsNode(248815,566779) and not p.IsNode(10620,566779))
assert(p.IsNode(248821,566786) and p.IsNode(248821,657410))
assert(p.IsNode(219514,439810))
local moon={id=219514,name="Moonroot"}
local function lookup(name) return {Object={name=function(id) assert(id==439810) return name end}} end
assert(#p.Sources(moon,lookup("Other")) == 0)
assert(#p.Sources(moon,lookup("Moonroot")) == 1 and #moon == 0)
