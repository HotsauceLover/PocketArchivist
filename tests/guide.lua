-- Exercise the login events and account data without a WoW client.
local function boot(saved, releases)
    PocketArchivistGuide = saved
    local archive, events, timers = {}, {}, {}
    local session = {pages = {}, chat = {}, busy = false, combat = false}
    function CreateFrame()
        return {
            RegisterEvent = function(_, name) events[name] = true end,
            UnregisterAllEvents = function() events = {} end,
            SetScript = function(_, _, fn) session.onEvent = fn end,
        }
    end
    C_Timer = {After = function(_, fn) timers[#timers + 1] = fn end}
    function InCombatLockdown() return session.combat end
    function UnitName() return session.name, session.surname end
    Constants = {CharacterNameSeparatorConsts = {CHARACTERNAME_SURNAME_SEPARATOR = " "}}
    assert(loadfile("PocketArchivist/Guide.lua"))("PocketArchivist", archive)
    if releases then archive.Guide.releases = releases end
    function archive.Chat(message) session.chat[#session.chat + 1] = message end
    function archive.ShowGuide(page)
        if session.busy then return false end
        session.pages[#session.pages + 1] = page
        return true
    end
    function session:fire(event)
        if events[event] then self.onEvent(nil, event) end
    end
    function session:tick()
        local due = timers
        timers = {}
        for _, fn in ipairs(due) do fn() end
    end
    function session:login()
        self:fire("PLAYER_ENTERING_WORLD")
        self:tick()
    end
    session.guide = archive.Guide
    return session
end

local s = boot()
local toc = assert(io.open("PocketArchivist/PocketArchivist.toc"))
local current = assert(toc:read("*a"):match("## Version: ([^\r\n]+)"))
toc:close()
assert(s.guide.releases[#s.guide.releases].version == current, "Add release notes for the manifest version")
s:login()
assert(s.pages[1] == "welcome" and #s.chat == 1 and s.guide.FirstVisit())
assert(s.guide.Greeting() == "A book for your travels.")
s.name = "Mira"
assert(s.guide.Greeting() == "A book for your travels, Mira.")
s.surname = "Brightbrook"
assert(s.guide.Greeting() == "A book for your travels, Mira Brightbrook.")
Constants = nil
assert(s.guide.Greeting() == "A book for your travels, Mira Brightbrook.")
s.surname = ""
assert(s.guide.Greeting() == "A book for your travels, Mira.")
s = boot(PocketArchivistGuide) -- Reload while the first splash is still open.
s:login()
assert(s.pages[1] == "welcome" and #s.chat == 0)
s.guide.Acknowledge("welcome")
assert(PocketArchivistGuide.seenVersion == current)
s = boot(PocketArchivistGuide)
s.name = "Orin"
s:login()
assert(#s.pages == 0 and #s.chat == 0 and s.guide.Greeting() == "Welcome back, Orin.")
s.surname = "Stoneheart"
assert(s.guide.Greeting() == "Welcome back, Orin Stoneheart.")

-- A future fix, feature and second fix. Their publication order also works with prerelease tags.
local releases = {
    {version = "1.0.0", text = "Original edition"},
    {version = "1.0.1", text = "First fix"},
    {version = "1.1.0", text = "New feature", page = true},
    {version = "1.1.1", text = "Second fix"},
}
s = boot({seenVersion = "1.0.0"}, releases)
s.combat = true
s:login()
s:fire("LOADING_SCREEN_ENABLED")
s.combat = false
s:fire("PLAYER_REGEN_ENABLED")
s:tick()
assert(#s.chat == 0 and #s.pages == 0)
s.busy = true
s:fire("LOADING_SCREEN_DISABLED")
s:tick()
assert(#s.chat == 1 and #s.pages == 0)
s.guide.Acknowledge("welcome") -- Rereading the introduction does not consume unread releases.
s.busy = false
s.guide.CheckWhenReady()
s:tick()
assert(s.pages[1] == "updates" and #s.chat == 1)
assert(s.guide.ReleaseText(true) == "1.1.1\nSecond fix\n\n1.1.0\nNew feature\n\n1.0.1\nFirst fix")
s.guide.Acknowledge("updates")
assert(PocketArchivistGuide.seenVersion == "1.1.1")

s = boot({seenVersion = "1.1.0"}, releases)
s:login()
assert(#s.pages == 0 and #s.chat == 1 and s.chat[1]:find("/pa updates", 1, true))
assert(PocketArchivistGuide.seenVersion == "1.1.1")
s = boot({seenVersion = "1.0.0", autoUpdates = false}, releases)
s:login()
assert(#s.pages == 0 and #s.chat == 1 and not s.guide.AutoUpdates())
assert(s.guide.ReleaseText(false):find("New feature", 1, true))
s.guide.SetAutoUpdates(true)
assert(s.guide.AutoUpdates())
s = boot({seenVersion = "2.0.0", announcedVersion = "2.0.0"}, releases)
s:login()
s.guide.Acknowledge("updates")
assert(#s.pages == 0 and #s.chat == 0 and PocketArchivistGuide.seenVersion == "2.0.0")
print("Welcome, character greeting, release notes, dismissal, scheduling and update preferences passed")

-- An upgrade keeps full directions. A new account keeps its default after dismissal.
s = boot({seenVersion = "0.6.0"})
assert(s.guide.Level() == 3)
s = boot()
s.guide.Acknowledge("welcome")
s = boot(PocketArchivistGuide)
assert(s.guide.Level() == 2)
s.guide.SetLevel(1)
s.guide.SetLevel(99)
s = boot(PocketArchivistGuide)
assert(s.guide.Level() == 1)

local archive = {}
assert(loadfile("PocketArchivist/Archive.lua"))("PocketArchivist", archive)
local function entry()
    return {blocks = {
        {heading = "Objective", body = "Find the cart."},
        {heading = "Turn in", body = "Scout (12.3, 45.6)", level = 2},
        {heading = "Supplies", body = "Under the tree.\nValley (15.0, 22.2)",
         note = "Under the tree.", share = "Full directions", sources = {}, level = 2},
    }}
end
local page = entry()
assert(archive.ApplyGuidance(page, 1) == 2 and #page.blocks == 1)
page = entry()
assert(archive.ApplyGuidance(page, 2) == 3 and page.blocks[2].body == "Scout")
assert(page.blocks[3].share == "Supplies — Valley" and not page.blocks[3].sources)
page = entry()
assert(not archive.ApplyGuidance(page, 3) and page.blocks[3].sources)
page = {blocks = {{body = "Field (10.1, 11.0)", copyLabel = "Scout"}}}
assert(archive.ApplyGuidance(page, 1) == 3 and page.blocks[1].body == "Field")
assert(not archive.ApplyGuidance({blocks = {{body = "Location unrecorded."}}}, 1))
print("Starting preferences, reveal steps, copy text and sparse entries passed")

-- Preserve the founding editions and every subsequent release in order.
local history = boot({seenVersion = "0.8.0"}).guide
local full = history.ReleaseText(false)
local position = 0
for _, version in ipairs({"0.9.0", "0.8.3", "0.8.2", "0.8.1", "0.8.0", "0.7.0", "0.6.0", "0.5.1", "0.5.0", "0.4.0", "0.3.0", "0.2.0", "0.1.0"}) do
    position = assert(full:find(version .. " — ", position + 1, true), version)
end
assert(not history.ReleaseText(true):find("0.8.0", 1, true))
assert(history.closingTitle == "A Word from the Archivist")
assert(history.closing:match("The adventure is still yours%.$"))

local changelog = assert(io.open("CHANGELOG.md")):read("*a")
for _, edition in ipairs(history.releases) do
    assert(edition.name and #edition.name > 0)
    assert(changelog:find("Pocket Archivist " .. edition.version .. " — " .. edition.name, 1, true))
end

-- Only completed editions fold their previews into the final summary.
local editions = {
    {version="1.0.0",text="Original"},
    {version="1.1.0-beta.1",text="Old instructions"},
    {version="1.1.0-beta.2",text="Interim instructions"},
    {version="1.1.0",text="Edition summary"},
    {version="1.1.1-beta.1",text="Active preview"},
}
local upgraded = boot({seenVersion="1.1.0-beta.1"}, editions).guide
assert(upgraded.ReleaseText(true)=="1.1.1-beta.1\nActive preview\n\n1.1.0\nEdition summary")
assert(upgraded.ReleaseText(false):find("Original",1,true))
assert(not upgraded.ReleaseText(false):find("Old instructions",1,true))
assert(#upgraded.releases==5)
