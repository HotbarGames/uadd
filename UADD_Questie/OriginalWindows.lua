-- UADD - Questie: the show-original key over Questie's open windows (Original.lua calls O.Redraw).
--
-- Questie's options window (its own popup and its pages in the game's settings) and the Journey
-- set their words once, when built (QuestieOptionsLayout's _Translate, the Journey's tabs). No
-- Questie call puts the words in again without building the page anew, and that would lose the
-- page, the scroll and the selection (lesson 67). So the key swaps the words alone: each shown
-- label with a Ukrainian of ours gets its English (Questie's own key, or QuestieDB's name), with
-- the marks around it kept (colour codes, an indent, "[12] ", " [ 3/7 ]", " (…)", ":"). On release
-- each such label gets its Ukrainian back, only if it still shows our English and has a Cyrillic
-- font; any other label keeps its English, which is whole and safe. The font is never touched:
-- held, UADD's font stays (U.FontsKept, lessons 32 and 45). A typed text is never read: only a
-- text box's hint (lesson 13). A page first built while held is built English by Questie: on
-- release OriginalBuilt.lua gives it our words (lesson 71).

local _, ns = ...
local U = UADD
local L, O = ns.Locale, ns.Original

local function Module(name)
    local ok, mod = pcall(function() return QuestieLoader:ImportModule(name) end)
    return ok and type(mod) == "table" and mod or nil
end

local rev, revFrom, revZones = {}, nil, -1   -- rev[uk] = English key; false: two keys, leave it
local swapped = setmetatable({}, { __mode = "k" })  -- swapped[fs] = { uk, en }
local MAX_FRAMES, MAX_DEPTH = 4000, 20

local function Add(key, uk)
    if type(key) ~= "string" or type(uk) ~= "string" or uk == "" or key:find("%", 1, true) then return end
    local old = rev[uk]
    if old == nil then rev[uk] = key
    elseif old and old ~= key and old:lower() ~= key:lower() then rev[uk] = false end   -- lesson 23
end

local function Rev()
    local over = L.override
    local count = L.stats.zones + (L.words or 0)    -- L.words: the game's own words (GameWords.lua)
    if revFrom == over and revZones == count then return rev end
    rev, revFrom, revZones = {}, over, count
    -- First Questie's own keys (two keys with one word of ours: false), then the game's words.
    if type(over) == "table" and type(over.translations) == "table" then
        for key, uk in pairs(over.translations) do Add(key, uk) end
    end
    local l10n = L.Questie_l10n()
    if l10n and type(l10n.translations) == "table" then
        for key, entry in pairs(l10n.translations) do
            if type(entry) == "table" then Add(key, rawget(entry, L.LOCALE)) end
        end
    end
    -- Last, and never against Questie's own key ("Dungeons", the game's "Dungeon": one word of ours).
    for en, uk in pairs(ns.GameWords.Made()) do
        if rev[uk] == nil then rev[uk] = en end
    end
    return rev
end
O.Rev = Rev

local OPEN = { "^|c%x%x%x%x%x%x%x%x", "^|r", "^|T[^|]*|t", "^ +", "^%[[^%]]*%] ", "^%d+/%d+ " }
local CLOSE = { "|r$", " %[[^%[%]]*%]$", " %([^()]*%)$", " |T[^|]*|t$", ":$", " +$" }

-- The English of body, or nil; second: stop, body is ours but has no one English (two keys, or
-- names whose English differ): the label stays as it is (lesson 23).
local function Word(body, map, names)
    local key = map[body]
    if key then return key end
    if key == false then return nil, true end
    local found = names()[body]
    if not found then return nil end
    local en = O.English(found)
    return en, not en
end

-- text with the one word look(body) gives swapped in, Questie's marks around it kept, else nil.
-- look returns the word, or nil and true to stop (the label stays as it is).
function O.Relabel(text, look)
    local s = 1
    for _ = 1, 8 do
        local body = text:sub(s)
        for _ = 1, 6 do
            local word, stop = look(body)
            if stop then return nil end
            if word then return text:sub(1, s - 1) .. word .. text:sub(s + #body) end
            local cut
            for _, p in ipairs(CLOSE) do
                cut = body:find(p)
                if cut then break end
            end
            if not cut or cut <= 1 then break end
            body = body:sub(1, cut - 1)
        end
        local moved = false
        for _, p in ipairs(OPEN) do
            local _, stop = text:find(p, s)
            if stop then s, moved = stop + 1, true; break end
        end
        if not moved then return nil end
    end
    return nil
end

-- text with its one word or name of ours swapped for English, else nil. names: a function giving
-- the name table, built only when a word is not one of Questie's keys.
function O.EnglishLabel(text, map, names)
    if type(text) ~= "string" or not text:find("[\208-\210]") then return nil end
    return O.Relabel(text, function(body) return Word(body, map, names) end)
end

local function Roots()
    local list = {}
    local E = Module("QuestieOptionsEngine")
    local popup = E and rawget(E, "popup")
    if type(popup) == "table" then list[#list + 1] = popup end
    if E and type(rawget(E, "tabs")) == "table" then
        for key in pairs(E.tabs) do
            local canvas = rawget(_G, "QuestieOptionsTab_Blizz_" .. tostring(key))
            if type(canvas) == "table" then list[#list + 1] = canvas end
        end
    end
    list[#list + 1] = O.Journey()                   -- OriginalJourney.lua
    return list
end

local function Visible(f)
    local ok, yes = pcall(function()
        return not f:IsForbidden() and f:IsVisible() and not U.WalkFrames.Protected(f)
    end)
    return ok and yes
end

local function Swap(fs, map, names)
    local ok, text = pcall(fs.GetText, fs)
    local was = swapped[fs]
    if not ok or was and was[2] == text then return end    -- a list row filled again since: swapped again
    local en = O.EnglishLabel(text, map, names)
    if en and en ~= text then
        swapped[fs] = { text, en }
        fs:SetText(en)
    end
end

-- Walks the frames of roots that usable(f) passes, through the core's frame lists, at most
-- MAX_FRAMES frames per root (one big page never starves the next): each(fs) on each FontString
-- shown(fs) passes and on a text box's hint (never its typed text); onFrame(f), if given, on each
-- frame walked.
function O.Walk(roots, usable, shown, each, onFrame)
    local seen, total = {}, 0
    for _, root in ipairs(roots) do
        local stack, count = {}, 0
        if usable(root) then stack[1] = { root, 0 } end
        while #stack > 0 and count < MAX_FRAMES do
            local top = table.remove(stack)
            local f, depth = top[1], top[2]
            if not seen[f] and usable(f) then
                seen[f], count = true, count + 1
                if onFrame then onFrame(f) end
                local box = f.GetObjectType and f:GetObjectType() == "EditBox"
                if box then
                    local hint = rawget(f, "Instructions")         -- the hint, never the typed text
                    if type(hint) == "table" and hint.GetText and shown(hint) then each(hint) end
                end
                for _, r in ipairs(U.Regions(f)) do
                    if r.GetObjectType and r:GetObjectType() == "FontString" and shown(r) then each(r) end
                end
                if depth < MAX_DEPTH then
                    for _, c in ipairs(U.Children(f)) do stack[#stack + 1] = { c, depth + 1 } end
                end
            end
        end
        total = total + count
    end
    return total
end

local function IsShownText(fs) return fs:IsVisible() end

-- Shown labels of root (or of every open window) to English. Visible frames only.
function O.ToEnglish(root)
    local roots = {}
    for _, f in ipairs(root and { root } or Roots()) do
        if Visible(f) then roots[#roots + 1] = f end
    end
    if #roots == 0 then return 0 end                -- nothing open: no reverse tables built
    local map, back = Rev(), nil
    local function names() back = back or O.Back(); return back end
    return O.Walk(roots, Visible, IsShownText, function(fs) Swap(fs, map, names) end)
end

function O.ToUkrainian()
    for fs, pair in pairs(swapped) do
        local ok, now = pcall(fs.GetText, fs)
        if ok and now == pair[2] and O.Drawn(fs) then fs:SetText(pair[1]) end
        swapped[fs] = nil
    end
    if O.Restore then O.Restore() end               -- pages built while held (OriginalBuilt.lua)
end

-- "/uadd questie off" while held put the English back: keep it, drop the records.
function O.Forget()
    for fs in pairs(swapped) do swapped[fs] = nil end
    if O.ForgetBuilt then O.ForgetBuilt() end
end

-- The words of the open windows, after the key changed. An error: what is drawn stays (whole
-- English or whole Ukrainian), Questie's part of UADD is reported.
-- A page shown while the key is held (HeaderFont's OnShow hook, the Journey's toggle, Questie's
-- window opened): its words too. In combat no walk (lesson 36): the frames wait, one timer for
-- all, and are walked after combat only if the key is still held then.
local waiting, timer = setmetatable({}, { __mode = "k" }), false

local function Later()
    timer = false
    local list = {}
    for f in pairs(waiting) do list[#list + 1] = f; waiting[f] = nil end
    for _, f in ipairs(list) do O.Shown(f) end
end

function O.Shown(frame)
    if not O.held or type(frame) ~= "table" then return end
    if O.HeldShown then O.HeldShown(frame) end      -- maybe built now, in English: release looks again
    if InCombatLockdown() then
        waiting[frame] = true
        if not timer then timer = U.AfterCombat(Later) end
        return
    end
    local ok, err = pcall(O.ToEnglish, frame)
    if not ok then U.ReportError(err); U.Fault("questie", err) end
end

-- The Journey (QuestieJourney.lua ToggleJourneyWindow) shown while held: its words too. Its frame
-- is AceGUI's, lent from a pool, so the module's call is hooked, never the frame (lesson 49).
-- Questie's own options window opened while held (QuestieOptionsEngine.ShowFrame): it may build its
-- side tabs now, in English.
local journeyDone, windowDone
local function HookShows()
    local J = Module("QuestieJourney")
    if not journeyDone and J and type(J.ToggleJourneyWindow) == "function" then
        journeyDone = true
        hooksecurefunc(J, "ToggleJourneyWindow", function()
            U.SafeCall(function()
                if O.held then O.Shown(O.Journey()) end
            end)
        end)
    end
    local E = Module("QuestieOptionsEngine")
    if not windowDone and E and type(E.ShowFrame) == "function" then
        windowDone = true
        hooksecurefunc(E, "ShowFrame", function()
            U.SafeCall(function()
                if O.held then O.Shown(rawget(E, "popup")) end
            end)
        end)
    end
end

function O.Redraw()
    local ok, err = pcall(function()
        if O.held then HookShows(); O.JourneyKey(); O.ToEnglish() else O.ToUkrainian(); O.JourneyKey() end
    end)
    if not ok then U.ReportError(err); U.Fault("questie", err) end
end
