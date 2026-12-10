-- UADD - Deadly Boss Mods: its options window (DBM-GUI, loaded on the first /dbm), the parts the core walker cannot
-- reach (Screen.lua walks the rest).
--   * Option labels with a description are SimpleHTML frames (DBM_GUI_Option_<n>Text), not FontStrings: a post-hook
--     on each one's SetText (hooked when the game makes it, U.OnNewFrame, a kind test first) swaps the text inside its
--     one paragraph for ours. The addon sets it twice and measures the height between, so the height fits ours.
--     Ours shows only in UADD's Cyrillic font on that paragraph, read back; no font: the English. Off: the English,
--     then the font object the addon gave the paragraph. Held: the English in our font (owner's rule).
--   * Its pages are hidden until shown (lesson 48): after the window shows a page (its DisplayFrame), that page is
--     walked on the next frame, never in a fight (lesson 36).
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub
local CYR = "[\208-\210]"

local G = {}
ns.Gui = G

local W = ns.Words
local OPEN, CLOSE = "<html><body><p>", "</p></body></html>"
local OPTION = "DBM_GUI_Option_"
local hooked = {}                                    -- html -> true (its hook is on for good)
local shown = setmetatable({}, { __mode = "k" })    -- html -> the text it shows now (SimpleHTML has no GetText)
local rec = setmetatable({}, { __mode = "k" })      -- html -> { en, uk } while ours shows
local fonted = setmetatable({}, { __mode = "k" })   -- html -> its font record (U.HtmlCyrOn) while ours is on
local busy, installed, newHooked, pageHooked = false, false, false, false
local count = 0

local function Inner(t)
    if type(t) ~= "string" or #t <= #OPEN + #CLOSE or sub(t, 1, #OPEN) ~= OPEN or sub(t, -#CLOSE) ~= CLOSE then
        return nil
    end
    return sub(t, #OPEN + 1, -#CLOSE - 1)
end

local function Put(h, t)
    busy = true
    local ok, err = pcall(h.SetText, h, t)
    busy = false
    if not ok then pcall(U.ReportError, tostring(err)) return false end
    shown[h] = t
    return true
end

local function FontBack(h)
    local was = fonted[h]
    if not was then return end
    fonted[h] = nil
    U.SafeCall(U.HtmlFontBack, h, was)
end

-- Our Cyrillic file on the paragraph at its size, read back (core U.HtmlCyrOn, lessons 2, 18, 44); its record keeps
-- the paragraph's font object (else the one the addon gives every such paragraph) for FontBack.
local function FontOn(h)
    if fonted[h] then return true end
    local ok, was = pcall(U.HtmlCyrOn, h, "p", rawget(_G, "GameFontNormal"))
    if not (ok and was) then return false end
    fonted[h] = was
    return true
end

local function Ask(t)
    local inner = Inner(t)
    if not inner or find(inner, CYR) then return nil end
    local uk = W.Text(inner)
    if not uk or find(uk, "[<>&]") then return nil end
    return OPEN .. uk .. CLOSE
end

-- The text as it should be now, the addon's last English being `t`.
local function Apply(h, t)
    rec[h] = nil
    if not installed or not ns.WordsWanted() then return end
    local out = Ask(t)
    if not out or not FontOn(h) then return end
    if Put(h, out) then
        rec[h] = { en = t, uk = out }
        count = count + 1
    else
        Put(h, t)
    end
end

local OnSet = ns.Guard(function(h, text)
    if busy then return end
    shown[h] = U.Plain(text)
    Apply(h, shown[h])
end)

local function Hook(h)
    if type(h) ~= "table" or hooked[h] then return hooked[h] == true end
    if not pcall(hooksecurefunc, h, "SetText", OnSet) then return false end
    hooked[h] = true
    return true
end

local function NewFrame(kind, name, parent)
    if kind ~= "SimpleHTML" or name ~= "$parentText" or not installed or type(parent) ~= "table" then return end
    local get = parent.GetName
    if type(get) ~= "function" then return end
    local ok, pname = pcall(get, parent)
    if not ok or type(pname) ~= "string" or sub(pname, 1, #OPTION) ~= OPTION then return end
    Hook(rawget(_G, pname .. "Text"))
end

-- Labels made while we were off: by the option's number; the addon keeps each label's English on its button.
local function Sweep()
    local miss = 0
    for i = 1, 30000 do
        local b = rawget(_G, OPTION .. i)
        if b == nil then
            miss = miss + 1
            if miss > 200 then break end
        else
            miss = 0
            local h = rawget(_G, OPTION .. i .. "Text")
            if type(h) == "table" and not hooked[h] and type(b) == "table" and Inner(U.Plain(rawget(b, "text"))) then
                local okT, kind = pcall(h.GetObjectType, h)
                if okT and kind == "SimpleHTML" and Hook(h) then shown[h] = U.Plain(rawget(b, "text")) end
            end
        end
    end
end

local function Page(_, f)
    if type(f) ~= "table" or not ns.On() then return end
    local function Walk()
        if U.AfterCombat(Walk) then return end
        if ns.Screen and ns.Screen.W then U.SafeCall(ns.Screen.W.Walk, f) end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0, Walk) else Walk() end
end

local function SyncNow()
    for h in pairs(hooked) do
        local r, t = rec[h], shown[h]
        if r and t == r.uk then
            if not (installed and ns.WordsWanted()) then
                Put(h, r.en)
                rec[h] = nil
                if not installed then FontBack(h) end         -- held: the English stays in our font
            end
        elseif t then
            U.SafeCall(Apply, h, t)
            if not installed then FontBack(h) end
        end
    end
end

local pending = false
local function Later() pending = false G.Sync() end

function G.Install()
    if not ns.On() then return end
    installed = true
    if not newHooked and type(U.OnNewFrame) == "function" then newHooked = U.OnNewFrame(NewFrame) and true end
    local frame = rawget(_G, "DBM_GUI_OptionsFrame")
    if not pageHooked and type(frame) == "table" and type(frame.DisplayFrame) == "function" then
        pageHooked = pcall(hooksecurefunc, frame, "DisplayFrame", Page)
    end
    if type(frame) == "table" then
        if U.AfterCombat(G.Install) then return end
        Sweep()
    end
    G.Sync()
end

function G.Sync()
    if pending then return end
    if U.AfterCombat(Later) then pending = true return end
    SyncNow()
end

-- Off: the English back where ours shows, then the addon's font object (at once, also in a fight).
function G.Remove()
    installed, pending = false, false
    for h in pairs(hooked) do
        local r = rec[h]
        if r and shown[h] == r.uk then Put(h, r.en) end
        rec[h] = nil
        FontBack(h)
    end
end

function G.Count() return count end
G.Hook, G.NewFrame, G.Shown, G.Ask = Hook, NewFrame, function(h) return shown[h] end, Ask   -- for the checks
