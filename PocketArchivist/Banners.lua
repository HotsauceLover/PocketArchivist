local _, archive = ...
local guide = archive.Guide
local banners = {}
archive.Banners = banners

-- Native Forever sound kits, in greeting, farewell, irritated order.
-- The archivist uses one voice per race, independent of the player's gender.
local races = {
    Human = {"Well met", "Take the road everyone knows. If two roads answer to that description, try the one with the signpost.", 5974, 5975, 5976},
    Dwarf = {"Great t’ meet ya", "Three caves, one set of directions. I’ve marked the one with the better ale.", 5904, 5905, 5906},
    Gnome = {"Salutations", "I’ve simplified the directions. We’re down to two equations and a sketch of a turnip.", 5922, 5923, 5924},
    NightElf = {"Ishnu-alah", "Look for the young oak by the path. It was scarcely three centuries old when I last passed this way.", 5989, 5990, 7021},
    Orc = {"Lok-tar", "The scout swore the tree was unmistakable. I’ve drawn it here, beside its twelve brothers.", 6021, 6022, 6023},
    Troll = {"How ya doing", "The shortcut saves half a day, provided the crocolisks have already eaten.", 5940, 5941, 5942},
    Tauren = {"Greetings", "The village lies just beyond the next hill. The elder who told me this has a much longer stride than I do.", 6008, 6009, 6010},
    Scourge = {"What do you require", "These directions were quite accurate when I wrote them. The bridge, alas, has since passed on.", 6036, 6037, 6038},
}
races.Undead = races.Scourge
local voices = {
    Alliance = {{"Human", "Human"}, {"Dwarf", "Dwarf"}, {"Gnome", "Gnome"}, {"NightElf", "Night Elf"}},
    Horde = {{"Orc", "Orc"}, {"Troll", "Troll"}, {"Tauren", "Tauren"}, {"Scourge", "Undead"}},
}

function banners.VoiceGroups()
    local side = banners.Faction() or "Alliance"
    local other = side == "Alliance" and "Horde" or "Alliance"
    return {{name = side, entries = voices[side]}, {name = other, entries = voices[other]}}
end

function banners.VoiceEnabled(event, token)
    local pool = guide.Settings()[event]
    if type(pool) == "table" and next(pool) then return pool[token] == true end
    return races[token] ~= nil and races[token] == banners.Race()
end

function banners.SetVoiceEnabled(event, token, enabled)
    if (event ~= "greetingVoices" and event ~= "farewellVoices") or not races[token] then return end
    local s = guide.Settings()
    if type(s[event]) ~= "table" then s[event] = {} end
    local pool = s[event]
    if not next(pool) and enabled and races[token] ~= banners.Race() then
        for _, group in ipairs(banners.VoiceGroups()) do
            for _, entry in ipairs(group.entries) do
                if races[entry[1]] == banners.Race() then pool[entry[1]] = true end
            end
        end
    end
    pool[token] = enabled and true or nil
end

local function voiceFor(event)
    local pool = guide.Settings()[event]
    if type(pool) ~= "table" or not next(pool) then return banners.Race() end
    local choices = {}
    for _, side in ipairs({"Alliance", "Horde"}) do
        for _, entry in ipairs(voices[side]) do
            if banners.VoiceEnabled(event, entry[1]) then
                choices[#choices + 1] = races[entry[1]]
            end
        end
    end
    if #choices > 0 then return choices[math.random(#choices)] end
    return banners.Race()
end

local colors = {Alliance={.10,.22,.43}, Horde={.49,.095,.055}}
function banners.Faction()
    if not UnitFactionGroup then return end
    local side = UnitFactionGroup("player")
    if side and colors[side] then return side end
end
function banners.Race()
    if not UnitRace then return end
    local _, token = UnitRace("player")
    return races[token]
end
function banners.Ink(side) return colors[side] end

local function visits()
    local s = guide.Settings()
    if type(s.banners) ~= "table" then s.banners = {} end
    return s.banners
end
function banners.Visited()
    local side = banners.Faction()
    return side and visits()[side]
end
function banners.NewSide()
    local side, seen = banners.Faction(), visits()
    return side and not seen[side] and (seen.Horde or seen.Alliance)
end
function banners.Mark()
    local side = banners.Faction()
    if side then visits()[side] = true end
end

local leads = {
    Alliance = "Beneath the banners of the Alliance, many a journey begins with a map spread across an innkeeper’s table.",
    Horde = "Beneath the banners of the Horde, many a journey begins with a route traced in the dust beside a campfire.",
}
function banners.Passage(side, preview)
    if not leads[side] then return guide.passage end
    local lines = {}
    if not preview and banners.NewSide() then
        lines[1] = "A different banner, a familiar hand. Some stories are best understood from both sides."
    end
    lines[#lines+1] = leads[side]
    local race = not preview and banners.Race()
    if race then lines[#lines+1] = race[2] end
    lines[#lines+1] = guide.passage
    return table.concat(lines, "\n\n")
end
function banners.Closing(side)
    if side ~= "Horde" then return guide.closing end
    local tail = guide.closing:match("It was with such occasions.*")
    return [[There is a certain wisdom in wandering beyond the beaten path. An unfamiliar trail may lead to an unexpected discovery or a tale worth sharing beside the evening fire.

Yet even the most seasoned adventurer may forget a name, mistake a crossroads, or spend an afternoon searching for a tree that a particularly unhelpful orc insisted was unmistakable.

]] .. tail
end

local function play(id)
    if PlaySound then pcall(PlaySound, id) end
end
local function bookSound(id)
    if guide.Settings().bookSounds ~= false then play(id) end
end
-- Native Warsong Gulch flag pickup variants.
local flagPickup = {Alliance = 8174, Horde = 8212}
function banners.BracketWarning()
    local id = flagPickup[banners.Faction()]
    if id then bookSound(id) end
end

local opened, lastOpen, streak, lastVoice, lastGrumble
function banners.Turn()
    if opened then bookSound(836) end
end
function banners.Open()
    if opened then return end
    opened = true
    bookSound(829)
    local s, race, side = guide.Settings(), voiceFor("greetingVoices"), banners.Faction()
    if not race or not side or s.voice == "off" then return end
    local now = GetTime()
    streak = lastOpen and now - lastOpen < 2 and streak + 1 or 1
    lastOpen = now
    local first = not banners.Visited()
    if s.voice == "always" then
        play(race[3])
        lastVoice = now
    elseif streak >= 4 and (not lastGrumble or now-lastGrumble > 45) then
        if not lastVoice or now-lastVoice >= 2 then
            play(race[5])
            lastGrumble, lastVoice, streak = now, now, 0
        end
    elseif first then
        play(race[3])
        lastVoice = now
    end
end
function banners.Close()
    if not opened then return end
    opened = false
    bookSound(830)
    local s, race = guide.Settings(), voiceFor("farewellVoices")
    if race and s.voice ~= "off" and s.farewell and (not lastVoice or GetTime()-lastVoice >= 3) then
        play(race[4])
        lastVoice = GetTime()
    end
end
