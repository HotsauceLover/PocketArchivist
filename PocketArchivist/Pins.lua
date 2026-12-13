local _, archive = ...
local pins = {}
archive.Pins = pins
local maps, provider, owner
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

-- Resolve only the source page on screen, with one marker per distinct spot.
function pins.Choices(book)
    local rows, seen = {}, {}
    if book.level == 1 or not book.selected then return rows end
    local function collect(points)
        for _, p in ipairs(points or {}) do
            local id, area = mapID(p.zone)
            local exact = book.level == 3
            if id and (not exact or (p.x and p.y and p.x >= 0 and p.x <= 100 and p.y >= 0 and p.y <= 100)) then
                local key = exact and ("%d:%.5f:%.5f"):format(id, p.x, p.y) or tostring(id)
                local row = seen[key]
                if not row then
                    row = {map = id, area = area, key = key, label = exact and p.label or area}
                    if exact then row.x, row.y = p.x, p.y end
                    rows[#rows + 1] = row
                    seen[key] = row
                elseif exact and not row.label:find(p.label, 1, true) then
                    row.label = row.label .. " / " .. p.label
                end
            end
        end
    end
    for _, b in ipairs(book.blocks) do
        if b.section then collect(b.points) end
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
    self:SetScalingLimits(1, 1, 1)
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
    if first.x then
        if not attach(map) then archive.Chat("Map pins are unavailable on this client.") return end
        local entry = book.kind .. ":" .. book.selected
        if owner ~= entry then active, owner = {}, entry end
        for _, row in ipairs(rows) do active[row.key] = row end
        refresh()
    end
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
