-- Harness stand-in (not Leatrix' code): the Language drop-down of Leatrix Plus, Maps and Sounds, shaped as they build it
-- where UADD touches it (lesson 101). The stand-ins call LeaLangStand.Make when the global LEA_LANG is set (flow_lea_lang.py).
--   * a DropdownButton (WowStyle1DropdownTemplate) with .Text, OverrideText and, in Plus and Maps, `tipnotes`;
--   * its value in <saved>.AddonLanguage, a number 1..12 (1 Automatic, 2 English); read once when it is made;
--   * its list: a Frame of 12 Buttons (.entry {name, value}, .Check, .Text). Plus and Maps make it on the first
--     click and size it again on each open; Sounds makes it with its window. The mouse wheel over it steps the
--     value without a click. A pick writes the value and sets the button's text; Sounds then calls ReloadUI.
local LL = {}
LeaLangStand = LL

local NAMES = { "Automatic", "English", "Aland", "Brisk", "Cobalt", "Dunes", "Ember", "Fjord", "Grove", "Haven",
    "Islet", "Jasper" }
local ROW = 20

-- o: kind "plus" | "maps" | "sounds", parent (a frame under its windows), saved (its global table), rows (default 12)
function LL.Make(o)
    local S = { kind = o.kind, writes = {}, rows = o.rows or 12 }
    LL[o.kind] = S
    local db = rawget(_G, o.saved)
    if type(db) ~= "table" then db = {} _G[o.saved] = db end
    local v = db.AddonLanguage
    S.value = (type(v) == "number" and v >= 1 and v <= 12 and v == math.floor(v)) and v or 1
    local d = CreateFrame("DropdownButton", nil, o.parent, "WowStyle1DropdownTemplate")
    d:SetSize(150, 24)
    d:SetPoint("TOPLEFT", o.parent, "TOPLEFT", 16, -140)
    function d:OverrideText(t) self.Text:SetText(t) end
    if o.kind ~= "sounds" then rawset(d, "tipnotes", { "A reload is needed." }) end
    d:OverrideText(NAMES[S.value])
    S.drop = d

    local function Tick()
        if not S.list then return end
        for _, r in ipairs(S.list.rows) do r.Check:SetShown(r.myValue == S.value) end
    end
    local function Set(i)
        if i == S.value then return end
        S.value = i
        db.AddonLanguage = i
        S.writes[#S.writes + 1] = i
        d:OverrideText(NAMES[i])
        Tick()
        if o.kind == "sounds" then ReloadUI() else S.reloadNote = true end
    end
    function S.Step(delta)                              -- the wheel: no click, no PreClick
        local to = math.max(1, math.min(12, S.value - delta))
        Set(to)
    end
    local function Build()
        -- Sounds: a nameless frame on UIParent at the pop-up strata, rows holding .value; Plus and Maps: under the page
        local l = CreateFrame("Frame", nil, o.kind == "sounds" and UIParent or o.parent)
        if o.kind == "sounds" then l:SetFrameStrata("FULLSCREEN_DIALOG") end
        l:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, -2)
        l:SetSize(160, ROW * 12 + 10)
        l:Hide()
        l.rows = {}
        for i = 1, S.rows do
            local r = CreateFrame("Button", nil, l)
            r:SetSize(150, ROW)
            r:SetPoint("TOPLEFT", l, "TOPLEFT", 5, -5 - (i - 1) * ROW)
            if o.kind == "sounds" then rawset(r, "value", i) else rawset(r, "entry", { name = NAMES[i], value = i }) end
            r.myValue = i
            r.Check = r:CreateTexture(nil, "ARTWORK")
            r.Check:SetSize(16, 16)
            r.Check:SetPoint("LEFT", 2, 0)
            r.Text = r:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
            r.Text:SetPoint("LEFT", 22, 0)
            r.Text:SetText(NAMES[i])
            r:SetScript("OnClick", function() Set(i) l:Hide() end)
            l.rows[i] = r
        end
        l:SetScript("OnMouseWheel", function(_, delta) S.Step(delta) end)
        S.list = l
        Tick()
        return l
    end
    if o.kind == "sounds" then Build() end
    d:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" then return end
        local l = S.list or Build()
        l:SetHeight(ROW * 12 + 10)                       -- sized again on each open
        l:SetShown(not l:IsShown())
        Tick()
    end)
    return S
end

-- A click as the game does it: PreClick, OnClick, PostClick.
function LL.Click(w)
    for _, s in ipairs({ "PreClick", "OnClick", "PostClick" }) do
        local fn = w:GetScript(s)
        if fn then fn(w, "LeftButton", false) end
    end
end
function LL.Names() return NAMES end
