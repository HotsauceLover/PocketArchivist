local client=dofile("tests/support/client.lua")
local function button(parent,text)
    for _,f in ipairs(parent.children) do
        if f.kindName=="Button" and f:GetText()==text then return f end
    end
    error("Missing button "..text)
end
for i,p in ipairs({
    {"Gnome","Warlock",20,29}, {"Human","Paladin",19,19}, {"Dwarf","Priest",1,19},
    {"NightElf","Druid",30,39}, {"Tauren","Shaman",40,49}, {"Scourge","Rogue",50,60},
    {"Troll","Hunter",29,29}, {"Orc","Warrior",60,60}, {"Troll","Mage",39,39},
}) do
    PocketArchivistGuide={}
    local side=i<=4 and "Alliance" or "Horde"
    local sim=client({class=p[2]:upper(),race=p[1],side=side,level=p[3],width=720,height=480})
    local b=sim:open()
    local voices=sim.archive.Banners
    assert(voices.VoiceGroups()[1].name==side)
    for _,event in ipairs({"greetingVoices","farewellVoices"}) do
        assert(voices.VoiceEnabled(event,p[1]))
    end
    assert(b:GetScale()*b:GetWidth()<=720 and b:GetScale()*b:GetHeight()<=480)
    sim:click(b.gearTab)
    assert(not button(b.gearClassList,p[2]):IsEnabled())
    sim:click(button(b.gearPage,"Copy search"))
    assert(b.copy.edit:GetText()=="WoW Forever "..p[2].." level "..p[3].." PvE BiS gear")
    b.copy:Hide()
    sim:click(button(b.gearPage,"PvP"))
    assert(not button(b.gearPage,tostring(p[4])):IsEnabled())
    -- Nominal bounds for controls attached directly to the gear page.
    for _,f in ipairs(b.gearPage.children) do
        local pt=f.anchor
        if f.kindName=="Button" and pt and pt[1]=="TOPLEFT" then
            assert(pt[2]>=0 and pt[2]+f.width<=b.gearPage.width)
            assert(pt[3]<=0 and -pt[3]+f.height<=b.gearPage.height)
        end
    end
end
print("Nine class defaults, eight race voices, faction ordering, bracket boundaries and small-screen bounds passed")
