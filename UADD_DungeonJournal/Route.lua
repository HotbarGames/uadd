-- The route's two windows of its own (journal 4.0.3, Systems/RouteReady.lua): the box that says the dungeon is ready
-- (its name, our words, sometimes a second line) and the note at the top of the screen near a quest creature or altar.
-- Both hang on UIParent, not in the journal, and each text is set once, when the window opens:
--   * fonts: the journal asks FDJ.L for the words right before or after it puts them on, so Whole.lua calls R.Fonts
--     from there: the lines have our font in the frame they are first drawn in (Fonts.Fix keeps it there). The
--     walk (Screen.lua's ROOTS) meets both windows too, and gives the fonts back at off.
--   * the hold key, off, on, names that just arrived: R.Redraw sets the texts of a shown one again, through the
--     journal's own functions, so they are English or ours as our language says now (lesson 15).
-- Read only: the journal's fields (box.dungeon, note.key); a window it has not made, or a hidden one, is left.

local _, ns = ...
local R = {}
ns.Route = R

R.KEYS = { ROUTE_READY = true, ROUTE_KILL_QIAGA = true, ROUTE_USE_SACRED_MALLET = true }
local BOX, NOTE = "ForeverDungeonJournalRouteReady", "ForeverDungeonJournalRouteNote"
local NOTE_MIN, NOTE_ICON = 200, 52     -- the journal's own width of the note: its text and this much for the icon

local function Win(name)
    local f = rawget(_G, name)
    return type(f) == "table" and f or nil
end
local function Shown(f) return f and f.IsShown and f:IsShown() and true or false end

function R.Fonts()
    if not (ns.Lang and ns.Lang.Wants()) then return end
    local box, note = Win(BOX), Win(NOTE)
    for _, fs in pairs({ box and rawget(box, "name"), box and rawget(box, "title"), note and rawget(note, "text") }) do
        if type(fs) == "table" and not ns.Fonts.Kept(fs) then ns.Fonts.Fix(fs) end
    end
end

local function Box(fdj, box)
    local name = rawget(box, "dungeon")
    if type(name) ~= "string" or not (box.name and box.title) then return end
    local two = (UADD.Plain(box.title:GetText()) or ""):find("\n", 1, true)
    box.name:SetText(type(fdj.LocalizeDungeonName) == "function" and fdj.LocalizeDungeonName(name) or name)
    box.title:SetText(fdj.L("ROUTE_READY") .. (two and "\n" .. fdj.L("ROUTE_TELEPORTER") or ""))
end

local function Note(fdj, note)
    local key = rawget(note, "key")
    if type(key) ~= "string" or not note.text then return end
    note.text:SetText(fdj.L(key))
    local w = note.text:GetStringWidth()
    if type(w) == "number" and not UADD.IsSecret(w) then note:SetWidth(math.max(NOTE_MIN, w + NOTE_ICON)) end
end

function R.Redraw()
    local fdj = rawget(_G, "ForeverDungeonJournal_NS")
    if type(fdj) ~= "table" or type(fdj.L) ~= "function" then return end
    local box, note = Win(BOX), Win(NOTE)
    local any = false
    if Shown(box) then any = true UADD.SafeCall(Box, fdj, box) end
    if Shown(note) then any = true UADD.SafeCall(Note, fdj, note) end
    if any then R.Fonts() ns.Screen.Schedule() end
end
