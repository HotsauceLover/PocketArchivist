local _, archive = ...
local ledger = {}
archive.Ledger = ledger

local function valid(id, title, goal)
    return type(id) == "number" and id > 0 and id % 1 == 0
        and type(title) == "string" and title:find("%S") ~= nil
        and type(goal) == "number" and goal >= 1 and goal <= 99999 and goal % 1 == 0
end

function ledger.Save(id, title, goal)
    if not valid(id, title, goal) then return false end
    if type(PocketArchivistMaterials) ~= "table" then PocketArchivistMaterials = {} end
    PocketArchivistMaterials[id] = {title = title, goal = goal}
    return true
end

function ledger.Remove(id)
    if type(PocketArchivistMaterials) == "table" then PocketArchivistMaterials[id] = nil end
end

function ledger.Entries()
    local list = {}
    if type(PocketArchivistMaterials) == "table" then
        for id, entry in pairs(PocketArchivistMaterials) do
            if type(entry) == "table" and valid(id, entry.title, entry.goal) then
                list[#list + 1] = {id = id, title = entry.title, goal = entry.goal}
            end
        end
    end
    table.sort(list, function(a, b)
        if a.title == b.title then return a.id < b.id end
        return a.title < b.title
    end)
    return list
end

function ledger.Progress(entry)
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    if not count then return end
    local ok, bags = pcall(count, entry.id, false, false, false)
    if ok and type(bags) == "number" and bags >= 0 then
        return bags, math.max(0, entry.goal - bags)
    end
end

function ledger.Create(parent, panel, button, font, gold)
    local frame = CreateFrame("Frame", nil, parent.pages)
    frame:Hide()
    frame:SetAllPoints()
    frame:SetFrameLevel(parent:GetFrameLevel() + 50)
    frame:EnableMouse(true)
    frame:EnableMouseWheel(true)
    local box = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    box:SetSize(554, 374)
    box:SetPoint("CENTER")
    panel(box)
    local function label(text, x, y, width)
        local t = font(box, "GameFontNormal", gold)
        t:SetPoint("TOPLEFT", x, -y)
        t:SetWidth(width)
        t:SetMaxLines(1)
        t:SetText(text)
        return t
    end
    local function action(text, x, y, width, callback)
        local b = button(box, text, width)
        b:SetPoint("TOPLEFT", x, -y)
        b:SetScript("OnClick", callback)
        return b
    end
    local function close() frame:Hide() end
    local owner = archive.Guide and archive.Guide.CharacterName()
    label(owner and ("Ledger · " .. owner) or "The Tradesman's Ledger", 22, 20, 320)
    action("Close", 456, 15, 76, close)
    local hint = label("", 22, 49, 510)
    local name = label("", 22, 78, 253)
    local input = CreateFrame("EditBox", nil, box, "InputBoxTemplate")
    frame.input = input
    input:SetPoint("TOPLEFT", 287, -70)
    input:SetSize(65, 27)
    input:SetAutoFocus(false)
    input:SetNumeric(true)
    input:SetMaxLetters(5)
    input:SetScript("OnEscapePressed", close)
    local rows, list, page, editing = {}, {}, 1
    local recipe, refreshing
    local craftsLabel = label("Crafts", 223, 78, 58)
    local function showRecipe(enabled)
        craftsLabel:SetShown(enabled)
        name:SetWidth(enabled and 195 or 253)
        input:SetMaxLetters(enabled and 4 or 5)
        frame.save:SetText(enabled and "Apply" or "Save")
        frame.remove:SetText(enabled and "Cancel" or "Remove")
        frame.recipe:SetShown(not enabled)
    end
    frame.rows = rows
    local empty = label("No materials saved for this character.", 22, 152, 506)
    local number = label("", 232, 338, 95)
    number:SetJustifyH("CENTER")
    local function counts()
        for _, row in ipairs(rows) do
            if row.entry then
                local bags, need = ledger.Progress(row.entry)
                row.bags:SetText(bags or "—")
                row.need:SetText(need == 0 and "Ready" or need or "—")
                if need == 0 then row.need:SetTextColor(0.55, 0.90, 0.54)
                else row.need:SetTextColor(unpack(gold)) end
            end
        end
    end
    local function display(p)
        local pages = math.max(1, math.ceil(#list / #rows))
        page = math.min(pages, math.max(1, p))
        frame.prev:SetShown(pages > 1)
        frame.next:SetShown(pages > 1)
        number:SetShown(pages > 1)
        frame.prev:SetEnabled(page > 1)
        frame.next:SetEnabled(page < pages)
        number:SetText(page .. " / " .. pages)
        empty:SetShown(#list == 0)
        for i, row in ipairs(rows) do
            local e = list[(page - 1) * #rows + i]
            row.entry = e
            for _, widget in ipairs(row.widgets) do widget:SetShown(e ~= nil) end
            row.edit:SetShown(e ~= nil and not recipe)
            row.item:SetEnabled(not recipe)
            if e then
                row.item:SetText(e.title)
                row.goal:SetText(e.goal)
            end
        end
        counts()
    end
    local function edit(e)
        recipe = nil
        showRecipe(false)
        editing = e
        hint:SetText(e and "Enter the total quantity you want in your bags." or "Open an item and choose Ledger to add it. Click a saved item for sources.")
        name:SetText(e and e.title or "")
        input:SetShown(e ~= nil)
        frame.save:SetShown(e ~= nil)
        frame.remove:SetShown(e ~= nil and e.goal ~= nil)
        input:SetText(e and tostring(e.goal or "") or "")
        if e then input:SetFocus() input:HighlightText() else input:ClearFocus() end
    end
    local function previewCounts()
        if not recipe or refreshing then return end
        local plan, reason = archive.Recipes.Plan(recipe, tonumber(input:GetText()))
        list = plan or {}
        display(1)
        empty:Hide()
        frame.save:SetEnabled(plan ~= nil)
        hint:SetText(reason or "Required totals from Professions. Apply keeps any larger goals.")
    end
    function frame:Preview(saved)
        local selected, learned = saved, false
        if not selected then selected, learned = archive.Recipes.Selected() end
        if not selected then
            hint:SetText("Select a recipe in the Professions window, then click Recipe.")
            return
        end
        if learned then archive.Recipes.Remember(selected) end
        editing, recipe = nil, selected
        showRecipe(true)
        name:SetText(selected.name)
        input:Show()
        frame.save:Show()
        frame.remove:Show()
        refreshing = true
        input:SetText("1")
        refreshing = nil
        input:SetFocus()
        input:HighlightText()
        previewCounts()
    end
    frame.recipe = action("Recipe", 354, 15, 92, function() frame:Preview() end)
    input:SetScript("OnTextChanged", previewCounts)
    local function save()
        if recipe then
            local ok, reason = archive.Recipes.Apply(recipe, tonumber(input:GetText()))
            if not ok then hint:SetText(reason) return end
            frame:Open()
            hint:SetText("Goals saved. Larger goals were kept. Click a material for sources.")
            return
        end
        if not editing then return end
        if not ledger.Save(editing.id, editing.title, tonumber(input:GetText())) then
            hint:SetText("Choose a whole number from 1 to 99,999.")
            return
        end
        list = ledger.Entries()
        for i, e in ipairs(list) do
            if editing.id == e.id then display(math.ceil(i / #rows)) break end
        end
        edit(nil)
    end
    frame.save = action("Save", 362, 72, 75, save)
    input:SetScript("OnEnterPressed", save)
    frame.remove = action("Remove", 444, 72, 88, function()
        if recipe then frame:Open() return end
        ledger.Remove(editing.id)
        list = ledger.Entries()
        display(page)
        edit(nil)
    end)
    label("Material", 22, 113, 235)
    label("Bags", 274, 113, 54)
    label("Goal", 337, 113, 54)
    label("Need", 401, 113, 54)
    for i = 1, 6 do
        local row, y = {}, 139 + 31 * (i - 1)
        row.item = action("", 20, y, 239, function() archive.OpenEntry("Item", row.entry.id) end)
        row.bags = label("", 274, y + 5, 58)
        row.goal = label("", 337, y + 5, 58)
        row.need = label("", 401, y + 5, 58)
        row.edit = action("Edit", 467, y, 65, function() edit(row.entry) end)
        row.widgets = {row.item, row.bags, row.goal, row.need, row.edit}
        rows[i] = row
    end
    frame.prev = action("Prev", 22, 333, 90, function() display(page - 1) end)
    frame.next = action("Next", 442, 333, 90, function() display(page + 1) end)
    frame:SetScript("OnMouseWheel", function(_, delta)
        if delta < 0 and frame.next:IsEnabled() then display(page + 1)
        elseif delta > 0 and frame.prev:IsEnabled() then display(page - 1) end
    end)
    frame:SetScript("OnEvent", counts)
    frame:SetScript("OnShow", function(self) self:RegisterEvent("BAG_UPDATE_DELAYED") end)
    frame:SetScript("OnHide", function(self)
        self:UnregisterEvent("BAG_UPDATE_DELAYED")
        recipe = nil
        input:ClearFocus()
    end)
    function frame:Open(id, title)
        recipe = nil
        frame.save:SetEnabled(true)
        list = ledger.Entries()
        local selected = id and title and {id = id, title = title} or nil
        page = 1
        for i, e in ipairs(list) do
            if e.id == id then selected, page = e, math.ceil(i / #rows) break end
        end
        self:Show()
        display(page)
        edit(selected)
    end
    return frame
end
