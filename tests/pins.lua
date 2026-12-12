-- Offline checks for the Forever area table and spoiler limits.
function CreateFromMixins() return {} end
local zones = {private = {
    areaIdToUiMapId = "return {\n [1] = 1426, -- Dun Morogh\n [2] = 999,\n [3] = 1432,\n}",
    areaIdToUiMapIdOverride = "return {\n [718] = 279,\n}",
}}
local archive = {Connect = function()
    return {Support = {Get = function(key) assert(key == "ZoneDB") return zones end}}
end}
C_Map = {GetMapInfo = function(id)
    if id ~= 999 then return {name = "Map " .. id} end
end}
assert(loadfile("PocketArchivist/Pins.lua"))("PocketArchivist", archive)
local pins = archive.Pins
local book = {selected = 1, level = 1, blocks = {}, points = {
    {zone = 1, label = "Pick up", x = 45, y = 25},
    {zone = 1, label = "Turn in", x = 45, y = 25},
    {zone = 2, label = "Missing map", x = 45, y = 25},
    {zone = 718, label = "Legacy", x = 45, y = 25},
    {zone = 3, label = "Area only"},
    {zone = 3, label = "Invalid", x = -1, y = -1},
}}
assert(#pins.Choices(book) == 0)
book.level = 2
local rows = pins.Choices(book)
assert(#rows == 2 and not rows[1].x and rows[1].label == "Map 1426")
book.level = 3
rows = pins.Choices(book)
assert(#rows == 1 and rows[1].label == "Pick up / Turn in" and rows[1].map == 1426)
book.blocks[1] = {section = {}, points = {{zone = 3, x = 45, y = 25, label = "Source"}}}
rows = pins.Choices(book)
assert(#rows == 2 and rows[1].map == 1432)
book.blocks[1].section = nil
assert(#pins.Choices(book) == 1)
print("Zone resolution, guidance, source visibility and duplicate pins passed")
