-- UADD - GearQuest Forever: a profession it glues to a count or into a line (the owner's shot, 2026-12-29).
--   * Its Orders page's profession buttons: "<profession> (<count>)", built in its code. A profession is a game name:
--     ours only from the sources (Window.lua ProfWord: UADD.UALL.Text, lessons 17, 20), else the whole label its English.
--   * Our label needs a Cyrillic face in every state of the button (core U.CyrFix, lesson 46), and its widths and
--     places were made for the English: laid out again as its own paint does, with its wrap; its column row and its
--     list move with the number of lines (lesson 5). The colour it gave the label stays. The button's `profession`
--     (what a click picks) is never changed.
--   * Held: the English, our face kept. Off: the English, then its own font, then its layout again (lesson 45).
--   * Two lines its log builds with a profession in them (the skill a craft needs, a source mark's tip): the words
--     around it are ours from its L, so the English name made half a line. The source's word goes in; with none,
--     or with another English name there, the line is asked again with our lookup shut: whole English.
--   * The tip on a craft's price: a material's name (with its count) in the sources' word, else its English.
-- Called after its paint by Rows.lua. Errors are counted; the buttons then show their English. No English here.

local _, ns = ...
local U = UADD
local G = ns.Glued

local P = {}
ns.Profs = P

local KEY = "gq"
local CYR = "[\208-\211]"
local MOST = 40                                      -- buttons looked at
local LEFT, LINE, GAP, PAD, LEAST = 8, 26, 6, 20, 90 -- its paint's own numbers
local kept = setmetatable({}, { __mode = "k" })      -- label -> its own font, while ours is on it
local said = setmetatable({}, { __mode = "k" })      -- label -> { its English, ours } shown now
local made = 0

local function Fault(err)
    pcall(U.ReportError, tostring(err))
    pcall(U.Fault, KEY, tostring(err))
end

local function LabelOf(btn)
    if type(btn) ~= "table" or type(btn.GetFontString) ~= "function" then return nil end
    local fs = btn:GetFontString()
    return type(fs) == "table" and fs or nil
end

-- Ours for a button's whole English label, or nil and "wait" (ask again later).
local function Ours(btn, en)
    local prof = U.Plain(rawget(btn, "profession"))
    if type(prof) ~= "string" or prof == "" or not en or en:sub(1, #prof) ~= prof then return nil end
    local count = en:sub(#prof + 1):match("^ %(%d+%)$")
    if not count then return nil end
    local uk, wait = ns.Window.ProfWord(prof)
    return uk and uk .. count or nil, wait
end

-- Its English back, then its own font (held: core keeps ours on it). True: something changed.
local function Back(fs)
    local rec, had = said[fs], kept[fs] ~= nil
    said[fs] = nil
    if rec and G.GetText(fs) == rec[2] then G.SetRaw(fs, rec[1]) else rec = nil end
    U.CyrUnfix(fs, kept)
    return rec ~= nil or had and kept[fs] == nil
end

local function Turn(btn, fs, on)
    local t = G.GetText(fs)
    if said[fs] and said[fs][2] ~= t then said[fs] = nil end        -- painted again since
    if not on then return Back(fs) end
    if said[fs] then return false end
    local uk, wait = Ours(btn, t)
    if not uk then return Back(fs), wait end
    if not U.CyrFix(fs, kept) then return Back(fs) end              -- no Cyrillic face: its English
    if not G.SetRaw(fs, uk) then
        said[fs] = { t, G.GetText(fs) }
        return Back(fs)
    end
    said[fs] = { t, uk }
    made = made + 1
    return true
end

-- Its font change may bring the font object's colour: the one its paint gave the label goes back on.
local function TurnKept(btn, fs, on)
    local r, g, b, a = fs:GetTextColor()
    local changed, wait = Turn(btn, fs, on)
    if changed and type(r) == "number" then fs:SetTextColor(r, g, b, a) end
    return changed, wait
end

local function Move(frame, dy, only)
    if type(frame) ~= "table" then return end
    local at = {}
    for i = 1, frame:GetNumPoints() do at[i] = { frame:GetPoint(i) } end
    frame:ClearAllPoints()
    for _, p in ipairs(at) do
        frame:SetPoint(p[1], p[2], p[3], p[4], (not only or p[1] == only) and p[5] + dy or p[5])
    end
end

-- The buttons' widths and places again, as its paint makes them, for what shows now.
local function Layout(page, list)
    local limit = page:GetWidth()
    if not limit or limit < 200 then limit = 700 end
    local x, y, was
    for i = 1, math.min(#list, MOST) do
        local btn = list[i]
        if G.Shown(btn) then
            local point, _, _, bx, by = btn:GetPoint(1)
            if point ~= "TOPLEFT" then return end                   -- another layout than the one we know
            if not x then x, y = bx, by end
            was = by
            local fs = LabelOf(btn)
            local w = math.max(LEAST, (fs and fs:GetStringWidth() or 80) + PAD)
            btn:SetWidth(w)
            if x > LEFT and x + w > limit - LEFT then x, y = LEFT, y - LINE end
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
            x = x + w + GAP
        end
    end
    if was and y ~= was then
        Move(rawget(page, "columns"), y - was)
        Move(rawget(page, "scroll"), y - was, "TOPLEFT")
    end
end

local function Paint(page, list, on)
    local changed, wait = false, false
    for i = 1, math.min(#list, MOST) do
        local btn = list[i]
        local fs = LabelOf(btn)
        if fs and (on or said[fs] or kept[fs]) then
            local c, w = TurnKept(btn, fs, on and G.Shown(btn))
            changed, wait = changed or c, wait or w == true
        end
    end
    if changed then Layout(page, list) end
    return wait
end

-- After its paint, and on each switch: every button to the side of now. True: a word is still waited for.
function P.Paint(page)
    local list = type(page) == "table" and rawget(page, "profButtons")
    if type(list) ~= "table" then return false end
    local ok, wait = pcall(Paint, page, list, ns.On() and G.InForce())
    if ok then return wait end
    Fault(wait)
    pcall(Paint, page, list, false)                                  -- no half-made row: its English
    return false
end

-- ── Lines with a profession in them ─────────────────────────────────────────────────────────────

-- text: its line, our words around `name`. The source's word in its place, or its whole English (`again`).
-- A name that is no profession (a dungeon): its template is English too, so always the whole English.
local function Line(text, name, isProf, again)
    if type(text) ~= "string" or not text:find(CYR) then return text end
    if type(name) ~= "string" or name == "" or not text:find(name, 1, true) then return text end
    if isProf and name:find(CYR) then return text end
    local uk = isProf and ns.Window.ProfWord(name)
    if uk then
        local out, from = {}, 1
        while true do
            local a, b = text:find(name, from, true)
            if not a then break end
            out[#out + 1] = text:sub(from, a - 1) .. uk
            from = b + 1
        end
        return table.concat(out) .. text:sub(from)
    end
    return again()
end

local function None() return nil end

-- Its method, its answer made whole; `NameOf` gives the English name in the line, and true for a profession.
local function Wrap(log, method, NameOf)
    local own = rawget(log, method)
    if type(own) ~= "function" then return end
    log[method] = function(self, ...)
        local text = own(self, ...)
        if not ns.On() or not G.InForce() then return text end
        local arg = { n = select("#", ...), ... }
        local ok, out = pcall(function()
            local name, isProf = NameOf(self, unpack(arg, 1, arg.n))
            return Line(text, name, isProf, function()
                local was = ns.Loc.block
                ns.Loc.block = None                                  -- our lookup shut: its English
                local okE, en = pcall(own, self, unpack(arg, 1, arg.n))
                ns.Loc.block = was
                return okE and en or text
            end)
        end)
        if ok then return out end
        Fault(out)
        return text
    end
end

-- The tip on a craft's price: a material's name, glued to its count. Its rows hold the names; ours stand in them
-- (U.UALL.Item, through Rows.lua) only while its tip is written, so its data and a tip opened later stay its own.
local function PriceTip(orders)
    local own = rawget(orders, "ShowPriceTip")
    if type(own) ~= "function" then return end
    orders.ShowPriceTip = function(self, button, ...)
        local was = {}
        if ns.On() and G.InForce() then
            local ok, err = pcall(function()
                local cost = type(button) == "table" and rawget(button, "cost")
                local list = type(cost) == "table" and cost.lines
                for i = 1, type(list) == "table" and math.min(#list, MOST) or 0 do
                    local line, en = list[i], U.Plain(list[i].name)
                    local uk = type(en) == "string" and ns.Rows.Item(en)
                    if uk and uk ~= en then was[line], line.name = en, uk end
                end
            end)
            if not ok then Fault(err) end
        end
        local ok, err = pcall(own, self, button, ...)
        for line, en in pairs(was) do line.name = en end
        if not ok then error(err, 0) end                             -- its own error stays its own
    end
end

local wrapped = false
function P.Install()
    local g = ns.Loc.Addon()
    local log = g and rawget(g, "Log")
    if wrapped or type(log) ~= "table" then return end
    wrapped = true
    Wrap(log, "ProfessionSkillLine", function(_, profession) return profession, true end)
    Wrap(log, "SourceMarkLabel", function(self, entry)                -- its source mark's tip
        local kind = self:SourceIconKind(entry)
        if kind == "profession" then return self:EntryProfessionName(entry), true end
        if kind == "boss_drop" or kind == "raid_trash" then return self:SourceSubfilterLabel(entry), false end
    end)
    local orders = rawget(g, "Orders")
    if type(orders) == "table" then PriceTip(orders) end
end

function P.Count() return made end
