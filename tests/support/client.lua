-- Small deterministic WoW widget fixture. Real Book.lua owns all navigation.
-- Only presentation methods are ignored. Unimplemented calls raise errors.
return function(player)
    player = player or {}
    local sim = {G=_G, frames={}, chat={}, steps=0, searches=0, timers={}}
    local W = {}
    W.__index = W
    for name in ([[
        SetJustifyH SetJustifyV SetTextColor SetShadowOffset SetColorTexture SetVertexColor
        SetBackdrop SetBackdropColor SetBackdropBorderColor SetAtlas SetTexture SetTexCoord
        SetFrameStrata SetToplevel SetClampedToScreen SetMovable EnableMouse RegisterForDrag
        EnableMouseMotion EnableMouseWheel SetAutoFocus SetWordWrap SetScrollChild SetHitRectInsets
        SetNumeric SetAlpha SetMaxLines SetSpacing SetCursorPosition SetHyperlinksEnabled Raise StartMoving
        StopMovingOrSizing SetAllPoints
    ]]):gmatch("%S+") do W[name]=function() end end
    function CreateFrame(kind, name, parent)
        local f=setmetatable({kindName=kind, parent=parent, children={}, regions={}, scripts={},
            events={}, shown=true, enabled=true, width=0, height=0, caption="", scale=1,
            depth=parent and parent.depth+1 or 0},W)
        if name then _G[name]=f end
        sim.frames[#sim.frames+1]=f
        if parent then
            local list=(kind=="font" or kind=="texture") and parent.regions or parent.children
            list[#list+1]=f
        end
        if kind=="CheckButton" then f.Text=f:CreateFontString() end
        return f
    end
    function W:CreateTexture() return CreateFrame("texture",nil,self) end
    function W:CreateFontString() return CreateFrame("font",nil,self) end
    function W:GetRegions() return unpack(self.regions) end
    function W:GetChildren() return unpack(self.children) end
    function W:SetScript(k,v) self.scripts[k]=v end
    function W:GetScript(k) return self.scripts[k] end
    function W:fire(k,...) if self.scripts[k] then self.scripts[k](self,...) end end
    function W:RegisterEvent(k) self.events[k]=true end
    function W:UnregisterEvent(k) self.events[k]=nil end
    function W:UnregisterAllEvents() self.events={} end
    function W:SetPoint(...) self.anchor={...} end
    function W:ClearAllPoints() self.anchor=nil end
    function W:SetSize(w,h) self.width,self.height=w,h end
    function W:SetWidth(w) self.width=w end
    function W:SetHeight(h) self.height=h end
    function W:GetWidth() return self.width end
    function W:GetHeight() return self.height end
    function W:GetStringHeight() return 16 end
    function W:GetStringWidth() return #self.caption*7 end
    function W:SetScale(n) self.scale=n end
    function W:GetScale() return self.scale end
    function W:GetFrameLevel() return self.depth end
    function W:SetFrameLevel(n) self.depth=n end
    function W:IsShown() return self.shown end
    function W:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
    function W:SetShown(value)
        value=not not value
        if self.shown~=value then
            self.shown=value
            if not self.parent or self.parent:IsVisible() then self:fire(value and "OnShow" or "OnHide") end
        end
    end
    function W:Show() self:SetShown(true) end
    function W:Hide() self:SetShown(false) end
    function W:SetChecked(v) self.checked=v end
    function W:GetChecked() return self.checked end
    function W:SetEnabled(v) self.enabled=not not v end
    function W:IsEnabled() return self.enabled end
    function W:Disable() self:SetEnabled(false) end
    function W:Enable() self:SetEnabled(true) end
    function W:SetMaxLetters(n) self.limit=n end
    function W:SetText(v)
        local s=tostring(v or "")
        if self.limit then s=s:sub(1,self.limit) end
        if self.caption~=s then self.caption=s self:fire("OnTextChanged",false) end
    end
    function W:GetText() return self.caption end
    function W:SetFocus() self.focus=true end
    function W:ClearFocus() self.focus=false end
    function W:HighlightText() self.highlight=true end
    function W:SetVerticalScroll(n) self.offset=n end
    function W:GetVerticalScroll() return self.offset or 0 end
    function W:Click() self:fire("OnClick","LeftButton") end
    function sim:click(f)
        assert(f:IsVisible() and f:IsEnabled(),"Unavailable control "..f:GetText())
        assert(f:GetScript("OnClick"),"Missing handler "..f:GetText())
        f:Click()
    end
    function sim:slash(line) SlashCmdList.POCKETARCHIVIST(assert(line:match("^/pa%s*(.*)$"))) end
    function sim:advance(duration)
        for i=1,math.ceil(duration*20) do
            local timers=self.timers
            self.timers={}
            for _,fn in ipairs(timers) do fn() end
            for _,f in ipairs(self.frames) do
                if f:IsVisible() then f:fire("OnUpdate",.05) end
            end
        end
    end
    function sim:login()
        for _,f in ipairs(self.frames) do
            if f.events.PLAYER_ENTERING_WORLD then f:fire("OnEvent","PLAYER_ENTERING_WORLD") end
        end
        self:advance(.5)
    end
    UIParent=CreateFrame("Frame")
    UIParent:SetSize(player.width or 1280,player.height or 720)
    UISpecialFrames,SlashCmdList,tinsert={},{},table.insert
    EventUtil={ContinueOnAddOnLoaded=function() end}
    C_Timer={After=function(_,fn) table.insert(sim.timers,fn) end}
    EventRegistry={RegisterCallback=function(_,key,fn,owner)
        assert(key=="SetItemRef")
        sim.link=function(link,button) fn(owner,link,"",button or "LeftButton") end
    end}
    function UnitClass() return "Localized",player.class or "WARLOCK" end
    function UnitLevel() return player.level or 20 end
    function UnitName() return "Minor","Discomfort" end
    function UnitRace() return "Localized",player.race or "Gnome" end
    function UnitFactionGroup() return player.side or "Alliance" end
    function GetTime() return 100 end
    function InCombatLockdown() return false end
    function IsMacClient() return player.mac end
    function CopyToClipboard() error("Restricted clipboard access") end
    GameTooltip={IsOwned=function(self,f) return self.owner==f end,
        SetOwner=function(self,f) self.owner=f end, SetItemByID=function(self,id) self.item=id end,
        Show=function(self) self.visible=true end,Hide=function(self) self.visible=false end}
    function GameTooltip_ShowCompareItem(t) sim.compared=t.item end
    local a={}
    sim.archive=a
    for _,file in ipairs({"Gear","Archive","Notebook","Guide","Banners","Ledger","Recipes","Book"}) do
        assert(loadfile("PocketArchivist/"..file..".lua"))("PocketArchivist",a)
    end
    function a.Connect() return true end
    a.Pins={Choices=function() return {} end,Any=function() return false end,Clear=function() end, Sample=function() end,
        Color=function() return "amethyst" end}
    function a.ActiveLinks() return {} end
    function a.ActiveQuests() return {} end
    function a.Summary() return "Fixture" end
    function a.NewSearch(q)
        sim.searches=sim.searches+1
        return function()
            sim.steps=sim.steps+1
            local id=tonumber(q) or 2933
            return {{id=id,title="Item "..id}}
        end
    end
    function a.ReadEntry(kind,id)
        return {title=kind.." "..id,meta="Fixture",blocks={},points={}}
    end
    function sim:open()
        self:slash("/pa item 4306")
        self:advance(.5)
        assert(PocketArchivistBook.selected==4306)
        return PocketArchivistBook
    end
    return sim
end
