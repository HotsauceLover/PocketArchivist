local a = {}
for _, file in ipairs({"Ledger", "Recipes"}) do
    assert(loadfile("PocketArchivist/" .. file .. ".lua"))("PocketArchivist", a)
end
local names = {[4306]="Silk Cloth", [2840]="Copper Bar"}
function a.Connect() return {Item={name=function(id) return names[id] end, Exists=function(id) return id==4305 or names[id]~=nil end}} end
local r, l = a.Recipes, a.Ledger
assert(not r.Selected())
local function slot(id, count)
    return {required=true, quantityRequired=count, reagents={{itemID=id}}, variableQuantities={}}
end
local silk = {recipeID=3839, name="Bolt of Silk Cloth", reagentSlotSchematics={slot(4306,4),{required=false}}}
local visible = true
ProfessionsFrame = {CraftingPage={SchematicForm={
    IsVisible=function() return visible end,
    GetRecipeInfo=function() return {recipeID=3839} end
}}}
C_TradeSkillUI = {GetRecipeSchematic=function(id,recraft)
    assert(id==3839 and recraft==false)
    return silk
end}
assert(r.Selected()==silk)
visible=false
assert(not r.Selected())
visible=true
C_TradeSkillUI.GetRecipeSchematic=function() error("unavailable") end
assert(not r.Selected())
local plan = r.Plan(silk,10)
assert(#plan==1 and plan[1].goal==40 and plan[1].title=="Silk Cloth")
assert(not PocketArchivistMaterials)
GetItemCount=function() return 7 end
local bags, short=l.Progress(plan[1])
assert(bags==7 and short==33)
assert(r.Apply(silk,10) and r.Apply(silk,10))
assert(l.Entries()[1].goal==40)
assert(r.Apply(silk,1) and l.Entries()[1].goal==40)
assert(r.Apply(silk,12) and l.Entries()[1].goal==48)
local multi = {reagentSlotSchematics={slot(2840,2),slot(2840,3),slot(4306,2)}}
assert(r.Plan(multi,2)[1].goal==10)
for _, n in ipairs({0,-1,1.1,10000}) do assert(not r.Apply(multi,n)) end
assert(not r.Apply(multi,nil))
local slots=multi.reagentSlotSchematics
slots[3]=slot(11111,1)
assert(not r.Apply(multi,2))
slots[3]=slot(4306,2)
slots[3].reagents[2]={itemID=2840}
assert(not r.Apply(multi,2))
slots[3]=slot(4306,2)
slots[3].variableQuantities={1,2}
assert(not r.Apply(multi,2))
slots[3]=slot(4306,15)
assert(not r.Apply(multi,9999))
assert(#l.Entries()==1 and l.Entries()[1].goal==48)
print("Native recipe selection, previews, validation and repeat imports passed")
assert(#r.UsedIn(4306)==0 and not PocketArchivistRecipes)
r.Remember(silk)
r.Remember(silk)
local saved = PocketArchivistRecipes
local used = r.UsedIn(4306)
assert(#used==1 and used[1]==r.Saved(3839))
assert(r.Plan(used[1],10)[1].goal==40)
assert(#r.UsedIn(2840)==0 and not r.Saved(2840))
PocketArchivistRecipes = nil
assert(#r.UsedIn(4306)==0 and not r.Saved(3839))
PocketArchivistRecipes = saved
assert(#r.UsedIn(4306)==1)
assert(#r.Materials(4305)==0)
silk.outputItemID=4305
r.Remember(silk)
local ingredients=r.Materials(4305)
assert(#ingredients==1 and ingredients[1].rows[1].goal==4 and ingredients[1].rows[1].id==4306)
assert(#r.Materials(4306)==0)
r.Remember({outputItemID=4305, recipeID=2999,name="Other method",reagentSlotSchematics={slot(2840,3)}})
local methods=r.Materials(4305)
assert(#methods==2 and methods[1].id==2999 and methods[2].id==3839)
silk.outputItemID="4305"
r.Remember(silk)
assert(#r.Materials(4305)==1 and #r.UsedIn(4306)==1)
print("Saved output links, older records and alternate recipes passed")
