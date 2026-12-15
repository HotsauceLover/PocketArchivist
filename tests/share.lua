local archive = {Trim=function(s) return s:match("^%s*(.-)%s*$") end}
assert(loadfile("PocketArchivist/Share.lua"))("PocketArchivist",archive)
local draft = archive.Share.Draft
local box = {value=""}
function box:SetChatType(kind) self.kind=kind end
function box:SetTellTarget(name) self.name=name end
function box:SetChannelTarget(id) self.id=id end
function box:SetText(s) self.value=s end
function box:GetText() return self.value end
function box:SetCursorPosition(n) assert(n==#self.value) end
function box:UpdateHeader() end
DEFAULT_CHAT_FRAME={}
local opened=0
ChatFrameUtil={ChooseBoxForSend=function() return box end,
    OpenChat=function() opened=opened+1 return box end}
function InCombatLockdown() return false end
function IsInGroup() return true end
function IsInGuild() return false end
function IsInRaid() return false end
function GetChannelName() return 1,"General" end
assert(draft("/reload","SAY"))
assert(draft("Hi","WHISPER"," "))
assert(draft("Hi","CHANNEL","Trade"))
assert(draft("Hi","GUILD"))
assert(draft("Hi","RAID"))
assert(draft(("é"):rep(128),"SAY"))
assert(opened==0)
assert(not draft("Hello","WHISPER","Minor Discomfort"))
assert(box.kind=="WHISPER" and box.name=="Minor Discomfort" and box.value=="Hello")
assert(draft("Another","SAY") and box.value=="Hello" and opened==1)
box.value=""
assert(not draft("Hi","CHANNEL","General") and box.id==1)
box.value=""
assert(not draft("Hi","PARTY") and box.kind=="PARTY")
archive.ReadEntry=function()
    return {title="Find Bingles",blocks={
        {heading="Your progress",body="Private"},
        {heading="Turn in",body="|cff174e60|Hpa:Npc:1|hBingles|h|r — Loch Modan (63.6, 47.9)"},
    }}
end
for level=1,3 do
    local choices=archive.Share.Choices({level=level,blocks={}})
    assert(#choices==2 and choices[2].text=="Bingles in Loch Modan (63.6, 47.9)")
end
print("Sharing, draft preservation, audience checks and guidance independence passed")
