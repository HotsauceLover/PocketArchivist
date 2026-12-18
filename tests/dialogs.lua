for _,isMac in ipairs({false,true}) do
    local sim=dofile("tests/support/client.lua")({mac=isMac})
    local b=sim:open()
    local g=sim.G
    local clipboardCalls=0
    g.CopyToClipboard=function() clipboardCalls=clipboardCalls+1 error("Forbidden") end
    local function chooseHelp(text)
     sim:click(b.helpButton)
     for _,button in ipairs({b.helpMenu:GetChildren()}) do
      if button.GetText and button:GetText()==text then sim:click(button) return end
     end
     error("Shortcut missing")
    end
    chooseHelp("Commands")
    local p=b.helpPopup.page
    assert(p:IsVisible() and p.view=="commands" and p.commandList:IsVisible() and b.selected==4306)
    local copy
    for _, button in ipairs({p.commandList:GetChildren()}) do
     if button.GetText and button:GetText()=="Copy" then copy=button break end
    end
    assert(copy)
    local edit=b.copy.edit
    local focus, highlight=0, 0
    local setFocus, highlightText=edit.SetFocus, edit.HighlightText
    edit.SetFocus=function(self) focus=focus+1; setFocus(self) end
    edit.HighlightText=function(self) highlight=highlight+1; highlightText(self) end
    local function clickCopy()
     sim:click(copy)
     assert(b.copy:IsVisible() and edit:GetText()=="/pa")
     assert(b.copy:GetFrameLevel()>b.helpPopup:GetFrameLevel())
     assert(p:IsVisible() and b.selected==4306)
    end
    clickCopy()
    assert(focus>=1 and highlight>=1 and clipboardCalls==0)
    local expected = isMac and "Press Command+C to copy." or "Press Ctrl+C to copy."
    local prompt
    for _, region in ipairs({b.copy:GetRegions()}) do
     if region.GetText and region:GetText()==expected then prompt=region break end
    end
    assert(prompt, "Keyboard copy prompt is missing")
    edit:ClearFocus()
    focus, highlight=0,0
    local selectText
    for _, child in ipairs({b.copy:GetChildren()}) do
     if child.GetText and child:GetText()=="Select" then selectText=child break end
    end
    assert(selectText, "Select button is missing")
    sim:click(selectText)
    assert(focus>=1 and highlight>=1 and clipboardCalls==0)
    b.copy:Hide()
    sim:click(p.accept)
    chooseHelp("Release notes")
    sim:click(p.demoButton)
    assert(not b.helpPopup:IsVisible() and b.query=="guide:hybrid" and b.selected==2933)
    assert(b.demoHighlight:IsVisible() and b.back:IsVisible())
    sim:click(b.back)
    assert(b.helpPopup:IsVisible() and p.view=="updates" and b.selected==4306 and not b.demoHighlight:IsShown())
    sim:click(p.accept)
    sim:slash('/pa updates')
    sim:advance(.4)
    p=b.guidePage
    assert(p:IsVisible() and p.demoButton:IsVisible())
    sim:click(p.demoButton)
    assert(not p:IsShown() and b.demoHighlight:IsVisible())
    sim:click(b.back)
    assert(p:IsVisible() and p.view=="updates" and b.selected==4306)
    sim:click(p.accept)
    assert(b.selected==4306 and b.pages:IsVisible())

    print(expected.." Command picker and tooltip demo return paths passed")
    b.search:SetText("2589")
    assert(b:GetScript("OnUpdate"))
    g.SlashCmdList.POCKETARCHIVIST("updates")
    b.guidePage.demoButton:GetScript("OnClick")(b.guidePage.demoButton)
    assert(b.guidePage:IsVisible() and b:GetScript("OnUpdate"))
    sim:advance(1)
    assert(b.selected==2589 and not b:GetScript("OnUpdate"))
    sim:click(b.guidePage.demoButton)
    assert(b.selected==2933)
    sim:click(b.back)
    assert(b.selected==2589)

    print("Pending query and return passed")
end
