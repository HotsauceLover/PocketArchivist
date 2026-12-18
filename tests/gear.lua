local sim=dofile("tests/support/client.lua")()
local book=sim:open()
local function control(frame, text)
    for _, child in ipairs({frame:GetChildren()}) do
        if child.GetText and child:GetText() == text then return child end
    end
    error("Missing control " .. text)
end
assert(book.selected == 4306 and book.lookupRight:IsVisible())
sim:click(book.gearTab)
assert(book.gearPage:IsVisible() and not book.lookupRight:IsVisible())
assert(not book.lookupIndex:IsVisible() and not book.entryActions:IsVisible())
local page, classes = book.gearPage, book.gearClassList
local copy = control(page, "Copy search")
local function copyText(expected)
    sim:click(copy)
    assert(book.copy:IsVisible() and book.copy.edit:GetText() == expected, book.copy.edit:GetText())
    book.copy:Hide()
end
copyText("WoW Forever Warlock level 20 PvE BiS gear")
sim:click(control(page, "Affliction"))
sim:click(control(page, "PvP"))
copyText("WoW Forever Affliction Warlock level 29 PvP BiS gear")
for _, cap in ipairs({19,29,39,49,60}) do
    local choice = control(page, tostring(cap))
    if choice:IsEnabled() then sim:click(choice) end
    copyText(("WoW Forever Affliction Warlock level %d PvP BiS gear"):format(cap))
end
for _, class in ipairs({
    {"Druid","Balance","Feral","Restoration"},
    {"Hunter","Beast Mastery","Marksmanship","Survival"},
    {"Mage","Arcane","Fire","Frost"},
    {"Paladin","Holy","Protection","Retribution"},
    {"Priest","Discipline","Holy","Shadow"},
    {"Rogue","Assassination","Combat","Subtlety"},
    {"Shaman","Elemental","Enhancement","Restoration"},
    {"Warrior","Arms","Fury","Protection"},
    {"Warlock","Affliction","Demonology","Destruction"},
}) do
    sim:click(control(classes, class[1]))
    copyText("WoW Forever "..class[1].." level 60 PvP BiS gear")
    for i=2,4 do
        sim:click(control(page,class[i]))
        copyText("WoW Forever "..class[i].." "..class[1].." level 60 PvP BiS gear")
    end
end
sim:click(control(page,"PvE"))
local level = control(page,"20")
for _, invalid in ipairs({"", "0", "100"}) do
 level:SetText(invalid)
 sim:advance(.05)
 assert(not copy:IsEnabled())
end
level:SetText("61")
sim:advance(0.05)
assert(not copy:IsEnabled())
level:SetText("37")
sim:advance(0.05)
copyText("WoW Forever Destruction Warlock level 37 PvE BiS gear")
sim:click(control(page,"Wowhead link"))
assert(book.copy:IsVisible() and book.copy.edit:GetText()=="https://www.wowhead.com/forever/")
book.copy:Hide()
sim:click(book.helpButton)
sim:click(control(book.helpMenu,"Release notes"))
local notes=book.helpPopup.page
assert(notes:IsVisible())
sim:click(notes.demoButton)
assert(not page:IsVisible() and book.lookupRight:IsVisible())
sim:click(book.back)
sim:click(notes.accept)
assert(page:IsVisible() and book.selected==4306)
sim:click(book.tabs.Item)
assert(book.lookupIndex:IsVisible() and book.lookupRight:IsVisible() and book.selected==4306)
sim:click(book.gearTab)
sim:click(book.notebookButton)
assert(book.notebook:IsVisible() and not page:IsVisible())
sim:click(book.notebookButton)
assert(book.lookupIndex:IsVisible() and book.selected==4306)

print("Gear tab, all 27 specializations, five PvP caps, PvE validation, copy and navigation passed")
