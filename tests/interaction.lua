local sim=dofile("tests/support/client.lua")()
local b=sim:open()
for _,f in ipairs({b.rows[1],b.titleHover}) do
    sim.compared=nil
    f:fire("OnEnter")
    assert(GameTooltip.owner==f and GameTooltip.visible and sim.compared==4306)
    f:fire("OnLeave")
    assert(not GameTooltip.visible)
end
local pins=sim.archive.Pins
function pins.FirstActive() end
function pins.MarkedOn() return false end
function pins.FarmRows(source) return {{map=source.map,x=source.x,y=source.y}} end
function pins.FarmPinned() return false end
function pins.FarmChoices(index) return index.zones,index.zones end
local index={zones={},calls=0}
function index:Describe(source) return source.detail end
for i=1,11 do index.zones[i]={map=i,label="Zone "..i,sources={{label="Source "..i}}} end
function index:Scan(limit)
    assert(limit<=40 and not self.done)
    self.calls=self.calls+1
    self.done=self.calls==3
end
b.farmIndex=index
b.farming:Show()
sim:click(b.farming)
local d=b.mapDialog
assert(d:GetScript("OnUpdate"))
sim:advance(.5)
assert(index.calls==3 and not d:GetScript("OnUpdate"))
local box=d.next.parent
local function scroll(delta,expected)
    assert(box:GetScript("OnMouseWheel") and d:GetScript("OnMouseWheel"))
    box:fire("OnMouseWheel",delta)
    d:fire("OnMouseWheel",delta)
    assert(d.number==expected and d.rows[1].data==index.zones[1+(expected-1)*5])
    assert(b.page==1 and b.selected==4306 and d:IsVisible())
end
scroll(1,1)
scroll(-1,2)
scroll(-1,3)
scroll(-1,3)
scroll(1,2)
local opened
function pins.HasPath() return false end
function pins.Open(parent,rows) assert(parent==b) opened=rows[1].map end
local z = index.zones[6]
z.path = false
z.sources[1].detail = "In the valley"
assert(not d.showFarm:IsShown() and not d.clear:IsShown())
sim:click(d.rows[1])
assert(d.zone==z and not d.bulk:IsShown() and d.showFarm:IsVisible())
assert(d.rows[1].area:GetText()=="In the valley")
assert(d.rows[1].pin:IsVisible() and not d.rows[1]:IsVisible() and d.rows[1].name:IsVisible())
sim:click(d.showFarm)
assert(opened==6)
sim:click(d.zones)
assert(d.number==2 and d.rows[1]:IsVisible() and d.rows[1].pin:IsVisible())
for i=2,7 do z.sources[i]={label="Spot "..i,detail="In the valley"} end
sim:click(d.rows[1])
assert(d.bulk:IsVisible() and d.bulk:GetText()=="Pin All")
for _,row in ipairs(d.rows) do assert(not row:IsVisible() and row.pin:IsVisible()) end
sim:click(d.next)
assert(d.number==2 and d.rows[2].pin:IsVisible() and not d.rows[3].pin:IsVisible())
sim:click(d.zones)
assert(d.number==2 and d.rows[3]:IsVisible() and d.rows[3].pin:IsVisible())
assert(not d.sortRates:IsShown())
sim.archive.Cloth={Areas=function(zone) return zone.map==6 and {{map=6}} end}
sim:click(d.filters[3])
assert(d.sortRates:IsVisible() and not d.sortRates:GetChecked())
sim:click(d.next)
sim:click(d.rows[1])
assert(d.zone==z and d.path:IsVisible() and d.path:GetText()=="Suggested Areas")
d.sortRates:SetChecked(true)
sim:click(d.sortRates)
assert(index.byRate and d.zone==z and d.number==1)
local source=z.sources[6]
source.map,source.x,source.y=6,35.4,42.3
sim:click(d.next)
sim:click(d.rows[1].copy)
assert(b.copy:IsVisible() and b.copy.edit:GetText():find("Spot 6 — Zone 6 (35.4, 42.3)",1,true))
assert(b.copy.edit.highlight and b.copy.edit.focus)
b.copy:Hide()
opened=nil
sim:click(d.rows[1].preview)
assert(opened==6)
b.viewingMap=true
b:Hide()
d:fire("OnHide")
b.viewingMap=nil
b:Show()
d:Display(d.number)
assert(d.zone==z and d.filter==3 and d.sortRates:GetChecked() and d.number==2)
assert(d.rows[1].data==source and d.rows[1].copy:IsVisible())
sim:click(d.zones)
assert(d.number==2 and not d.rows[1].copy:IsShown() and not d.rows[1].preview:IsShown())
sim:click(d.filters[1])
assert(not d.sortRates:IsShown())
d:Hide()
index.calls,index.done=0,false
sim:click(b.farming)
d:Hide()
assert(not d:GetScript("OnUpdate"))
sim:slash("/pa npc 1126")
sim:advance(.5)
sim.compared=nil
b.rows[1]:fire("OnEnter")
assert(not sim.compared and not b.titleHover:IsShown())
b.search:SetText("2589")
assert(b:GetScript("OnUpdate"))
b:Hide()
local steps,frames=sim.steps,#sim.frames
sim:advance(60)
assert(not b:GetScript("OnUpdate") and not b.pages:GetScript("OnUpdate"))
assert(steps==sim.steps and #sim.frames==frames and index.calls==1)
print("Item comparisons, NPC isolation, farming wheel bounds, cancelled scans and 60 simulated idle seconds passed")
