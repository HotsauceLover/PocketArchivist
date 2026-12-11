local _, archive = ...

BINDING_HEADER_POCKETARCHIVIST = "Pocket Archivist"
BINDING_NAME_POCKETARCHIVIST_TOGGLE = "Open or close the book"
BINDING_NAME_POCKETARCHIVIST_INSPECT = "Look up hovered item or NPC"

local function public(value)
    return not issecretvalue or not issecretvalue(value)
end

local function entry(data)
    if not public(data) or not data or (issecrettable and issecrettable(data)) or not public(data.type) then return end
    if data.type == Enum.TooltipDataType.Item then
        if public(data.id) and type(data.id) == "number" and data.id > 0 then return "Item", data.id end
    elseif data.type == Enum.TooltipDataType.Unit then
        local guid = data.guid
        if not public(guid) or type(guid) ~= "string" then return end
        local unit, id = guid:match("^(%a+)%-[^-]+%-[^-]+%-[^-]+%-[^-]+%-(%d+)%-")
        if unit == "Creature" or unit == "Vehicle" then return "Npc", tonumber(id) end
    end
end

local function tooltipEntry(tooltip, data)
    if tooltip ~= GameTooltip or tooltip:IsForbidden() then return end
    local primary = tooltip:GetPrimaryTooltipData()
    if not public(primary) or not public(data) or (data and data ~= primary) then return end
    local kind, id = entry(primary)
    local db = kind and archive.Connect()
    if db and db[kind].Exists(id) then return kind, id end
end

function PocketArchivistInspect()
    if GameTooltip:IsShown() then
        local kind, id = tooltipEntry(GameTooltip)
        if kind then archive.OpenEntry(kind, id) return end
    end
    print("Pocket Archivist: Hover over an item or NPC with a field entry, then use the lookup key.")
end

local function hint(tooltip, data)
    local kind, id = tooltipEntry(tooltip, data)
    if not kind then return end
    local links = archive.ActiveLinks(kind, id)
    if #links > 0 then
        local names = {links[1].title}
        if links[2] then names[2] = links[2].title end
        local suffix = #links > 2 and (" (+" .. (#links - 2) .. ")") or ""
        tooltip:AddLine(table.concat(names, " · ") .. suffix, 0.95, 0.83, 0.57, true)
    end
    local key = GetBindingKey("POCKETARCHIVIST_INSPECT")
    local shortcut = key and GetBindingText(key) or ("/pa " .. kind:lower() .. " " .. id)
    tooltip:AddLine("Pocket Archivist  ·  " .. shortcut, 0.78, 0.69, 0.50, true)
end

local function install()
    if not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall) then return end
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, hint)
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, hint)
    return true
end
if not install() then EventUtil.ContinueOnAddOnLoaded("Blizzard_GameTooltip", install) end
