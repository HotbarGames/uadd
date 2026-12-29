-- Tooltips over OpenMap's windows: about 75 of their lines come from L (Locale.lua), so they show
-- our words. GameTooltip draws them with the client's standard fonts, which have no "і", "ї",
-- "є", "ґ" on an English client, and UALLF changes only the quest fonts, not the tooltip's.
-- So while GameTooltip is owned by one of OpenMap's frames (or the World Map), or is OpenMap's launcher
-- tooltip (its minimap button, the addon compartment, a broker display: Launcher() below), each of its lines
-- that shows Cyrillic gets UADD's font object on that one FontString (Fonts.Shared: a game tooltip
-- line never gets a font file by hand, lesson 18), and the saved object goes back exactly when the
-- tooltip is cleared or hidden. When the object does not take, the line stays English (never boxes;
-- a player's note keeps its text). The shared font objects are never changed. Nothing runs per frame (only on the tooltip's Show).
-- In combat (Fight below) no word work: L still holds ours (Locale.Sync waits), so each line of ours goes back
-- to its English, whole; a Cyrillic line not ours (a note) gets UADD's font object. Never boxes (lesson 45 again).
-- A line OpenMap built from its own English and our words gets the rest in Ukrainian when it is
-- only that and values ("Level 25  (від 20)": Words.Line), or our words and a zone name UALL saved
-- ("Куди: Orgrimmar": Parts.lua), so it is never half English.
-- A pin's note is the player's own text (maybe another player's): a line that is the note of the
-- pin the tooltip is over (its data, not its shape) is never changed, only drawn in our font.
-- A flight master pin (owner.node, Nodes.lua): line 1, the node's English name, in Ukrainian when every comma
-- part has a game name from the sources; the "From" line's slot likewise, else that line whole English.

local _, ns = ...
local T = {}
ns.Tooltip = T

if type(UADD) == "table" then UADD.OpenMapTooltip = T end   -- for the checks (tools/harness)

local CYR = "[\208-\210]"   -- the first byte of a Cyrillic letter in UTF-8
local CanRead = UADD.CanRead
local hooked = false
local lines = {}            -- tooltip lines that carry UADD's font object now
local named = {}            -- a node pin's lines with a game name of ours now -> { en = its English, uk = ours }

-- The owner, or one of its parents, is one of OpenMap's windows.
local function Ours(owner)
    if not CanRead(owner) or not owner.GetParent then return false end
    local set, f, top = ns.Screen.RootSet(), owner, UIParent
    for _ = 1, 30 do
        if set[f] then return true end
        f = f:GetParent()
        if f == top or not CanRead(f) then return false end      -- no window of ours is above UIParent
    end
    return false
end

-- Our font on a line of the tooltip. It has no middle dot, which another addon's line may hold (Shortest Path's
-- «<name> · <title>» on its map pins, fine till now in ClassicUA's font), so such a character is swapped there
-- (lesson 70). `mine`: a player's note; its shown text is kept, so a second Show knows it still.
local noted = {}            -- a note's line -> the text it shows after the swap
local function Take(fs, mine)
    if not ns.Fonts.Shared(fs) then return false end
    if UADD.Glue.Once(fs) and mine then noted[fs] = UADD.Plain(fs:GetText()) end
    return true
end

-- Is `t` the player's note, as written or as Take shows it? (Secret test first, lesson 35.)
local function Mine(fs, t, note)
    return note and type(t) == "string" and (t == UADD.Plain(note) or t == noted[fs]) or false
end

-- The note of the pin the owner shows (OpenMap: a map pin's .data, a pin list row's .pin), or nil.
local function Note(owner)
    local pin = type(owner) == "table" and (rawget(owner, "data") or rawget(owner, "pin"))
    local n = type(pin) == "table" and rawget(pin, "note")
    return type(n) == "string" and n ~= "" and n or nil
end

-- OpenMap's launcher (Map/Launcher.lua): its minimap button (off by default), the addon compartment's entry and a
-- LibDataBroker display fill GameTooltip with one Tip(owner): a title "|cff<ACCENT>Open|rMap", then 2-3 key lines
-- from L («Клік: …»). The owner is no window of ours (the minimap's edge, the compartment's menu, a display's
-- button), so Ours() never took it and our lines drew in the game's tooltip font (і, ї boxes). Known by its source:
-- line 1 is exactly that title, which only Launcher.lua draws (one compare, the cheapest test, lesson 12).
local title = nil   -- kept once known; not known yet (no OpenMap.ACCENT): asked again next time
local launch = {}   -- the launcher's (or a node pin's) lines from L now -> { en = English key, gold = drawn gold }
local GOLD = "|cffffd100"

local function Launcher(name)
    if not title then
        local om = rawget(_G, "OpenMap")
        local acc = type(om) == "table" and rawget(om, "ACCENT")
        title = type(acc) == "string" and "|cff" .. acc .. "Open|rMap" or nil
    end
    local fs = title and rawget(_G, name .. "TextLeft1")
    return type(fs) == "table" and fs.GetText and UADD.Plain(fs:GetText()) == title or false
end

-- A line through OpenMap's GoldKeys (our guard, T.Guard), as OpenMap golds its key lines; on an error, as it is.
local function Gold(t)
    local om = rawget(_G, "OpenMap")
    local gold = type(om) == "table" and rawget(om, "GoldKeys")
    if type(gold) ~= "function" then return t end
    local ok, g = pcall(gold, t)
    return ok and type(g) == "string" and g or t
end

-- A launcher line's English key: its text without GoldKeys' gold, as L's key or our word for it.
local function KeyOf(t)
    if t:sub(1, #GOLD) == GOLD then
        local e = t:find("|r", #GOLD + 1, true)
        if e then t = t:sub(#GOLD + 1, e - 1) .. t:sub(e + 2) end
    end
    local Lc = ns.Locale
    if Lc.entries[t] then return t end
    local en = Lc.English(t)
    return en and Lc.entries[en] and en or nil
end

-- A line of ours as OpenMap draws its English: L's key (gold again when it was), else its English whole.
local function EnglishOf(t)
    local key = KeyOf(t)
    if key then return t:sub(1, #GOLD) == GOLD and Gold(key) or key end
    return ns.Locale.English(t) or ns.Words.English(t)
end

local function Fighting() return InCombatLockdown and InCombatLockdown() or false end

-- In combat: OpenMap's tooltip already holds our words (L), in the game's font. No look-ups, no font on our
-- lines: each goes back to its English (whole English is always fine, boxes never). A Cyrillic line that is
-- not ours (a pin's note) gets UADD's font object, as out of combat. Cheapest test first: any Cyrillic line.
local function Fight(tip, name)
    local n, any = (tip.NumLines and tip:NumLines()) or 0, false
    for i = 1, n do
        local fs = rawget(_G, name .. "TextLeft" .. i)
        local t = type(fs) == "table" and fs.GetText and UADD.Plain(fs:GetText())
        if type(t) == "string" and t:find(CYR) then any = true break end
        fs = rawget(_G, name .. "TextRight" .. i)
        t = type(fs) == "table" and fs.GetText and UADD.Plain(fs:GetText())
        if type(t) == "string" and t:find(CYR) then any = true break end
    end
    if not any then return end
    local owner = tip.GetOwner and tip:GetOwner()
    local launcher = Launcher(name)
    if not launcher and not Ours(owner) then return end
    local note = not launcher and Note(owner)
    for i = 1, n do
        for _, side in ipairs({ "Left", "Right" }) do
            local fs = rawget(_G, name .. "Text" .. side .. i)
            local t = type(fs) == "table" and fs.GetText and UADD.Plain(fs:GetText())
            if type(t) == "string" and t:find(CYR) then
                local mine = Mine(fs, t, note)   -- the player's: as written
                local en = not mine and EnglishOf(t)
                if en and not en:find(CYR) then
                    fs:SetText(en)
                elseif Take(fs, mine) then
                    lines[fs] = true
                end
            end
        end
    end
end

local function OnShow(tip)
    if not ns.On() then return end
    local name = tip:GetName()
    if type(name) ~= "string" then return end
    if Fighting() then return Fight(tip, name) end
    local owner = tip.GetOwner and tip:GetOwner()
    local launcher = Launcher(name)
    if not (launcher or Ours(owner)) then return end
    local note = not launcher and Note(owner)
    local node = not launcher and ns.Nodes.Of(owner)   -- a flight master pin: its node's English name
    for i = 1, (tip.NumLines and tip:NumLines()) or 0 do
        for _, side in ipairs({ "Left", "Right" }) do
            local fs = rawget(_G, name .. "Text" .. side .. i)
            local t = type(fs) == "table" and fs.GetText and UADD.Plain(fs:GetText())
            -- a node pin's lines from L too («Вивчено», a key line): English before the font goes back (lesson 45)
            if (node or launcher and i > 1) and type(t) == "string" then
                local key = KeyOf(t)          -- gold again on a redraw only where OpenMap golded it
                launch[fs] = key and { en = key, gold = t:sub(1, #GOLD) == GOLD } or nil
            end
            local mine = Mine(fs, t, note)   -- the player's: as written
            local rec = named[fs]
            if rec and t == rec.uk then
                -- ours already (put back on the key's release, T.Sync)
            elseif node and i == 1 and side == "Left" and t == node then
                local uk = ns.WordsWanted() and ns.Nodes.Name(t)
                if uk then
                    fs:SetText(uk)
                    if Take(fs) then
                        lines[fs], named[fs] = true, { en = t, uk = uk }
                    else
                        fs:SetText(t)                    -- no font for ours: the name's English, never boxes
                    end
                end
            elseif type(t) == "string" and t:find(CYR) then
                local from = not mine and node and ns.Nodes.From(t)   -- "Звідки: <node>, близько 5:00"
                local fromEn = from and ns.Locale.English(t)          -- its English, for held, off, no font
                if not fromEn then from = nil end
                local uk = from or not mine and (ns.Words.Line(t)   -- "Level 25  (від 20)": English around L
                    or not ns.Words.Whole(t) and ns.Words.English(t))   -- "Куди: Nowhere": all English
                if uk and uk ~= t then fs:SetText(uk) end
                local now = UADD.Plain(fs:GetText())
                if Take(fs, mine) then
                    lines[fs] = true
                    if fromEn then named[fs] = { en = fromEn, uk = from } end
                elseif not mine and type(now) == "string" then
                    -- no font for ours: the line its English whole, never boxes
                    local en = fromEn or ns.Locale.English(now) or ns.Words.English(now)
                    if en and en ~= now then fs:SetText(en) end
                end
            end
        end
    end
end

-- Every tooltip line back to its own font object (only while ours is still on it). A cleared or
-- hidden tooltip's line is the game's again, so it goes back also while the key is held
-- (UADD.FontsKept); a line that still has ours stays listed, so a later clear or off finds it.
function T.Stop()
    for fs in pairs(launch) do launch[fs] = nil end
    for fs in pairs(named) do named[fs] = nil end
    local list = {}
    for fs in pairs(lines) do list[#list + 1] = fs end
    for _, fs in ipairs(list) do
        noted[fs] = nil      -- only a line in `lines` is noted: no walk of its own on each clear (lesson 84)
        pcall(ns.Fonts.Back, fs)
        local ok, p = pcall(fs.GetFont, fs)
        if not (ok and UADD.IsCyrFont(p)) then lines[fs] = nil end
    end
end

-- The hold key, its release, off and on while the launcher's tooltip shows: each key line as Launcher.lua would
-- draw it now (L's word, after Locale.Sync, through GoldKeys): English exactly while held or off; Ukrainian again
-- in our font on release, else its English whole (OnShow). Called by Module.lua's Sync.
-- A node pin's lines (Nodes.lua): their English while held or off; ours again on release while our font is on.
local function SyncNamed()
    local want = ns.WordsWanted()
    for fs, r in pairs(named) do
        local now = UADD.Plain(fs:GetText())
        if not want then
            if now == r.uk then fs:SetText(r.en) end
        elseif now == r.en and UADD.IsCyrFont((fs:GetFont())) then
            fs:SetText(r.uk)
        end
    end
end

function T.Sync()
    local tip = rawget(_G, "GameTooltip")
    if type(tip) ~= "table" or not tip:IsShown() then return end
    SyncNamed()
    if next(launch) == nil then return end
    local om = rawget(_G, "OpenMap")
    local L = type(om) == "table" and rawget(om, "L")
    if type(L) ~= "table" then return end
    local want = ns.WordsWanted()
    for fs, r in pairs(launch) do
        local t = L[r.en]
        -- off or held in combat: L keeps ours till combat ends (Locale.Sync waits), so its English key
        if not want and type(t) == "string" and t:find(CYR) then t = r.en end
        if type(t) == "string" then fs:SetText(r.gold and Gold(t) or t) end
    end
    if ns.WordsWanted() then OnShow(tip) end
end

-- OpenMap's GoldKeys (Map/Panel.lua) colours a tooltip line's keys gold: the text before its colon. It finds
-- the colon by a set of bytes, ":" and the 3 bytes of the full-width "：" one by one; two of them (0x9A, 0xBC)
-- are also the 2nd byte of «К» and «м». So «Клік: ...» was cut inside its first letter and drew two boxes
-- (the owner's shot, 2026-12-01; lesson 39 again). A guard, on, held or off: a line of plain ASCII goes
-- to OpenMap's own function (the same output); any other finds the colon as a whole letter. Our error:
-- the line as it is, no gold. All of OpenMap's map tooltips read ns.GoldKeys when they draw; Panel.lua's
-- own 3 calls cannot be reached, so our words there carry no «К» or «м» before the colon (the unit test).
local FULL, guardFn = "\239\188\154", nil
local function Keys(line)
    local a, b = line:find(":", 1, true), line:find(FULL, 1, true)
    if b and (not a or b < a) then a = b end
    if not a or a == 1 then return line end
    return "|cffffd100" .. line:sub(1, a - 1) .. "|r" .. line:sub(a)
end
T.Keys = Keys

function T.Guard()
    local om = rawget(_G, "OpenMap")
    local own = type(om) == "table" and rawget(om, "GoldKeys")
    if type(own) ~= "function" or own == guardFn then return end
    guardFn = function(line)
        if type(line) ~= "string" or not line:find("[\128-\255]") then return own(line) end
        local ok, out = pcall(Keys, line)
        return ok and out or line
    end
    rawset(om, "GoldKeys", guardFn)
end
pcall(T.Guard)   -- at load: OpenMap (a dependency) has set it by now

function T.Install()
    pcall(T.Guard)
    local tip = rawget(_G, "GameTooltip")
    if hooked or type(tip) ~= "table" or not tip.HookScript then return end
    hooked = true
    hooksecurefunc(tip, "Show", function(self) UADD.SafeCall(OnShow, self) end)
    pcall(tip.HookScript, tip, "OnTooltipCleared", T.Stop)
    tip:HookScript("OnHide", T.Stop)
end

-- For the checks: tooltip lines in our font now.
function T.Count()
    local n = 0
    for fs in pairs(lines) do
        if UADD.IsCyrFont((fs:GetFont())) then n = n + 1 end
    end
    return n
end
