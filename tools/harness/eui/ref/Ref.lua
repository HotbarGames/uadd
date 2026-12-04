-- A REFERENCE for flow_eui.py (EUI_REF=1): the smallest module that does what the flow wants, written from the
-- hand-off (map A), only to prove the stand-in and the steps agree before the real UADD_EllesmereUI exists, and to
-- keep the steps honest. It is not shipped. Same name and key as the real module: it replaces EllesmereUI.L, .Lf,
-- .EnKey with a persistent wrapper that reads on/held at call time, and sets the engine's font fields.
local _, ns = ...
local U, E = UADD, EllesmereUI
local KEY = "eui"
local db
ns.EUI, ns.SORT = ns.EUI or {}, ns.SORT or {}
local orig = { L = E.L, Lf = E.Lf, EnKey = E.EnKey, blizz = E.GetBlizzardFontPath }
local ukToEn = {}
local drawn = setmetatable({}, { __mode = "k" })      -- our formatted text -> its English (a text of Lf)

function ns.On() return db ~= nil and db.enabled == true end
local function Words() return ns.On() and not U.originalShown end
local function Key(s) return "Code." .. U.Hash(s) end
local function Fault(err) pcall(U.ReportError, tostring(err)) pcall(U.Fault, KEY, tostring(err)) end

local function Ours(s)
    if type(s) ~= "string" or s == "" or (issecretvalue and issecretvalue(s)) or not Words() then return nil end
    local ok, uk = pcall(function() local v = ns.EUI[Key(s)] return type(v) == "string" and v or nil end)
    if not ok then Fault(uk) return nil end
    return uk
end

local function L(s)
    local uk = Ours(s)
    if not uk then return orig.L(s) end
    ukToEn[uk] = s
    return uk
end
local function Lf(s, ...)
    local uk = Ours(s)
    if uk then
        local ok, out = pcall(function(...)
            local sorts = ns.SORT[Key(s)] or ""
            for i = 1, #sorts do
                local c, a = sorts:sub(i, i), (select(i, ...))
                if c == "n" or (c == "v" and type(a) ~= "number") then return nil end
            end
            return uk:format(...)
        end, ...)
        if ok and out then
            ukToEn[uk] = s
            local okf, en = pcall(string.format, s, ...)
            if okf then drawn[out] = en end
            return out
        end
        if not ok then Fault(out) end
    end
    return orig.Lf(s, ...)
end
local function EnKey(s)
    if type(s) == "string" and ns.On() then local en = ukToEn[s] if en then return en end end
    return orig.EnKey(s)
end

-- Frames already drawn: English back at once on off and on hold, ours again on release (the addon redraws nothing).
local swapped = setmetatable({}, { __mode = "k" })
local ROOTS = { "EllesmereUIFrame", "EllesmereUILate", "EllesmereUIOptionsFrame" }
local function Each(f, fn, depth)
    for _, r in ipairs({ f:GetRegions() }) do if r.GetText then fn(r) end end
    for _, c in ipairs({ f:GetChildren() }) do if depth < 4 then Each(c, fn, depth + 1) end end
end
local function Sweep(back)
    for _, name in ipairs(ROOTS) do
        local root = rawget(_G, name)
        if type(root) == "table" then
            Each(root, function(fs)
                local t = fs:GetText()
                if back then
                    local en = type(t) == "string" and (ukToEn[t] or drawn[t])
                    if en then swapped[fs] = { en = en, uk = t } fs:SetText(en) end
                elseif swapped[fs] then
                    local r = swapped[fs]
                    swapped[fs] = nil
                    if t == r.en then fs:SetText(r.uk) end
                end
            end, 0)
        end
    end
end
if U.OnOriginal then U.OnOriginal(function() if ns.On() then Sweep(U.originalShown == true) end end, "EllesmereUI") end

local function Fonts(on)
    E._localeFont, E._localeScript = on and U.CyrFontPath() or nil, on and "cyrillic" or nil
    E.RefreshLocaleFontFallback()
end
function E.GetBlizzardFontPath()
    if ns.On() and E._localeFont then return E._localeFont end
    return orig.blizz()
end
E.L, E.Lf, E.EnKey = L, Lf, EnKey

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(_, _, name)
    if name ~= "UADD_EllesmereUI" then return end
    db = U.DB(KEY)
    if db.enabled == nil then db.enabled = true end
    if ns.On() then Fonts(true) end
end)

local function Command(args)
    local cmd = (args or ""):lower():match("^(%S*)")
    if cmd == "on" then db.enabled = true Fonts(true)
    elseif cmd == "off" then
        db.enabled = false
        Sweep(true)               -- English first, then the addon's own font (lesson 45)
        Fonts(false)
    end
end
-- Its prints are literal English: the prefix stays, the rest is ours.
local print_ = E.Print
function E.Print(text)
    local uk = Ours(text)
    return print_(uk or text)
end
U.RegisterModule(KEY, { title = "EllesmereUI", Status = function() return ns.On() and "on" or "off" end, Command = Command })
