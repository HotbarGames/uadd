-- UADD - BigWigs: where its fight texts are drawn. BigWigs' own objects are private and its globals are proxies, so
-- the FontStrings are found from outside, then handed to Swap.lua:
--   * Timer bars: BigWigs hands each bar it starts, and each bar it moves to its emphasized anchor, to whoever listens
--     to its public messages "BigWigs_BarCreated" and "BigWigs_BarEmphasized" (BigWigsLoader.RegisterMessage, the
--     way other addons listen to it). Ours listens only while on (lesson 37) and only reads: Swap.Bar(bar).
--   * Its messages, its emphasized message, the info box, the countdown and the anchors' titles: nameless frames made
--     in BigWigs_Plugins' main chunk. Only in the window from BigWigs_Core's ADDON_LOADED to BigWigs_Plugins'
--     (closed on the next frame at the latest; Module.lua opens and closes it) the new-FontString handler notes the
--     frame that made one, when the stack says a file of BigWigs_Plugins made it (at most 64 frames). Outside the
--     window the handler is one test (lesson 84). When on, each FontString of those frames goes to Swap.Plug.
--   * Emphasized messages may be put in capitals by BigWigs before they are drawn, so their English is no key of
--     ours. A listener of its "BigWigs_Message" (only while on) keeps capitals -> English (the last 8); ours for it
--     is drawn in capitals too (Cyrillic small letters to capitals here; Lua's upper leaves them small).
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local find, byte, char, gsub, upper = string.find, string.byte, string.char, string.gsub, string.upper
local CYR = "[\208-\210]"

local F = {}
ns.Find = F

local Swap = ns.Swap
local FROM = "AddOns/BigWigs_Plugins/"
local parents, nparents, watching = {}, 0, false
local listener, listening = {}, false
local caps, ncaps = {}, 0                            -- capitals' English -> its English (the last 8)

-- ── Capitals ─────────────────────────────────────────────────────────────────────────────────

-- Cyrillic small letters to capitals (UTF-8, two bytes each): а-п, р-я, ѐ-џ (ё є і ї), ґ. Other bytes stay.
local function CyrUp(s)
    s = gsub(s, "\208[\176-\191]", function(c) return "\208" .. char(byte(c, 2) - 32) end)
    s = gsub(s, "\209[\128-\159]", function(c)
        local b = byte(c, 2)
        if b <= 143 then return "\208" .. char(b + 32) end
        return "\208" .. char(b - 16)
    end)
    return (gsub(s, "\210\145", "\210\144"))
end
-- As BigWigs puts an emphasized message in capitals: the whole text, then its icons' closing |t small again.
local function Caps(s) return (gsub(upper(s), "(:%d+|)T", "%1t")) end

function F.English(t) return caps[t] end
function F.Upper(uk) return CyrUp(Caps(uk)) end

-- ── Listeners ────────────────────────────────────────────────────────────────────────────────

-- BigWigs_BarCreated / BigWigs_BarEmphasized: (event, its bars plugin, bar, ...).
local OnBar = ns.Guard(function(_, _, bar) Swap.Bar(bar) end)

-- BigWigs_Message: (event, module, key, text, colour, icon, emphasized). Noted before or after the text is drawn:
-- one drawn already (this listener came second) is asked again.
local OnMessage = ns.Guard(function(_, _, _, text, _, _, emphasized)
    if not emphasized or not Swap.Installed() then return end
    local s = U.Plain(text)
    if not s or s == "" or #s > 400 or find(s, CYR) then return end
    local up = Caps(s)
    if up == s then return end
    if caps[up] == nil then
        if ncaps >= 8 then caps, ncaps = {}, 0 end
        ncaps = ncaps + 1
    end
    caps[up] = s
    Swap.Again(up)
end)

local function Api()
    local L = rawget(_G, "BigWigsLoader")
    if type(L) ~= "table" then return nil end
    local ok, reg, unreg = pcall(function() return L.RegisterMessage, L.UnregisterMessage end)
    if not ok or type(reg) ~= "function" or type(unreg) ~= "function" then return nil end
    return reg, unreg
end

local EVENTS = { BigWigs_BarCreated = OnBar, BigWigs_BarEmphasized = OnBar, BigWigs_Message = OnMessage }

local function Listen()
    if listening then return end
    local reg = Api()
    if not reg then return end
    for event, fn in pairs(EVENTS) do
        if pcall(reg, listener, event, fn) then listening = true end
    end
end

local function Unlisten()
    if not listening then return end
    listening = false
    local _, unreg = Api()
    if not unreg then return end
    for event in pairs(EVENTS) do pcall(unreg, listener, event) end
end

-- ── The plugins' frames, made while BigWigs_Plugins loads ────────────────────────────────────

-- U.OnNewFontString: fn(the frame that made it). Outside the window: one test.
local function NewFont(f)
    if not watching or type(f) ~= "table" or parents[f] then return end
    if nparents >= 64 then watching = false return end
    if not U.CalledFrom(FROM) then return end
    parents[f] = true
    nparents = nparents + 1
end
if type(U.OnNewFontString) == "function" then U.OnNewFontString(NewFont) end

local function Plugins()
    for f in pairs(parents) do
        local ok, list = pcall(U.Regions, f)
        if ok and type(list) == "table" then
            for _, r in ipairs(list) do
                local okT, kind = pcall(r.GetObjectType, r)
                if okT and kind == "FontString" then Swap.Plug(r) end
            end
        end
    end
end

-- ADDON_LOADED of BigWigs_Core: its plugins load next, in the same call. The window ends at their ADDON_LOADED or
-- on the next frame, whichever comes first.
function F.Open()
    if watching then return end
    watching = true
    if C_Timer and C_Timer.After then C_Timer.After(0, function() watching = false end) end
end
function F.Close()
    watching = false
    if Swap.Installed() then F.Install() end
end

-- Swap.Install / Swap.Remove call these.
function F.Install()
    if not ns.On() then return end
    Listen()
    Plugins()
end
function F.Remove()
    Unlisten()
    caps, ncaps = {}, 0
end

-- For the checks.
function F.Listening() return listening end
function F.Watching() return watching end
function F.Parents() return nparents end
F.NewFont, F.OnBar, F.OnMessage, F.CyrUp, F.Caps = NewFont, OnBar, OnMessage, CyrUp, Caps
