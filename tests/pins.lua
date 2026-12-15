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

-- A concentration of nearby points must not crowd out a distant habitat.
local spawns = {{-1,-1}, {12,30}, {12,30}}
for i=1,20 do spawns[#spawns+1] = {12+i/100,30} end
spawns[#spawns+1] = {85,91}
local block = {section = {}, points = {
    {zone = 1, label = "Mob", x = 12, y = 30, spawns = spawns, line = 2},
    {zone = 1, label = "Merchant", x = 14, y = 35, line = 3},
}}
book.blocks, book.points = {block}, {}
rows = pins.Choices(book)
assert(#rows == 9 and #block.pinLines[2] == 8 and #block.pinLines[3] == 1)
assert(rows[1].x == 12 and rows[2].x == 85 and rows[2].compact and not rows[9].compact)
book.level = 2
assert(#pins.Choices(book) == 1 and not next(block.pinLines))
print("Grouped spawn samples, line assignment and guidance passed")

book.level = 3
local source = block.points[1]
source.habitat = "npcDrops:100"
source.spawns = {{12,30},{12,30},{13,30},{13,30},{85,91},{-1,-1}}
assert(#pins.Choices(book) == 4 and not block.pinLines[2].hasArea)
table.insert(source.spawns, {12,31})
assert(#pins.Choices(book) == 5)
local group = block.pinLines[2]
assert(group.hasArea and #group == 2 and group[1].radius and group[2].x == 85)
C_Map.GetBestMapForUnit = function() return 1432 end
assert(pins.PlayerArea({[1]={}, [3]={}}) == 3)
book.level = 2
assert(#pins.Choices(book) == 1 and not next(block.pinLines))
print("Cluster threshold, individual outliers, exact samples and current zone passed")

-- The same pooled map objects must accept either color without being recreated.
local settings = {level=2, voice="off"}
archive.Guide = {Settings=function() return settings end}
function CreateColor(...) return {...} end
local low, high, fill
local diamond = {gem={SetGradient=function(_,_,a,b) low,high=a,b end},
    SetScalingLimits=function() end, SetPosition=function() end}
local patch = {fill={SetColorTexture=function(_,...) fill={...} end}, OnCanvasSizeChanged=function() end}
local function paint()
    PocketArchivistMapPinMixin.OnAcquired(diamond, {x=30,y=10})
    PocketArchivistAreaMixin.OnAcquired(patch, {})
end
assert(pins.Color()=="amethyst")
paint()
assert(low[3]>low[1] and high[3]==1 and fill[3]>fill[2] and fill[4]==.32)
pins.SetColor("teal")
paint()
assert(settings.mapColor=="teal" and low[1]==0 and high[2]==1 and fill[2]==.79)
pins.SetColor("unknown")
assert(pins.Color()=="teal")
pins.SetColor("amethyst")
paint()
assert(fill[3]==.92 and settings.voice=="off" and settings.level==2)
print("Amethyst default, teal restoration and pooled marker colors passed")
