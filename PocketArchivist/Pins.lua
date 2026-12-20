local _, archive = ...
local pins = {}
archive.Pins = pins
local maps, provider, owner, lastKey
local active = {}
-- A preview is scoped to one map visit. Never change the selected entry,
-- its hidden markers, or the source rows held by the farming index.
local preview = {}
local gold = {low={.84,.38,.02}, high={1,.95,.35}, shade={1,.68,.09,.45}}
local areaTemplate = "PocketArchivistAreaTemplate"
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

function pins.PlayerArea(spawns)
    if not (spawns and C_Map and C_Map.GetBestMapForUnit) then return end
    local current = C_Map.GetBestMapForUnit("player")
    if not current then return end
    for zone in pairs(spawns) do
        if type(zone) == "number" and mapID(zone) == current then return zone end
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

-- Use actual sampled positions as anchors. Never bridge gaps between distant
-- populations. Each patch needs three different records within a small radius.
-- The eight-anchor limit bounds this work to eight passes over the source.
local function addHabitat(group, p, id, area, spots)
    if not p.habitat or not p.spawns or #spots < 3 then return end
    local patches = {}
    for _, center in ipairs(spots) do
        local x, y = center[1], center[2]
        local covered = false
        for _, patch in ipairs(patches) do
            if ((x - patch.x)*1.5)^2 + (y - patch.y)^2 <= patch.radius^2 then
                covered = true
                break
            end
        end
        if not covered then
            local second, third, sx, sy = math.huge, math.huge
            for _, point in ipairs(p.spawns) do
                local a, b = point[1], point[2]
                if a and b and a >= 0 and b >= 0 and a <= 100 and b <= 100 then
                    local d = ((x-a)*1.5)^2 + (y-b)^2
                    if d > 0 and (a ~= sx or b ~= sy) then
                        if d < second then
                            third, second, sx, sy = second, d, a, b
                        elseif d < third then
                            third = d
                        end
                    end
                end
            end
            if third <= 4^2 then
                local key = ("area:%s:%d:%.5f:%.5f"):format(p.habitat, id, x, y)
                local row = {key=key, map=id, area=area, x=x, y=y, label=p.label,
                    radius=math.max(1.6, math.sqrt(third) + .7)}
                patches[#patches+1] = row
                group[#group+1] = row
                group.hasArea = true
            end
        end
    end
    return patches
end

local function inside(patches, x, y)
    if not patches then return false end
    for _, patch in ipairs(patches) do
        if ((x - patch.x)*1.5)^2 + (y - patch.y)^2 <= patch.radius^2 then return true end
    end
    return false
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
                -- Map keeps exact points even if the inline action shades a cluster.
                local patches = group and addHabitat(group, p, id, area, spots)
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
                    if group and not group[key] and not inside(patches, xy[1], xy[2]) then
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

-- Index one item's sources in batches. Stop after the first usable source
-- until the player explicitly asks for the complete zone list.
function pins.FarmIndex(sources)
    local db = archive.Connect()
    local item, reports = sources.id, sources.reports
    local npc = sources.npc
    local cloth, classic
    if not npc then
        sources = archive.Paths.Sources(sources, db)
        sources, cloth, classic = archive.Cloth.Sources(sources, db)
    end
    local index = {zones = {}, cloth = cloth, classic = classic, npc = npc, dropDate = reports and archive.dropDate}
    local byMap, group, cursor, names = {}, 1, 1, {}
    function index:Scan(limit, firstOnly)
        local start = debugprofilestop and debugprofilestop()
        while sources[group] and limit > 0 do
            local kind = sources[group].kind
            local id = sources[group].ids[cursor]
            if not id or (kind.field ~= "objectDrops" and kind.field ~= "npcDrops") then
                group, cursor = group + 1, 1
            else
                cursor, limit = cursor + 1, limit - 1
                local entity = db[kind.entity]
                local name = sources[group].classic and entity.name(id)
                local spawns = (not sources[group].classic or name) and entity.spawns(id)
                for zone, coords in pairs(spawns or {}) do
                    if type(zone) == "number" and zone > 0 then
                        if names[zone] == nil then
                            local map, area = mapID(zone)
                            names[zone] = map and {map=map, area=area} or false
                        end
                        local info = names[zone]
                        if info then
                            for _, xy in ipairs(coords) do
                                local x, y = xy[1], xy[2]
                                if x and y and x >= 0 and y >= 0 and x <= 100 and y <= 100 then
                                    local entry = byMap[info.map]
                                    if not entry then
                                        entry = {map=info.map, label=info.area, sources={}}
                                        byMap[info.map] = entry
                                        self.zones[#self.zones+1] = entry
                                    end
                                    name = name or entity.name(id) or (kind.entity .. " #" .. id)
                                    local list = entry.sources
                                    list[#list+1] = {zone=zone, map=info.map,
                                        creatureID=kind.field == "npcDrops" and id or nil,
                                        report=kind.field == "npcDrops" and reports and reports[id] or nil,
                                        node=kind.entity == "Object" and archive.Paths.IsNode(item,id),
                                        category=kind.entity == "Object" and 2 or 3,
                                        sourceKey=kind.field .. ":" .. id .. ":" .. zone, x=x, y=y, spawns=coords,
                                        label=name, detail=npc and "Recorded creature spawns" or sources[group].classic and "Classic drop report · Forever location" or kind.entity == "Object" and "World object" or "Creature drop",
                                        habitat=kind.field .. ":" .. id}
                                    break
                                end
                            end
                        end
                    end
                end
                if firstOnly and #self.zones > 0 then break end
                if start and debugprofilestop() - start >= 2 then break end
            end
        end
        self.done = not sources[group]
    end
    -- Cache missing reports too. The Creatures filter compares rates without
    -- sampling any pins. Other filters check rates only inside the selected zone.
    function index:Rate(source)
        if not npc and item and source.creatureID then
            if source.rate == nil then
                source.rate = source.report and source.report.rate
                    or archive.Cloth.ReportedRate(db, item, source.creatureID) or false
            end
            return source.rate or nil
        end
    end
    function index:HasRates(zone)
        if zone.hasRates == nil then
            zone.hasRates = false
            for _, source in ipairs(zone.sources) do
                if self:Rate(source) then
                    zone.hasRates = true
                    break
                end
            end
        end
        return zone.hasRates
    end
    -- Creature estimates follow the ID across zones. Shape counts are local.
    function index:Describe(source, shapesOnly)
        if not source.creatureID then return source.detail end
        if source.description then return shapesOnly and source.shapes or source.description end
        local rows = pins.FarmRows(source)
        local areas = 0
        for _, marker in ipairs(rows) do
            if marker.radius then areas = areas + 1 end
        end
        local count = #rows - areas
        local shapes = {}
        if areas > 0 then shapes[1] = areas .. (areas == 1 and " area" or " areas") end
        if count > 0 then shapes[#shapes+1] = count .. (count == 1 and " pin" or " pins") end
        local detail = source.detail
        if not npc then
            local rate = self:Rate(source)
            detail = "Drop rate unknown"
            if source.report then
                detail = archive.Drops.Label(source.report)
            elseif rate then
                detail = pins.RateText(rate) .. " reported in Classic"
            end
        end
        source.shapes = #rows > 0 and table.concat(shapes, ", ") or source.detail
        source.description = #rows > 0 and (detail .. " · " .. source.shapes) or detail
        return shapesOnly and source.shapes or source.description
    end
    function index:Sort()
        local current = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        for _, zone in ipairs(self.zones) do
            zone.current = zone.map == current
        end
        table.sort(self.zones, function(a,b)
            if a.current ~= b.current then return a.current end
            if a.label ~= b.label then return a.label < b.label end
            return a.map < b.map
        end)
        return self.zones
    end
    return index
end

-- Reuse the inline marker sampler without changing the open book's guidance.
function pins.FarmRows(source)
    local block = {section=true, points={source}}
    pins.Choices({level=3, selected=true, blocks={block}})
    return block.pinLines[1] or {}
end

-- The selection is session-only. Keep references to QuestieDB records and
-- build markers for just the displayed zone, even with all zones selected.
local route
local routeTemplate = "PocketArchivistPathTemplate"
local selected, hidden, rendered = {}, {}, {}
local renderedMap, lastMap
local function reset(entry)
    if owner ~= entry or not entry then route = nil end
    active, owner, lastKey, lastMap = {}, entry, nil, nil
    selected, hidden, rendered, renderedMap = {}, {}, {}, nil
end

function pins.RateText(rate)
    local text = rate < 0.1 and "<0.1" or rate == 100 and "100"
        or rate > 99.9 and ">99.9" or ("%.1f"):format(rate):gsub("%.0$", "")
    return text .. "%"
end

-- Avoid comparing a Classic estimate or a one-off observation directly
-- against a better sampled Forever rate. Unknowns remain selectable.
local function evidence(row)
    if row.report then return row.report.few and 2 or 3 end
    return row.rate and 1 or 0
end

local function byRate(a,b)
    if a.current ~= b.current then return a.current end
    local first, second = evidence(a), evidence(b)
    if first ~= second then return first > second end
    local left, right = a.rate or 0, b.rate or 0
    if left ~= right then return left > right end
    if a.report and b.report and a.report.sample ~= b.report.sample then
        return a.report.sample > b.report.sample
    end
    if a.label ~= b.label then return a.label < b.label end
    return (a.sourceKey or a.map) < (b.sourceKey or b.map)
end

function pins.FarmChoices(index, filter)
    local zones, all = {}, {}
    local hasRates, creatures = false, 0
    local ranked = filter == 3 and index.byRate and not index.npc
    for _, zone in ipairs(index:Sort()) do
        local sources, hasCreatures = {}, false
        for _, source in ipairs(zone.sources) do
            if filter == 1 or source.category == filter then
                if source.creatureID then
                    hasCreatures = true
                    creatures = creatures + 1
                end
                sources[#sources+1] = source
                all[#all+1] = source
            end
        end
        if #sources > 0 then
            local peak
            if ranked then
                for _, source in ipairs(sources) do
                    local rate = index:Rate(source)
                    if rate and (not peak or byRate(source, peak)) then peak = source end
                end
                if peak then
                    hasRates = true
                    table.sort(sources, byRate)
                end
            end
            zones[#zones+1] = {map=zone.map, label=zone.label, current=zone.current,
                sources=sources, hasCreatures=hasCreatures, rate=peak and peak.rate, report=peak and peak.report}
        end
    end
    -- Sort view copies only. Keep bulk selections and default ordering intact.
    if hasRates then table.sort(zones, byRate) end
    return zones, all, hasRates, creatures > 1
end

local function farmMarkers(id)
    if id == renderedMap then return rendered end
    renderedMap, rendered = id, {}
    for _, source in pairs(selected[id] or {}) do
        for _, row in ipairs(pins.FarmRows(source)) do
            if not hidden[row.key] then
                local old = rendered[row.key]
                if not old then
                    rendered[row.key] = row
                elseif not old.label:find(row.label, 1, true) then
                    old.label = old.label .. " / " .. row.label
                end
            end
        end
    end
    return rendered
end

function pins.Any() return route ~= nil or next(active) ~= nil or next(selected) ~= nil end
function pins.Has(entry, row) return entry == owner and active[row.key] ~= nil end

local function refresh()
    if provider then provider:RefreshAllData() end
    if pins.Changed then pins.Changed() end
end

-- Keep both themes local to the archive. The player's own waypoint is untouched.
local palettes = {
    amethyst = {low={.36,.06,.78}, high={.91,.73,1}, shade={.57,.20,.92,.32}, hint={.86,.75,1}},
    teal = {low={0,.60,.58}, high={.32,1,.92}, shade={0,.79,.74,.32}, hint={.7,.85,1}},
}

function pins.Color()
    local key = archive.Guide.Settings().mapColor
    return palettes[key] and key or "amethyst"
end

function pins.SetColor(key)
    if not palettes[key] or key == pins.Color() then return end
    archive.Guide.Settings().mapColor = key
    if provider then provider:RefreshAllData() end
end

local function tint(gem, palette)
    palette.bottom = palette.bottom or CreateColor(unpack(palette.low))
    palette.top = palette.top or CreateColor(unpack(palette.high))
    gem:SetGradient("VERTICAL", palette.bottom, palette.top)
end

function pins.Clear()
    preview = {}
    reset(nil)
    refresh()
end

function pins.Remove(row)
    if rendered[row.key] then
        hidden[row.key] = row.map
        rendered[row.key] = nil
    end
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
    self.gem = pins.Diamond(self)
end

function pins.Diamond(self)
    -- Draw the client's waypoint frame independently of the player's waypoint.
    local frame = self:CreateTexture(nil, "BACKGROUND")
    frame:SetAllPoints()
    frame:SetAtlas("Waypoint-MapPin-Untracked")
    local gem = self:CreateTexture(nil, "ARTWORK")
    gem:SetPoint("CENTER")
    gem:SetSize(12, 12)
    gem:SetColorTexture(1, 1, 1, 1)
    -- Move each corner to the midpoint of the next edge.
    gem:SetVertexOffset(UPPER_LEFT_VERTEX, 6, 0)
    gem:SetVertexOffset(UPPER_RIGHT_VERTEX, 0, -6)
    gem:SetVertexOffset(LOWER_RIGHT_VERTEX, -6, 0)
    gem:SetVertexOffset(LOWER_LEFT_VERTEX, 0, 6)
    return gem
end

function pins.Sample(parent, key)
    local palette = palettes[key]
    local background = parent:CreateTexture(nil, "BACKGROUND", nil, -2)
    background:SetAllPoints()
    background:SetColorTexture(.90, .75, .49, 1)
    local shade = parent:CreateTexture(nil, "BACKGROUND", nil, -1)
    shade:SetAllPoints()
    shade:SetColorTexture(unpack(palette.shade))
    local icon = CreateFrame("Frame", nil, parent)
    icon:SetSize(30,30)
    icon:SetPoint("CENTER")
    tint(pins.Diamond(icon), palette)
end

function pin:OnAcquired(row)
    tint(self.gem, row.preview and gold or palettes[pins.Color()])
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
    if self.row.preview then
        GameTooltip:AddLine("Preview · Clears when the map closes", 1, .82, .35)
    else
        GameTooltip:AddLine("Pocket Archivist · Shift-click to remove", unpack(palettes[pins.Color()].hint))
    end
    GameTooltip:Show()
end
function pin:OnMouseLeave()
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end
function pin:OnMouseClickAction(button)
    if not self.row.preview and button == "LeftButton" and IsShiftKeyDown() then
        self:OnMouseLeave()
        pins.Remove(self.row)
    end
end

-- The canvas scales the patch with the terrain. Leave all mouse input to
-- native objectives and the clickable diamonds above it.
PocketArchivistAreaMixin = CreateFromMixins(MapCanvasPinMixin or {})
local patch = PocketArchivistAreaMixin
function patch:CheckMouseButtonPassthrough() end
function patch:OnLoad()
    self:UseFrameLevelType("PIN_FRAME_LEVEL_WAYPOINT_LOCATION")
    self:SetIgnoreGlobalPinScale(true)
    self:EnableMouse(false)
    local fill = self:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    self.fill = fill
    local mask = self:CreateMaskTexture()
    mask:SetAllPoints()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    fill:AddMaskTexture(mask)
end
function patch:OnCanvasSizeChanged()
    if not self.row then return end
    local canvas = self:GetMap():GetCanvas()
    local size = self.row.radius / 50
    self:SetSize(canvas:GetWidth() * size / 1.5, canvas:GetHeight() * size)
    self:SetPosition(self.row.x / 100, self.row.y / 100)
end
function patch:OnAcquired(row)
    self.fill:SetColorTexture(unpack((row.preview and gold or palettes[pins.Color()]).shade))
    self.row = row
    self:OnCanvasSizeChanged()
end

local function attach(map)
    if provider then return true end
    if not (MapCanvasDataProviderMixin and pin.SetPosition and map.AddDataProvider
            and map.AcquirePin and map.RemoveAllPinsByTemplate) then return false end
    provider = CreateFromMixins(MapCanvasDataProviderMixin)
    function provider:RemoveAllData()
        self:GetMap():RemoveAllPinsByTemplate(template)
        self:GetMap():RemoveAllPinsByTemplate(areaTemplate)
        self:GetMap():RemoveAllPinsByTemplate(routeTemplate)
    end
    function provider:RefreshAllData()
        self:RemoveAllData()
        local canvas = self:GetMap()
        if not canvas:IsShown() then return end
        local id = canvas:GetMapID()
        if route and route.map == id then
            if route.areas then
                for _,area in ipairs(route.areas) do canvas:AcquirePin(areaTemplate,area) end
            else canvas:AcquirePin(routeTemplate,route.points) end
        end
        for key, row in pairs(farmMarkers(id)) do
            if not active[key] and not preview[key] then canvas:AcquirePin(row.radius and areaTemplate or template, row) end
        end
        for _, row in pairs(active) do
            if row.map == id and not preview[row.key] then canvas:AcquirePin(row.radius and areaTemplate or template, row) end
        end
        for _, row in pairs(preview) do
            if row.map == id then canvas:AcquirePin(row.radius and areaTemplate or template, row) end
        end
    end
    map:AddDataProvider(provider)
    return true
end

local function entryKey(book)
    return book.kind .. ":" .. book.selected
end

function pins.HasPath(book, zone)
    return route and owner == entryKey(book) and route.map == zone.map
        and (not not route.areas) == (not not zone.areas)
end

function pins.TogglePath(book, zone)
    if pins.HasPath(book, zone) then
        route = nil
    else
        if not WorldMapFrame or not attach(WorldMapFrame) then
            archive.Chat("Map paths are unavailable on this client.")
            return
        end
        if not zone.path and not zone.areas then return end
        local entry = entryKey(book)
        if owner ~= entry then reset(entry) end
        route = {map=zone.map, points=zone.path, areas=zone.areas}
    end
    refresh()
end

function pins.FarmPinned(book, sources)
    if owner ~= entryKey(book) or #sources == 0 then return false end
    for _, s in ipairs(sources) do
        if not (selected[s.map] and selected[s.map][s.sourceKey]) then return false end
    end
    return true
end

function pins.FarmToggle(book, sources, ensure)
    if #sources == 0 then return end
    if not WorldMapFrame or not attach(WorldMapFrame) then
        archive.Chat("Map pins are unavailable on this client.")
        return
    end
    local entry = entryKey(book)
    if owner ~= entry then reset(entry) end
    local remove = not ensure and pins.FarmPinned(book, sources)
    for _, s in ipairs(sources) do
        local group = selected[s.map] or {}
        if remove then
            group[s.sourceKey] = nil
        else
            group[s.sourceKey] = s
        end
        selected[s.map] = next(group) and group or nil
    end
    if not remove then
        lastKey, lastMap = nil, sources[1].map
        -- An explicit new selection restores individually dismissed pins there.
        local touched = {}
        for _, s in ipairs(sources) do touched[s.map] = true end
        for key, map in pairs(hidden) do if touched[map] then hidden[key] = nil end end
    end
    renderedMap, rendered = nil, {}
    refresh()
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
    if owner ~= entry then reset(entry) end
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

function pins.MarkedOn(book, map)
    if owner ~= entryKey(book) then return false end
    if selected[map] or (route and route.map == map) then return true end
    for _, row in pairs(active) do if row.map == map then return true end end
    return false
end

function pins.FirstActive(book)
    if owner == entryKey(book) then
        if route then return route end
        if active[lastKey] then return active[lastKey] end
        if lastMap and selected[lastMap] then return {map=lastMap} end
        for _, row in pairs(active) do return row end
        if next(selected) then return {map=next(selected)} end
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
    preview = {}
    if first.x then
        if attach(map) then
            for _, row in ipairs(rows) do
                if row.key and row.x and row.y then
                    local temp = {preview=true}
                    for key, value in pairs(row) do temp[key] = value end
                    preview[row.key] = temp
                end
            end
        else
            archive.Chat("This map cannot display a preview.")
        end
    end
    -- A zone may reopen before the canvas refreshes its providers.
    if provider then provider:RefreshAllData() end
    if not book.mapHooked then
        map:HookScript("OnHide", function()
            if next(preview) then
                preview = {}
                if provider then provider:RemoveAllData() end
            end
            if book.viewingMap then
                book.viewingMap = nil
                book:Show()
                local dialog = book.mapDialog
                if dialog and dialog.farm and dialog:IsShown() then
                    dialog:Display(dialog.number)
                else
                    archive.QueueBookRefresh()
                end
            end
        end)
        book.mapHooked = true
    end
    if book.mapDialog and not book.mapDialog.farm then book.mapDialog:Hide() end
    book.viewingMap = true
    book:Hide()
end
