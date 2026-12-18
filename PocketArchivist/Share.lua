local _, archive = ...
local share = {}
archive.Share = share

-- Only plain text crosses into the native editor. Never parse a slash command.
local function plain(value)
    return archive.Trim(value:gsub("|cff174e60|Hpa:%a+:%d+|h(.-)|h|r", "%1")
        :gsub("[%c|]", " "):gsub("%s+", " "))
end

function share.Choices(book)
    local page = archive.ReadEntry(book.kind, book.selected, book.entryTitle, book.query)
    local choices, sources = {}, {}
    local function add(label, text, list)
        list = list or choices
        text = plain(text)
        if text ~= "" then list[#list+1] = {label=label, text=text} end
    end
    add("Name", page.title)
    -- Read a fresh entry before guidance filtering. Never take the displayed
    -- personal progress, notebook text or another player's data by default.
    for _, section in ipairs(page.blocks) do
        local heading = section.heading
        if section.sources then
            local pageNumber = 1
            for _, current in ipairs(book.blocks) do
                if current.section and current.section.sources and current.section.sources.id == section.sources.id then
                    pageNumber = math.max(1, current.sourcePage or 1)
                    break
                end
            end
            local first = (pageNumber-1)*archive.SourcePageSize + 1
            if section.note then add("Field notes", section.note) end
            for n=first, math.min(first+archive.SourcePageSize-1, section.sources.count) do
                add(heading .. " · Source " .. n, section.sources.name .. " — " ..
                    archive.SourceText(section.sources, n, n, true), sources)
            end
        elseif section.share or heading == "Objective" or heading == "Pick up" or heading == "Turn in" or heading == "Quest clue" then
            for line in section.body:gmatch("[^\n]+") do
                if heading == "Turn in" or heading == "Pick up" then
                    add(heading, (line:gsub(" — ", " in ", 1)))
                elseif heading == "Objective" or heading == "Field notes" or heading == "Quest clue" then
                    add(heading, line)
                else
                    add(heading, (section.copyLabel or heading) .. " — " .. line)
                end
            end
        end
    end
    for _, source in ipairs(sources) do choices[#choices+1] = source end
    return choices
end

function share.Draft(text, kind, target)
    local util = ChatFrameUtil
    if not (util and util.OpenChat and util.ChooseBoxForSend and DEFAULT_CHAT_FRAME) or InCombatLockdown() then
        return "Chat unavailable. Use Copy or try again after combat."
    end
    if text == "" or text:match("^%s*/") or text:find("[%c|]") then
        return "Use Copy to review this text manually."
    end
    if #text > 255 then return "Too long for chat. Use Copy and select a shorter passage." end
    if kind == "WHISPER" then
        target = archive.Trim(target)
        if target == "" or target:find("[%c|/]") then return "Enter the player's full name." end
    elseif kind == "CHANNEL" then
        local id, name = GetChannelName(target)
        if not id or id == 0 or name ~= target then return "Channel changed. Choose it again." end
        target = id
    elseif kind == "PARTY" then
        if not IsInGroup() then return "You are not in a group." end
    elseif kind == "RAID" then
        if not IsInRaid() then return "You are not in a raid." end
    elseif kind == "GUILD" then
        if not IsInGuild() then return "You are not in a guild." end
    elseif kind ~= "SAY" then return "Choose a destination." end
    local box = util.ChooseBoxForSend(DEFAULT_CHAT_FRAME)
    if not box or not box.SetChatType or not box.UpdateHeader or not box.SetChannelTarget or not box.SetTellTarget then
        return "This chat editor is unavailable. Use Copy."
    end
    if (util.GetActiveWindow and util.GetActiveWindow()) or box:GetText() ~= "" or box.setText == 1 then
        return "Finish or cancel your existing chat draft first."
    end
    if util.OpenChat(nil, DEFAULT_CHAT_FRAME) ~= box then return "Open chat manually and use Copy." end
    if kind == "WHISPER" then box:SetTellTarget(target)
    elseif kind == "CHANNEL" then box:SetChannelTarget(target) end
    box:SetChatType(kind)
    box:UpdateHeader()
    box:SetText(text)
    if box:GetText() ~= text then
        box:SetText("")
        box:ClearFocus()
        return "The chat editor could not fit this text. Use Copy."
    end
    box:SetCursorPosition(#text)
end
