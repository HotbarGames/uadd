-- Tooltips the journal fills on hover, for flow_dj_maptip.py. Each stand-in's OnEnter fills GameTooltip once through
-- the journal's own FDJ.L, in the language of that moment:
--   mark   a world map mark (its Systems/MapMarkers.lua): a button on the map with its key (_fdjKey) and its target;
--   button a journal button with no fields of its own: its OnEnter runs from a file in the journal's folder;
--   mini   the minimap button LibDBIcon makes for the journal (by its name), from a library copy in another folder;
--   other  another addon's button whose tip carries the journal's words: never the journal's own;
--   loop   a journal button whose OnEnter (when M.loopOn) leads back to the module's tip redraw.
-- The mark also gets the journal's real walk hook (FDJ.WalkMapPin: a HookScript that adds a line to the tip).
-- As in the client, a stand-in's HookScript keeps its hooks apart (GetScript gives the base alone) and
-- ExecuteFrameScript runs the base, then the hooks; hover and leave go through it.
-- Only locale keys here; the words (English and ours) are read from the journal's locale tables at run time.
-- flow_dj_maptip.py loads this file under a harness path, so its frames are no "[string]" game code on the stack.
local H = HARNESS
local M = {}
H.djmt = M

local KEYS = { "QUEST_STARTS_HERE", "MAP_LEFT_TARGET", "MAP_RIGHT_REMOVE" }
local NAME = "Zorp Quix"                 -- a made-up title, never a word of ours
local function FDJ() return rawget(_G, "ForeverDungeonJournal_NS") end
local function Cyr(t) return type(t) == "string" and t:find("[\208\209\210][\128-\191]") ~= nil end

-- The harness's GameTooltip counts its lines but draws none: each call now writes its line first (as the client
-- does before any post-hook), then runs what was there (the core's hooks and the module's SetOwner hook stay).
local tip = GameTooltip
local function Line(i) return rawget(_G, "GameTooltipTextLeft" .. i) end
local function Clear()
    for i = 1, 8 do local fs = Line(i) if fs then fs:SetText(nil) end end
end
local function Put(self, text)
    local i = math.min((self.__lines or 0) + 1, 8)
    local fs = Line(i)
    if fs then fs:SetText(text) end
end
local was = { SetOwner = tip.SetOwner, ClearLines = tip.ClearLines, SetText = tip.SetText, AddLine = tip.AddLine }
tip.SetOwner = function(self, ...) Clear() return was.SetOwner(self, ...) end
tip.ClearLines = function(self, ...) Clear() return was.ClearLines(self, ...) end
tip.SetText = function(self, text, ...)
    Clear()
    self.__lines = 0
    Put(self, text)
    local r = was.SetText(self, text, ...)
    self.__lines = 1
    return r
end
tip.AddLine = function(self, text, ...) Put(self, text) return was.AddLine(self, text, ...) end

-- What each OnEnter does, in short (title, its lines through FDJ.L, then shown); made from a chunk of that file.
local BODY = [[
local KEYS, NAME, runs, kind, M = ...
return function(self)
    runs[kind] = runs[kind] + 1
    local fdj = ForeverDungeonJournal_NS
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(NAME)
    for _, k in ipairs(KEYS) do GameTooltip:AddLine(fdj.L(k)) end
    GameTooltip:Show()
    if kind == "loop" and M.loopOn then HARNESS.ns.UADD_DungeonJournal.Lang.MapTip() end
end
]]
local FILE = {
    button = "@AddOns/ForeverDungeonJournal/Core/Journal.lua",
    loop = "@AddOns/ForeverDungeonJournal/Core/Journal.lua",
    mini = "@AddOns/ZorpBits/Libs/LibDBIcon-1.0/LibDBIcon-1.0.lua",
    other = "@AddOns/ZorpBits/Zorp.lua",
}
M.runs = { mark = 0, button = 0, mini = 0, other = 0, loop = 0 }
local frames, over = {}, {}

-- The client's HookScript and ExecuteFrameScript (the harness's own HookScript folds a hook into the base).
local function Hook(self, name, fn)
    if not self:GetScript(name) then return self:SetScript(name, fn) end
    local h = rawget(self, "__hooks") or {}
    rawset(self, "__hooks", h)
    h[name] = h[name] or {}
    table.insert(h[name], fn)
end
M.execs = 0
function M.exec(f, name, ...)
    M.execs = M.execs + 1
    local base = f:GetScript(name)
    if base then base(f, ...) end
    local h = rawget(f, "__hooks")
    for _, fn in ipairs(h and h[name] or {}) do fn(f, ...) end
end
ExecuteFrameScript = M.exec
function M.noExec(gone) ExecuteFrameScript = (not gone) and M.exec or nil end

function M.make(kind)
    kind = kind or "mark"
    if frames[kind] then return true end
    local parent = kind == "mark" and rawget(_G, "WorldMapFrame") or UIParent
    local f = CreateFrame("Button", kind == "mini" and "LibDBIcon10_ForeverDungeonJournal" or nil, parent)
    if kind == "mark" then
        f._fdjKey = "npc:zorp"
        f._fdjCanTarget = true
        f.target = { kind = "questgiver", label = NAME }
    end
    -- the mark's OnEnter as a "[string]" chunk: known by its fields alone, not by the stack
    local name = kind == "mark" and "=(map)" or FILE[kind]
    f.HookScript = Hook
    f:SetScript("OnEnter", assert(loadstring(BODY, name))(KEYS, NAME, M.runs, kind, M))
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.IsMouseOver = function(self) return over[self] == true end
    if kind == "mark" then      -- the journal's own walk hook, as its map draws a walking boss (Journal.lua 1370)
        local fdj = FDJ()
        assert(fdj and type(fdj.WalkMapPin) == "function", "the journal's WalkMapPin is gone: read the pin")
        fdj.WalkMapPin(f, { walk = { 0.1, 0.1, 0.3, 0.1, 0.3, 0.3 } }, 100, 100)
        assert(f.fdjWalk and rawget(f, "__hooks") and f.__hooks.OnEnter, "the walk hook did not take")
    end
    f:Show()
    frames[kind] = f
    return true
end

function M.hover(kind)
    kind = kind or "mark"
    M.make(kind)
    local f = frames[kind]
    over[f] = true
    M.exec(f, "OnEnter")
end
function M.leave(kind)
    local f = frames[kind or "mark"]
    if f then over[f] = nil M.exec(f, "OnLeave") end
end

-- The journal's stack walks (UADD.MadeBy with its folder) at SetOwner: a new owner, the same again, a nameplate,
-- UIParent. Each SetOwner on its own; the tip hidden after.
function M.walks()
    local was, n, out = UADD.MadeBy, 0, {}
    UADD.MadeBy = function(p, ...)
        if type(p) == "string" and p:find("ForeverDungeonJournal", 1, true) then n = n + 1 end
        return was(p, ...)
    end
    local a, plate = CreateFrame("Button", nil, UIParent), CreateFrame("Frame", "NamePlate77", UIParent)
    for _, o in ipairs({ a, a, plate, UIParent }) do
        n = 0
        local ok, err = pcall(GameTooltip.SetOwner, GameTooltip, o, "ANCHOR_NONE")
        out[#out + 1] = ok and n or tostring(err)
    end
    UADD.MadeBy = was
    GameTooltip:Hide()
    return unpack(out)
end

-- Now, for one kind: shown (the tip is its frame's); for each key line: its text is ours, is the journal's English;
-- the title kept; any Cyrillic line in a font that has no Cyrillic (boxes); a sample; its OnEnter's runs.
function M.state(kind)
    kind = kind or "mark"
    local fdj = FDJ()
    local en = fdj and fdj.Locales and fdj.Locales.enUS or {}
    local ns = H.ns and H.ns.UADD_DungeonJournal
    local uk = ns and ns.uiStrings or {}    -- ours (the journal's ukUA table goes when the module is off)
    local shown = tip:IsShown() and frames[kind] ~= nil and tip:GetOwner() == frames[kind]
    local nUk, nEn, boxes, sample = 0, 0, 0, ""
    local title = Line(1) and Line(1):GetText()
    local keys = { unpack(KEYS) }
    if kind == "mark" then keys[#keys + 1] = "MAP_WALK_STOP" end     -- the walk hook's line, after the base's
    for i, k in ipairs(keys) do
        local fs = Line(i + 1)
        local t = fs and fs:GetText()
        if t ~= nil and t == uk[k] and Cyr(t) then nUk = nUk + 1 end
        if t ~= nil and t == en[k] and not Cyr(t) then nEn = nEn + 1 end
        if Cyr(t) and not UADD.IsCyrFont((fs:GetFont())) and not rawget(fs, "__tipLine") then boxes = boxes + 1 end
        if sample == "" and type(t) == "string" then sample = Cyr(t) and t:sub(1, 24) or (#t .. " letters") end
    end
    return shown and true or false, nUk, nEn, #keys, title == NAME, boxes, sample, M.runs[kind]
end
