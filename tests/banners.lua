local side, race, now = "Alliance", "Gnome", 0
local sounds, views = {}, {}
function UnitFactionGroup() return side end
function UnitRace() return "Localized", race end
function UnitName() return "Minor", "Discomfort" end
function PlaySound(id) sounds[#sounds+1] = id end
function GetTime() return now end
function InCombatLockdown() return false end
C_Timer = {After=function(_,fn) fn() end}
local login
function CreateFrame()
    return {RegisterEvent=function() end, UnregisterAllEvents=function() end,
        SetScript=function(_,_,fn) login=function() fn(nil,"PLAYER_ENTERING_WORLD") end end}
end
local function boot()
    local a = {}
    for _, name in ipairs({"Guide","Banners"}) do
        assert(loadfile("PocketArchivist/"..name..".lua"))("PocketArchivist",a)
    end
    a.Chat=function() end
    a.ShowGuide=function(v) views[#views+1]=v return true end
    login()
    return a.Banners,a.Guide
end
local b,g=boot()
local s=PocketArchivistGuide
assert(views[1]=="welcome" and g.Greeting()=="Salutations, Minor Discomfort!")
b.Open()
assert(sounds[1]==829 and sounds[2]==5922)
g.SetLevel(1)
g.Acknowledge("welcome")
assert(b.Visited() and not s.banners.Horde)
assert(b.Passage("Horde",true):match("campfire") and not s.banners.Horde)
b.Close()
assert(sounds[3]==830)
side,race="Horde","Orc"
b,g=boot()
assert(views[2]=="welcome" and b.NewSide() and g.Level()==1)
assert(b.Passage(side):find("familiar hand") and b.Closing(side):find("unhelpful orc"))
assert(b.Closing("Alliance")==g.closing)
b.Open()
assert(sounds[#sounds]==6021)
g.Acknowledge("welcome")
b.Close()
b,g=boot()
assert(#views==2 and b.Visited() and g.Level()==1)
side,race="Alliance","Gnome"
b,g=boot()
assert(#views==2 and b.Visited() and s.banners.Horde)
s.bookSounds=false
sounds={}
for i=1,4 do now=now+1 b.Open() b.Close() end
assert(#sounds==1 and sounds[1]==5924)
s.voice="off"
s.farewell=true
for i=1,8 do now=now+1 b.Open() b.Turn() b.Close() end
assert(#sounds==1)
s.voice="always"
for token,id in pairs({Gnome=5922,Human=5974,NightElf=5989,Dwarf=5904,Orc=6021,Troll=5940,Tauren=6008,Scourge=6036}) do
    race=token
    now=now+5
    b.Open()
    assert(sounds[#sounds]==id)
    now=now+5
    b.Close()
    assert(sounds[#sounds]==id+1)
end
side,race="Neutral","Unknown"
assert(not b.Faction() and not b.Race())
b.Open()
b.Close()
side,race="Horde","Troll"
PocketArchivistGuide={level=2,seenVersion="0.9.1",autoUpdates=false,banners={Alliance=true}}
b,g=boot()
assert(views[3]=="welcome" and g.Level()==2)
g.Acknowledge("welcome")
b,g=boot()
assert(#views==3 and not g.AutoUpdates())
print("Faction visits, narration, all eight races, cooldowns and sound preferences passed")

assert(b.VoiceGroups()[1].name=="Horde" and b.VoiceGroups()[2].name=="Alliance")
local prefs = PocketArchivistGuide
prefs.voice, prefs.farewell, prefs.bookSounds = "always", true, false
assert(b.VoiceEnabled("greetingVoices","Troll") and b.VoiceEnabled("farewellVoices","Troll"))
b.SetVoiceEnabled("greetingVoices","Human",true)
assert(b.VoiceEnabled("greetingVoices","Troll"))
b.SetVoiceEnabled("greetingVoices","Troll",false)
b.SetVoiceEnabled("greetingVoices","Dwarf",true)
b.SetVoiceEnabled("farewellVoices","Gnome",true)
assert(b.VoiceEnabled("farewellVoices","Troll"))
b.SetVoiceEnabled("farewellVoices","Troll",false)
assert(b.VoiceEnabled("greetingVoices","Human") and not b.VoiceEnabled("farewellVoices","Human"))
for i=1,6 do
    now=now+5
    b.Open()
    assert(sounds[#sounds]==5974 or sounds[#sounds]==5904)
    now=now+5
    b.Close()
    assert(sounds[#sounds]==5923)
end
b.SetVoiceEnabled("greetingVoices","Human",false)
b.SetVoiceEnabled("greetingVoices","Dwarf",false)
now=now+5
b.Open()
assert(sounds[#sounds]==5940)
b.Close()

-- A farewell immediately before reopening must not suppress an every-visit greeting.
now=now+4
b.Open()
now=now+4
b.Close()
assert(sounds[#sounds]==5923)
now=now+.1
b.Open()
assert(sounds[#sounds]==5940)
b.Close()

prefs.bookSounds = true
side = "Alliance"
b.BracketWarning()
assert(sounds[#sounds] == 8174)
side = "Horde"
b.BracketWarning()
assert(sounds[#sounds] == 8212)
prefs.bookSounds = false
local total = #sounds
b.BracketWarning()
assert(#sounds == total)
