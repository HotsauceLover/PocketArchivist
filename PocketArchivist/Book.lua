local _, archive = ...
local book
local labels = {Quest = "Quests", Item = "Items", Npc = "NPCs"}
local ROWS, WIDTH, HEIGHT = 8, 784, 500
local SOURCE_PAGE_SIZE = 24
archive.SourcePageSize = SOURCE_PAGE_SIZE
local BOOK_ICON = "Interface\\Icons\\INV_Misc_Book_09"
local INK = {0.16, 0.10, 0.06}
local SEPIA = {0.33, 0.21, 0.12}
local GOLD = {1.00, 0.81, 0.44}

local function hideItemTooltip(owner)
    if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end

local function showItemTooltip(owner, id)
    if not id then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if GameTooltip.SetItemByID then
        GameTooltip:SetItemByID(id)
    else
        GameTooltip:SetHyperlink("item:" .. id)
    end
    GameTooltip:Show()
    if GameTooltip_ShowCompareItem then GameTooltip_ShowCompareItem(GameTooltip) end
end

local function font(parent, style, color)
    local text = parent:CreateFontString(nil, "OVERLAY", style)
    text:SetJustifyH("LEFT")
    text:SetJustifyV("TOP")
    text:SetTextColor(unpack(color))
    text:SetShadowOffset(0, 0)
    return text
end

local function button(parent, title, width)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetText(title)
    return b
end

local function paper(parent, left, width, shade)
    local page = CreateFrame("Frame", nil, parent)
    page:SetPoint("TOPLEFT", left, -44)
    page:SetSize(width, HEIGHT - 58)
    local base = page:CreateTexture(nil, "BACKGROUND")
    base:SetAllPoints()
    base:SetColorTexture(0.89 * shade, 0.77 * shade, 0.56 * shade, 1)
    local grain = page:CreateTexture(nil, "BORDER")
    grain:SetAllPoints()
    grain:SetAtlas("QuestBG-Parchment")
    grain:SetVertexColor(shade, shade, shade)
    return page
end

local function panel(frame)
    frame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 17,
        insets = {left = 4, right = 4, top = 4, bottom = 4},
    })
    frame:SetBackdropColor(0.35, 0.24, 0.16, 1)
    frame:SetBackdropBorderColor(0.80, 0.67, 0.47)
end

local function opaquePanel(frame)
    panel(frame)
    local backing = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    backing:SetPoint("TOPLEFT", 4, -4)
    backing:SetPoint("BOTTOMRIGHT", -4, 4)
    backing:SetColorTexture(0.19, 0.13, 0.085, 1)
end

local function showMarksWarning(parent)
    if not parent.marksWarning then
        local overlay = CreateFrame("Frame", nil, parent.pages)
        overlay:SetAllPoints()
        overlay:SetFrameLevel(parent:GetFrameLevel() + 38)
        overlay:EnableMouse(true)
        overlay:EnableMouseWheel(true)
        overlay:SetScript("OnMouseWheel", function() end)
        local box = CreateFrame("Frame", nil, overlay, "BackdropTemplate")
        box:SetSize(430, 180)
        box:SetPoint("CENTER")
        opaquePanel(box)
        local title = font(box, "GameFontNormalLarge", GOLD)
        title:SetPoint("TOPLEFT", 22, -18)
        title:SetText("Marks of Honor and experience")
        local body = font(box, "GameFontHighlight", GOLD)
        body:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -12)
        body:SetWidth(386)
        body:SetSpacing(3)
        body:SetText("Staying in your bracket? Turning in Marks of Honor can award character XP.\n\n"
            .. "Check the quest reward and your XP bar before you turn them in.")
        local done = button(box, "Done", 78)
        done:SetPoint("BOTTOMRIGHT", -18, 14)
        done:SetScript("OnClick", function() overlay:Hide() end)
        parent.marksWarning = overlay
    end
    parent.search:ClearFocus()
    parent.copy:Hide()
    parent.marksWarning:Show()
    archive.Banners.BracketWarning()
end

local function copyText(title, value, sourceBlock)
    local dialog = book.copy
    dialog.sourceBlock, dialog.sourceIndex = sourceBlock, 0
    dialog.listText = value
    dialog.picker:SetShown(sourceBlock ~= nil)
    dialog:SetHeight(sourceBlock and 138 or 112)
    if sourceBlock then
        dialog.picker.label:SetText("Shown text · Next for one source")
        dialog.picker.prev:Disable()
        dialog.picker.next:Enable()
    end
    dialog.label:SetText(title)
    dialog:Show()
    dialog.edit:SetText(value)
    dialog:SelectText()
end

local function createCopyDialog(parent)
    local dialog = CreateFrame("Frame", "PocketArchivistCopy", parent, "BackdropTemplate")
    dialog:SetSize(410, 112)
    dialog:SetPoint("CENTER")
    dialog:SetFrameStrata("DIALOG")
    dialog:SetFrameLevel(parent:GetFrameLevel() + 60)
    dialog:EnableMouse(true)
    opaquePanel(dialog)
    dialog.label = font(dialog, "GameFontNormal", GOLD)
    dialog.label:SetPoint("TOPLEFT", 18, -15)
    local edit = CreateFrame("EditBox", nil, dialog, "InputBoxTemplate")
    edit:SetPoint("TOPLEFT", 23, -36)
    edit:SetSize(365, 24)
    edit:SetAutoFocus(false)
    edit:SetScript("OnEscapePressed", function() dialog:Hide() end)
    edit:SetScript("OnEnterPressed", function() dialog:Hide() end)
    dialog.edit = edit
    local help = font(dialog, "GameFontHighlightSmall", {0.92, 0.86, 0.73})
    help:SetPoint("BOTTOMLEFT", 18, 22)
    local shortcut = IsMacClient and IsMacClient() and "Command+C" or "Ctrl+C"
    function dialog:SelectText()
        edit:SetFocus()
        edit:HighlightText()
        help:SetText("Press " .. shortcut .. " to copy.")
    end
    local picker = CreateFrame("Frame", nil, dialog)
    picker:SetSize(365, 22)
    picker:SetPoint("TOPLEFT", 20, -65)
    picker.prev, picker.next = button(picker, "Prev", 48), button(picker, "Next", 48)
    picker.prev:SetPoint("LEFT")
    picker.next:SetPoint("RIGHT")
    picker.label = font(picker, "GameFontHighlightSmall", GOLD)
    picker.label:SetPoint("CENTER")
    local function pick(index)
        local block = dialog.sourceBlock
        local sources = block.section.sources
        local first = block.sourcePage > 0 and (block.sourcePage - 1) * SOURCE_PAGE_SIZE + 1 or 1
        local last = math.min(sources.count, first + (block.sourcePage > 0 and SOURCE_PAGE_SIZE or 2) - 1)
        local number = first + index - 1
        dialog.sourceIndex = index
        local value = dialog.listText
        if index > 0 then
            value = archive.ShareDirections(sources.name, archive.SourceText(sources, number, number, true))
        end
        picker.label:SetText(index == 0 and "Shown text · Next for one source" or ("Source %d of %d"):format(number, sources.count))
        picker.prev:SetEnabled(index > 0)
        picker.next:SetEnabled(number < last)
        -- The selector covers the visible page. Point to the book only when more records exist.
        if number == last and last < sources.count then
            local action = block.sourcePage == 0 and block.more:GetText() or "Next in the book"
            dialog.label:SetText("For more, choose Done, then " .. action .. ".")
        else
            dialog.label:SetText("Copy directions")
        end
        edit:SetText(value)
        dialog:SelectText()
    end
    picker.prev:SetScript("OnClick", function() pick(dialog.sourceIndex - 1) end)
    picker.next:SetScript("OnClick", function() pick(dialog.sourceIndex + 1) end)
    dialog.picker = picker
    local done = button(dialog, "Done", 68)
    done:SetPoint("BOTTOMRIGHT", -14, 14)
    done:SetScript("OnClick", function() dialog:Hide() end)
    local selectText = button(dialog, "Select", 68)
    selectText:SetPoint("RIGHT", done, "LEFT", -6, 0)
    selectText:SetScript("OnClick", function()
        dialog:SelectText()
    end)
    dialog:SetScript("OnHide", function() edit:ClearFocus() end)
    dialog:Hide()
    return dialog
end

local function createShareDialog(parent)
    local dialog = CreateFrame("Frame", nil, parent)
    dialog:SetAllPoints()
    dialog:SetFrameLevel(parent:GetFrameLevel() + 40)
    dialog:EnableMouse(true)
    dialog:EnableMouseWheel(true)
    dialog:SetScript("OnMouseWheel", function() end)
    local box = CreateFrame("Frame", nil, dialog, "BackdropTemplate")
    box:SetSize(530, 372)
    box:SetPoint("CENTER")
    opaquePanel(box)
    local function text(style, x, y, width)
        local label = font(box, style, GOLD)
        label:SetPoint("TOPLEFT", x, -y)
        label:SetWidth(width)
        return label
    end
    local function action(label, x, y, width, fn)
        local b = button(box, label, width)
        b:SetPoint("TOPLEFT", x, -y)
        b:SetScript("OnClick", fn)
        return b
    end
    local title = text("GameFontNormalLarge", 20, 18, 490)
    title:SetMaxLines(1)
    local label = text("GameFontNormal", 90, 56, 350)
    label:SetJustifyH("CENTER")
    label:SetMaxLines(1)
    local preview = text("GameFontHighlight", 24, 89, 482)
    preview:SetTextColor(1, 1, 1)
    preview:SetMaxLines(6)
    local function selectPart(index)
        dialog.index = index
        local choice = dialog.choices[index]
        dialog.value = choice and choice.text or dialog.note
        local paging = choice ~= nil and #dialog.choices > 1
        local position = paging and (index .. "/" .. #dialog.choices .. "   ") or ""
        label:SetText(choice and (position .. choice.label) or "My note · private")
        preview:SetText(dialog.value:gsub("|", "||"))
        dialog.prev:SetShown(paging)
        dialog.next:SetShown(paging)
        dialog.prev:SetEnabled(index > 1)
        dialog.next:SetEnabled(index < #dialog.choices)
        dialog.noteButton:SetText(choice and "My note" or "Back")
        dialog.status:SetText("Review and edit in chat. Only you can send it.")
    end
    dialog.prev = action("Prev", 20, 50, 62, function() selectPart(dialog.index - 1) end)
    dialog.next = action("Next", 448, 50, 62, function() selectPart(dialog.index + 1) end)
    dialog.noteButton = action("My note", 20, 185, 94, function()
        if dialog.index == 0 then selectPart(dialog.previous) else
            dialog.previous = dialog.index
            selectPart(0)
        end
    end)
    dialog.copy = action("Copy", 120, 185, 70, function()
        local value = dialog.value
        dialog:Hide()
        copyText("Copy selected text", value)
    end)
    local recipient = CreateFrame("EditBox", nil, box, "InputBoxTemplate")
    recipient:SetSize(280, 24)
    recipient:SetPoint("TOPLEFT", 169, -259)
    recipient:SetAutoFocus(false)
    recipient:SetScript("OnEscapePressed", function() dialog:Hide() end)
    recipient:SetScript("OnEnterPressed", function() recipient:ClearFocus() end)
    dialog.recipient = recipient
    local target = text("GameFontHighlight", 24, 265, 140)
    target:SetText("Full player name")
    local channel = text("GameFontHighlight", 24, 265, 480)
    channel:SetMaxLines(1)
    dialog.status = text("GameFontHighlightSmall", 24, 298, 482)
    local function destination(kind, name)
        dialog.kind, dialog.channel = kind, name
        recipient:ClearFocus()
        recipient:SetShown(kind == "WHISPER")
        target:SetShown(kind == "WHISPER")
        channel:SetShown(kind ~= "WHISPER")
        channel:SetText("To   " .. (name or ""))
        for k, b in pairs(dialog.buttons) do b:SetEnabled(k ~= kind or k == "CHANNEL") end
        dialog.status:SetText("Review and edit in chat. Only you can send it.")
    end
    dialog.buttons = {}
    for i, item in ipairs({{"WHISPER","Whisper"},{"SAY","Say"},{"PARTY","Party"},{"RAID","Raid"},{"GUILD","Guild"},{"CHANNEL","Channel"}}) do
        local kind, name = unpack(item)
        dialog.buttons[kind] = action(name, 20+(i-1)*82, 222, 80, function()
            if kind == "CHANNEL" then
                local channels = GetChannelList and {GetChannelList()} or {}
                local list = {}
                for j=1,#channels,3 do
                    if not channels[j+2] then list[#list+1] = channels[j+1] end
                end
                if #list == 0 then dialog.status:SetText("No joined channels available.") return end
                local first = 1
                for j=1,#list do
                    if list[j] == dialog.channel and list[j+1] then first = j+1 break end
                end
                destination(kind, list[first])
                dialog.status:SetText("Click Channel to cycle through joined channels.")
            else
                destination(kind, name)
                if kind == "WHISPER" then recipient:SetFocus() end
            end
        end)
    end
    dialog.cancel = action("Cancel", 20, 329, 90, function() dialog:Hide() end)
    dialog.draft = action("Open in chat", 370, 329, 140, function()
        local to = dialog.kind == "WHISPER" and recipient:GetText() or dialog.channel
        local errorText = archive.Share.Draft(dialog.value, dialog.kind, to)
        if errorText then dialog.status:SetText(errorText) else dialog:Hide() end
    end)
    dialog:SetScript("OnHide", function()
        recipient:ClearFocus()
        recipient:SetText("")
        preview:SetText("")
        dialog.choices, dialog.note, dialog.value = nil, nil, nil
    end)
    function dialog:Open()
        self.choices = archive.Share.Choices(parent)
        local saved = archive.SavedPage(parent.kind, parent.selected)
        self.note = saved and saved.note
        self.noteButton:SetShown(self.note ~= nil)
        title:SetText("Share · " .. parent.entryTitle)
        self:Show()
        selectPart(1)
        destination("WHISPER", "Whisper")
    end
    dialog:Hide()
    return dialog
end

local followLink

local function clearTrail()
    book.trail = {}
    book.demoReturn = nil
    if book.demoHighlight then book.demoHighlight:Hide() end
    book.back:Hide()
end

local function detailBlock(n)
    local block = book.blocks[n]
    if block then return block end
    local parent = book.sheet
    block = CreateFrame("Frame", nil, parent)
    block:SetHyperlinksEnabled(true)
    block:SetScript("OnHyperlinkClick", function(_, target, _, mouseButton)
        if mouseButton == "LeftButton" then followLink(target) end
    end)
    block.heading = font(block, "GameFontNormal", SEPIA)
    block.body = font(block, "GameFontHighlight", INK)
    block.body:SetSpacing(2)
    block.copy = button(block, "Copy", 48)
    block.copy:SetPoint("TOPRIGHT", 0, 2)
    block.copy:SetScript("OnClick", function()
        copyText("Copy directions", block.shareText, block.section.sources and block)
    end)
    book.blocks[n] = block
    return block
end

local function labelPin(control)
    local rows = control.rows
    local count = #rows
    control.preview:SetText(rows.hasArea and "Show area" or "Open map")
    local action = archive.Pins.AllPinned(book, rows) and "Unpin" or "Pin"
    control:SetText(count > 1 and (action .. " " .. count) or action)
end

local function pinControl(block, index, rows)
    block.controls = block.controls or {}
    local control = block.controls[index]
    if not control then
        control = button(block, "", 72)
        control.preview = button(block, "", 86)
        control.preview:SetPoint("RIGHT", control, "LEFT", -4, 0)
        control.preview:SetScript("OnClick", function()
            book.search:ClearFocus()
            book.copy:Hide()
            archive.Pins.Open(book, control.rows)
        end)
        control:SetScript("OnClick", function(self)
            book.search:ClearFocus()
            book.copy:Hide()
            archive.Pins.Toggle(book, self.rows)
        end)
        control:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.rows[1].label, 1, .82, .35, 1, true)
            if self.rows.hasArea then
                GameTooltip:AddLine("Keep these areas and isolated pins on your map.", 1, 1, 1)
            elseif #self.rows > 1 then
                GameTooltip:AddLine("Recorded locations · Up to 8 per area", 1, 1, 1)
            end
            GameTooltip:AddLine("Use Farming on an item or NPC to browse recorded locations.", .7, .85, 1)
            GameTooltip:Show()
        end)
        control:SetScript("OnLeave", function(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        block.controls[index] = control
    end
    control.preview:Show()
    control.rows = rows
    labelPin(control)
    control:ClearAllPoints()
    control:Show()
    return control
end

-- Give each source its own wrapping text region so a long name cannot
-- misalign the controls on subsequent lines. Keep the full body for copying.
local function layoutBody(b, width, top)
    local text = b.body:GetText() or ""
    local split = next(b.pinLines) and text:find("\n", 1, true)
    b.body:SetShown(not split)
    for _, region in pairs(b.lines or {}) do region:Hide() end
    if not split then
        b.body:ClearAllPoints()
        b.body:SetPoint("TOPLEFT", 0, -top)
        b.body:SetWidth(width)
        return top + math.ceil(b.body:GetStringHeight())
    end
    b.lines = b.lines or {}
    local i = 0
    for line in (text .. "\n"):gmatch("(.-)\n") do
        i = i + 1
        local region = b.lines[i] or font(b, "GameFontHighlight", INK)
        b.lines[i] = region
        region:ClearAllPoints()
        region:SetPoint("TOPLEFT", 0, -top)
        region:SetSpacing(2)
        local rows = b.pinLines[i]
        region:SetWidth(width - (rows and 170 or 0))
        region:SetText(line)
        region:Show()
        if rows then pinControl(b, i, rows):SetPoint("TOPRIGHT", 0, -top) end
        top = top + math.max(rows and 22 or 14, math.ceil(region:GetStringHeight())) + 4
    end
    return top
end

local function layoutEntry()
    local titleHeight = math.ceil(book.title:GetStringHeight())
    book.titleHover:SetSize(math.max(1, math.min(book.sheet:GetWidth(), book.title:GetStringWidth())),
        math.max(1, titleHeight))
    local used = titleHeight + 6
    book.meta:ClearAllPoints()
    book.meta:SetPoint("TOPLEFT", 0, -used)
    used = used + math.ceil(book.meta:GetStringHeight()) + 19
    local width = book.sheet:GetWidth()
    for _, b in ipairs(book.blocks) do
        if not b:IsShown() then break end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", 0, -used)
        b:SetWidth(width)
        local headingWidth = width - (b.copy:IsShown() and 58 or 0)
        local warningShown = b.warningButton and b.warningButton:IsShown()
        if warningShown then headingWidth = headingWidth - b.warningButton:GetWidth() - 6 end
        if b.more and b.more:IsShown() then headingWidth = headingWidth - b.more:GetWidth() - 5 end
        for _, control in pairs(b.controls or {}) do control:Hide() control.preview:Hide() end
        local single = b.pinLines[1] and not (b.body:GetText() or ""):find("\n", 1, true)
        if single then
            pinControl(b, 1, b.pinLines[1]):SetPoint("TOPRIGHT", headingWidth - width, 2)
            headingWidth = headingWidth - 167
        end
        b.heading:SetWidth(headingWidth)
        b.heading:SetPoint("TOPLEFT")
        local headingHeight = math.ceil(b.heading:GetStringHeight())
        if b.section.tag then
            b.tag = b.tag or font(b, "GameFontHighlightSmall", SEPIA)
            b.tag:SetText(b.section.tag)
            b.tag:ClearAllPoints()
            local left = math.ceil(b.heading:GetStringWidth()) + 5
            if left + b.tag:GetStringWidth() <= headingWidth then
                b.tag:SetPoint("TOPLEFT", left, -1)
            else
                b.tag:SetPoint("TOPLEFT", 0, -headingHeight)
                headingHeight = headingHeight + math.ceil(b.tag:GetStringHeight())
            end
            b.tag:Show()
        elseif b.tag then
            b.tag:Hide()
        end
        local bodyTop = math.max((single or b.copy:IsShown() or warningShown) and 20 or 0, headingHeight) + 3
        if b.pager and b.pager:IsShown() then
            b.pager:SetPoint("TOPLEFT", 0, -bodyTop)
            bodyTop = bodyTop + b.pager:GetHeight() + 4
        end
        local height = layoutBody(b, width, bodyTop)
        b:SetHeight(height)
        used = used + height + 14
    end
    book.sheet:SetHeight(math.max(1, used))
end

local function createMapDialog(parent)
    local pins = archive.Pins
    local dialog = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    dialog:SetAllPoints()
    dialog:SetFrameLevel(parent:GetFrameLevel() + 35)
    dialog:EnableMouse(true)
    local box = CreateFrame("Frame", nil, dialog, "BackdropTemplate")
    box:SetSize(500, 352)
    box:SetPoint("CENTER")
    opaquePanel(box)

    dialog:EnableMouseWheel(true)
    -- Consume the wheel anywhere over the covered book, even at page bounds.
    dialog:SetScript("OnMouseWheel", function() end)
    box:EnableMouseWheel(true)
    box:SetScript("OnMouseWheel", function(_, delta)
        if delta < 0 and dialog.next:IsEnabled() then
            dialog:Display(dialog.number + 1)
        elseif delta > 0 and dialog.prev:IsEnabled() then
            dialog:Display(dialog.number - 1)
        end
    end)
    local title = font(box, "GameFontNormalLarge", GOLD)
    title:SetPoint("TOPLEFT", 20, -20)
    title:SetWidth(438)
    title:SetMaxLines(1)
    local hint = font(box, "GameFontHighlightSmall", GOLD)
    hint:SetPoint("TOPLEFT", 20, -48)
    hint:SetWidth(460)
    local credit = font(box, "GameFontHighlightSmall", GOLD)
    credit:SetPoint("BOTTOMLEFT", 20, 56)
    credit:SetWidth(620)
    credit:SetMaxLines(1)
    credit:Hide()
    local close = CreateFrame("Button", nil, box, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() dialog:Hide() end)
    dialog.rows = {}
    for i = 1, 5 do
        local row = button(box, "", 84)
        row:SetPoint("TOPRIGHT", -20, -83 - (i - 1) * 43)
        row.name = font(box, "GameFontHighlight", {1, 1, 1})
        row.name:SetPoint("TOPLEFT", 20, -78 - (i - 1) * 43)
        row.name:SetWidth(366)
        row.name:SetMaxLines(1)
        row.area = font(box, "GameFontHighlightSmall", GOLD)
        row.area:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)
        row.copy = button(box, "Copy", 56)
        row.copy:SetScript("OnClick", function()
            local s = row.data
            local text = ("%s · %s — %s (%.1f, %.1f)"):format(parent.entryTitle, s.label, dialog.zone.label, s.x, s.y)
            copyText("Copy source", text)
        end)
        row.preview = button(box, "Open map", 88)
        row.preview:SetScript("OnClick", function()
            parent.copy:Hide()
            pins.Open(parent, pins.FarmRows(row.data))
        end)
        row.pin = button(box, "", 100)
        row.preview:SetPoint("RIGHT", row.pin, "LEFT", -5, 0)
        row.copy:SetPoint("RIGHT", row.preview, "LEFT", -5, 0)
        row.pin:SetPoint("RIGHT", row, "LEFT", -6, 0)
        row.pin:SetScript("OnClick", function()
            pins.FarmToggle(parent, dialog.zone and {row.data} or row.data.sources)
            dialog:Display(dialog.number)
        end)
        row:SetScript("OnClick", function()
            if dialog.farm then
                if dialog.zone then return end
                dialog.zonePage, dialog.zone = dialog.number, row.data
                dialog.choices = row.data.sources
                dialog:Display(1)
            elseif row.data.zones then
                dialog.choices = row.data.zones
                dialog:Display(1)
            else
                pins.Open(parent, {{map = row.data.map}})
            end
        end)
        dialog.rows[i] = row
    end
    dialog.prev = button(box, "Prev", 52)
    dialog.prev:SetPoint("BOTTOMLEFT", 20, 20)
    dialog.prev:SetScript("OnClick", function() dialog:Display(dialog.number - 1) end)
    local count = font(box, "GameFontHighlightSmall", GOLD)
    count:SetPoint("LEFT", dialog.prev, "RIGHT", 7, 0)
    dialog.next = button(box, "Next", 52)
    dialog.next:SetPoint("BOTTOMLEFT", 136, 20)
    dialog.next:SetScript("OnClick", function() dialog:Display(dialog.number + 1) end)
    dialog.mapBack = button(box, "Continents", 110)
    dialog.mapBack:SetPoint("BOTTOMRIGHT", -20, 20)
    dialog.mapBack:SetScript("OnClick", function()
        dialog.choices = dialog.mapGroups
        dialog:Display(1)
    end)
    dialog.clear = button(box, "Clear map", 112)
    dialog.clear:SetPoint("BOTTOMRIGHT", -20, 20)
    dialog.clear:SetScript("OnClick", function()
        pins.Clear()
        dialog:Display(dialog.number)
    end)
    dialog.zones = button(box, "All zones", 98)
    dialog.zones:SetPoint("RIGHT", dialog.clear, "LEFT", -5, 0)
    dialog.zones:SetScript("OnClick", function()
        dialog.zone = nil
        dialog.choices = dialog.list
        dialog:Display(dialog.zonePage)
    end)
    dialog.filters = {}
    for i, label in ipairs({"All Sources", "Gathering", "Creatures"}) do
        local control = button(box, label, 112)
        control:SetPoint("TOPLEFT", 20 + (i-1)*117, -72)
        control:SetScript("OnClick", function() dialog:Filter(i) end)
        dialog.filters[i] = control
    end
    dialog.ledger = button(box, "Ledger", 98)
    dialog.ledger:SetPoint("TOPRIGHT", -38, -16)
    dialog.ledger:SetScript("OnClick", function()
        dialog:Hide()
        parent.openLedger()
    end)
    local sortRates = CreateFrame("CheckButton", nil, box, "UICheckButtonTemplate")
    dialog.sortRates = sortRates
    sortRates:SetSize(26, 26)
    sortRates:SetPoint("TOPLEFT", 376, -14)
    sortRates.Text:SetText("Sort by drop %")
    sortRates:SetHitRectInsets(0, -math.ceil(sortRates.Text:GetStringWidth()), 0, 0)
    sortRates:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Creature drop estimates", 1, .82, .35)
        GameTooltip:AddLine("Your zone stays first. Rates apply to a creature across zones. Each zone shows its first ranked creature.", 1,1,1,true)
        GameTooltip:AddLine("Forever first, then small samples, Classic estimates and unknowns. Each group sorts by rate.", 1,1,1,true)
        GameTooltip:AddLine("A single drop or fewer than 10 looted corpses counts as a small sample. Dungeon and raid rates can run high.", .82,.72,1,true)
        GameTooltip:Show()
    end)
    sortRates:SetScript("OnLeave", function() GameTooltip:Hide() end)
    sortRates:SetScript("OnClick", function(self)
        dialog.farm.byRate = self:GetChecked()
        dialog:Filter(3)
    end)
    dialog.path = button(box, "Suggested Path", 148)
    dialog.path:SetPoint("TOPLEFT", 371, -72)
    dialog.path:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if dialog.zone and dialog.zone.areas then
            GameTooltip:SetText("Suggested Areas", 1, .82, .35)
            GameTooltip:AddLine("Shaded areas show groups of creature locations recorded in QuestieDB for Forever.",1,1,1,true)
            if dialog.farm.classic and not dialog.farm.dropDate then
                GameTooltip:AddLine("QuestieDB lists these drops from Classic Wowhead reports. Drops may differ in Forever.",.82,.72,1,true)
            end
            GameTooltip:Show()
            return
        end
        GameTooltip:SetText("Suggested Path", 1, .82, .35)
        GameTooltip:AddLine("Pocket Archivist draws a path from recorded gathering locations in QuestieDB.", 1, 1, 1, true)
        GameTooltip:AddLine("Terrain and available resources may vary. One path at a time.", .82, .72, 1, true)
        GameTooltip:Show()
    end)
    dialog.path:SetScript("OnLeave", function() GameTooltip:Hide() end)
    dialog.path:SetScript("OnClick", function()
        pins.TogglePath(parent, dialog.zone)
        dialog:Display(dialog.number)
    end)
    dialog.showFarm = button(box, "View zone", 105)
    dialog.showFarm:SetPoint("TOPRIGHT", -20, -72)
    dialog.showFarm:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("View zone", 1, .82, .35)
        GameTooltip:AddLine("See your markings. If this zone has none for this entry, preview the sources on this page in gold.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    dialog.showFarm:SetScript("OnLeave", function() GameTooltip:Hide() end)
    dialog.showFarm:SetScript("OnClick", function()
        local first = pins.FirstActive(parent)
        if dialog.zone then
            -- A zone with explicit markings opens as selected. Otherwise
            -- preview only the on-screen sources, never a whole database.
            if not pins.MarkedOn(parent, dialog.zone.map) then
                local rows = {}
                for _, row in ipairs(dialog.rows) do
                    if row.data and row.data.x and row.data.y then
                        for _, mark in ipairs(pins.FarmRows(row.data)) do rows[#rows+1] = mark end
                    end
                end
                if #rows > 0 then return pins.Open(parent, rows) end
            end
            first = {map=dialog.zone.map}
        end
        if first then pins.Open(parent, {{map=first.map}}) end
    end)
    dialog.bulk = button(box, "", 148)
    dialog.bulk:SetPoint("RIGHT", dialog.zones, "LEFT", -5, 0)
    dialog.bulk:SetScript("OnClick", function()
        pins.FarmToggle(parent, dialog.zone and dialog.zone.sources or dialog.filtered)
        dialog:Display(dialog.number)
    end)
    function dialog:Filter(filter)
        self.filter, self.farm.filter = filter, filter
        self.list, self.filtered, self.hasRates, self.canCompare = pins.FarmChoices(self.farm, filter)
        local previous = self.zone
        local target = previous and previous.map
        self.zone, self.choices = nil, self.list
        for i, zone in ipairs(self.list) do
            if zone.map == target then
                self.zone, self.zonePage, self.choices = zone, math.ceil(i/5), zone.sources
                break
            end
        end
        -- A filter with no matches here must never widen Pin All to the world.
        if previous and not self.zone then
            self.zone = {map=target, label=previous.label, sources={}}
            self.zonePage, self.choices = 1, self.zone.sources
        end
        self:Display(1)
    end
    function dialog:Browse(index, points)
        self.farm, self.zone = nil, nil
        local function finish()
            local groups, byContinent, seen = {}, {}, {}
            local current = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
            local function add(id, label)
                if seen[id] then return end
                seen[id] = true
                local row = {map = id, label = label, current = id == current}
                if row.current then
                    table.insert(groups, 1, row)
                    return
                end
                local info = C_Map.GetMapInfo(id)
                local continent
                for _ = 1, 8 do
                    if not info or not info.parentMapID or info.parentMapID == 0 then break end
                    if info.mapType == 2 then continent = info.name break end
                    info = C_Map.GetMapInfo(info.parentMapID)
                end
                continent = continent or "Other zones"
                local group = byContinent[continent]
                if not group then
                    group = {label = continent, zones = {}}
                    byContinent[continent] = group
                    groups[#groups + 1] = group
                end
                group.zones[#group.zones + 1] = row
            end
            for _, zone in ipairs(index and index:Sort() or {}) do add(zone.map, zone.label) end
            for _, point in ipairs(points or {}) do add(point.map, point.area or point.label) end
            table.sort(groups, function(a, b)
                if a.current ~= b.current then return a.current == true end
                return a.label < b.label
            end)
            for _, group in ipairs(groups) do
                if group.zones then table.sort(group.zones, function(a, b) return a.label < b.label end) end
            end
            self.mapGroups, self.choices, self.loadingMap = groups, groups, nil
            local only = #groups == 1 and (groups[1].map and groups[1]
                or groups[1].zones and #groups[1].zones == 1 and groups[1].zones[1])
            self:Display(1)
            if only then pins.Open(parent, {{map = only.map}}) end
        end
        if not index or index.done then finish() return end
        self.loadingMap = true
        self.choices = {}
        self:Display(1)
        self:SetScript("OnUpdate", function()
            index:Scan(40)
            if index.done then self:SetScript("OnUpdate", nil) finish() end
        end)
    end
    function dialog:Farm(index)
        self.mapGroups, self.loadingMap = nil, nil
        self.filter = index.filter or 1
        self.filtered, self.list = {}, {}
        self.farm, self.zone, self.choices = index, nil, {}
        self:Display(1)
        local function scan()
            index:Scan(40)
            if index.done then
                self:SetScript("OnUpdate", nil)
                if index.cloth and not index.filter then
                    local zones = pins.FarmChoices(index,3)
                    if #zones>0 then self.filter=3 end
                end
                self:Filter(self.filter)
            end
        end
        self:SetScript("OnUpdate", scan)
        scan()
    end
    dialog:SetScript("OnHide", function(self)
        -- Parent visibility changes fire OnHide for its children too.
        if self.farm and self:IsShown() and parent.viewingMap then return end
        if self.farm then
            if parent.copy then parent.copy:Hide() end
            archive.QueueBookRefresh()
        end
        self:SetScript("OnUpdate", nil)
        self.farm, self.zone, self.choices = nil, nil, {}
        self.filtered, self.list = nil, nil
        self.mapGroups, self.loadingMap = nil, nil
        for _, row in ipairs(self.rows) do row.data = nil end
    end)
    function dialog:Display(number)
        self.number = number
        title:SetText(parent.entryTitle)
        hint:SetText(self.loadingMap and "Looking up zones…"
            or #self.choices == 0 and "No mapped locations recorded."
            or "Choose a continent or zone to open the map.")
        local farming = self.farm ~= nil
        hint:SetWidth(farming and 620 or 460)
        local date = farming and self.farm.dropDate
        local showCredit = date and self.filter ~= 2
        credit:SetShown(showCredit and true or false)
        if showCredit then
            credit:SetText("Forever Drop Tables contributors · " .. date .. " · Dungeon and raid estimates may run high.")
        end
        box:SetSize(farming and 660 or 500, showCredit and 416 or farming and 394 or 352)
        for i, control in ipairs(self.filters) do
            control:SetShown(farming and not self.farm.npc)
            control:SetEnabled(farming and self.farm.done and self.filter ~= i)
        end
        local zone = farming and self.zone
        local sortable = farming and self.farm.done and self.filter == 3 and not self.farm.npc
            and #self.filtered > 1
        sortRates:SetShown(sortable)
        sortRates:SetChecked(sortable and self.farm.byRate or false)
        title:SetWidth(sortable and 345 or 438)
        local areas = zone and (self.farm.npc or self.farm.cloth or self.filter == 3)
        if areas then
            if zone.areas == nil then zone.areas = archive.Cloth.Areas(zone) or false end
        elseif zone and zone.path == nil then
            zone.path = archive.Paths.Build(zone) or false
        end
        local drawn = zone and pins.HasPath(parent, zone)
        self.path:SetShown(drawn or (zone and (zone.path or zone.areas) and true) or false)
        self.path:SetText(areas and (drawn and "Hide Areas" or "Suggested Areas")
            or (drawn and "Hide Path" or "Suggested Path"))
        self.ledger:SetShown(farming and parent.kind == "Item")
        local canOpen = farming and (self.zone ~= nil or pins.FirstActive(parent) ~= nil)
        self.showFarm:SetShown(canOpen)
        self.showFarm:SetEnabled(canOpen)
        local bulk = farming and #self.choices > 1
        self.bulk:SetShown(bulk)
        if farming then
            self.bulk:SetEnabled(bulk)
            local scope = self.zone and self.zone.sources or self.filtered
            local verb = pins.FarmPinned(parent, scope) and "Unpin All" or "Pin All"
            self.bulk:SetText(self.zone and verb or verb .. " Zones")
        end
        local canClear = farming and pins.Any()
        self.clear:SetShown(canClear)
        self.clear:SetEnabled(canClear)
        self.zones:SetShown(self.zone ~= nil)
        if self.farm then
            title:SetText("Farming · " .. parent.entryTitle)
            local help = self.zone and (self.zone.label .. (bulk and " · Pin All includes every page." or ""))
                or (bulk and "Choose a zone. Pin All Zones uses the selected filter." or "Choose a zone to see its sources.")
            hint:SetText(self.farm.done and help or "Looking up farming locations…")
        end
        local shapesOnly = false
        if sortable and self.farm.byRate and not zone then
            hint:SetText(self.hasRates and "Your zone first. Each estimate belongs to one creature across all zones."
                or "No estimates for these creatures. You can still pin their locations.")
        elseif zone and zone.hasCreatures and not self.farm.npc then
            shapesOnly = not self.farm:HasRates(zone)
            hint:SetText(zone.label .. (shapesOnly and " · No drop estimates here. Locations are still available."
                or " · Rates are estimates. Gold previews clear when the map closes."))
        elseif farming and self.farm.done and self.filter == 1 and not self.farm.npc and not zone
            and self.canCompare then
            hint:SetText("Choose a zone or select Creatures to sort by estimated drop rate.")
        elseif farming and self.farm.done and self.farm.classic and not date and self.filter ~= 2 then
            hint:SetText((self.zone and self.zone.label or "Choose a zone") .. " · Classic drop reports. Drops may differ in Forever.")
        end
        if farming and self.farm.done and #self.choices == 0 then
            hint:SetText(self.zone and (self.zone.label .. " · No matches here. Try All zones.")
                or "No mapped sources match this filter. Choose another source type.")
        end
        local n = #self.choices
        local pages = math.ceil(n / 5)
        self.prev:SetShown(pages > 1)
        self.next:SetShown(pages > 1)
        self.prev:SetEnabled(number > 1)
        self.next:SetEnabled(number < pages)
        count:SetText(pages > 1 and (number .. " / " .. pages) or "")
        self.mapBack:SetShown(not farming and self.mapGroups ~= nil and self.choices ~= self.mapGroups)
        for i, row in ipairs(self.rows) do
            local data = self.choices[(number - 1) * 5 + i]
            row.data = data
            row:ClearAllPoints()
            row:SetPoint("TOPRIGHT", -20, -(farming and 125 or 83) - (i-1)*43)
            row.name:ClearAllPoints()
            row.name:SetPoint("TOPLEFT", 20, -(farming and 120 or 78) - (i-1)*43)
            row.pin:SetShown(farming and data ~= nil)
            local mapped = zone and data and data.x ~= nil and data.y ~= nil
            row.preview:SetShown(mapped or false)
            row.copy:SetShown(mapped or false)
            row.pin:SetWidth(zone and 66 or 100)
            row:SetShown(data ~= nil and not zone)
            row.pin:ClearAllPoints()
            if zone then row.pin:SetPoint("TOPRIGHT", -20, -125 - (i-1)*43)
            else row.pin:SetPoint("RIGHT", row, "LEFT", -6, 0) end
            row.name:SetShown(data ~= nil)
            row.area:SetWidth(zone and 390 or 400)
            row.area:SetMaxLines(1)
            row.area:SetShown(data ~= nil and (farming or data.current == true))
            if data then
                row.name:SetText(data.label)
                row:SetHeight(not farming and data.current and 33 or 22)
                row:SetText(data.zones and "Zones" or "Open map")
                if self.farm then
                    local marked = pins.FarmPinned(parent, self.zone and {data} or data.sources)
                    row.pin:SetText((marked and "Unpin" or "Pin") .. (self.zone and "" or " All"))
                    row:SetText("Sources")
                    if zone then
                        row.area:SetText(self.farm:Describe(data, shapesOnly))
                    else
                        local detail = (data.current and "Current zone · " or "") ..
                            #data.sources .. (#data.sources == 1 and " source" or " sources")
                        if data.report then
                            detail = detail .. " · " .. archive.Drops.Label(data.report)
                        elseif data.rate then
                            detail = detail .. " · " .. pins.RateText(data.rate) .. " (Classic)"
                        end
                        row.area:SetText(detail)
                    end
                elseif data.current then
                    row.area:SetText("Current zone")
                end
            end
        end
        self:Show()
    end
    dialog:Hide()
    return dialog
end

local function updateMap()
    local choices = archive.Pins.Choices(book)
    book.mapButton:SetShown((#choices > 0 or book.farmIndex and #book.farmIndex.zones > 0) and OpenWorldMap ~= nil)
    book.mapChoices = choices
    if book.mapDialog then book.mapDialog:Hide() end
end

local function displaySources(b, number)
    local section = b.section
    local sources = section.sources
    b.sourcePage = number
    b.points = section.points
    if number == 0 then
        b.more:SetText(("Show %d sources"):format(sources.count))
        b.body:SetText(section.body)
        b.shareText = section.share
    else
        b.more:SetText("Show fewer")
        local first = (number - 1) * SOURCE_PAGE_SIZE + 1
        local last = math.min(number * SOURCE_PAGE_SIZE, sources.count)
        b.points = {}
        local text = archive.SourceText(sources, first, last, false, true, b.points)
        b.body:SetText(text)
        b.shareText = archive.ShareDirections(section.heading, text)
        if sources.count > SOURCE_PAGE_SIZE then
            b.pager.range:SetText(("%d–%d of %d"):format(first, last, sources.count))
            b.pager.prev:SetEnabled(first > 1)
            b.pager.next:SetEnabled(last < sources.count)
        end
    end
    if b.pager then b.pager:SetShown(number > 0 and sources.count > SOURCE_PAGE_SIZE) end
end

local function changeSourcePage(b, number)
    archive.Banners.Turn()
    book.copy:Hide()
    displaySources(b, number)
    updateMap()
    layoutEntry()
end

local function addSourceControls(b, count)
    if not b.more then
        b.more = button(b, "", 117)
        b.more:SetPoint("RIGHT", b.copy, "LEFT", -5, 0)
        b.more:SetScript("OnClick", function()
            changeSourcePage(b, b.sourcePage == 0 and 1 or 0)
        end)
    end
    if count <= SOURCE_PAGE_SIZE or b.pager then return end

    local pager = CreateFrame("Frame", nil, b)
    pager:SetSize(212, 22)
    pager.prev = button(pager, "Prev", 48)
    pager.prev:SetPoint("LEFT")
    pager.prev:SetScript("OnClick", function() changeSourcePage(b, b.sourcePage - 1) end)
    pager.next = button(pager, "Next", 48)
    pager.next:SetPoint("RIGHT")
    pager.next:SetScript("OnClick", function() changeSourcePage(b, b.sourcePage + 1) end)
    pager.range = font(pager, "GameFontHighlightSmall", SEPIA)
    pager.range:SetPoint("CENTER")
    b.pager = pager
end

local function liveState(kind, id)
    local state = {}
    if kind == "Quest" then
        state[1] = archive.QuestProgress(id) or (C_QuestLog.IsQuestFlaggedCompleted(id) and "Completed") or ""
    else
        for _, quest in ipairs(archive.ActiveLinks(kind, id)) do
            state[#state+1] = quest.id .. "/" .. quest.title
        end
    end
    if archive.Overlaps then
        for _, match in ipairs(archive.Overlaps(kind, id) or {}) do
            local npcs = match.creatures and table.concat(match.creatures, ",") or ""
            state[#state+1] = "+" .. match.id .. "/" .. match.title .. "/" .. npcs
        end
    end
    return table.concat(state, "\n")
end

local function rememberSelection()
    if book.selected then archive.RememberPage(book.kind, book.selected, book.entryTitle) end
end

local function rememberLookup()
    if book:GetScript("OnUpdate") then book.rememberResult = true else rememberSelection() end
end

local function closeNotebook()
    if book.notebook and book.notebook:IsShown() then
        book.notebook:Hide()
        book.index:Show()
        book.notebookButton:SetText("Notebook")
    end
end

local function refreshNotebook()
    if book.notebook and book.notebook:IsShown() then book.notebook:Refresh() end
end

local function expandedPages()
    local expanded = {}
    for _, b in ipairs(book.blocks) do
        local sources = b.section and b.section.sources
        if sources then expanded[sources.id] = b.sourcePage end
    end
    return expanded
end

local function selectEntry(id, preserve, title, restore)
    hideItemTooltip(book.titleHover)
    if book.marksWarning then book.marksWarning:Hide() end
    book.titleHover:SetShown(book.kind == "Item" and id ~= nil)
    local expanded, scroll = {}, 0
    local level = archive.Guide.Level()
    local copying = preserve and book.copy:IsShown() and book.copy.sourceBlock
    local copyingID = copying and copying.section and copying.section.sources and copying.section.sources.id
    if preserve and book.selected == id then
        scroll = book.scroll:GetVerticalScroll()
        expanded = expandedPages()
        level = book.level or level
    elseif restore and id == restore.id then
        expanded, scroll = restore.expanded, restore.scroll
        level = restore.level or level
    elseif not book.gearActive then
        book.copy:Hide()
    end
    book.pages:SetScript("OnUpdate", nil)
    book.farmIndex = nil
    book.farming:Hide()
    book.mapButton:Hide()
    if book.mapDialog then book.mapDialog:Hide() end
    book.selected = id
    book.level = level
    book.reveal:Hide()
    for _, row in ipairs(book.rows) do row.mark:SetShown(id ~= nil and row.questID == id) end
    for _, b in ipairs(book.blocks) do
        b:Hide()
        b.section = nil
    end
    book.link:SetShown(id ~= nil)
    book.link:SetEnabled(id ~= nil)
    book.bookmark:SetShown(id ~= nil)
    book.noteButton:SetShown(id ~= nil)
    book.shareButton:SetShown(id ~= nil)
    if not id then
        book.title:SetText("")
        book.meta:SetText("")
        book.sheet:SetHeight(1)
        book.scroll:SetVerticalScroll(0)
        book.url, book.state, book.entryTitle = nil, nil, nil
        return
    end
    local page = archive.ReadEntry(book.kind, id, title or (preserve and book.entryTitle), book.query)
    if page.farmSources and OpenWorldMap then
        local index = archive.Pins.FarmIndex(page.farmSources)
        book.farmIndex = index
        local function probe()
            index:Scan(24, true)
            if #index.zones > 0 or index.done then
                book.pages:SetScript("OnUpdate", nil)
                book.farming:SetShown(#index.zones > 0)
                if #index.zones > 0 then book.mapButton:Show() end
            end
        end
        book.pages:SetScript("OnUpdate", probe)
        probe()
    end
    book.nextLevel = archive.ApplyGuidance(page, level)
    if book.nextLevel then
        book.reveal:SetText(level == 1 and "I'm stuck" or "More detail")
        book.reveal:Show()
    end
    book.points = page.points
    book.entryTitle = page.title
    local saved = archive.SavedPage(book.kind, id)
    local note = saved and saved.note
    book.bookmark:SetText(saved and saved.bookmarked and "Unbookmark" or "Bookmark")
    book.noteButton:SetText(note and "Edit note" or "Add note")
    if note then
        table.insert(page.blocks, 1, {heading = "My note", body = note:gsub("|", "||")})
    end
    book.url, book.state = page.url, liveState(book.kind, id)
    book.title:SetText(page.title)
    book.meta:SetText(page.meta)
    for i, section in ipairs(page.blocks) do
        local b = detailBlock(i)
        b:Show()
        b.points = section.points
        b.section = section
        b.heading:SetText(section.linkedHeading or section.heading)
        b.copy:SetShown(section.share ~= nil)
        if section.marksWarning and not b.warningButton then
            b.warningButton = button(b, "View warning", 108)
            b.warningButton:SetPoint("TOPRIGHT", 0, 2)
            b.warningButton:SetScript("OnClick", function() showMarksWarning(book) end)
        end
        if b.warningButton then b.warningButton:SetShown(section.marksWarning == true) end
        if section.sources then
            addSourceControls(b, section.sources.count)
            b.more:Show()
            displaySources(b, expanded[section.sources.id] or 0)
            if copyingID == section.sources.id then book.copy.sourceBlock = b end
        else
            if b.more then b.more:Hide() end
            if b.pager then b.pager:Hide() end
            b.body:SetText(section.body)
            b.shareText = section.share
        end
    end
    updateMap()
    layoutEntry()
    book.scroll:SetVerticalScroll(scroll)
end

local function updatePager(owner, number, pages)
    owner.prev:SetShown(pages > 1)
    owner.next:SetShown(pages > 1)
    owner.count:SetShown(pages > 1)
    owner.prev:SetEnabled(number > 1)
    owner.next:SetEnabled(number < pages)
    owner.count:SetText(pages > 1 and ("%d / %d"):format(number, pages) or "")
end

local function showPage(number, preferred, preserve, restore)
    local matches = book.matches
    local pages = math.ceil(#matches / ROWS)
    book.page = math.max(1, math.min(number, pages))
    local offset = (book.page - 1) * ROWS
    local selected = matches[offset + 1]
    for i, row in ipairs(book.rows) do
        local match = matches[offset + i]
        hideItemTooltip(row)
        row.questID = match and match.id
        row:SetShown(match ~= nil)
        if match then
            row.title:SetText(book.kind == "Item" and archive.ItemTitle(match.id, match.title) or match.title)
            row.sub:SetText(archive.Summary(match.id, book.kind))
            if match.id == preferred then selected = match end
        end
    end
    updatePager(book, book.page, pages)
    selectEntry(selected and selected.id, preserve, selected and selected.title, restore)
end

local function showJournal(preserve)
    local selected = preserve and book.selected
    local page = book.page
    book.matches = archive.ActiveQuests()
    for i, entry in ipairs(book.matches) do
        if entry.id == selected then page = math.ceil(i / ROWS) break end
    end
    book.status:SetText(("Your quests (%d)"):format(#book.matches))
    showPage(page, selected, preserve)
end

function archive.QueueBookRefresh()
    if not book or not book:IsShown() or book.refreshPending then return end
    book.refreshPending = true
    C_Timer.After(0.12, function()
        book.refreshPending = false
        if not book:IsShown() then return end
        if book.mapDialog and book.mapDialog.farm and book.mapDialog:IsVisible() then return end
        if book.kind == "Quest" and book.query == "" and archive.ActiveQuests() ~= book.matches then
            showJournal(true)
        elseif book.selected and book.state ~= liveState(book.kind, book.selected) then
            selectEntry(book.selected, true)
        end
    end)
end

local function search(wait)
    local kind = book.kind
    local query = archive.Trim(book.search:GetText())
    if book.query == query and book.queryKind == kind then return end
    clearTrail()
    book.query, book.queryKind = query, kind
    book.rememberResult = false
    book:SetScript("OnUpdate", nil)
    book.matches = {}
    showPage(1)
    if query == "" then
        if kind == "Quest" then showJournal(false)
        else book.status:SetText(kind == "Item" and "Enter an item name or ID." or "Enter an NPC name or ID.") end
        return
    end
    book.status:SetText("Searching…")
    local step, cap, problem, slot, guideTitle = archive.NewSearch(query, kind)
    if not step then
        book.status:SetText(problem)
        return
    end
    book:SetScript("OnUpdate", function(self, elapsed)
        wait = wait - elapsed
        if wait > 0 then return end
        local result = step()
        if not result then return end
        self:SetScript("OnUpdate", nil)
        if #result == 0 then
            local numeric = tonumber(query:match("^#?(%d+)$"))
            if numeric then
                local title = archive.RememberedTitle(kind, numeric)
                if kind == "Quest" and C_QuestLog.IsOnQuest(numeric) then
                    title = C_QuestLog.GetTitleForQuestID(numeric) or title or ("Quest #" .. numeric)
                end
                if title then result[1] = {id = numeric, title = title} end
            end
        end
        self.matches = result
        local singular = kind == "Npc" and "NPC" or kind:lower()
        if guideTitle then
            self.status:SetText(guideTitle .. (" (%d)"):format(#result))
        elseif cap or slot then
            local summary = slot and ("%d matches · %s"):format(#result, slot) or ("%d gear matches"):format(#result)
            if cap then summary = summary .. (" · Up to level %d"):format(cap) end
            self.status:SetText(summary)
        elseif #result == 0 then
            local title = kind == "Npc" and "NPC" or kind
            self.status:SetText(query:match("^#?%d+$") and (title .. " ID missing from QuestieDB.") or ("No matching " .. singular .. "s."))
        else
            self.status:SetText(("%d %s"):format(#result, singular .. (#result == 1 and "" or "s")))
        end
        showPage(1)
        if self.rememberResult then
            self.rememberResult = false
            rememberSelection()
            refreshNotebook()
        end
    end)
end

local function setGearView(active)
    if not book.gearPage or active == book.gearActive then return end
    book.gearActive = active
    book.search:ClearFocus()
    book.copy:Hide()
    book.lookupIndex:SetShown(not active)
    book.lookupRight:SetShown(not active)
    book.entryActions:SetShown(not active)
    book.gearClassList:SetShown(active)
    book.gearPage:SetShown(active)
    book.gearTab:SetEnabled(not active)
    for kind, tab in pairs(book.tabs) do tab:SetEnabled(active or kind ~= book.kind) end
end

local function setQuery(kind, query)
    setGearView(false)
    book.kind = kind
    for key, tab in pairs(book.tabs) do tab:SetEnabled(key ~= kind) end
    book.search:SetText(query)
    search(0)
end

-- Set the query before the edit box fires OnTextChanged. This is a completed
-- lookup, so there is no asynchronous search to overwrite the restored page.
local function displayLookup(view)
    setGearView(false)
    book.search:ClearFocus()
    book.copy:Hide()
    closeNotebook()
    book.kind, book.queryKind, book.query = view.kind, view.kind, view.query
    for kind, tab in pairs(book.tabs) do tab:SetEnabled(kind ~= view.kind) end
    book.search:SetText(view.input)
    book.matches = view.matches
    book.status:SetText(view.status)
    if view.kind == "Quest" and view.query == "" then
        book.matches = archive.ActiveQuests()
        book.status:SetText(("Your quests (%d)"):format(#book.matches))
        for i, quest in ipairs(book.matches) do
            if quest.id == view.id then view.page = math.ceil(i / ROWS) break end
        end
    end
    showPage(view.page, view.id, false, view)
    if view.notebook then
        book.index:Hide()
        book.notebook:Show()
        book.notebook:Refresh()
        book.notebookButton:SetText("Back to index")
    end
    book.back:SetShown(#book.trail > 0 or book.demoReturn ~= nil)
end

followLink = function(target)
    if target == "pa:MarksWarning" then
        showMarksWarning(book)
        return
    end
    local kind, number = target:match("^pa:(%a+):(%d+)$")
    local id = tonumber(number)
    if kind == "Recipe" and id then
        local recipe = archive.Recipes.Saved(id)
        if recipe then book.openLedger(recipe) end
        return
    end
    if not labels[kind] or not id or not book.selected or book:GetScript("OnUpdate") then return end
    if book.kind == kind and book.selected == id then return end
    local entity = archive.Connect()[kind]
    if not entity.Exists(id) then return end
    local trail = book.trail
    if #trail >= 32 then table.remove(trail, 1) end
    trail[#trail + 1] = {
        kind = book.kind, id = book.selected, page = book.page, matches = book.matches,
        query = book.query, input = book.search:GetText(), status = book.status:GetText(),
        level = book.level, expanded = expandedPages(), scroll = book.scroll:GetVerticalScroll(),
        notebook = book.notebook and book.notebook:IsShown(),
    }
    local title = entity.name(id) or (kind .. " #" .. id)
    displayLookup({
        kind = kind, id = id, page = 1, matches = {{id = id, title = title}},
        query = number, input = number, status = "Linked entry", expanded = {}, scroll = 0,
    })
    rememberSelection()
end

local function indexRow(index, i)
    local row = CreateFrame("Button", nil, index)
    row:SetPoint("TOPLEFT", 7, -91 - (i - 1) * 38)
    row:SetSize(233, 37)
    row.mark = row:CreateTexture(nil, "BACKGROUND")
    row.mark:SetAllPoints()
    row.mark:SetColorTexture(0.54, 0.32, 0.10, 0.30)
    local hover = row:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(0.56, 0.36, 0.15, 0.17)
    row.title = font(row, "GameFontNormal", INK)
    row.title:SetPoint("TOPLEFT", 8, -4)
    row.title:SetSize(215, 16)
    row.title:SetWordWrap(false)
    row.sub = font(row, "GameFontHighlightSmall", SEPIA)
    row.sub:SetPoint("TOPLEFT", 8, -21)
    row.sub:SetSize(215, 15)
    row.sub:SetWordWrap(false)
    return row
end

local function indexPager(index, owner, turn)
    owner.prev, owner.next = button(index, "Prev", 55), button(index, "Next", 55)
    owner.prev:SetPoint("BOTTOMLEFT", 14, 12)
    owner.next:SetPoint("BOTTOMRIGHT", -14, 12)
    owner.prev:SetScript("OnClick", function() turn(-1) end)
    owner.next:SetScript("OnClick", function() turn(1) end)
    owner.count = font(index, "GameFontNormalSmall", SEPIA)
    owner.count:SetPoint("CENTER", index, "BOTTOM", 0, 23)
    index:EnableMouseWheel(true)
    index:SetScript("OnMouseWheel", function(_, delta)
        if book.mapDialog and book.mapDialog:IsVisible()
            or book.helpPopup and book.helpPopup:IsVisible()
            or book.helpMenu and book.helpMenu:IsVisible()
            or book.ledger and book.ledger:IsVisible()
            or book.shareDialog and book.shareDialog:IsVisible()
            or book.noteEditor and book.noteEditor:IsVisible()
            or book.copy and book.copy:IsVisible()
            or book.marksWarning and book.marksWarning:IsVisible() then return end
        if delta < 0 and owner.next:IsEnabled() then turn(1)
        elseif delta > 0 and owner.prev:IsEnabled() then turn(-1) end
    end)
end

local emptyNotebook = {
    Recent = "Click a result or press Enter after a search to keep a lookup here.",
    Bookmarks = "Use Bookmark on an entry to find it here on any character.",
    Notes = "Use Add note on an entry to keep a reminder for all your characters.",
}

local function createNotebook(parent)
    local index = paper(parent.pages, 12, 247, 0.95)
    index.view, index.number, index.tabs, index.rows = "Recent", 1, {}, {}
    local status = font(index, "GameFontHighlightSmall", SEPIA)
    status:SetPoint("TOPLEFT", 16, -47)
    status:SetWidth(215)
    local function show(number)
        local pages = math.ceil(#index.entries / ROWS)
        index.number = math.max(1, math.min(number, pages))
        for i, row in ipairs(index.rows) do
            local entry = index.entries[(index.number - 1) * ROWS + i]
            row.entry = entry
            row:SetShown(entry ~= nil)
            if entry then
                row.title:SetText(entry.title)
                local kind = entry.kind == "Npc" and "NPC" or entry.kind
                local sub = index.view == "Notes" and entry.note:gsub("|", "||") or ("#" .. entry.id)
                row.sub:SetText(kind .. "  ·  " .. sub)
                row.mark:SetShown(entry.kind == parent.kind and entry.id == parent.selected)
            end
        end
        updatePager(index, index.number, pages)
    end
    function index:Refresh()
        self.entries = archive.NotebookPages(self.view)
        status:SetMaxLines(#self.entries == 0 and 3 or 1)
        status:SetText(#self.entries == 0 and emptyNotebook[self.view]
            or (self.view == "Recent" and (archive.Guide.CharacterName() or "This character") or "All characters"))
        for key, tab in pairs(self.tabs) do tab:SetEnabled(key ~= self.view) end
        show(self.number)
    end
    local left = 10
    for _, view in ipairs({"Recent", "Bookmarks", "Notes"}) do
        local width = view == "Bookmarks" and 90 or 65
        local tab = button(index, view, width)
        tab:SetPoint("TOPLEFT", left, -9)
        left = left + width + 3
        tab:SetScript("OnClick", function()
            if index.view ~= view then archive.Banners.Turn() end
            index.view, index.number = view, 1
            index:Refresh()
        end)
        index.tabs[view] = tab
    end
    for i = 1, ROWS do
        local row = indexRow(index, i)
        row:SetScript("OnClick", function() archive.OpenEntry(row.entry.kind, row.entry.id) end)
        index.rows[i] = row
    end
    indexPager(index, index, function(delta) archive.Banners.Turn() show(index.number + delta) end)
    return index
end

local function createNoteEditor(parent)
    local editor = CreateFrame("Frame", nil, parent)
    editor:SetAllPoints(parent)
    editor:SetFrameStrata("DIALOG")
    editor:SetFrameLevel(parent:GetFrameLevel() + 25)
    editor:EnableMouse(true)
    editor:EnableMouseWheel(true)
    local dialog = CreateFrame("Frame", nil, editor, "BackdropTemplate")
    dialog:SetSize(420, 116)
    dialog:SetPoint("CENTER")
    opaquePanel(dialog)
    local label = font(dialog, "GameFontNormal", GOLD)
    label:SetPoint("TOPLEFT", 18, -14)
    label:SetSize(382, 18)
    label:SetWordWrap(false)
    local edit = CreateFrame("EditBox", nil, dialog, "InputBoxTemplate")
    edit:SetPoint("TOPLEFT", 22, -37)
    edit:SetSize(375, 26)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(archive.NoteLimit)
    local limit = font(dialog, "GameFontHighlightSmall", GOLD)
    limit:SetPoint("BOTTOMLEFT", 18, 19)
    limit:SetText("All characters · " .. archive.NoteLimit .. " max")
    local save, cancel = button(dialog, "Save", 102), button(dialog, "Cancel", 72)
    save:SetPoint("BOTTOMRIGHT", -15, 14)
    cancel:SetPoint("RIGHT", save, "LEFT", -5, 0)
    local function changed()
        local text = archive.Trim(edit:GetText())
        save:SetText(text == "" and editor.original ~= "" and "Remove note" or "Save")
        save:SetEnabled(text ~= editor.original)
    end
    local function accept()
        if archive.Trim(edit:GetText()) ~= editor.original then
            archive.SaveNote(editor.kind, editor.id, editor.title, edit:GetText())
            archive.RememberPage(editor.kind, editor.id, editor.title)
            if parent.kind == editor.kind and parent.selected == editor.id then
                selectEntry(editor.id, true, editor.title)
            end
            refreshNotebook()
        end
        editor:Hide()
    end
    save:SetScript("OnClick", accept)
    cancel:SetScript("OnClick", function() editor:Hide() end)
    edit:SetScript("OnTextChanged", changed)
    edit:SetScript("OnEnterPressed", accept)
    edit:SetScript("OnEscapePressed", function() editor:Hide() end)
    editor:SetScript("OnHide", function() edit:ClearFocus() end)
    function editor:Open(kind, id, title)
        local saved = archive.SavedPage(kind, id)
        self.original = saved and saved.note or ""
        self.kind, self.id, self.title = kind, id, title
        label:SetText("Note for " .. title)
        self:Show()
        edit:SetText(self.original)
        edit:SetCursorPosition(#self.original)
        edit:SetFocus()
        changed()
    end
    editor.edit, editor.save, editor.cancel = edit, save, cancel
    editor:Hide()
    return editor
end

local function createGuidePage(parent, popup)
    local guide = archive.Guide
    local page = paper(parent, 12, WIDTH - 24, 1)
    if popup then
        page:ClearAllPoints()
        page:SetPoint("CENTER")
        page:SetSize(WIDTH - 76, HEIGHT - 108)
        page:EnableMouse(true)
    end
    local function navigate(view)
        if popup then page:Display(view, false) else archive.ShowGuide(view) end
    end
    page.welcomeTab = button(page, "Introduction", 156)
    page.welcomeTab:SetPoint("TOPLEFT", 46, -12)
    page.welcomeTab:SetScript("OnClick", function()
        if page.view == "welcome" then
            local home = archive.Banners.Faction()
            if home then
                archive.Banners.Turn()
                local other = home == "Alliance" and "Horde" or "Alliance"
                page:Display("welcome", false, not page.previewing and other or nil)
                return
            end
        end
        navigate("welcome")
    end)
    page.notesTab = button(page, "Release notes", 102)
    page.notesTab:SetPoint("LEFT", page.welcomeTab, "RIGHT", 5, 0)
    page.notesTab:SetScript("OnClick", function() navigate("updates") end)
    page.sourcesTab = button(page, "Sources", 74)
    page.sourcesTab:SetPoint("LEFT", page.notesTab, "RIGHT", 5, 0)
    page.sourcesTab:SetScript("OnClick", function() navigate("sources") end)

    local scroll = CreateFrame("ScrollFrame", popup and "PocketArchivistHelpPopupScroll" or "PocketArchivistGuideScroll", page, "UIPanelScrollFrameTemplate")
    scroll.scrollBarHideable = true
    local sheet = CreateFrame("Frame", nil, scroll)
    sheet:SetSize(page:GetWidth() - 108, 1)
    scroll:SetScrollChild(sheet)
    local title = font(sheet, "QuestTitleFont", INK)
    title:SetPoint("TOPLEFT")
    title:SetWidth(sheet:GetWidth())
    local body = font(sheet, "GameFontHighlight", INK)
    body:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -14)
    body:SetWidth(sheet:GetWidth())
    body:SetSpacing(3)
    page.sourceLinks = {}
    local function sourceLink(label, url, width)
        local link = button(sheet, label, width)
        local previous = page.sourceLinks[#page.sourceLinks]
        if previous then link:SetPoint("LEFT", previous, "RIGHT", 6, 0)
        else link:SetPoint("TOPLEFT", body, "BOTTOMLEFT", 0, -14) end
        link:SetScript("OnClick", function() copyText(label .. " · Copy website address", url) end)
        page.sourceLinks[#page.sourceLinks+1] = link
    end
    sourceLink("QuestieDB", "https://www.curseforge.com/wow/addons/questiedb", 106)
    sourceLink("QuestieDB GitHub", "https://github.com/Questie/QuestieDB", 148)
    sourceLink("Report data issue", "https://github.com/Questie/QuestieDB/issues", 144)
    sourceLink("Wowhead", "https://www.wowhead.com/forever/", 100)
    local commandList = CreateFrame("Frame", nil, sheet)
    commandList:SetPoint("TOPLEFT", body, "BOTTOMLEFT", 0, -10)
    commandList:SetWidth(sheet:GetWidth())
    local commandRows = {
        {"Lookups"},
        {"/pa", "Open or close the Archive"},
        {"/pa quest 99162", "Find a quest by name or ID"},
        {"/pa item Silk Cloth", "Find an item by name or ID"},
        {"/pa npc Large Crag Boar", "Find a creature by name or ID"},
        {"/pa hover", "Look up the item or NPC under the pointer"},
        {"Gear"},
        {"/pa item level:29 slot:ring", "Find rings requiring level 29 or less"},
        {"/pa item guide:pve", "Early Warlock dungeon gear"},
        {"/pa item guide:pvp", "Level-19 Warlock PvP gear"},
        {"/pa item guide:hybrid", "Alliance Warlock · PvE and PvP, 20–29"},
        {"Crafting and the book"},
        {"/pa recipe", "Preview the recipe selected in Professions"},
        {"/pa ledger", "Check the materials you still need"},
        {"/pa clearpins", "Clear Archive map markings"},
        {"/pa center", "Move the book back to the center"},
        {"/pa help", "Reopen the Introduction"},
        {"/pa updates", "Read the release notes"},
        {"/pa commands", "Show these commands"},
    }
    local offset = 0
    for _, row in ipairs(commandRows) do
        local command, explanation = row[1], row[2]
        local label = font(commandList, "GameFontNormal", explanation and INK or SEPIA)
        label:SetPoint("TOPLEFT", 0, -offset - 3)
        label:SetText(command)
        if explanation then
            local note = font(commandList, "GameFontHighlightSmall", SEPIA)
            note:SetPoint("TOPLEFT", 212, -offset - 4)
            note:SetWidth(sheet:GetWidth() - 272)
            note:SetText(explanation)
            local copy = button(commandList, "Copy", 48)
            copy:SetPoint("TOPRIGHT", 0, -offset)
            copy:SetScript("OnClick", function() copyText("Copy command", command) end)
            offset = offset + 27
        else
            offset = offset + 25
        end
    end
    local slots = font(commandList, "GameFontHighlightSmall", SEPIA)
    slots:SetPoint("TOPLEFT", 0, -offset - 8)
    slots:SetWidth(sheet:GetWidth())
    slots:SetText("Equipment slots · head, neck, shoulder, back, chest, wrist, hands, waist, legs, feet, ring, trinket, weapon, offhand, ranged. Add an item name after the filters to narrow your search.")
    commandList:SetHeight(offset + 12 + slots:GetStringHeight())
    commandList:Hide()
    page.commandList = commandList

    local demo = button(sheet, "Show me", 84)
    demo:SetPoint("TOPRIGHT", 0, 3)
    demo:SetScript("OnClick", function()
        if not archive.Connect() then
            archive.Chat("Install QuestieDB for WoW Forever to try this example.")
            return
        end
        if book:GetScript("OnUpdate") then
            archive.Chat("Wait for the current search to finish, then try Show me again.")
            return
        end
        local query = "guide:hybrid"
        local list = archive.NewSearch(query, "Item")()
        if #list == 0 then archive.Chat("The example gear was not found in QuestieDB.") return end
        local notesScroll, automaticNotes = scroll:GetVerticalScroll(), page.automaticNotes
        local fromGear, priorTrail = book.gearActive, book.trail
        local choice = {
            kind = book.kind, id = book.selected, page = book.page, matches = book.matches,
            query = book.query or "", input = book.search:GetText(), status = book.status:GetText(),
            level = book.level, expanded = expandedPages(), scroll = book.scroll:GetVerticalScroll(),
            notebook = book.notebook and book.notebook:IsShown(),
        }
        book:SetScript("OnUpdate", nil)
        if popup then parent:Hide() else page:Hide() end
        book.pages:Show()
        book.trail = {}
        book.demoReturn = function()
            book.demoReturn = nil
            book.trail = priorTrail
            if book.demoHighlight then book.demoHighlight:Hide() end
            displayLookup(choice)
            if fromGear then setGearView(true) end
            if popup then parent:Open("updates") else
                book.pages:Hide()
                page:Display("updates", automaticNotes)
            end
            scroll:SetVerticalScroll(notesScroll)
        end
        displayLookup({
            kind = "Item", id = list[1].id, page = 1, matches = list,
            query = query, input = query, status = "Hover the first item · Back to notes",
            expanded = {}, scroll = 0,
        })
        if not book.demoHighlight then
            book.demoHighlight = book.rows[1]:CreateTexture(nil, "OVERLAY")
            book.demoHighlight:SetAllPoints()
            book.demoHighlight:SetColorTexture(0.98, 0.73, 0.15, 0.3)
        end
        book.demoHighlight:Show()
    end)
    page.demoButton = demo

    local within = font(sheet, "GameFontNormal", SEPIA)
    within:SetPoint("TOPLEFT", body, "BOTTOMLEFT", 0, -18)
    local instructions = font(sheet, "GameFontHighlight", INK)
    instructions:SetPoint("TOPLEFT", within, "BOTTOMLEFT", 0, -5)
    instructions:SetWidth(sheet:GetWidth())
    instructions:SetSpacing(2)

    local prompt = font(page, "GameFontNormal", SEPIA)
    prompt:SetPoint("BOTTOMLEFT", 46, 126)
    prompt:SetText("How much help should each entry start with?")
    local description = font(page, "GameFontHighlight", INK)
    description:SetPoint("TOPLEFT", prompt, "BOTTOMLEFT", 0, -40)
    description:SetWidth(page:GetWidth() - 92)
    page.choices = {}
    local function showChoice()
        local level = guide.Level()
        for i, choice in ipairs(page.choices) do choice:SetChecked(i == level) end
        description:SetText(guide.descriptions[level])
    end
    for i, label in ipairs(guide.levels) do
        local choice = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
        choice:SetSize(26, 26)
        choice:SetPoint("TOPLEFT", prompt, "BOTTOMLEFT", (i - 1) * 210 - 4, -6)
        choice.Text:SetText(label)
        choice.Text:SetTextColor(unpack(INK))
        choice.Text:SetShadowOffset(0, 0)
        choice:SetHitRectInsets(0, -math.ceil(choice.Text:GetStringWidth()), 0, 0)
        choice:SetScript("OnClick", function()
            guide.SetLevel(i)
            showChoice()
        end)
        page.choices[i] = choice
    end

    local hint = font(page, "GameFontHighlightSmall", SEPIA)
    hint:SetPoint("BOTTOMLEFT", 46, 26)
    hint:SetText("Read this again under ? → Introduction.")
    local auto = CreateFrame("CheckButton", popup and "PocketArchivistPopupAutoUpdates" or "PocketArchivistAutoUpdates", page, "UICheckButtonTemplate")
    auto:SetPoint("BOTTOMLEFT", 42, 17)
    auto:SetSize(26, 26)
    auto.Text:SetText("Show update pages automatically")
    auto.Text:SetTextColor(unpack(INK))
    auto.Text:SetShadowOffset(0, 0)
    auto:SetHitRectInsets(0, -math.ceil(auto.Text:GetStringWidth()), 0, 0)
    auto:SetScript("OnClick", function(self) guide.SetAutoUpdates(self:GetChecked()) end)
    page.accept = button(page, "", 160)
    page.accept:SetPoint("BOTTOMRIGHT", -42, 19)

    local banners = archive.Banners
    local stripe = page:CreateTexture(nil, "ARTWORK")
    stripe:SetPoint("TOPLEFT", 12, -8)
    stripe:SetPoint("BOTTOMLEFT", 12, 8)
    stripe:SetWidth(5)
    local crest = page:CreateTexture(nil, "ARTWORK")
    crest:SetSize(30, 30)
    crest:SetPoint("TOPRIGHT", -22, -8)
    local sound = button(page, "Sound", 84)
    sound:SetPoint("TOPRIGHT", -64, -12)
    local appearance = button(page, "Appearance", 104)
    appearance:SetPoint("LEFT", page.sourcesTab, "RIGHT", 8, 0)
    local colors = CreateFrame("Frame", nil, popup and parent or page, "BackdropTemplate")
    colors:SetFrameLevel(page:GetFrameLevel()+40)
    colors:SetSize(382, 202)
    colors:SetPoint("CENTER")
    colors:EnableMouse(true)
    opaquePanel(colors)
    colors:Hide()
    local caption = font(colors, "GameFontNormalLarge", GOLD)
    caption:SetPoint("TOPLEFT", 22, -18)
    caption:SetText("Map markings")
    local detail = font(colors, "GameFontHighlightSmall", GOLD)
    detail:SetPoint("TOPLEFT", 22, -45)
    detail:SetText("One color for pins and search areas on all characters.")
    local swatches = {}
    local function syncColors()
        for key, choice in pairs(swatches) do
            choice:SetChecked(key == archive.Pins.Color())
        end
    end
    local function swatch(key, label, x)
        local choice = CreateFrame("CheckButton", nil, colors, "UICheckButtonTemplate")
        choice:SetSize(26,26)
        choice:SetPoint("TOPLEFT", x, -119)
        choice.Text:SetText(label)
        choice:SetHitRectInsets(0, -115, 0, 0)
        local sample = CreateFrame("Button", nil, colors)
        sample:SetSize(154, 44)
        sample:SetPoint("TOPLEFT", x, -70)
        archive.Pins.Sample(sample, key)
        local function select()
            archive.Pins.SetColor(key)
            syncColors()
        end
        sample:SetScript("OnClick", select)
        choice:SetScript("OnClick", select)
        swatches[key] = choice
    end
    swatch("amethyst", "Amethyst", 24)
    swatch("teal", "Original teal", 203)
    local closeColors = button(colors, "Done", 76)
    closeColors:SetPoint("BOTTOMRIGHT", -18, 15)
    closeColors:SetScript("OnClick", function()
        colors:Hide()
        if popup and not page:IsShown() then parent:Hide() end
    end)
    page.appearance, page.swatches, page.closeColors = appearance, swatches, closeColors

    local panelBox = CreateFrame("Frame", nil, popup and parent or page, "BackdropTemplate")
    panelBox:SetFrameLevel(page:GetFrameLevel()+40)
    panelBox:SetSize(610, 382)
    panelBox:SetPoint("CENTER")
    panelBox:EnableMouse(true)
    opaquePanel(panelBox)
    panelBox:Hide()
    local heading = font(panelBox, "GameFontNormalLarge", GOLD)
    heading:SetPoint("TOPLEFT", 22, -19)
    heading:SetText("Sounds of the Archive")
    local options, voiceChoices, factionHeadings = {}, {}, {}
    local function refresh()
        local s = guide.Settings()
        options.book:SetChecked(s.bookSounds ~= false)
        for _, key in ipairs({"first", "always", "off"}) do
            options[key]:SetChecked((s.voice or "first") == key)
        end
        options.farewell:SetChecked(s.farewell == true)
        options.farewell:SetEnabled(s.voice ~= "off")
        options.farewell:SetAlpha(s.voice == "off" and .45 or 1)
        for i, group in ipairs(banners.VoiceGroups()) do
            factionHeadings[i]:SetText(group.name)
            for j, entry in ipairs(group.entries) do
                local row = voiceChoices[i][j]
                row.token = entry[1]
                row.label:SetText(entry[2])
                row.greet:SetChecked(banners.VoiceEnabled("greetingVoices", row.token))
                row.farewell:SetChecked(banners.VoiceEnabled("farewellVoices", row.token))
            end
        end
    end
    local function option(key, label, y)
        local c = CreateFrame("CheckButton", nil, panelBox, "UICheckButtonTemplate")
        c:SetSize(26,26)
        c:SetPoint("TOPLEFT", 20, -y)
        c.Text:SetText(label)
        c:SetHitRectInsets(0, -math.ceil(c.Text:GetStringWidth()), 0, 0)
        c:SetScript("OnClick", function(self)
            local s = guide.Settings()
            if key == "book" then s.bookSounds = self:GetChecked() and true or false
            elseif key == "farewell" then s.farewell = self:GetChecked() and true or false
            else s.voice = key end
            refresh()
        end)
        options[key] = c
    end
    option("book", "Book opening, closing and page turns", 49)
    local voice = font(panelBox, "GameFontNormal", GOLD)
    voice:SetPoint("TOPLEFT", 23, -87)
    voice:SetText("Archivist’s voice")
    option("first", "First greeting under each banner", 106)
    option("always", "Greet me on every visit", 132)
    option("off", "Silent", 158)
    option("farewell", "Say farewell when I close the book", 187)
    local greetingColumn = font(panelBox, "GameFontHighlightSmall", GOLD)
    greetingColumn:SetPoint("TOPLEFT", 437, -49)
    greetingColumn:SetText("Greeting")
    local farewellColumn = font(panelBox, "GameFontHighlightSmall", GOLD)
    farewellColumn:SetPoint("TOPLEFT", 517, -49)
    farewellColumn:SetText("Farewell")
    for group = 1, 2 do
        local y = 71 + (group - 1) * 130
        local header = font(panelBox, "GameFontNormal", GOLD)
        header:SetPoint("TOPLEFT", 325, -y)
        factionHeadings[group], voiceChoices[group] = header, {}
        for i = 1, 4 do
            local row = {}
            local top = y + 18 + (i - 1) * 25
            row.label = font(panelBox, "GameFontHighlight", GOLD)
            row.label:SetPoint("TOPLEFT", 325, -top - 5)
            local function toggle(x, event)
                local box = CreateFrame("CheckButton", nil, panelBox, "UICheckButtonTemplate")
                box:SetSize(24, 24)
                box:SetPoint("TOPLEFT", x, -top)
                box:SetScript("OnClick", function(self)
                    banners.SetVoiceEnabled(event, row.token, self:GetChecked())
                    refresh()
                end)
                return box
            end
            row.greet = toggle(450, "greetingVoices")
            row.farewell = toggle(529, "farewellVoices")
            voiceChoices[group][i] = row
        end
    end
    local poolHint = font(panelBox, "GameFontHighlightSmall", GOLD)
    poolHint:SetPoint("TOPLEFT", 23, -230)
    poolHint:SetWidth(278)
    poolHint:SetText("Your character's race is selected automatically. Choose more voices to mix, or clear your choices to reset.")
    local skyborneHint = font(panelBox, "GameFontHighlightSmall", GOLD)
    skyborneHint:SetPoint("TOPLEFT", poolHint, "BOTTOMLEFT", 0, -12)
    skyborneHint:SetWidth(278)
    skyborneHint:SetText("If your race isn’t listed, choose a voice from either faction.")
    page.voiceChoices = voiceChoices
    local done = button(panelBox, "Done", 76)
    done:SetPoint("BOTTOMRIGHT", -18, 15)
    done:SetScript("OnClick", function()
        panelBox:Hide()
        if popup and not page:IsShown() then parent:Hide() end
    end)
    appearance:SetScript("OnClick", function()
        panelBox:Hide()
        syncColors()
        colors:SetShown(not colors:IsShown())
    end)
    sound:SetScript("OnClick", function()
        colors:Hide()
        refresh()
        panelBox:SetShown(not panelBox:IsShown())
    end)
    function page:CloseSettings()
        panelBox:Hide()
        colors:Hide()
    end
    page:SetScript("OnHide", page.CloseSettings)
    page.sound, page.audio, page.done = sound, options, done

    function page:Display(view, automatic, alternate)
        panelBox:Hide()
        colors:Hide()
        self.previewing = alternate
        local side = alternate or banners.Faction()
        local ink = banners.Ink(side) or INK
        title:SetTextColor(unpack(ink))
        stripe:SetColorTexture(ink[1], ink[2], ink[3], .9)
        local symbol = side and side .. "Symbol"
        local atlasInfo = C_Texture and C_Texture.GetAtlasInfo
        crest:SetShown(view == "welcome" and side ~= nil)
        if view == "welcome" and side then
            if atlasInfo and atlasInfo(symbol) then
                crest:SetAtlas(symbol)
            else
                crest:SetTexture("Interface\\Icons\\PVPCurrency-Honor-" .. side)
                crest:SetTexCoord(.08, .92, .08, .92)
            end
        end
        local home = banners.Faction()
        page.welcomeTab:SetText(view == "welcome" and home and
            (side == "Alliance" and "Horde introduction" or "Alliance introduction") or "Introduction")
        self.view, self.automaticNotes = view, automatic
        showChoice()
        local welcome = view == "welcome"
        local first = not popup and welcome and guide.FirstVisit()
        self:Show()
        self.welcomeTab:SetShown(not automatic)
        self.notesTab:SetShown(not automatic)
        sound:SetShown(not automatic or welcome)
        appearance:SetShown(not automatic or welcome)
        self.welcomeTab:SetEnabled(not welcome or home ~= nil)
        local sources = view == "sources"
        local commands = view == "commands"
        commandList:SetShown(commands)
        demo:SetShown(view == "updates")
        self.sourcesTab:SetShown(not automatic)
        self.sourcesTab:SetEnabled(not sources)
        self.notesTab:SetEnabled(view ~= "updates")
        for _, link in ipairs(self.sourceLinks) do link:SetShown(sources) end
        local intro = welcome and banners.Passage(side, alternate)
        local headingText = automatic and guide.releases[#guide.releases].name or "Release notes"
        if commands then
            headingText = "Commands"
            intro = "WoW reserves direct clipboard access for Blizzard’s UI. Click Copy to select a command, then press Ctrl+C or Command+C on Mac."
        elseif sources then
            headingText = "Sources & acknowledgments"
            intro = "QuestieDB  ·  Required\nThe QuestieDB team and its contributors maintain the quest, item, creature and object records behind these pages. Your quest progress comes from the game."
                .. "\n\nForever Drop Tables contributors  ·  " .. (archive.dropDate or "Community reports")
                .. "\nhttps://github.com/valcheffnet/DropTables"
                .. "\nPocket Archivist groups reported loot by item and creature under CC BY-SA 4.0. Includes Blackthornes Farmer, EG Link by Efficient Games and Everloot. Full credits and changes are in DROP-DATA.txt."
                .. "\n\nA rate estimates the chance per kill. Looted counts are sampled corpses. A single drop or fewer than 10 looted corpses gives limited evidence. Missing empty corpses can raise dungeon and raid estimates. Reports span builds and may miss sources."
                .. "\n\nWowhead  ·  External reference\nClassic estimates from QuestieDB appear where Forever reports are missing. Drops may differ in Forever."
                .. "\n\nProfession notes draw on Wowhead, Icy Veins and WoW-professions. Pocket Archivist estimates areas and paths from recorded locations. Live spawns can vary.\n\nChoose a website below to copy its address."
        elseif welcome then
            headingText = alternate and ("Beneath the banners of the " .. alternate) or guide.Greeting()
            if alternate then intro = intro .. "\n\n" .. banners.Closing(side) end
        else
            intro = guide.ReleaseText(automatic)
            if automatic and side and not banners.Visited() then
                intro = intro .. "\n\n" .. guide.Greeting() .. "\n\n" .. banners.Passage(side)
            end
        end
        title:SetText(headingText)
        body:SetText(intro)
        self.body, self.title = body, title
        local showClosing = view == "updates" and not automatic
        within:SetShown(welcome or showClosing)
        instructions:SetShown(welcome or showClosing)
        within:SetText(welcome and "Within these pages" or guide.closingTitle)
        instructions:SetText(welcome and guide.instructions or banners.Closing(side))
        local height = title:GetStringHeight() + 14 + body:GetStringHeight()
        if sources then height = height + 46 end
        if commands then height = height + commandList:GetHeight() + 10 end
        if welcome or showClosing then height = height + 23 + within:GetStringHeight() + instructions:GetStringHeight() end
        sheet:SetHeight(math.ceil(height) + 4)
        local showGuidance = welcome and not popup
        scroll:ClearAllPoints()
        scroll:SetPoint("TOPLEFT", 46, -50)
        scroll:SetPoint("BOTTOMRIGHT", -62, showGuidance and 150 or 54)
        scroll:SetVerticalScroll(0)
        hint:SetShown(first)
        auto:SetShown(not popup and view == "updates")
        auto:SetChecked(guide.AutoUpdates())
        prompt:SetShown(showGuidance)
        description:SetShown(showGuidance)
        for _, choice in ipairs(self.choices) do choice:SetShown(showGuidance) end
        self.accept:SetText(popup and "Done" or (first and "Open the Archive" or "Return to the Archive"))
    end
    page:Hide()
    return page
end

local function leaveGuide()
    local page = book.guidePage
    if not page or not page:IsShown() then return end
    archive.Guide.Acknowledge(page.view)
    page:Hide()
    book.pages:Show()
    if page.initialLevel ~= archive.Guide.Level() then
        for _, view in ipairs(book.trail) do
            view.level, view.scroll, view.expanded = nil, 0, {}
        end
        if book.selected then selectEntry(book.selected, false, book.entryTitle) end
    end
end

local function createHelpPopup(bookFrame)
    local host = CreateFrame("Frame", nil, bookFrame)
    host:SetAllPoints()
    host:SetFrameLevel(bookFrame:GetFrameLevel() + 35)
    host:EnableMouse(true)
    host:EnableMouseWheel(true)
    host:SetScript("OnMouseWheel", function() end)
    local page = createGuidePage(host, true)
    page.accept:SetScript("OnClick", function() host:Hide() end)
    host:SetScript("OnHide", function()
        page:Hide()
        page:CloseSettings()
    end)
    function host:Open(view, settings)
        self:Show()
        if settings then page[settings]:Click() else page:Display(view, false) end
    end
    host.page = page
    host:Hide()
    return host
end

local function createHelpMenu(parent)
    local guide = archive.Guide
    local menu = CreateFrame("Frame", nil, parent.pages, "BackdropTemplate")
    menu:SetSize(322, 292)
    menu:SetPoint("TOPRIGHT", parent.helpButton, "BOTTOMRIGHT", 0, -8)
    menu:SetFrameLevel(parent:GetFrameLevel() + 26)
    menu:EnableMouse(true)
    menu:EnableMouseWheel(true)
    opaquePanel(menu)
    local title = font(menu, "GameFontNormalLarge", GOLD)
    title:SetPoint("TOPLEFT", 18, -14)
    title:SetText("Help")
    local close = CreateFrame("Button", nil, menu, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() menu:Hide() end)
    local choices = {}
    local description = font(menu, "GameFontHighlightSmall", GOLD)
    description:SetPoint("TOPLEFT", 20, -122)
    description:SetWidth(280)
    local function refresh()
        local level = guide.Level()
        for i, control in ipairs(choices) do control:SetChecked(i == level) end
        description:SetText(guide.descriptions[level])
    end
    for i, text in ipairs(guide.levels) do
        local choice = CreateFrame("CheckButton", nil, menu, "UICheckButtonTemplate")
        choice:SetSize(24, 24)
        choice:SetPoint("TOPLEFT", 16, -(38 + (i - 1) * 26))
        choice.Text:SetText(text)
        choice:SetHitRectInsets(0, -math.ceil(choice.Text:GetStringWidth()), 0, 0)
        choice:SetScript("OnClick", function()
            guide.SetLevel(i)
            for _, entry in ipairs(parent.trail) do entry.level = nil end
            if parent.selected then
                parent.level = i
                selectEntry(parent.selected, true)
            end
            refresh()
        end)
        choices[i] = choice
    end
    local function shortcut(text, x, y, view, settings)
        local control = button(menu, text, 137)
        control:SetPoint("TOPLEFT", x, -y)
        control:SetScript("OnClick", function()
            menu:Hide()
            if not parent.helpPopup then parent.helpPopup = createHelpPopup(parent) end
            parent.helpPopup:Open(view, settings)
        end)
    end
    shortcut("Introduction", 18, 169, "welcome")
    shortcut("Release notes", 166, 169, "updates")
    shortcut("Sources", 18, 200, "sources")
    shortcut("Appearance", 166, 200, "welcome", "appearance")
    shortcut("Sound", 18, 231, "welcome", "sound")
    shortcut("Commands", 166, 231, "commands")
    local auto = CreateFrame("CheckButton", nil, menu, "UICheckButtonTemplate")
    auto:SetSize(24, 24)
    auto:SetPoint("TOPLEFT", 16, -258)
    auto.Text:SetText("Show update pages automatically")
    auto:SetHitRectInsets(0, -math.ceil(auto.Text:GetStringWidth()), 0, 0)
    auto:SetScript("OnClick", function(self) guide.SetAutoUpdates(self:GetChecked()) end)
    menu:SetScript("OnShow", function()
        refresh()
        auto:SetChecked(guide.AutoUpdates())
    end)
    menu:Hide()
    return menu
end

local function createGearPage(parent, index)
    local gear = archive.GearSearch
    local page = paper(parent.pages, 262, WIDTH - 274, 1)
    local classes = CreateFrame("Frame", nil, index)
    classes:SetAllPoints()
    local function label(frame, text, x, y, style)
        local result = font(frame, style or "GameFontNormal", INK)
        result:SetPoint("TOPLEFT", x, -y)
        result:SetText(text)
        return result
    end

    label(page, "Gear search", 20, 20, "QuestTitleFont")
    label(classes, "Class", 16, 46)
    label(page, "Specialization", 20, 68)
    label(page, "Playstyle", 20, 132)
    local targetLabel = label(page, "Level", 20, 196)
    label(page, "Wowhead search", 20, 272)
    local preview = label(page, "", 20, 297, "GameFontHighlight")
    preview:SetWidth(page:GetWidth() - 40)
    local copy = button(page, "Copy search", 112)
    copy:SetPoint("TOPLEFT", 20, -345)
    local site = button(page, "Wowhead link", 112)
    site:SetPoint("LEFT", copy, "RIGHT", 8, 0)
    site:SetScript("OnClick", function()
        copyText("Copy Wowhead address", "https://www.wowhead.com/forever/")
    end)
    local instructions = label(page, "Paste the phrase into Wowhead or your web search.", 20, 383,
        "GameFontHighlightSmall")
    instructions:SetWidth(page:GetWidth() - 40)

    local _, playerClass = UnitClass("player")
    local function currentLevel()
        return math.max(1, math.min(60, UnitLevel("player") or 1))
    end
    local function bracketFor(value)
        for _, cap in ipairs(gear.brackets) do
            if value <= cap then return cap end
        end
    end
    local startLevel = currentLevel()
    local class, spec, mode, bracket = gear.classes[1], "any", "pve", bracketFor(startLevel)
    local classButtons, specButtons, bracketButtons = {}, {}, {}
    local specIDs = {}
    local levelChosen, bracketChosen, updating

    local level = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    level:SetSize(72, 24)
    level:SetPoint("TOPLEFT", 26, -218)
    level:SetAutoFocus(false)
    level:SetMaxLetters(8)
    level:SetText(tostring(startLevel))
    level:SetScript("OnEnterPressed", level.ClearFocus)
    level:SetScript("OnEscapePressed", level.ClearFocus)

    local pve, pvp = button(page, "PvE", 88), button(page, "PvP", 88)
    pve:SetPoint("TOPLEFT", 20, -153)
    pvp:SetPoint("LEFT", pve, "RIGHT", 6, 0)
    local query
    local function refreshQuery()
        local target = mode == "pvp" and bracket or tonumber(level:GetText():match("^%d+$") or "")
        query = target and target >= 1 and target <= 60 and gear.Query(class, spec, mode, target) or nil
        preview:SetText(query or "Enter a level from 1 to 60.")
        copy:SetEnabled(query ~= nil)
    end
    local function selectMode(value)
        mode = value
        level:ClearFocus()
        level:SetShown(mode == "pve")
        targetLabel:SetText(mode == "pve" and "PvE level" or "PvP bracket")
        pve:SetEnabled(mode ~= "pve")
        pvp:SetEnabled(mode ~= "pvp")
        for cap, control in pairs(bracketButtons) do
            control:SetShown(mode == "pvp")
            control:SetEnabled(cap ~= bracket)
        end
        refreshQuery()
    end
    for i, cap in ipairs(gear.brackets) do
        local control = button(page, tostring(cap), 60)
        control:SetPoint("TOPLEFT", 20 + (i - 1) * 66, -218)
        control:SetScript("OnClick", function()
            bracket, bracketChosen = cap, true
            selectMode("pvp")
        end)
        bracketButtons[cap] = control
    end
    for i = 1, 4 do
        local control = button(page, "", 112)
        control:SetPoint("TOPLEFT", 20 + (i - 1) * 118, -90)
        control:SetScript("OnClick", function()
            spec = specIDs[i]
            for position, item in ipairs(specButtons) do item:SetEnabled(i ~= position) end
            refreshQuery()
        end)
        specButtons[i] = control
    end
    local function selectClass(value)
        class, spec = value, "any"
        specIDs = {}
        for id in pairs(class.specs) do specIDs[#specIDs + 1] = id end
        table.sort(specIDs)
        table.insert(specIDs, 1, "any")
        for i, control in ipairs(specButtons) do
            control:SetText(class.specs[specIDs[i]] or "Any spec")
            control:SetEnabled(i ~= 1)
        end
        for id, control in pairs(classButtons) do control:SetEnabled(id ~= class.id) end
        refreshQuery()
    end
    for i, choice in ipairs(gear.classes) do
        local control = button(classes, choice.name, 214)
        control:SetPoint("TOPLEFT", 16, -65 - (i - 1) * 34)
        control:SetScript("OnClick", function() selectClass(choice) end)
        classButtons[choice.id] = control
        if choice.id == playerClass then class = choice end
    end
    level:SetScript("OnTextChanged", function()
        if not updating then levelChosen = true end
        refreshQuery()
    end)
    pve:SetScript("OnClick", function() selectMode("pve") end)
    pvp:SetScript("OnClick", function() selectMode("pvp") end)
    copy:SetScript("OnClick", function()
        level:ClearFocus()
        if query then copyText("Copy gear search", query) end
    end)
    -- Follow level-ups on the next visit. A player planning ahead can override
    -- either value independently without the other one becoming stale.
    page:SetScript("OnShow", function()
        local now = currentLevel()
        if now == startLevel then return end
        startLevel = now
        if not bracketChosen then bracket = bracketFor(now) end
        if not levelChosen then
            updating = true
            level:SetText(tostring(now))
            updating = nil
        end
        selectMode(mode)
    end)
    page:SetScript("OnHide", function() level:ClearFocus() end)
    selectClass(class)
    selectMode(mode)
    classes:Hide()
    page:Hide()
    return page, classes
end

local function createBook()
    local f = CreateFrame("Frame", "PocketArchivistBook", UIParent, "BackdropTemplate")
    f:Hide()
    book = f
    f:SetSize(WIDTH, HEIGHT)
    f:SetScale(math.min(1, (UIParent:GetWidth() - 24) / WIDTH, (UIParent:GetHeight() - 24) / HEIGHT))
    local function restorePosition()
        f:ClearAllPoints()
        local pos = PocketArchivistPosition
        if type(pos) == "table" and type(pos.x) == "number" and type(pos.y) == "number" then
            f:SetPoint("CENTER", UIParent, "CENTER", pos.x * UIParent:GetWidth() / f:GetScale(),
                pos.y * UIParent:GetHeight() / f:GetScale())
        else
            f:SetPoint("CENTER")
        end
    end
    f.restorePosition = restorePosition
    restorePosition()
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local x, y = self:GetCenter()
        local cx, cy = UIParent:GetCenter()
        if x and y and cx and cy then
            PocketArchivistPosition = {x = (x * self:GetScale() - cx) / UIParent:GetWidth(),
                y = (y * self:GetScale() - cy) / UIParent:GetHeight()}
        end
    end)
    panel(f)
    tinsert(UISpecialFrames, "PocketArchivistBook")

    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 16, -10)
    icon:SetSize(26, 26)
    icon:SetTexture(BOOK_ICON)
    local name = font(f, "GameFontNormalLarge", GOLD)
    name:SetPoint("LEFT", icon, "RIGHT", 9, 0)
    name:SetText("Pocket Archivist")
    f.closeButton = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    f.closeButton:SetPoint("TOPRIGHT", -5, -5)
    f.closeButton:SetScript("OnClick", function() f:Hide() end)

    f.pages = CreateFrame("Frame", nil, f)
    f.pages:SetAllPoints()
    local index = paper(f.pages, 12, 247, 0.95)
    f.index = index
    f.lookupIndex = CreateFrame("Frame", nil, index)
    f.lookupIndex:SetAllPoints()
    f.entryActions = CreateFrame("Frame", nil, f.pages)
    f.entryActions:SetAllPoints()
    f.notebookButton = button(f.pages, "Notebook", 106)
    f.notebookButton:SetPoint("RIGHT", f.closeButton, "LEFT", -5, 0)
    f.helpButton = button(f.pages, "?", 30)
    f.helpButton:SetPoint("RIGHT", f.notebookButton, "LEFT", -5, 0)
    f.helpButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Help")
        GameTooltip:Show()
    end)
    f.helpButton:SetScript("OnLeave", GameTooltip_Hide)
    f.helpButton:SetScript("OnClick", function()
        if not f.helpMenu then f.helpMenu = createHelpMenu(f) end
        if f.helpMenu:IsShown() then f.helpMenu:Hide() else
            f.search:ClearFocus()
            f.copy:Hide()
            f.helpMenu:Show()
        end
    end)
    f.notebookButton:SetScript("OnClick", function()
        archive.Banners.Turn()
        if f.notebook and f.notebook:IsShown() then closeNotebook() return end
        setGearView(false)
        f.search:ClearFocus()
        f.copy:Hide()
        index:Hide()
        f.notebook = f.notebook or createNotebook(f)
        f.notebook:Show()
        f.notebook:Refresh()
        f.notebookButton:SetText("Back to index")
    end)
    f.back = button(f.entryActions, "Back", 54)
    f.back:SetPoint("RIGHT", f.helpButton, "LEFT", -5, 0)
    f.back:SetScript("OnClick", function()
        local view = table.remove(f.trail)
        if view then displayLookup(view)
        elseif f.demoReturn then f.demoReturn() end
    end)
    clearTrail()
    local right = paper(f.pages, 262, WIDTH - 274, 1)
    f.lookupRight = right
    f.kind, f.tabs = "Quest", {}
    for i, kind in ipairs({"Quest", "Item", "Npc"}) do
        local tab = button(index, labels[kind], 55)
        tab:SetPoint("TOPLEFT", 10 + (i - 1) * 58, -9)
        tab:SetEnabled(kind ~= f.kind)
        tab:SetScript("OnClick", function()
            setQuery(kind, f.search:GetText())
            f.search:SetFocus()
            f.search:HighlightText()
        end)
        f.tabs[kind] = tab
    end
    f.gearTab = button(index, "Gear", 55)
    f.gearTab:SetPoint("TOPLEFT", 184, -9)
    f.gearTab:SetScript("OnClick", function()
        if not f.gearPage then f.gearPage, f.gearClassList = createGearPage(f, index) end
        if f.helpMenu then f.helpMenu:Hide() end
        archive.Banners.Turn()
        setGearView(true)
    end)
    local input = CreateFrame("EditBox", "PocketArchivistSearch", f.lookupIndex, "InputBoxTemplate")
    input:SetSize(215, 26)
    input:SetPoint("TOPLEFT", 21, -37)
    input:SetAutoFocus(false)
    input:SetMaxLetters(100)
    f.search = input
    f.status = font(f.lookupIndex, "GameFontHighlightSmall", SEPIA)
    f.status:SetPoint("TOPLEFT", 16, -71)
    f.status:SetText("Enter a quest name or ID.")

    f.rows, f.blocks, f.matches, f.page = {}, {}, {}, 1
    for i = 1, ROWS do
        local row = indexRow(f.lookupIndex, i)
        row:SetScript("OnEnter", function(self)
            if i == 1 and f.demoHighlight then f.demoHighlight:Hide() end
            if f.kind == "Item" then showItemTooltip(self, self.questID) end
        end)
        row:SetScript("OnLeave", hideItemTooltip)
        row:SetScript("OnHide", hideItemTooltip)
        row:SetScript("OnClick", function()
            input:ClearFocus()
            selectEntry(row.questID, false, row.title:GetText())
            rememberSelection()
        end)
        row:Hide()
        f.rows[i] = row
    end
    indexPager(f.lookupIndex, f, function(delta) archive.Banners.Turn() showPage(f.page + delta) end)

    f.scroll = CreateFrame("ScrollFrame", "PocketArchivistScroll", right, "UIPanelScrollFrameTemplate")
    f.scroll:SetPoint("TOPLEFT", 21, -16)
    f.scroll:SetPoint("BOTTOMRIGHT", -32, 48)
    f.sheet = CreateFrame("Frame", nil, f.scroll)
    f.sheet:SetSize(right:GetWidth() - 57, 1)
    f.scroll:SetScrollChild(f.sheet)
    f.title = font(f.sheet, "QuestTitleFont", INK)
    f.title:SetPoint("TOPLEFT")
    f.title:SetWidth(f.sheet:GetWidth())
    f.titleHover = CreateFrame("Frame", nil, f.sheet)
    f.titleHover:SetPoint("TOPLEFT", f.title)
    f.titleHover:SetSize(1, 1)
    if f.titleHover.EnableMouseMotion then f.titleHover:EnableMouseMotion(true)
    else f.titleHover:EnableMouse(true) end
    f.titleHover:SetScript("OnEnter", function(self)
        if f.kind == "Item" then showItemTooltip(self, f.selected) end
    end)
    f.titleHover:SetScript("OnLeave", hideItemTooltip)
    f.titleHover:SetScript("OnHide", hideItemTooltip)
    f.titleHover:Hide()
    f.meta = font(f.sheet, "GameFontHighlightSmall", SEPIA)
    f.meta:SetWidth(f.sheet:GetWidth())
    f.link = button(right, "Wowhead link", 108)
    f.link:SetPoint("BOTTOMRIGHT", -12, 12)
    f.link:SetScript("OnClick", function() copyText("Copy Wowhead link", f.url) end)
    f.bookmark = button(right, "Bookmark", 100)
    f.bookmark:SetPoint("BOTTOMLEFT", 16, 12)
    f.bookmark:SetScript("OnClick", function()
        input:ClearFocus()
        local marked = archive.ToggleBookmark(f.kind, f.selected, f.entryTitle)
        f.bookmark:SetText(marked and "Unbookmark" or "Bookmark")
        rememberSelection()
        refreshNotebook()
    end)
    f.noteButton = button(right, "Add note", 78)
    f.noteButton:SetPoint("LEFT", f.bookmark, "RIGHT", 5, 0)
    f.noteButton:SetScript("OnClick", function()
        input:ClearFocus()
        f.copy:Hide()
        f.noteEditor = f.noteEditor or createNoteEditor(f)
        f.noteEditor:Open(f.kind, f.selected, f.entryTitle)
    end)
    f.reveal = button(right, "", 104)
    f.reveal:SetPoint("RIGHT", f.link, "LEFT", -6, 0)
    f.reveal:SetScript("OnClick", function()
        if not f.selected or not f.nextLevel then return end
        input:ClearFocus()
        f.level = f.nextLevel
        selectEntry(f.selected, true)
    end)
    f.mapButton = button(right, "Map", 60)
    f.mapButton:SetPoint("LEFT", f.noteButton, "RIGHT", 6, 0)
    f.mapButton:SetScript("OnClick", function()
        input:ClearFocus()
        f.copy:Hide()
        f.mapDialog = f.mapDialog or createMapDialog(f)
        f.mapDialog:Browse(f.farmIndex, f.mapChoices)
    end)
    f.clearPins = button(f.entryActions, "Clear map", 82)
    f.clearPins:SetPoint("RIGHT", f.back, "LEFT", -5, 0)
    f.clearPins:SetScript("OnClick", archive.Pins.Clear)
    archive.Pins.Changed = function()
        f.clearPins:SetShown(archive.Pins.Any())
        for _, block in ipairs(f.blocks) do
            if block.section then
                for _, control in pairs(block.controls or {}) do
                    if control:IsShown() then labelPin(control) end
                end
            end
        end
    end
    archive.Pins.Changed()
    f.shareButton = button(f.entryActions, "Share", 56)
    f.shareButton:SetPoint("RIGHT", f.clearPins, "LEFT", -5, 0)
    f.shareButton:SetScript("OnClick", function()
        if not f.selected then return end
        f.search:ClearFocus()
        f.copy:Hide()
        f.shareDialog = f.shareDialog or createShareDialog(f)
        f.shareDialog:Open()
    end)
    f.farming = button(f.entryActions, "Farming", 82)
    f.farming:SetHeight(26)
    f.farming:SetPoint("RIGHT", f.shareButton, "LEFT", -5, 0)
    f.farming:SetScript("OnClick", function()
        if not f.farmIndex then return end
        input:ClearFocus()
        f.copy:Hide()
        f.mapDialog = f.mapDialog or createMapDialog(f)
        f.mapDialog:Farm(f.farmIndex)
    end)
    f.ledgerButton = button(f.entryActions, "Ledger", 70)
    f.ledgerButton:SetPoint("RIGHT", f.farming, "LEFT", -5, 0)
    f.openLedger = function(recipe, listOnly)
        input:ClearFocus()
        f.copy:Hide()
        f.ledger = f.ledger or archive.Ledger.Create(f, opaquePanel, button, font, GOLD)
        f.ledger:Open(not listOnly and f.kind == "Item" and f.selected or nil, f.entryTitle)
        if recipe then f.ledger:Preview(recipe) end
    end
    f.ledgerButton:SetScript("OnClick", function() f.openLedger() end)
    f.copy = createCopyDialog(f)
    showPage(1)

    input:SetScript("OnTextChanged", function() search(0.12) end)
    input:SetScript("OnEscapePressed", function(self) self:ClearFocus() f:Hide() end)
    input:SetScript("OnEnterPressed", function(self)
        search(0)
        if f.query ~= "" then rememberLookup() end
        self:ClearFocus()
    end)
    f:SetScript("OnHide", function()
        if f.viewingMap or f:IsShown() then return end -- Hiding the game's UI is not a dismissal.
        archive.Banners.Close()
        if f.mapDialog then f.mapDialog:Hide() end
        if f.shareDialog then f.shareDialog:Hide() end
        if f.helpMenu then f.helpMenu:Hide() end
        if f.helpPopup then f.helpPopup:Hide() end
        if f.marksWarning then f.marksWarning:Hide() end
        if f.ledger then f.ledger:Hide() end
        leaveGuide()
        setGearView(false)
        input:ClearFocus()
        f.copy:Hide()
        if f.noteEditor then f.noteEditor:Hide() end
        closeNotebook()
        f:SetScript("OnUpdate", nil)
        f.pages:SetScript("OnUpdate", nil)
        clearTrail()
        f.query = nil
        archive.Guide.CheckWhenReady()
    end)
    return f
end

local function closePanels(window)
    if window.mapDialog then window.mapDialog:Hide() end
    if window.shareDialog then window.shareDialog:Hide() end
    if window.helpMenu then window.helpMenu:Hide() end
    if window.helpPopup then window.helpPopup:Hide() end
    if window.marksWarning then window.marksWarning:Hide() end
    if window.ledger then window.ledger:Hide() end
end

local function open(kind, query)
    if book and book.noteEditor and book.noteEditor:IsVisible() then
        archive.Chat("Finish editing your note before opening another entry.")
        return
    end
    if not archive.Connect() then
        archive.Chat("Install QuestieDB for WoW Forever and restart the game to open your quest log.")
        return
    end
    local window = book or createBook()
    window.viewingMap = nil
    closePanels(window)
    leaveGuide()
    if not window:IsShown() then archive.Banners.Open() end
    window:Show()
    window:Raise()
    window.copy:Hide()
    if window.noteEditor then window.noteEditor:Hide() end
    closeNotebook()
    archive.Banners.Mark()
    clearTrail()
    setQuery(kind, query)
    if query == "" then
        window.search:SetFocus()
    else
        window.search:ClearFocus()
        rememberLookup()
    end
end

local function returnToArchive()
    if book.query == nil then open("Quest", "") else leaveGuide() end
end

function archive.ShowGuide(view, automatic)
    if automatic and book and book:IsShown() then return false end
    local window = book or createBook()
    window.viewingMap = nil
    closePanels(window)
    if window.noteEditor and window.noteEditor:IsShown() then
        archive.Chat("Finish editing your note to open Help.")
        return false
    end
    if not window.guidePage then
        window.guidePage = createGuidePage(window)
        window.guidePage.accept:SetScript("OnClick", returnToArchive)
    end
    local page = window.guidePage
    if not page:IsShown() then page.initialLevel = archive.Guide.Level() end
    if page:IsVisible() and page.view ~= view then archive.Guide.Acknowledge(page.view) end
    if not window:IsShown() then archive.Banners.Open() end
    window:Show()
    window:Raise()
    window.search:ClearFocus()
    window.copy:Hide()
    window.pages:Hide()
    if page:IsShown() then archive.Banners.Turn() end
    page:Display(view, automatic)
    return true
end

function archive.OpenEntry(kind, id)
    open(kind, tostring(id))
end

function archive.OpenArchive()
    if book and book:IsShown() then
        if book.guidePage and book.guidePage:IsShown() then returnToArchive() end
        book:Raise()
        return
    end
    open("Quest", "")
end

function PocketArchivistToggle()
    if not book or not book:IsShown() then archive.OpenArchive()
    elseif book.guidePage and book.guidePage:IsShown() then returnToArchive()
    else book:Hide() end
end

local commands = {quest = "Quest", item = "Item", npc = "Npc"}
local function openBook(message)
    local text = archive.Trim(message)
    if text == "" then PocketArchivistToggle() return end
    if text:lower() == "clearpins" then archive.Pins.Clear() return end
    if text:lower() == "ledger" or text:lower() == "recipe" then
        if book and book.noteEditor and book.noteEditor:IsVisible() then
            archive.Chat("Finish editing your note to open the Ledger.")
            return
        end
        if book and book:IsShown() and book.pages:IsShown() then
            closePanels(book)
        else
            open("Quest", "")
        end
        if book and book:IsShown() and book.pages:IsShown() then
            book.openLedger(nil, true)
            if text:lower() == "recipe" then book.ledger:Preview() end
        end
        return
    end
    if text:lower() == "help" then archive.ShowGuide("welcome") return end
    if text:lower() == "updates" then archive.ShowGuide("updates") return end
    if text:lower() == "commands" then archive.ShowGuide("commands") return end
    if text:lower() == "hover" then PocketArchivistInspect() return end
    if text:lower() == "center" then
        PocketArchivistPosition = nil
        if book then book.restorePosition() end
        if not book or not book:IsShown() then open("Quest", "") end
        return
    end
    local word, rest = text:match("^(%S+)%s*(.*)$")
    local kind = commands[word:lower()]
    open(kind or "Quest", kind and rest or text)
end

SLASH_POCKETARCHIVIST1 = "/pa"
SLASH_POCKETARCHIVIST2 = "/pocketarchivist"
SlashCmdList.POCKETARCHIVIST = openBook

local function installQuestLogButton()
    local quests = QuestMapFrame and QuestMapFrame.QuestsFrame
    local details = quests and quests.DetailsFrame
    local header = details and details.BackFrame
    if not (header and header.BackButton) then return false end

    local shortcut = CreateFrame("Button", "PocketArchivistQuestLogButton", header, "SquareIconButtonTemplate")
    shortcut:SetSize(26, 26)
    shortcut:SetPoint("LEFT", header.BackButton, "RIGHT", 5, 0)
    shortcut:SetIcon(BOOK_ICON)
    shortcut.Icon:SetSize(18, 18)
    shortcut:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Open in Pocket Archivist")
        GameTooltip:Show()
    end)
    shortcut:SetScript("OnLeave", GameTooltip_Hide)
    shortcut:SetScript("OnClick", function()
        -- The details page owns this ID even when the tracker or map focuses another quest.
        local id = details.questID
        if id and id > 0 then archive.OpenEntry("Quest", id) end
    end)
    return true
end

if not installQuestLogButton() then
    EventUtil.ContinueOnAddOnLoaded("Blizzard_UIPanels_Game", installQuestLogButton)
end
