local _, archive = ...
local recipes = {}
archive.Recipes = recipes

local function positive(n)
    return type(n) == "number" and n > 0 and n <= 2147483647 and n % 1 == 0
end

-- Read a single visible selection. Never scan professions, open Blizzard UI,
-- or retain a recipe across sessions.
local function readSelection()
    local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    local form = page and page.SchematicForm
    if not form or not form:IsVisible() then return end
    local info = form:GetRecipeInfo()
    if not info or not positive(info.recipeID) then return end
    local level = form.GetCurrentRecipeLevel and form:GetCurrentRecipeLevel() or nil
    local data = C_TradeSkillUI.GetRecipeSchematic(info.recipeID, false, level)
    if not data or data.isRecraft or data.recipeID ~= info.recipeID then return end
    return data
end

function recipes.Selected()
    local ok, data = pcall(readSelection)
    if ok then return data end
end

-- A choice between ingredients belongs to the player. Never silently pick
-- one, or return a partial list if a required slot cannot be resolved.
function recipes.Plan(data, crafts)
    if not positive(crafts) or crafts > 9999 then return nil, "Enter 1 to 9,999 crafts." end
    local slots = data and data.reagentSlotSchematics
    if type(slots) ~= "table" then return nil, "No ingredients available." end
    local list, byID = {}, {}
    for _, slot in ipairs(slots) do
        if slot.required ~= false then
            local choices = slot.reagents
            local id = choices and choices[1] and choices[1].itemID
            if not positive(id) or #choices ~= 1 or not positive(slot.quantityRequired)
                or (slot.variableQuantities and next(slot.variableQuantities)) then
                return nil, "This recipe needs a choice or has variable ingredients."
            end
            local row = byID[id]
            if not row then
                local db = archive.Connect()
                local title = db and db.Item.name(id)
                if not title or title == "" then return nil, "An ingredient is missing from QuestieDB." end
                row = {id=id, title=title, goal=0}
                list[#list+1], byID[id] = row, row
            end
            row.goal = row.goal + slot.quantityRequired * crafts
            if row.goal > 99999 then return nil, "Choose fewer crafts. A goal can hold up to 99,999." end
        end
    end
    if #list == 0 then return nil, "No required materials for this recipe." end
    return list
end

function recipes.Apply(data, crafts)
    local plan, reason = recipes.Plan(data, crafts)
    if not plan then return false, reason end
    local existing = {}
    for _, e in ipairs(archive.Ledger.Entries()) do existing[e.id] = e.goal end
    for _, row in ipairs(plan) do
        if row.goal > (existing[row.id] or 0) then
            archive.Ledger.Save(row.id, row.title, row.goal)
        end
    end
    return true
end
