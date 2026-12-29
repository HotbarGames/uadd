-- The rare's name in the title of RareScanner's alert window (its scanner button), as a whole line.
--   * The title is the name alone, or RareScanner's pre-event line around it. The name is asked from
--     UADD.UALL.Npc, only when the button's own fields say that this text is that name and that it is a creature's:
--     a chest's or an event's name, and any other text, stays English. We write no name.
--   * RareScanner's fields are only read. It targets and saves by the English name, so that never changes. The
--     button is secure: nothing on it is called or hooked, only its title, a plain label.
--   * Names.lua keeps the title's record with its own lines, so held, off and errors work the same way. One thing
--     differs: RareScanner empties the title and sets the text it read again, so an empty text keeps the record.
--   * "Not now" (combat, a source not ready): English, asked again every few seconds while that alert shows.

local _, ns = ...
local U = UADD
local B = {}
ns.ButtonTitle = B

local CYR, RETRY, TRIES = "[\208-\210]", 3, 100
-- The map marks RareScanner has for creatures. An unknown mark: English.
local NPC = {}
for _, atlas in ipairs({ "VignetteKill", "VignetteKillElite", "DemonInvasion5", "nazjatar-nagaevent",
    "Warfront-NeutralHero", "Tormentors-Boss", "WarlockPortal-Yellow-32x32" }) do NPC[atlas] = true end
local waiting

local function Button()
    local b = rawget(_G, "RARESCANNER_BUTTON")
    return type(b) == "table" and U.CanRead(b) and b or nil
end

function B.Is(fs)
    local b = Button()
    return b ~= nil and rawget(b, "Title") == fs
end

local function Later(fs, t, tries)
    if waiting or tries <= 0 then return end
    waiting = true
    C_Timer.After(RETRY, function()
        waiting = nil
        U.SafeCall(function()
            if not fs:IsVisible() or U.Plain(fs:GetText()) ~= t then return end
            B.tries = tries - 1
            ns.Fonts.Decide(fs)
            B.tries = nil
        end)
    end)
end

-- The title's Ukrainian for text t, or nil.
function B.Line(fs, t)
    local b = Button()
    local name = b and U.Plain(b.name)
    if not name or name == "" or #name > 200 or not NPC[U.Plain(b.atlasName) or ""] then return nil end
    if name:find("[%[%(|\n]") or name:find("^%s") or name:find("%s$") or name:find(CYR) then return nil end
    local tpl
    if t ~= name then
        local L = ns.Locale()
        local en = ns.English("PRE_EVENT") or (L and rawget(L, "PRE_EVENT"))
        local ok, line = pcall(string.format, en, name)
        tpl = ns.AL["PRE_EVENT"]
        if not ok or line ~= t or type(tpl) ~= "string" then return nil end
    end
    local route = U.UALL and U.UALL.Npc
    if type(route) ~= "function" then return nil end
    local uk, wait = route(name)
    if type(uk) ~= "string" or not uk:find(CYR) or uk:find("[%a|\n]") then
        if wait then Later(fs, t, B.tries or TRIES) end
        return nil
    end
    return tpl and tpl:format(uk) or uk
end

-- The title hooked before its first alert, so ours goes in before RareScanner measures it.
function B.Install()
    local b = Button()
    local fs = b and rawget(b, "Title")
    if type(fs) == "table" and fs.GetText then ns.Fonts.Hook(fs) end
end
