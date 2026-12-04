-- The render oracle, part 2 (part 1, render_oracle.lua: the model, which file draws a text). Here: whose text and
-- whose file, tracking the texts (SetText, SetFont, SetFontObject, tooltip and chat lines) and the look at each
-- HARNESS.step. render_oracle.py lua_source() joins both files into one chunk (named render_oracle.lua: a line
-- number past part 1's end is in this file).
-- Blame: a hit is "theirs" (listed, never a failed check) when another addon's code set the text and another
-- addon's code set the font that draws it (ForeverDungeonJournal reads its family's GetFont, the Latin member, and
-- sets that file by hand on its own Russian title: Journal.lua RefreshAll). Else "ours": UADD's text, UADD's font
-- (a give-back by path), the harness's, or nobody known (strict).
local H = HARNESS
local W = H.Widget
local O = H.oracle
local mod, Get, Judge, DEFAULT = O.mod, O.get, O.judge, O.default

-- ── Whose text, whose file, where ───────────────────────────────────────────────────────────────────
local UA_ONLY = { "\209[\148\150\151]", "\208[\132\134\135]", "\210[\144\145]" }
local function Setter(t)
    for level = 4, 40 do
        local info = debug.getinfo(level, "S")
        if not info then break end
        local s = info.source or ""
        if s:find("^@AddOns/UADD") then return "UADD" end
        local a = s:match("^@AddOns/([^/]+)/")
        if a then
            for _, pat in ipairs(UA_ONLY) do if t:find(pat) then return a .. "(ua)" end end
            return a
        end
    end
    return "harness"
end

-- The addon whose code set a font now: the nearest addon file on the stack ("UADD" for any UADD folder).
local function FontSetter()
    for level = 3, 40 do
        local info = debug.getinfo(level, "S")
        if not info then break end
        local s = info.source or ""
        if s:find("^@AddOns/UADD") then return "UADD" end
        local a = s:match("^@AddOns/([^/]+)/")
        if a then return a end
    end
    return "harness"
end

local NOT_THEIRS = { UADD = true, harness = true, ["?"] = true }
local function Blame(owner, by)
    if NOT_THEIRS[owner] or owner:find("%(ua%)$") or not by or NOT_THEIRS[by] then return "ours" end
    return "theirs"
end
O.blame = Blame

local function Path(w)
    local parts, cur = {}, w
    for _ = 1, 8 do
        if type(cur) ~= "table" then break end
        local nm = rawget(cur, "__name")
        if nm then table.insert(parts, 1, nm) break end
        local p, key = rawget(cur, "__parent"), nil
        if type(p) == "table" then for k, v in pairs(p) do if v == cur and type(k) == "string" then key = k break end end end
        table.insert(parts, 1, key or ("<" .. tostring(rawget(cur, "__type")) .. ">"))
        cur = p
    end
    return table.concat(parts, ".")
end

local function Placed(w)
    local top = w
    while rawget(top, "__parent") and rawget(top, "__parent") ~= UIParent do top = rawget(top, "__parent") end
    return top == UIParent or #(rawget(top, "__points") or {}) > 0 or rawget(top, "__showed")
end
local function Shown(w)
    local ok, v = pcall(function() return w:IsVisible() and (rawget(w, "__alpha") or 1) > 0 and Placed(w) end)
    return ok and v
end

local said = {}
local function Report(w, owner, path, hit, t, by)
    local key = tostring(rawget(w, "__id")) .. hit.setup .. owner .. path .. hit.file .. hit.char .. t
    if said[key] then return end
    said[key] = true
    local blame = Blame(owner, by)
    if #O.hits < 200 then O.hits[#O.hits + 1] = { setup = hit.setup, owner = owner, path = path, file = hit.file,
        char = hit.char, text = t, why = hit.why, by = by, blame = blame } end
    if not (O.quiet or H.boxQuiet) then
        mod.report(hit.setup, owner, path, hit.file, hit.char, t:sub(1, 80), hit.why, H.frameNo, by or "-", blame)
    end
end

-- ── Tracking texts ──────────────────────────────────────────────────────────────────────────────────
local live = setmetatable({}, { __mode = "k" })     -- fs with a non-ASCII text
local dirty = setmetatable({}, { __mode = "k" })
local bad = setmetatable({}, { __mode = "k" })      -- fs -> its hits
local owner = setmetatable({}, { __mode = "k" })
local fontBy = setmetatable({}, { __mode = "k" })   -- fs -> who set its font last (FontSetter)
local lines = {}                                    -- { w, text, owner, stand-in fs, path } added this frame

local function Target(self)
    local ty = rawget(self, "__type")
    if ty == "FontString" or ty == "EditBox" or ty == "Font" then return self end
    return rawget(self, "__fs")
end

local function Touch(self, m, by)
    local fs = type(self) == "table" and Target(self)
    if type(fs) ~= "table" then return end
    if rawget(fs, "__type") == "Font" then                 -- an object changed: every text on it may draw anew
        if m ~= "SetText" then for x in pairs(live) do dirty[x] = true end end
        return
    end
    if by then fontBy[fs] = by end
    if m == "SetText" then
        local t = Get(fs, "__text")
        if type(t) == "string" and t:find("[\128-\255]") then
            live[fs], owner[fs] = true, Setter(t)
        else
            live[fs], bad[fs] = nil, nil
            return
        end
    end
    if live[fs] then dirty[fs] = true end
end
O.touch = Touch

for _, m in ipairs({ "SetText", "SetFont", "SetFontObject" }) do
    local was = W[m]
    W[m] = function(self, ...)
        local r = { was(self, ...) }
        local by = m ~= "SetText" and FontSetter() or nil
        pcall(Touch, self, m, by)
        return unpack(r)
    end
end

-- Lines a frame draws that are no FontString here.
local function Line(w, t, std, path)
    if type(t) ~= "string" or not t:find("[\128-\255]") then return end
    lines[#lines + 1] = { w = w, t = t, owner = Setter(t), std = std, path = path }
end
local function TipLine(tip, n, t)
    local name = rawget(tip, "__name")
    local fs = name and rawget(_G, name .. "TextLeft" .. n)
    local std = fs or { __fontObject = rawget(_G, n == 1 and DEFAULT.tooltipHeader or DEFAULT.tooltip)
        or { __name = DEFAULT.tooltip, __font = { "Fonts\\FRIZQT__.TTF", 12 } } }
    Line(tip, t, std, (name or "<GameTooltip>") .. " line " .. n)
end
local addLine = W.AddLine
W.AddLine = function(self, t, ...)
    local r = { addLine(self, t, ...) }
    pcall(TipLine, self, rawget(self, "__lines") or 1, t)
    return unpack(r)
end
local double = H.tipDouble
if double then
    H.tipDouble = function(self, l, rt, ...)
        local r = { double(self, l, rt, ...) }
        pcall(TipLine, self, rawget(self, "__lines") or 1, l)
        pcall(TipLine, self, rawget(self, "__lines") or 1, rt)
        return unpack(r)
    end
end
local MSG = { MessageFrame = true, ScrollingMessageFrame = true }
local addMessage = W.AddMessage
W.AddMessage = function(self, msg, ...)
    local r = { addMessage(self, msg, ...) }
    pcall(function()
        if type(self) ~= "table" then return end
        local name = rawget(self, "__name")
        if not (MSG[rawget(self, "__type")] or (name and name:find("^ChatFrame%d"))) then return end
        local fs = rawget(self, "__fs")
        local std = (type(fs) == "table" and (rawget(fs, "__font") or rawget(fs, "__fontObject"))) and fs
            or { __fontObject = rawget(_G, DEFAULT.chat) or { __name = DEFAULT.chat, __font = { "Fonts\\ARIALN.TTF", 14 } } }
        Line(self, tostring(msg), std, (name or "<" .. tostring(rawget(self, "__type")) .. ">") .. " message")
    end)
    return unpack(r)
end

-- ── Each step ───────────────────────────────────────────────────────────────────────────────────────
local function Look()
    for fs in pairs(dirty) do
        dirty[fs] = nil
        local t = Get(fs, "__text")
        local hits = type(t) == "string" and Judge(fs, t) or {}
        bad[fs] = #hits > 0 and hits or nil
    end
    for fs, hits in pairs(bad) do
        if Shown(fs) then
            local t = Get(fs, "__text")
            local who = owner[fs] or "?"
            local uall = H.ns and H.ns.UALLF and H.ns.UALLF.replacements
            if type(uall) == "table" and uall[fs] then who = "UALLF" end
            for _, hit in ipairs(hits) do Report(fs, who, Path(fs), hit, tostring(t), fontBy[fs]) end
        end
    end
    local now = lines
    lines = {}
    for _, l in ipairs(now) do
        if rawget(l.w, "__type") == "GameTooltip" or Shown(l.w) then
            for _, hit in ipairs(Judge(l.std, l.t)) do Report(l.w, l.owner, l.path, hit, l.t) end
        end
    end
end
O.look = Look

local step = H.step
function H.step(...)
    local r = { step(...) }
    local ok, err = pcall(Look)
    if not ok and not O.quiet then
        mod.report("all", "oracle", "error", "-", "-", tostring(err), "oracle error", H.frameNo, "-", "ours")
    end
    return unpack(r)
end
