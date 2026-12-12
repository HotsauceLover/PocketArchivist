local _, archive = ...
local kinds = {Quest = true, Item = true, Npc = true}
local RECENT_LIMIT = 8
archive.NoteLimit = 200

local function valid(page)
    return type(page) == "table" and kinds[page.kind] and type(page.id) == "number"
        and page.id > 0 and page.id == math.floor(page.id) and type(page.title) == "string"
        and (page.note == nil or type(page.note) == "string")
end

function archive.SavedPage(kind, id)
    if type(PocketArchivistNotebook) ~= "table" then return end
    local page = PocketArchivistNotebook[kind .. ":" .. id]
    if valid(page) and page.kind == kind and page.id == id then return page end
end

local function writeField(kind, id, title, field, value)
    local page = archive.SavedPage(kind, id)
    if not page and not value then return end
    if type(PocketArchivistNotebook) ~= "table" then PocketArchivistNotebook = {} end
    local key = kind .. ":" .. id
    page = page or {kind = kind, id = id}
    page.title, page[field] = title, value
    PocketArchivistNotebook[key] = (page.bookmarked or page.note) and page or nil
end

function archive.ToggleBookmark(kind, id, title)
    local page = archive.SavedPage(kind, id)
    local add = not (page and page.bookmarked)
    writeField(kind, id, title, "bookmarked", add or nil)
    return add
end

function archive.SaveNote(kind, id, title, text)
    text = archive.Trim(text:gsub("%c+", " "))
    if #text > archive.NoteLimit then
        -- Count UTF-8 characters so a long note never ends in half a letter.
        local count = 0
        for offset in text:gmatch("()[^\128-\191]") do
            count = count + 1
            if count > archive.NoteLimit then
                text = text:sub(1, offset - 1)
                break
            end
        end
    end
    writeField(kind, id, title, "note", text ~= "" and text or nil)
end

function archive.RememberPage(kind, id, title)
    local old = PocketArchivistRecent
    local newest = type(old) == "table" and old[1]
    if valid(newest) and newest.kind == kind and newest.id == id and newest.title == title then return end
    local recent = {{kind = kind, id = id, title = title}}
    if type(old) == "table" then
        for _, page in ipairs(old) do
            if valid(page) and (page.kind ~= kind or page.id ~= id) then
                recent[#recent + 1] = page
                if #recent == RECENT_LIMIT then break end
            end
        end
    end
    PocketArchivistRecent = recent
end

function archive.RememberedTitle(kind, id)
    local saved = archive.SavedPage(kind, id)
    if saved then return saved.title end
    if type(PocketArchivistRecent) == "table" then
        for _, page in ipairs(PocketArchivistRecent) do
            if valid(page) and page.kind == kind and page.id == id then return page.title end
        end
    end
end

function archive.NotebookPages(view)
    local result = {}
    if view == "Recent" then
        if type(PocketArchivistRecent) == "table" then
            for _, page in ipairs(PocketArchivistRecent) do
                if valid(page) then result[#result + 1] = page end
                if #result == RECENT_LIMIT then break end
            end
        end
        return result
    end
    if type(PocketArchivistNotebook) ~= "table" then return result end
    for _, page in pairs(PocketArchivistNotebook) do
        if valid(page) and ((view == "Bookmarks" and page.bookmarked) or (view == "Notes" and page.note)) then
            result[#result + 1] = page
        end
    end
    table.sort(result, function(a, b)
        local x, y = a.title:lower(), b.title:lower()
        if x ~= y then return x < y end
        if a.kind ~= b.kind then return a.kind < b.kind end
        return a.id < b.id
    end)
    return result
end
