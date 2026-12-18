local player={level=29, class="WARLOCK", race="Gnome", side="Alliance"}
local sim=dofile("tests/support/client.lua")(player)
local a=sim.archive
local b=sim:open()
local function child(parent, label)
    for _, control in ipairs(parent.children) do
        if control:GetText()==label then return control end
    end
    error("Missing control " .. label)
end
local function text(parent, label)
    for _, region in ipairs(parent.regions) do
        if region:GetText()==label then return true end
    end
end
local function gearSearch(expected)
    sim:click(child(b.gearPage, "Copy search"))
    assert(b.copy.edit:GetText():find(expected,1,true), b.copy.edit:GetText())
    b.copy:Hide()
end
local function levelUp(level)
    sim:click(b.tabs.Item)
    player.level=level
    sim:click(b.gearTab)
end
assert(not b.prev:IsShown() and not b.next:IsShown() and not b.count:IsShown())
sim:click(b.gearTab)
sim:click(child(b.gearPage, "Affliction"))
sim:click(child(b.gearPage, "PvP"))
gearSearch("Affliction Warlock level 29 PvP")
levelUp(30)
gearSearch("Affliction Warlock level 39 PvP")
sim:click(child(b.gearPage, "49"))
levelUp(31)
gearSearch("Affliction Warlock level 49 PvP")
sim:click(child(b.gearPage, "PvE"))
gearSearch("Affliction Warlock level 31 PvE")
child(b.gearPage, "31"):SetText("46")
levelUp(32)
gearSearch("Affliction Warlock level 46 PvE")
sim:click(b.tabs.Item)
assert(b.selected==4306)
sim:click(b.notebookButton)
assert(text(b.notebook,"Minor Discomfort") and not b.notebook.next:IsVisible())
sim:click(b.notebook.tabs.Notes)
assert(not text(b.notebook,"Minor Discomfort"))
sim:click(b.notebookButton)
local read=a.ReadEntry
local observed
function a.ReadEntry(kind,id,title,query)
    observed=query
    return read(kind,id)
end
function a.NewSearch(query)
    return function()
        local result={}
        for i=1,query=="none" and 0 or 17 do result[i]={id=i,title="Item "..i} end
        return result
    end
end
b.search:SetText("guide:pve")
sim:advance(.3)
assert(observed=="guide:pve" and b.next:IsVisible() and b.next:IsEnabled())
sim:click(b.next)
assert(b.page==2 and b.selected==9)
sim:slash("/pa ledger")
local d=b.ledger
assert(d:IsVisible() and not d.next:IsShown() and not d.prev:IsShown())
assert(b.page==2 and b.selected==9 and b.query=="guide:pve")
for i=1,13 do assert(a.Ledger.Save(i,("Mat %02d"):format(i),i)) end
d:Open()
assert(d.next:IsShown() and not d.prev:IsEnabled() and text(d.next.parent, "Ledger · Minor Discomfort"))
d:fire("OnMouseWheel",-1)
b.lookupIndex:fire("OnMouseWheel",-1)
assert(d.rows[1].entry.id==7 and b.selected==9 and b.page==2)
d:fire("OnMouseWheel",-1)
d:fire("OnMouseWheel",-1)
assert(d.rows[1].entry.id==13 and not d.next:IsEnabled())
d:fire("OnMouseWheel",1)
assert(d.rows[1].entry.id==7)
d:Hide()
sim:slash("/pa commands")
local p=b.guidePage
assert(p.commandList:IsVisible() and not p.choices[1]:IsVisible())
sim:click(p.sourcesTab)
assert(p.view=="sources" and not p.choices[1]:IsVisible())
sim:click(p.welcomeTab)
assert(p.choices[1]:IsVisible())
sim:click(p.notesTab)
assert(not p.choices[1]:IsVisible() and p.demoButton:IsVisible())
sim:click(p.accept)
assert(b.selected==9 and b.page==2)
-- When a personal note is selected, Back is the only way out of that
-- choice. The entry's ordinary paging arrows return with the selection.
assert(loadfile("PocketArchivist/Share.lua"))("PocketArchivist", a)
a.SaveNote("Item", 9, "Item 9", "Private reminder")
sim:click(b.shareButton)
local share=b.shareDialog
assert(share.value=="Item 9" and not share.next:IsVisible() and not share.prev:IsVisible())
sim:click(share.noteButton)
assert(share.value=="Private reminder" and share.noteButton:GetText()=="Back")
sim:click(share.noteButton)
assert(share.value=="Item 9")
sim:click(share.cancel)
function a.ReadEntry(kind,id,title,query)
    return {title="Item 9",blocks={{heading="Objective",body="Find a landmark"}}}
end
sim:click(b.shareButton)
assert(share.next:IsVisible() and share.next:IsEnabled())
sim:click(share.next)
assert(share.value=="Find a landmark")
sim:click(share.noteButton)
assert(not share.next:IsVisible() and not share.prev:IsVisible())
sim:click(share.noteButton)
assert(share.value=="Find a landmark" and share.prev:IsVisible())
sim:click(share.cancel)
b.search:SetText("none")
sim:advance(.3)
assert(not b.link:IsShown() and not b.prev:IsShown() and not b.next:IsShown() and not b.count:IsShown())
assert(a.Guide.CharacterName()=="Minor Discomfort")
issecretvalue=function() return true end
assert(not a.Guide.CharacterName())
print("Level-ups, manual gear choices, character names, Ledger, Help and page controls passed")
