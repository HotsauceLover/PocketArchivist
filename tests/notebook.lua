local archive = {}
assert(loadfile("PocketArchivist/Archive.lua"))("PocketArchivist", archive)
assert(loadfile("PocketArchivist/Notebook.lua"))("PocketArchivist", archive)

-- A 0.3.0 installation has only the saved window position.
PocketArchivistPosition = {x = 0.1, y = -0.2}
assert(#archive.NotebookPages("Recent") == 0 and #archive.NotebookPages("Notes") == 0)
assert(not PocketArchivistNotebook and not PocketArchivistRecent)
for id = 1, 10 do archive.RememberPage("Quest", id, "Quest " .. id) end
archive.RememberPage("Npc", 6, "Town crier")
archive.RememberPage("Quest", 6, "Quest 6")
archive.RememberPage("Quest", 6, "Quest 6")
local recent = archive.NotebookPages("Recent")
assert(#recent == 8 and recent[1].kind == "Quest" and recent[1].id == 6)
assert(recent[2].kind == "Npc" and recent[2].id == 6 and recent[3].id == 10)
assert(not archive.RememberedTitle("Quest", 1))

archive.ToggleBookmark("Quest", 6, "Lost parcel")
archive.ToggleBookmark("Npc", 6, "Town crier")
archive.SaveNote("Quest", 6, "Lost parcel", "  Behind the inn.  ")
archive.SaveNote("Item", 6, "A parcel", "In the cart.")
assert(archive.NotebookPages("Bookmarks")[1].kind == "Quest")
assert(archive.NotebookPages("Notes")[1].kind == "Item")
assert(archive.SavedPage("Quest", 6).note == "Behind the inn.")
archive.ToggleBookmark("Quest", 6, "Lost parcel")
assert(not archive.SavedPage("Quest", 6).bookmarked and archive.SavedPage("Quest", 6).note)
archive.SaveNote("Npc", 6, "Town crier", "A temporary note")
archive.SaveNote("Npc", 6, "Town crier", "")
assert(archive.SavedPage("Npc", 6).bookmarked and not archive.SavedPage("Npc", 6).note)

local accented = string.rep("é", archive.NoteLimit - 1)
archive.SaveNote("Item", 6, "A parcel", accented .. "船x")
assert(archive.SavedPage("Item", 6).note == accented .. "船")
archive.SaveNote("Item", 6, "A parcel", " \t ")
assert(not archive.SavedPage("Item", 6) and #archive.NotebookPages("Notes") == 1)
-- Switching characters changes only the per-character list.
PocketArchivistRecent = nil
assert(#archive.NotebookPages("Recent") == 0 and archive.SavedPage("Quest", 6).note)
assert(archive.RememberedTitle("Npc", 6) == "Town crier")
assert(PocketArchivistPosition.x == 0.1 and PocketArchivistPosition.y == -0.2)
print("Notebook history, typed IDs, independent bookmarks and notes, and UTF-8 passed")
