local _, archive = ...
local pins = {}
archive.Pins = pins
local maps, provider, owner, lastKey
local active = {}
local template = "PocketArchivistMapPinTemplate"

-- QuestieDB ships numeric pairs as a Lua source string. Read only the data,
-- excluding the separate legacy instance-routing override table.
local function mapID(zone)
    if not maps then
        local db = archive.Connect()
        local zones = db and db.Support and db.Support.Get("ZoneDB")
        local data = zones and zones.private and zones.private.areaIdToUiMapId
        if type(data) == "table" then
            maps = data
        elseif type(data) == "string" then
            maps = {}
            for area, id in data:gmatch("\n%s*%[(%d+)%]%s*=%s*(%d+)") do
                maps[tonumber(area)] = tonumber(id)
            end
        else
            return
        end
    end
    local id = maps[zone]
    if id and id > 0 and C_Map and C_Map.GetMapInfo then
        local info = C_Map.GetMapInfo(id)
        if info and info.name then return id, info.name end
    end
end

-- Prefer widely separated samples when a zone has many recorded spawns.
-- Every marker is a real database point, including the example printed in the book.
local function samples(p)
    local result = {{p.x, p.y}}
    if not p.spawns then return result end
    local distances = {}
    while #result < 8 do
        local last, farthest, best = result[#result], nil, 0
        for i, xy in ipairs(p.spawns) do
            local x, y = xy[1], xy[2]
            if x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100 then
                local d = ((x - last[1]) * 1.5)^2 + (y - last[2])^2
                distances[i] = math.min(distances[i] or d, d)
                if distances[i] > best then best, farthest = distances[i], xy end
            end
        end
        if not farthest then break end
        result[#result + 1] = farthest
    end
    return result
end

function pins.Choices(book)
    local rows, seen = {}, {}
    local exact = book.level == 3
    local function collect(points, lines)
        if book.level == 1 or not book.selected then return end
        for _, p in ipairs(points or {}) do
            local id, area = mapID(p.zone)
            if id and not exact then
                if not seen[id] then
                    rows[#rows + 1] = {map = id, area = area, key = tostring(id), label = area}
                    seen[id] = true
                end
            elseif id and p.x and p.y and p.x >= 0 and p.x <= 100 and p.y >= 0 and p.y <= 100 then
                local line = p.line or 1
                local group = lines and lines[line]
                if lines and not group then group = {} lines[line] = group end
                local spots = samples(p)
                for _, xy in ipairs(spots) do
                    local key = ("%d:%.5f:%.5f"):format(id, xy[1], xy[2])
                    local row = seen[key]
                    if not row then
                        row = {map = id, area = area, key = key, label = p.label, compact = #spots > 1, x = xy[1], y = xy[2]}
                        rows[#rows + 1] = row
                        seen[key] = row
                    elseif not row.label:find(p.label, 1, true) then
                        row.label = row.label .. " / " .. p.label
                    end
                    if group and not group[key] then
                        group[key] = true
                        group[#group + 1] = row
                    end
                end
            end
        end
    end
    for _, b in ipairs(book.blocks) do
        b.pinLines = {}
        if b.section then collect(b.points, b.pinLines) end
    end
    collect(book.points)
    return rows
end

function pins.Any() return next(active) ~= nil end
function pins.Has(entry, row) return entry == owner and active[row.key] ~= nil end

local function refresh()
    if provider then provider:RefreshAllData() end
    if pins.Changed then pins.Changed() end
end

function pins.Clear()
    active, owner = {}, nil
    refresh()
end

function pins.Remove(row)
    active[row.key] = nil
    refresh()
end

PocketArchivistMapPinMixin = CreateFromMixins(MapCanvasPinMixin or {})
local pin = PocketArchivistMapPinMixin
-- Keep the default mouse handling on our own frames. The canvas default
-- calls SetPassThroughButtons, which is protected on this client.
function pin:CheckMouseButtonPassthrough() end
function pin:OnLoad()
    -- The default pin layer sits beneath both explored terrain and fog.
    self:UseFrameLevelType("PIN_FRAME_LEVEL_WAYPOINT_LOCATION")
    -- Draw the client's waypoint frame independently of the player's waypoint.
    local frame = self:CreateTexture(nil, "BACKGROUND")
    frame:SetAllPoints()
    frame:SetAtlas("Waypoint-MapPin-Untracked")
    local gem = self:CreateTexture(nil, "ARTWORK")
    gem:SetPoint("CENTER")
    gem:SetSize(12, 12)
    gem:SetColorTexture(1, 1, 1, 1)
    gem:SetGradient("VERTICAL", CreateColor(0, .60, .58), CreateColor(.32, 1, .92))
    -- Move each corner to the midpoint of the next edge.
    gem:SetVertexOffset(UPPER_LEFT_VERTEX, 6, 0)
    gem:SetVertexOffset(UPPER_RIGHT_VERTEX, 0, -6)
    gem:SetVertexOffset(LOWER_RIGHT_VERTEX, -6, 0)
    gem:SetVertexOffset(LOWER_LEFT_VERTEX, 0, 6)
end
function pin:OnAcquired(row)
    self.row = row
    -- Pooled pins must restore full size when reused for a single location.
    if row.compact then self:SetScalingLimits(1, .42, .72)
    else self:SetScalingLimits(1, 1, 1) end
    self:SetPosition(row.x / 100, row.y / 100)
end
function pin:OnMouseEnter()
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(self.row.label, 1, .82, .35, 1, true)
    GameTooltip:AddLine(("%s (%.1f, %.1f)"):format(self.row.area, self.row.x, self.row.y), 1, 1, 1)
    GameTooltip:AddLine("Pocket Archivist · Shift-click to remove", .7, .85, 1)
    GameTooltip:Show()
end
function pin:OnMouseLeave()
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end
function pin:OnMouseClickAction(button)
    if button == "LeftButton" and IsShiftKeyDown() then
        self:OnMouseLeave()
        pins.Remove(self.row)
    end
end

local function attach(map)
    if provider then return true end
    if not (MapCanvasDataProviderMixin and pin.SetPosition and map.AddDataProvider
            and map.AcquirePin and map.RemoveAllPinsByTemplate) then return false end
    provider = CreateFromMixins(MapCanvasDataProviderMixin)
    function provider:RemoveAllData()
        self:GetMap():RemoveAllPinsByTemplate(template)
    end
    function provider:RefreshAllData()
        self:RemoveAllData()
        local canvas = self:GetMap()
        if not canvas:IsShown() then return end
        local id = canvas:GetMapID()
        for _, row in pairs(active) do
            if row.map == id then canvas:AcquirePin(template, row) end
        end
    end
    map:AddDataProvider(provider)
    return true
end

local function entryKey(book)
    return book.kind .. ":" .. book.selected
end

function pins.AllPinned(book, rows)
    for _, row in ipairs(rows) do
        if not pins.Has(entryKey(book), row) then return false end
    end
    return #rows > 0
end

local function place(book, rows)
    if not WorldMapFrame or not attach(WorldMapFrame) then
        archive.Chat("Map pins are unavailable on this client.")
        return
    end
    local entry = entryKey(book)
    if owner ~= entry then active, owner = {}, entry end
    lastKey = rows[1].key
    for _, row in ipairs(rows) do active[row.key] = row end
    refresh()
end

function pins.Toggle(book, rows)
    if pins.AllPinned(book, rows) then
        for _, row in ipairs(rows) do active[row.key] = nil end
        refresh()
    else
        place(book, rows)
    end
end

function pins.FirstActive(book)
    if owner == entryKey(book) then
        if active[lastKey] then return active[lastKey] end
        for _, row in pairs(active) do return row end
    end
end

function pins.Open(book, rows)
    if InCombatLockdown() then archive.Chat("Open the map after combat.") return end
    local first = rows[1]
    if not first or not OpenWorldMap then return end
    OpenWorldMap(first.map)
    local map = WorldMapFrame
    if not map or not map:IsShown() or map:GetMapID() ~= first.map then
        archive.Chat("This map is unavailable.")
        return
    end
    if first.x then place(book, rows) end
    if not book.mapHooked then
        map:HookScript("OnHide", function()
            if book.viewingMap then
                book.viewingMap = nil
                book:Show()
                archive.QueueBookRefresh()
            end
        end)
        book.mapHooked = true
    end
    book.mapDialog:Hide()
    book.viewingMap = true
    book:Hide()
end
