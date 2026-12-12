local _, archive = ...
local book
local ROWS, WIDTH, HEIGHT = 8, 784, 500
local SOURCE_PAGE_SIZE = 24
local BOOK_ICON = "Interface\\Icons\\INV_Misc_Book_09"
local INK = {0.16, 0.10, 0.06}
local SEPIA = {0.33, 0.21, 0.12}
local GOLD = {1.00, 0.81, 0.44}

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

local function copyText(title, value)
    local dialog = book.copy
    dialog.label:SetText(title)
    dialog:Show()
    dialog.edit:SetText(value)
    dialog.edit:SetFocus()
    dialog.edit:HighlightText()
end

local function createCopyDialog(parent)
    local dialog = CreateFrame("Frame", "PocketArchivistCopy", parent, "BackdropTemplate")
    dialog:SetSize(410, 112)
    dialog:SetPoint("CENTER")
    dialog:SetFrameStrata("DIALOG")
    dialog:SetFrameLevel(parent:GetFrameLevel() + 20)
    dialog:EnableMouse(true)
    panel(dialog)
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
    help:SetText(IsMacClient and IsMacClient() and "Press Command+C to copy." or "Press Ctrl+C to copy.")
    local done = button(dialog, "Done", 68)
    done:SetPoint("BOTTOMRIGHT", -14, 14)
    done:SetScript("OnClick", function() dialog:Hide() end)
    dialog:SetScript("OnHide", function() edit:ClearFocus() end)
    dialog:Hide()
    return dialog
end

local function detailBlock(n)
    local block = book.blocks[n]
    if block then return block end
    local parent = book.sheet
    block = CreateFrame("Frame", nil, parent)
    block.heading = font(block, "GameFontNormal", SEPIA)
    block.body = font(block, "GameFontHighlight", INK)
    block.body:SetSpacing(2)
    block.copy = button(block, "Copy", 48)
    block.copy:SetPoint("TOPRIGHT", 0, 2)
    block.copy:SetScript("OnClick", function() copyText("Copy directions", block.shareText) end)
    book.blocks[n] = block
    return block
end

local function layoutEntry()
    local used = math.ceil(book.title:GetStringHeight()) + 6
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
        if b.more and b.more:IsShown() then headingWidth = headingWidth - b.more:GetWidth() - 5 end
        b.heading:SetWidth(headingWidth)
        b.heading:SetPoint("TOPLEFT")
        local bodyTop = math.max(b.copy:IsShown() and 20 or 0, math.ceil(b.heading:GetStringHeight())) + 3
        if b.pager and b.pager:IsShown() then
            b.pager:SetPoint("TOPLEFT", 0, -bodyTop)
            bodyTop = bodyTop + b.pager:GetHeight() + 4
        end
        b.body:ClearAllPoints()
        b.body:SetPoint("TOPLEFT", 0, -bodyTop)
        b.body:SetWidth(width)
        local height = bodyTop + math.ceil(b.body:GetStringHeight())
        b:SetHeight(height)
        used = used + height + 14
    end
    book.sheet:SetHeight(math.max(1, used))
end

local function displaySources(b, number)
    local section = b.section
    local sources = section.sources
    b.sourcePage = number
    if number == 0 then
        b.more:SetText(("Show %d sources"):format(sources.count))
        b.body:SetText(section.body)
        b.shareText = section.share
    else
        b.more:SetText("Show fewer")
        local first = (number - 1) * SOURCE_PAGE_SIZE + 1
        local last = math.min(number * SOURCE_PAGE_SIZE, sources.count)
        local text = archive.SourceText(sources, first, last)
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
    book.copy:Hide()
    displaySources(b, number)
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

local function selectQuest(id)
    book.copy:Hide()
    book.selected = id
    for _, row in ipairs(book.rows) do row.mark:SetShown(id ~= nil and row.questID == id) end
    for _, b in ipairs(book.blocks) do
        b:Hide()
        b.section = nil
    end
    book.scroll:SetVerticalScroll(0)
    book.link:SetEnabled(id ~= nil)
    if not id then
        book.title:SetText("")
        book.meta:SetText("")
        book.sheet:SetHeight(1)
        book.url = nil
        return
    end

    local page = archive.ReadQuest(id)
    book.url = page.url
    book.title:SetText(page.title)
    book.meta:SetText(page.meta)
    for i, section in ipairs(page.blocks) do
        local b = detailBlock(i)
        b:Show()
        b.section = section
        b.heading:SetText(section.heading)
        b.copy:SetShown(section.share ~= nil)
        if section.sources then
            addSourceControls(b, section.sources.count)
            b.more:Show()
            displaySources(b, 0)
        else
            if b.more then b.more:Hide() end
            if b.pager then b.pager:Hide() end
            b.body:SetText(section.body)
            b.shareText = section.share
        end
    end
    layoutEntry()
end

local function showPage(number)
    local matches = book.matches
    local pages = math.ceil(#matches / ROWS)
    book.page = math.max(1, math.min(number, pages))
    local offset = (book.page - 1) * ROWS
    for i, row in ipairs(book.rows) do
        local match = matches[offset + i]
        row.questID = match and match.id
        row:SetShown(match ~= nil)
        if match then
            row.title:SetText(match.title)
            row.sub:SetText(archive.Summary(match.id))
        end
    end
    book.prev:SetEnabled(book.page > 1)
    book.next:SetEnabled(book.page < pages)
    book.count:SetText(pages > 0 and ("%d / %d"):format(book.page, pages) or "")
    selectQuest(matches[offset + 1] and matches[offset + 1].id)
end

local function search(wait)
    local query = archive.Trim(book.search:GetText())
    book:SetScript("OnUpdate", nil)
    book.matches = {}
    showPage(1)
    if query == "" then
        book.status:SetText("Enter a quest name or ID.")
        return
    end
    book.status:SetText("Searching…")
    local step = archive.NewSearch(query)
    book:SetScript("OnUpdate", function(self, elapsed)
        wait = wait - elapsed
        if wait > 0 then return end
        local result = step()
        if result then
            self:SetScript("OnUpdate", nil)
            self.matches = result
            if #result == 0 then
                self.status:SetText(query:match("^#?%d+$") and "Quest ID missing from QuestieDB." or "No matching quests.")
            else
                self.status:SetText(("%d %s"):format(#result, #result == 1 and "quest" or "quests"))
            end
            showPage(1)
        end
    end)
end

local function createBook()
    local f = CreateFrame("Frame", "PocketArchivistBook", UIParent, "BackdropTemplate")
    book = f
    f:SetSize(WIDTH, HEIGHT)
    f:SetPoint("CENTER")
    f:SetScale(math.min(1, (UIParent:GetWidth() - 24) / WIDTH, (UIParent:GetHeight() - 24) / HEIGHT))
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    panel(f)
    tinsert(UISpecialFrames, "PocketArchivistBook")

    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 16, -10)
    icon:SetSize(26, 26)
    icon:SetTexture(BOOK_ICON)
    local name = font(f, "GameFontNormalLarge", GOLD)
    name:SetPoint("LEFT", icon, "RIGHT", 9, 0)
    name:SetText("Pocket Archivist")
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -5, -5)
    close:SetScript("OnClick", function() f:Hide() end)

    local index = paper(f, 12, 247, 0.95)
    local right = paper(f, 262, WIDTH - 274, 1)
    local label = font(index, "GameFontNormalLarge", INK)
    label:SetPoint("TOPLEFT", 15, -13)
    label:SetText("Quest index")
    local input = CreateFrame("EditBox", "PocketArchivistSearch", index, "InputBoxTemplate")
    input:SetSize(215, 26)
    input:SetPoint("TOPLEFT", 21, -37)
    input:SetAutoFocus(false)
    input:SetMaxLetters(100)
    f.search = input
    f.status = font(index, "GameFontHighlightSmall", SEPIA)
    f.status:SetPoint("TOPLEFT", 16, -71)
    f.status:SetText("Enter a quest name or ID.")

    f.rows, f.blocks, f.matches, f.page = {}, {}, {}, 1
    for i = 1, ROWS do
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
        row:SetScript("OnClick", function() input:ClearFocus() selectQuest(row.questID) end)
        row:Hide()
        f.rows[i] = row
    end
    f.prev, f.next = button(index, "Prev", 55), button(index, "Next", 55)
    f.prev:SetPoint("BOTTOMLEFT", 14, 12)
    f.next:SetPoint("BOTTOMRIGHT", -14, 12)
    f.prev:SetScript("OnClick", function() showPage(f.page - 1) end)
    f.next:SetScript("OnClick", function() showPage(f.page + 1) end)
    f.count = font(index, "GameFontNormalSmall", SEPIA)
    f.count:SetPoint("CENTER", index, "BOTTOM", 0, 23)
    index:EnableMouseWheel(true)
    index:SetScript("OnMouseWheel", function(_, delta)
        if delta < 0 and f.next:IsEnabled() then showPage(f.page + 1)
        elseif delta > 0 and f.prev:IsEnabled() then showPage(f.page - 1) end
    end)

    f.scroll = CreateFrame("ScrollFrame", "PocketArchivistScroll", right, "UIPanelScrollFrameTemplate")
    f.scroll:SetPoint("TOPLEFT", 21, -16)
    f.scroll:SetPoint("BOTTOMRIGHT", -32, 48)
    f.sheet = CreateFrame("Frame", nil, f.scroll)
    f.sheet:SetSize(right:GetWidth() - 57, 1)
    f.scroll:SetScrollChild(f.sheet)
    f.title = font(f.sheet, "QuestTitleFont", INK)
    f.title:SetPoint("TOPLEFT")
    f.title:SetWidth(f.sheet:GetWidth())
    f.meta = font(f.sheet, "GameFontHighlightSmall", SEPIA)
    f.meta:SetWidth(f.sheet:GetWidth())
    f.link = button(right, "Wowhead link", 108)
    f.link:SetPoint("BOTTOMRIGHT", -12, 12)
    f.link:SetScript("OnClick", function() copyText("Copy Wowhead link", f.url) end)
    f.copy = createCopyDialog(f)
    showPage(1)

    input:SetScript("OnTextChanged", function() search(0.12) end)
    input:SetScript("OnEscapePressed", function(self) self:ClearFocus() f:Hide() end)
    input:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    f:SetScript("OnHide", function() input:ClearFocus() f.copy:Hide() end)
    return f
end

local function openBook(message)
    if not archive.Connect() then
        print("Pocket Archivist needs an updated QuestieDB for WoW Forever. Install the Forever release and restart WoW.")
        return
    end
    local query = archive.Trim(message)
    if book and book:IsShown() and query == "" then
        book:Hide()
        return
    end
    local window = book or createBook()
    window:Show()
    window:Raise()
    window.copy:Hide()
    if query ~= "" then
        window.search:SetText(query)
        window.search:ClearFocus()
    else
        window.search:SetFocus()
        window.search:HighlightText()
    end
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
        if id and id > 0 then openBook(tostring(id)) end
    end)
    return true
end

if not installQuestLogButton() then
    EventUtil.ContinueOnAddOnLoaded("Blizzard_UIPanels_Game", installQuestLogButton)
end
