local client=dofile("tests/support/client.lua")
local function login(saved)
    PocketArchivistGuide=saved
    local sim=client()
    local log,write={},print
    print=function(s) log[#log+1]=s end
    sim:login()
    print=write
    local links={}
    for link in table.concat(log):gmatch("|H([^|]+)|h") do links[#links+1]=link end
    return sim,links
end
local sim,links=login({})
local b=PocketArchivistBook
assert(#links==2 and links[1]=="addon:PocketArchivist:open" and links[2]=="addon:PocketArchivist:commands")
assert(b.guidePage:IsVisible() and b.guidePage.view=="welcome")
sim.link(links[2],"RightButton")
sim.link("addon:Other:commands")
sim.link("addon:PocketArchivist:unknown")
assert(b.guidePage.view=="welcome")
sim.link(links[2])
assert(b.guidePage.view=="commands" and b.guidePage.commandList:IsVisible())
sim.link(links[1])
assert(b.pages:IsVisible() and not b.guidePage:IsVisible())
sim:open()
sim:click(b.noteButton)
b.noteEditor.edit:SetText("keep this draft")
sim.link(links[1])
sim.link(links[2])
sim:slash("/pa item 2589")
sim:advance(.5)
assert(b.noteEditor:IsVisible() and b.noteEditor.edit:GetText()=="keep this draft" and b.selected==4306)
sim,links=login({seenVersion="1.1.1",autoUpdates=false,banners={Alliance=true}})
assert(#links==2 and links[1]=="addon:PocketArchivist:updates" and links[2]=="addon:PocketArchivist:commands")
sim.link(links[1])
b=PocketArchivistBook
assert(b.guidePage:IsVisible() and b.guidePage.view=="updates")
sim.link(links[2])
assert(b.guidePage.view=="commands")
local _,repeatLinks=login(PocketArchivistGuide)
assert(#repeatLinks==0)
print("First login, upgrades, ignored clicks, repeat login and protected drafts passed")
