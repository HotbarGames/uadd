-- UADD - Wuber: its Settings page: the language switch, the "write in English" switch, and the search.
--
-- "Show Wuber in English" (and /wuber language on|off) is Wuber's own saved choice (WuberDB.showEnglish). Wuber offers
-- it only on a translated client; with ours in, it is offered here too and works at once: on = our words step aside.

local _, ns = ...
local U = UADD

local type, pcall, pairs, ipairs = type, pcall, pairs, ipairs

local ROW = "Wuber's own text in English instead of your game's language; a change takes effect after a /reload."
local ROW_EN = "Wuber's own text in English instead of Ukrainian; a change takes effect at once."
local ROW_UK = "Тексти Wuber англійською замість української. Діє одразу."
local WRITE_EN = "Always on: Wuber writes to other players in English."
local WRITE_UK = "Завжди увімкнено: іншим гравцям Wuber пише англійською."
-- Two texts of our own, read as Wuber's words are, so the hold key and off find their way back.
ns.T[ROW_EN], ns.T[WRITE_EN] = ROW_UK, WRITE_UK
-- A label Wuber writes without its word table ("How whispers leave", UI/Settings/Rows.lua:1415).
ns.T["Button"] = ns.T["Button"] or "Кнопка"

local function Controls()
    local Rows = ns.Mod("UI.Settings.Rows")
    local st = Rows and Rows.st
    return type(st) == "table" and type(st.controls) == "table" and st.controls or nil, st
end

-- The player's choice of English for Wuber.
function ns.ShowsEnglish()
    local db = ns.W and ns.W.db
    return type(db) == "table" and db.showEnglish == true
end

-- ── The two rows ──────────────────────────────────────────────────────────────────────────────

local function Offered() return true, true end

local function LanguageRow(orig, ...)
    local L = ns.W.L
    rawset(L, ROW, L[ROW_EN])            -- its words say "after a /reload": not so with us
    local ok, y = pcall(orig, ...)
    rawset(L, ROW, nil)
    if not ok then error(y, 0) end
    return true, y
end

local function Lock(sw, locked)
    sw.disabled = locked or nil
    if type(sw.EnableMouse) == "function" then pcall(sw.EnableMouse, sw, not locked) end
    local r = sw.row
    if type(r) == "table" and type(r.SetAlpha) == "function" then pcall(r.SetAlpha, r, locked and 0.4 or 1) end
end

-- The first of "Button | Chat box | Off": its label and the title of its hover tip.
local function ButtonWord(seg)
    local b = type(seg) == "table" and type(seg.buttons) == "table" and seg.buttons[1]
    if type(b) ~= "table" then return end
    local word = ns.W.L["Button"]
    if type(b.label) == "table" and b.label:GetText() == "Button" then b.label:SetText(word) end
    local tip = b.wuberTip
    if type(tip) == "table" and tip.title == "Button" then tip.title = word end
end

-- "Write to other players in English": always so on an English client. Greyed, on, and its words say why. It stays that
-- way after an off (still true); the language switch then does nothing, so it is greyed too.
function ns.SettingsRows()
    local c = Controls()
    if not c then return end
    pcall(ButtonWord, c["drive.whisperMode"])
    local w = c["drive.writeEnglish"]
    if type(w) == "table" and not w.disabled then
        if type(w.SetOn) == "function" then pcall(w.SetOn, w, true) end
        Lock(w, true)
        local r = w.row
        if type(r) == "table" and type(r.desc) == "table" then
            pcall(r.desc.SetText, r.desc, ns.W.L[WRITE_EN])
        end
    end
    local s = c.showEnglish
    if type(s) == "table" then
        Lock(s, not ns.On())
        if type(s.SetOn) == "function" and s.on ~= ns.ShowsEnglish() then pcall(s.SetOn, s, ns.ShowsEnglish()) end
    end
end

local function Build(orig, ...)
    local out = orig(...)
    pcall(ns.SettingsRows)
    return true, out
end

-- ── /wuber language on|off ────────────────────────────────────────────────────────────────────

local function Command(_, rest)
    local word = (type(rest) == "string" and rest or ""):lower():match("^%s*(%S*)")
    local db = ns.W.db
    if (word == "on" or word == "off") and type(db) == "table" then
        db.showEnglish = word == "off" or nil
        ns.Sync()
        pcall(ns.SettingsRows)
    end
    if ns.ShowsEnglish() then
        U.Print("Wuber: зараз англійською. Знову українською: /wuber language on")
    else
        U.Print("Wuber: зараз українською (UADD). Англійською: /wuber language off")
    end
    return true, ns.W.Locale.Code()
end

-- ── The search ────────────────────────────────────────────────────────────────────────────────

local LOW = { ["Є"] = "є", ["І"] = "і", ["Ї"] = "ї", ["Ґ"] = "ґ" }
for i = 0, 31 do                          -- А-Я (D0 90 .. D0 AF) to а-я (D0 B0 .. D1 8F)
    LOW["\208" .. string.char(0x90 + i)] = i < 16 and "\208" .. string.char(0xB0 + i) or "\209" .. string.char(0x70 + i)
end
local function Lower(s) return (s:lower():gsub("[\208\210][\128-\191]", LOW)) end
ns.Lower = Lower

local added = {}                          -- label -> { its search words with ours, ours alone }

-- Wuber's hidden search words of a row get its own name, line and tip in small letters.
local function Keywords()
    local Rows = ns.Mod("UI.Settings.Rows")
    local _, st = Controls()
    local kw = Rows and Rows.KEYWORDS
    if type(kw) ~= "table" or type(st) ~= "table" then return end
    for _, rec in ipairs(type(st.index) == "table" and st.index or {}) do
        local label = type(rec) == "table" and rec.label
        if type(label) == "string" and ns.Cyr(label) then
            local more = Lower(label .. " " .. tostring(rec.desc or "") .. " " .. tostring(rec.tip or ""))
            local a = added[label]
            if not (a and a[1] == kw[label] and a[2] == more) then
                local own = a and a[1] == kw[label] and a[3] or type(kw[label]) == "string" and kw[label] or ""
                kw[label] = own .. " " .. more
                added[label] = { kw[label], more, own }
            end
        end
    end
end

-- A match by its name comes first and says no "why"; Wuber did not see that with a capital letter.
local function Match(orig, query)
    if not ns.Wanted() or type(query) ~= "string" or not ns.Cyr(query) then return false end
    Keywords()
    local list = orig(Lower(query))
    if type(list) ~= "table" then return true, list end
    local first, rest = {}, {}
    for _, m in ipairs(list) do
        local name = type(m.label) == "string" and Lower(m.label) or ""
        local why = {}
        for _, w in ipairs(type(m.why) == "table" and m.why or {}) do
            if not name:find(w, 1, true) then why[#why + 1] = w end
        end
        m.why = why
        local to = why[1] and rest or first
        to[#to + 1] = m
    end
    for _, m in ipairs(rest) do first[#first + 1] = m end
    return true, first
end

-- One long word is cut byte by byte to its room: a half letter at the end would be a box.
local function Why(orig, words)
    local text = orig(words)
    if type(text) ~= "string" then return true, text end
    return true, (text:gsub("[\192-\255]$", ""):gsub("[\224-\255][\128-\191]$", ""))
end

function ns.SettingsIn()
    local W = ns.W
    local Find, Rows = ns.Mod("UI.Settings.Find"), ns.Mod("UI.Settings.Rows")
    ns.Field(W.Locale, "Offered", Offered, nil, true)
    ns.Field(W.Locale, "Command", Command, nil, true)
    if Rows then ns.Field(Rows, "languageRow", LanguageRow, nil, true) end
    if type(W.UI) == "table" then ns.Field(W.UI, "BuildSettings", Build, nil, true) end
    if Find then
        ns.Field(Find, "match", Match)
        ns.Field(Find, "why", Why)
    end
    pcall(ns.SettingsRows)
end

-- The switch on the page: Wuber tells that a setting changed. One listener, once; it is idle while we are off.
local listening = false
function ns.SettingsListen()
    if listening or type(ns.W.Listen) ~= "function" then return end
    listening = true
    ns.W.Listen("SETTINGS", function(key)
        if key == "showEnglish" and ns.On() then ns.Guard(ns.Sync)() end
    end)
end
