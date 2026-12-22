local _, archive = ...
local recipes = {}
archive.Recipes = recipes

local function positive(n)
    return type(n) == "number" and n > 0 and n <= 2147483647 and n % 1 == 0
end

-- Read a single visible selection on request.
local function readSelection()
    local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    local form = page and page.SchematicForm
    if not form or not form:IsVisible() then return end
    local info = form:GetRecipeInfo()
    if not info or not positive(info.recipeID) then return end
    local level = form.GetCurrentRecipeLevel and form:GetCurrentRecipeLevel() or nil
    local data = C_TradeSkillUI.GetRecipeSchematic(info.recipeID, false, level)
    if not data or data.isRecraft or data.recipeID ~= info.recipeID then return end
    return data, info.learned == true
end

function recipes.Selected()
    local ok, data, learned = pcall(readSelection)
    if ok then return data, learned end
end

-- A choice between ingredients belongs to the player. Never silently pick
-- one, or return a partial list if a required slot cannot be resolved.
function recipes.Plan(data, crafts)
    if not positive(crafts) or crafts > 9999 then return nil, "Enter 1 to 9,999 crafts." end
    local slots = data and data.reagentSlotSchematics
    if type(slots) ~= "table" then return nil, "No ingredients available." end
    local list, byID = {}, {}
    for _, slot in ipairs(slots) do
        if type(slot) ~= "table" then return nil, "Ingredients are unavailable." end
        if slot.required ~= false then
            local choices = slot.reagents
            local id = type(choices) == "table" and type(choices[1]) == "table" and choices[1].itemID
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

-- Save only the fixed ingredients needed to reopen the preview.
function recipes.Remember(data)
    if not positive(data.recipeID) or type(data.name) ~= "string" or data.name == "" then return end
    local plan = recipes.Plan(data, 1)
    if not plan then return end
    local saved = {recipeID=data.recipeID, name=data.name, reagentSlotSchematics={}}
    if positive(data.outputItemID) and archive.Connect().Item.Exists(data.outputItemID) then
        saved.outputItemID = data.outputItemID
    end
    for _, row in ipairs(plan) do
        saved.reagentSlotSchematics[#saved.reagentSlotSchematics + 1] = {
            quantityRequired=row.goal, reagents={{itemID=row.id}},
        }
    end
    if type(PocketArchivistRecipes) ~= "table" then PocketArchivistRecipes = {} end
    PocketArchivistRecipes[saved.recipeID] = saved
end

function recipes.Saved(id)
    local data = type(PocketArchivistRecipes) == "table" and PocketArchivistRecipes[id]
    if type(data) == "table" and data.recipeID == id and type(data.name) == "string"
        and type(data.reagentSlotSchematics) == "table" then return data end
end

-- One craft, keyed by the finished item. Names come from the player's catalog.
-- These five simple dishes also work before the player learns Cooking.
local catch = {[6290]=6291, [4592]=6289, [4593]=6308, [5095]=6361, [8364]=8365}
function recipes.Materials(itemID)
    local matches = {}
    if type(PocketArchivistRecipes) == "table" then
        for id in pairs(PocketArchivistRecipes) do
            local data = recipes.Saved(id)
            if data and data.outputItemID == itemID then
                local plan = recipes.Plan(data, 1)
                if plan then matches[#matches+1] = {id=id, name=data.name, rows=plan} end
            end
        end
    end
    if #matches > 0 then
        table.sort(matches, function(a,b) return a.id < b.id end)
    elseif catch[itemID] then
        local id = catch[itemID]
        local db = archive.Connect()
        local name = db and db.Item.Exists(id) and db.Item.name(id)
        if name and name ~= "" then matches[1] = {rows={{id=id, title=name, goal=1}}} end
    end
    return matches
end

function recipes.UsedIn(itemID)
    local matches = {}
    if type(PocketArchivistRecipes) ~= "table" then return matches end
    for id in pairs(PocketArchivistRecipes) do
        local data = recipes.Saved(id)
        if data then
            for _, slot in ipairs(data.reagentSlotSchematics) do
                if type(slot) == "table" and type(slot.reagents) == "table"
                    and type(slot.reagents[1]) == "table" and slot.reagents[1].itemID == itemID then
                    matches[#matches + 1] = data
                    break
                end
            end
        end
    end
    table.sort(matches, function(a, b)
        if a.name == b.name then return a.recipeID < b.recipeID end
        return a.name < b.name
    end)
    return matches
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
