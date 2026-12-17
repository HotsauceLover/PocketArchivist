local archive = {}
assert(loadfile("PocketArchivist/Ledger.lua"))("PocketArchivist", archive)
local l = archive.Ledger
assert(#l.Entries() == 0 and not PocketArchivistMaterials)
for _, n in ipairs({0, -1, 1.5, 100000, "20"}) do assert(not l.Save(4306, "Silk Cloth", n)) end
assert(not l.Save(0,"Unknown",20) and not l.Save(4306,"",20))
assert(l.Save(4306, "Silk Cloth", 20))
assert(l.Save(2770, "Copper Ore", 8))
assert(l.Save(4306, "Silk Cloth", 25))
local first = PocketArchivistMaterials
first.bad = true
local items = l.Entries()
assert(#items == 2 and items[1].id == 2770 and items[2].goal == 25)
local silk = items[2]
assert(l.Progress(silk) == nil)
C_Item = {GetItemCount = function(id, bank, charges, reagent)
    assert(id == 4306 and bank == false and charges == false and reagent == false)
    return 7
end}
local bags, need = l.Progress(silk)
assert(bags == 7 and need == 18)
C_Item.GetItemCount = function() error("unavailable") end
assert(l.Progress(silk) == nil)
C_Item = nil
GetItemCount = function() return 26 end
bags, need = l.Progress(silk)
assert(bags == 26 and need == 0)
PocketArchivistMaterials = nil
assert(#l.Entries() == 0 and l.Save(4306, "Silk Cloth", 1))
l.Remove(4306)
assert(#l.Entries() == 0)
PocketArchivistMaterials = first
assert(l.Entries()[2].goal == 25)
print("Ledger checks passed")
