-- Harness stand-in for the Bars plugin and LibCandyBar. The bar objects share ONE method table (S.Candy, the
-- library's: it must never be changed); each bar has a label and a duration font string made from a template, in a
-- nameless frame, and bars are reused from a cache. The plugin FINDS and STOPS a bar by reading its drawn label
-- back (bar:GetLabel() == text), which is what a Ukrainian label would break unless GetLabel keeps answering English.
local S = BigWigsStandIn
local function FS(parent, name, size, flags, text, tpl)   -- made here, so this file is on the stack (as in BigWigs)
    return S.Setup(parent:CreateFontString(name, "OVERLAY", tpl or "GameFontNormal"), size, flags, text)
end
local plugin = BigWigs:NewPlugin("Bars")
S.Bars = plugin
local FACE = S.FACE

-- LibCandyBar's shared prototype
local Candy = {}
S.Candy = Candy
function Candy:SetLabel(text) self.candyBarLabel:SetText(text) end
function Candy:GetLabel() return self.candyBarLabel:GetText() end
function Candy:SetFont(path, size, flags)
    self.candyBarLabel:SetFont(path, size, flags) self.candyBarDuration:SetFont(path, size, flags)
    S.Orig[self.candyBarLabel], S.Orig[self.candyBarDuration] = path, path
end
function Candy:SetDuration(t) self.candyBarDuration:SetText(t) end
function Candy:Set(key, value) self.data = self.data or {} self.data[key] = value end   -- the library's data store
function Candy:Get(key) return self.data and self.data[key] end
local meta = { __index = Candy }
S.CandyOrig = { GetLabel = Candy.GetLabel, SetLabel = Candy.SetLabel, SetFont = Candy.SetFont }

local active, cache, nbar = {}, {}, 0
plugin.active = active
local function New()
    local bar = table.remove(cache)
    if bar then return bar end
    nbar = nbar + 1
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(200, 20) f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, -20 * nbar)
    bar = setmetatable({ frame = f }, meta)
    bar.candyBarLabel = FS(f, nil, 10, "", nil, "GameFontHighlightSmallOutline")
    bar.candyBarDuration = FS(f, nil, 10, "", "0:30", "GameFontHighlightSmallOutline")
    bar.candyBarLabel:SetPoint("LEFT", f, "LEFT") bar.candyBarDuration:SetPoint("RIGHT", f, "RIGHT")
    return bar
end

function plugin:Start(text, other, module)           -- BigWigs_StartBar (other: a bar of another addon on the library)
    local bar = New()
    local mod = module or S.mod or { displayName = S.BOSS }      -- the boss module (BigWigs' own or a LittleWigs one)
    bar.data = nil
    if not other then bar:Set("bigwigs:module", mod) end   -- another addon's bar has none
    bar.frame:Show()
    bar:SetFont(FACE, 10, "")
    bar:SetLabel(text)
    if not other then S.Send("BigWigs_BarCreated", plugin, bar, mod, "key", text) end
    active[#active + 1] = bar
    return bar
end
function plugin:Get(text)                             -- getBar: found by reading the drawn label back
    for _, bar in ipairs(active) do if bar:GetLabel() == text then return bar end end
end
function plugin:Stop(text)                            -- StopSpecificBar: the same read-back
    local bar = plugin:Get(text)
    if not bar then return false end
    for i, b in ipairs(active) do if b == bar then table.remove(active, i) break end end
    bar.frame:Hide()
    bar:SetLabel(nil)
    cache[#cache + 1] = bar
    return true
end
function plugin:Replace(text)                         -- the first-bar workaround: label cleared and set again
    local bar = plugin:Get(text)
    if not bar then return false end
    bar:SetLabel("-1")
    bar:SetLabel(text)
    return true
end
function plugin:Restyle()                             -- restyle: the label is read back, cleared, set again; font too
    for _, bar in ipairs(active) do
        local labelText = bar:GetLabel()
        bar:SetLabel(nil)
        bar:SetFont(FACE, 10, "")
        bar:SetLabel(labelText)
    end
end
function plugin:Count() return #active end

function plugin:BigWigs_StartBar(event, module, key, text) plugin:Start(text) end
BigWigsLoader.RegisterMessage(plugin, "BigWigs_StartBar")
