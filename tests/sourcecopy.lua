-- The book has one Copy control for the section. Next selects a row on this page.
for _, mac in ipairs({false, true}) do
    local sim = dofile("tests/support/client.lua")({mac=mac})
    local a = sim.archive
    local sources = {id=4306, name="Silk Cloth", count=25}
    sim.G.PocketArchivistGuide = {level=3}
    function a.SourceText(src, first, last)
        assert(src == sources and first >= 1 and last <= src.count)
        local lines = {}
        for i=first,last do lines[#lines+1] = "Place "..i end
        return table.concat(lines, "\n")
    end
    function a.ReadEntry()
        local block = {heading="Where to get it", body="Place 1\nPlace 2",
                       share="Preview", sources=sources, points={}}
        return {title=sources.name, meta="Fixture", blocks={block}, points={}}
    end
    function a.Pins.Choices(book)
        for _, block in ipairs(book.blocks) do block.pinLines = {} end
        return {}
    end
    local book = sim:open()
    local block, dialog = book.blocks[1], book.copy
    local picker, edit = dialog.picker, dialog.edit
    local function press(control, expected)
        edit:ClearFocus()
        edit.highlight = false
        sim:click(control)
        assert(picker:IsVisible() and edit.focus and edit.highlight)
        assert(edit:GetText() == expected, edit:GetText())
    end
    local function selectSource(n)
        press(picker.next, "Silk Cloth — Place "..n)
        assert(picker.label:GetText() == "Source "..n.." of 25")
        assert(picker.prev:IsEnabled())
    end
    assert(block.more:IsVisible() and block.copy:IsVisible())
    press(block.copy, "Preview")
    assert(not picker.prev:IsEnabled() and picker.label:GetText():find("Next",1,true))
    local shortcut = mac and "Command+C" or "Ctrl+C"
    local prompt
    for _, r in ipairs({dialog:GetRegions()}) do
        if r.GetText and r:GetText() == "Press "..shortcut.." to copy." then prompt = r end
    end
    assert(prompt)
    selectSource(1)
    selectSource(2)
    assert(dialog.label:GetText():find("Done, then Show 25 sources", 1, true))
    assert(not picker.next:IsEnabled())
    press(picker.prev, "Silk Cloth — Place 1")
    assert(dialog.label:GetText() == "Copy directions")
    press(picker.prev, "Preview")
    assert(not picker.prev:IsEnabled())
    sim:click(block.more)
    assert(not dialog:IsVisible() and not edit.focus)
    press(block.copy, a.ShareDirections(block.section.heading, a.SourceText(sources, 1, 24)))
    for n=1,24 do selectSource(n) end
    assert(not picker.next:IsEnabled())
    assert(dialog.label:GetText():find("Done, then Next in the book", 1, true))
    sim:click(block.pager.next)
    assert(not dialog:IsVisible() and not edit.focus)
    press(block.copy, "Where to get it — Place 25")
    selectSource(25)
    assert(dialog.label:GetText() == "Copy directions")
    assert(not picker.next:IsEnabled())
end
