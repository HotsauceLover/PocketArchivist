local sim=dofile("tests/support/client.lua")()
local a=sim.archive
local names={[4306]="Silk Cloth",[2840]="Copper Bar"}
function a.Connect() return {Item={name=function(id) return names[id] end}} end
local b=sim:open()
local bags,reads=7,0
C_Item={GetItemCount=function(id,bank)
    assert(id==4306 and not bank)
    reads=reads+1
    return bags
end}
sim:click(b.ledgerButton)
local d=b.ledger
assert(d.events.BAG_UPDATE_DELAYED)
d.input:SetText("20")
sim:click(d.save)
assert(d.rows[1].need:GetText()=="13")
bags=25
d:fire("OnEvent","BAG_UPDATE_DELAYED")
assert(d.rows[1].need:GetText()=="Ready" and d.rows[1].bags:GetText()=="25")
sim:click(d.rows[1].item)
sim:advance(.4)
assert(not d:IsShown() and not d.events.BAG_UPDATE_DELAYED and b.selected==4306)
local before=reads
sim:advance(10)
assert(reads==before)
-- Isolate character goals. Simulate a cloth recipe and an engineering recipe.
PocketArchivistMaterials=nil
local item
ProfessionsFrame={CraftingPage={SchematicForm={IsVisible=function() return true end,
    GetRecipeInfo=function() return {recipeID=item.recipeID,learned=true} end}}}
C_TradeSkillUI={GetRecipeSchematic=function(id) assert(id==item.recipeID) return item end}
for _,r in ipairs({{3839,"Bolt of Silk Cloth",4306,4},{3922,"Handful of Copper Bolts",2840,1}}) do
    item={recipeID=r[1],name=r[2],reagentSlotSchematics={{quantityRequired=r[4],reagents={{itemID=r[3]}}}}}
    local data,learned=a.Recipes.Selected()
    assert(learned and data==item)
    a.Recipes.Remember(data)
    assert(a.Recipes.Apply(data,5) and a.Recipes.Apply(data,5))
    assert(PocketArchivistMaterials[r[3]].goal==5*r[4])
    assert(a.Recipes.UsedIn(r[3])[1].recipeID==r[1])
end
assert(#a.Ledger.Entries()==2)
print("Ledger bag events, Ready state, idle reads, Tailoring and Engineering goals passed")
