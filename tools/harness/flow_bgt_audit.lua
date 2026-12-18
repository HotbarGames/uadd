-- Lua step 15 for flow_bgt.py, after flow_bgt.lua: the real Baganator recipe (UADD_Baganator/SelfTest.lua) run by
-- /uadd audit on the stand-in, in a game of its own (step 14 leaves the module off). Made-up English only.
-- The stand-in pieces the recipe calls are put in here, at the step's start, never in the shared Stand.lua (steps
-- 1-14 see none of them): its callback registry ("BagShow", "BagHide", "ShowCustomise" with a tab number), its skin
-- ("dark"), its slash command's "swap" between the single and the category bag view (a category view window made on
-- the first swap), and a second options tab.
-- Checks: the bag window in both views and each options tab opened, the bank and the guild bank listed as not opened;
-- a planted English label listed with its frame path, a planted cut Ukrainian label (its English read while the run
-- holds the key) flagged; then all closed, the view swapped back, the options window's last tab put back; recover
-- swaps back a view a /reload left swapped.
local H = HARNESS
local M, R = H.bgt, H.bgt.R

local X = { view = "Single", events = {}, tabs = {} }
M.audit = X

local function Frame(view) return rawget(_G, "Baganator_" .. view .. "ViewBackpackViewFramedark") end

local function Pieces()
    local S = BaganatorStandIn
    local function Category()
        local f = Frame("Category")
        if f then return f end
        f = CreateFrame("Frame", "Baganator_CategoryViewBackpackViewFramedark", UIParent)
        f:SetSize(400, 300)
        f:SetPoint("CENTER")
        X.planted = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        X.planted:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -8)
        X.planted:SetText("Wobbly sorting shelf")                   -- planted English: no words of ours for it
        f:Hide()
        return f
    end
    local function ShowView()
        local cur, other = (X.view == "Single" and S.main or Category()), (X.view == "Single" and Frame("Category") or S.main)
        if other then other:Hide() end
        cur:Show()
    end
    local function Dialog(i)
        local d = S.opt
        if not d then
            d = S.Options()
            d.lastIndex = 1
            for n = 2, 3 do
                local t = CreateFrame("Button", "BaganatorCustomiseDialogFramedarkTab" .. n, d)
                t:SetSize(70, 20)
                d.Tabs[n] = t
            end
            function d.SetIndex(self, n)                 -- as its mixin's: the tab's page shown, the index kept
                self.lastIndex = n
                X.tabs[#X.tabs + 1] = n
                local common = n == 2 and S.OptionsTab(2) or S.common
                if common then if n == 2 then common:Show() else common:Hide() end end
            end
        end
        d:Show()
        if i then d:SetIndex(3) end                     -- as the real handler: always its third tab
        return d
    end
    local handlers = {
        BagShow = function() ShowView() end,
        BagHide = function() S.main:Hide() local c = Frame("Category") if c then c:Hide() end end,
        ShowCustomise = function(i) Dialog(i) end,
    }
    Baganator = { CallbackRegistry = { TriggerEvent = function(_, event, ...)
        X.events[#X.events + 1] = event
        if handlers[event] then handlers[event](...) end
    end }, API = { Skins = { GetCurrentSkin = function() return "dark" end } } }
    SlashCmdList.Baganator = function(msg)
        if msg ~= "swap" then return end
        local shown = (S.main:IsShown() or (Frame("Category") and Frame("Category"):IsShown())) and true or false
        X.view = X.view == "Single" and "Category" or "Single"
        X.swaps = (X.swaps or 0) + 1
        if shown then ShowView() end
    end
end

local function Find(list, s)
    for _, e in ipairs(type(list) == "table" and list or {}) do
        local t = type(e) == "table" and e.t or e
        if type(t) == "string" and t:find(s, 1, true) then return e end
    end
end

local function All(list)
    local out = {}
    for _, e in ipairs(type(list) == "table" and list or {}) do
        out[#out + 1] = type(e) == "table" and (tostring(e.k) .. ":" .. tostring(e.t) .. "@" .. tostring(e.p)) or tostring(e)
    end
    return table.concat(out, " / ")
end

R[15] = function()
    local out, U, S = {}, UADD, BaganatorStandIn
    local Res, UK = M.Res, M.UK
    M.inject()
    Pieces()
    S.main:Hide()                                    -- as after login: no bag window open
    M.wait(0.1)
    -- a planted cut: its button label, drawn wider than its box while Ukrainian (its English fits)
    local b = S.button
    b:SetWidth(60)
    local real = b.GetUnboundedStringWidth
    b.IsTruncated = function(self) return (self:GetText() or ""):find("[\208\209]") ~= nil end
    b.GetUnboundedStringWidth = function(self)
        if (self:GetText() or ""):find("[\208\209]") then return 140 end
        return math.min(real(self), 50)
    end
    local recipe = U.SelfTestRecipes().bgt
    Res(out, "audit: the Baganator recipe is registered", type(recipe) == "table", "")
    local t0 = GetTime()
    SlashCmdList.UADD("audit bgt")
    H.pump(6000, function() return not U.SelfTestBusy() end, 0.05)
    local rec = U.SelfTestLast() or {}
    local m = (rec.modules or {}).bgt or {}
    Res(out, "audit: the run ends, no error", rec.done == true and not rec.err and not m.err and not m.skip,
        tostring(rec.err) .. " " .. tostring(m.err) .. " " .. tostring(m.skip))
    local opened = table.concat(type(m.opened) == "table" and m.opened or {}, ",")
    Res(out, "audit: opened the bag window in its other view and each options tab", opened:find("bags: other view", 1, true)
        and opened:find("options 1", 1, true) and opened:find("options 3", 1, true) and (m.pages or 0) == 4
        and (X.swaps or 0) >= 2, opened .. " pages " .. tostring(m.pages) .. " swaps " .. tostring(X.swaps))
    local tabs = table.concat(X.tabs, ",")
    Res(out, "audit: each options tab really shown (its handler always picks the third)",
        tabs:find("2", 1, true) ~= nil and S.common ~= nil, tabs .. " in "
        .. ("%.1f"):format(GetTime() - t0) .. " s")
    Res(out, "audit: the bank and the guild bank listed as not opened", type(m.unopened) == "table" and #m.unopened == 2
        and Find(m.unopened, "guild bank") ~= nil and Find(m.unopened, "bank (") ~= nil, All(m.unopened))
    local e = Find(m.left, "Wobbly sorting shelf")
    Res(out, "audit: the planted English listed with its frame path", e ~= nil
        and tostring(e.p):find("Baganator_CategoryViewBackpackViewFramedark", 1, true) ~= nil, All(m.left))
    local c = Find(m.clip, UK.button)
    Res(out, "audit: the planted cut Ukrainian flagged against its English", c ~= nil and c.k == "clip"
        and tostring(c.w):find(S.T.button, 1, true) ~= nil, All(m.clip))
    Res(out, "audit: no text left English after its holds", (m.counts and m.counts.back or 0) == 0, All(m.back))
    local d = S.opt
    Res(out, "audit: all closed after", not S.main:IsShown() and not (Frame("Category") and Frame("Category"):IsShown())
        and not (d and d:IsShown()), tostring(S.main:IsShown()) .. " " .. tostring(d and d:IsShown()))
    Res(out, "audit: the view swapped back, the options window's last tab put back", X.view == "Single"
        and d ~= nil and d.lastIndex == 1, X.view .. " " .. tostring(d and d.lastIndex))
    Res(out, "audit: the module on, the key let go", H.ns.UADD_Baganator.On() and not U.originalShown
        and S.button:GetText() == UK.button, tostring(S.button:GetText()))
    -- a /reload mid-run left the view swapped: recover swaps it back
    SlashCmdList.Baganator("swap")
    pcall(recipe.recover, { swapped = true })
    Res(out, "audit: recover swaps back a view left swapped", X.view == "Single", X.view)
    return out
end
