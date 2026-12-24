-- flow_wub.py steps: the words Settings keeps for its search, and Wuber's hover tips drawn late. After flow_wub.lua.
local H = HARNESS
local M = H.wub
local R, X = M.R, M._
local Res, Wait, Try = X.Res, X.Wait, X.Try

-- ── Settings' kept words (UADD_Wuber/Screen.lua Index) ────────────────────────────────────────

R.index = function()
    local out, W, ns = {}, X.W, X.ns
    Try("settings", W.UI.OpenSettings)
    local st, Find = W.Mod("UI.Settings.Rows").st, W.Mod("UI.Settings.Find")
    local function Cyr()
        local got = {}
        for _, r in ipairs(st.index) do
            for _, k in ipairs({ "label", "desc", "tip" }) do
                if type(r[k]) == "string" and ns.Cyr(r[k]) then got[#got + 1] = r[k]:sub(1, 60) end
            end
        end
        return got
    end
    local function Scale()
        local got = {}
        for _, m in ipairs(Find.match("scale") or {}) do got[#got + 1] = tostring(m.rec.label) end
        table.sort(got)
        return got
    end
    local function Kept(what)
        local c = Cyr()
        Res(out, what .. ": Settings keeps no Ukrainian for its search", #c == 0, #c .. ": " .. X.First(c))
        return Scale()
    end
    if X.FULL then Res(out, "Settings keeps ours while on", #Cyr() > 20, #Cyr()) end
    X.Hold(true)
    local held = Kept("held")
    X.Hold(false)
    X.Off()
    local off = Kept("off")
    Res(out, "the search for 'scale' finds the same rows held as off", #off > 0 and table.concat(held, "|") == table.concat(off, "|"),
        #held .. " held, " .. #off .. " off: " .. X.First(held))
    X.On()
    return out
end

-- ── Hover tips (UADD_Wuber/Net.lua: Wuber keeps their words and draws them late) ──────────────

local STRIDE = 4                          -- every 4th of the ~800 tips: fast, and each kind is still met

local function Tipped()
    local all, seen = {}, {}
    local function Walk(f, d)
        if d > 14 or seen[f] then return end
        seen[f] = true
        if type(rawget(f, "wuberTip")) == "table" and f.wuberTipHooked then all[#all + 1] = f end
        if f.GetChildren then for _, ch in ipairs({ f:GetChildren() }) do Walk(ch, d + 1) end end
    end
    Walk(UIParent, 0)
    local some = {}
    for i = 1, #all, STRIDE do some[#some + 1] = all[i] end
    return some
end

local function Hover(tipped)
    local ns, got = X.ns, { n = 0, cyr = {}, box = {} }
    for _, f in ipairs(tipped) do
        local enter, leave = f:GetScript("OnEnter"), f:GetScript("OnLeave")
        if enter then
            pcall(enter, f)
            local card = WuberTip
            if card and card:IsShown() then
                got.n = got.n + 1
                for _, fs in ipairs(card.shown) do
                    local t = ns.TextOf(fs)
                    if t and ns.Cyr(t) then
                        got.cyr[#got.cyr + 1] = t:sub(1, 60)
                        if not X.CyrFont(fs) then got.box[#got.box + 1] = t:sub(1, 60) end
                    end
                end
            end
            if leave then pcall(leave, f) end
        end
    end
    return got
end

local function English(out, what, tipped)
    local c = Hover(tipped)
    Res(out, what .. ": hover tips open", c.n > 100, c.n)
    Res(out, what .. ": no tip has Ukrainian in a font without Cyrillic", #c.box == 0, #c.box .. ": " .. X.First(c.box))
    Res(out, what .. ": no tip keeps our words", #c.cyr == 0, #c.cyr .. ": " .. X.First(c.cyr))
end

-- The last step of its game: the errors turn the module off.
R.tips = function()
    local out, ns = {}, X.ns
    M.tour()
    local tipped = Tipped()
    local on = Hover(tipped)
    if X.FULL then Res(out, "tips are ours while on", #on.cyr > 100 and #on.box == 0, #on.cyr .. " lines, box " .. #on.box) end
    X.Hold(true)
    English(out, "held", tipped)
    X.Hold(false)
    X.Off()
    English(out, "off", tipped)
    X.On()
    Hover(tipped)                         -- ours drawn again, for the errors to find
    for i = 1, 5 do ns.Fail("made-up error " .. i) end
    Wait(100)
    Res(out, "5 errors turn the module off", not ns.On(), ns.Status())
    English(out, "after 5 errors", tipped)
    return out
end
