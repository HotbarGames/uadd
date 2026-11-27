-- RareScanner's wanted-rare alerts (its Core/Plugins/WantedPlugin, since 1.60.1.13).
--   * Its words there (the scanner button's line in wanted mode, its chat lines, the pin link) are read from
--     the locale table each time they show, so Module.lua's swap reaches them; Fonts.lua's walk of the
--     scanner button gives the button's line our font, and its Flip gives the English back on the hold key.
--   * One line is glued in code: the raid warning's message is the alert's title, a space and the rare's name
--     (its DisplayMessages, fourth argument). The name is a game name this module leaves English (sort n), and
--     the raid warning frame draws in a game font with no Cyrillic. With our title the line would be half
--     Ukrainian, in boxes. So that message gets RareScanner's English title back (lesson 27), only when it is
--     exactly one of our titles, a space and that name; any other message goes through as it is.
--   * The chat line keeps ours: the name there is a link (a value, CLAUDE.md "No half translations").
--   * The wrap goes on only while the module is on, and off gives back RareScanner's own function, when no
--     other addon wrapped it after us (lesson 37). Our part runs under a plain pcall: an error of ours is
--     reported and counted (U.Fault), and RareScanner's call goes on with its own message (lesson 19).

local _, ns = ...
local U = UADD
local W = {}
ns.Wanted = W

local KEY = "rarescanner"
local BUTTON = "RARESCANNER_BUTTON"           -- RSConstants.RS_BUTTON_NAME
local TITLES = { "WANTED_POPUP_TITLE", "WANTED_POPUP_TITLE_UNWANTED" }
local button, theirs, ours                    -- the button we wrapped, its own function, our wrapper

-- `message` with RareScanner's English title, when it is "<our title> <name>"; else `message` as it is.
function W.English(message, name)
    local m, n = U.Plain(message), U.Plain(name)
    if not m or not n then return message end
    for _, key in ipairs(TITLES) do
        local uk, en = ns.AL[key], ns.English(key)
        if type(uk) == "string" and type(en) == "string" and uk ~= "" and #m == #uk + 1 + #n
            and m:sub(1, #uk + 1) == uk .. " " and m:sub(#uk + 2) == n then
            return en .. " " .. n
        end
    end
    return message
end

-- An error of ours: a message with Cyrillic in it (our title) goes as nil, so RareScanner builds its own line
-- from its alarm text, which this module leaves English (an n slot): whole English, never our title in a font
-- with no Cyrillic. Only with a name it can format (else its own line would throw); any other message goes
-- through as it is.
local function Fix(message, name)
    local ok, res = pcall(W.English, message, name)
    if ok then return res end
    U.ReportError(res)
    U.Fault(KEY, res)
    local okf, cyr = pcall(string.find, message, "[\208-\210]")
    if okf and cyr and (type(name) == "string" or type(name) == "number") then return nil end
    return message
end

-- Every wrapper we made -> the function it wraps. Another addon that wrapped us and lets go puts back the
-- function it saw, which may be an old wrapper of ours: Bare looks through ours to the function under them.
local mine = setmetatable({}, { __mode = "k" })
local function Bare(fn)
    while mine[fn] do fn = mine[fn] end
    return fn
end

-- A wrap lost while on (another addon put RareScanner's own function back over ours) is found again right
-- before each wanted alert: RSWantedPopup.Show calls the button's NextButton:AddWanted just before it calls
-- DisplayMessages, so a hook there wraps again in time. The hold key checks too (Module.lua). Cheap: a rawget
-- and a compare; never every frame.
local nextHooked = false
local function HookNext(b)
    local nb = not nextHooked and rawget(b, "NextButton")
    if type(nb) ~= "table" or type(nb.AddWanted) ~= "function" then return end
    nextHooked = true
    hooksecurefunc(nb, "AddWanted", function() U.SafeCall(W.Check) end)
end

-- Wraps the function on the button now. Wrapped again when ours is no longer on top (another addon put a
-- function over it, or one of our old wrappers back, while we were off); never ours twice in a row.
function W.Install()
    if not ns.On() then return end
    local b = rawget(_G, BUTTON)
    if type(b) == "table" then HookNext(b) end
    local fn = type(b) == "table" and rawget(b, "DisplayMessages")
    if type(fn) ~= "function" or (ours and fn == ours) then return end
    local own = Bare(fn)
    ours = function(self, entityID, name, message, ...)
        if message ~= nil then message = Fix(message, name) end
        return own(self, entityID, name, message, ...)
    end
    mine[ours] = own
    button, theirs = b, own
    b.DisplayMessages = ours
end

function W.Restore()
    if not ours then return end
    local top = rawget(button, "DisplayMessages")
    if mine[top] then button.DisplayMessages = Bare(top) end
    -- Wrapped again by another addon after us: ours stays under theirs. It changes only a message that holds
    -- our title, and off our titles are out of the locale table, so it passes every message as it is. The next
    -- Install wraps what is on top then (and looks through ours, when that addon lets go).
    button, theirs, ours = nil, nil, nil
end

function W.Wrapped() return ours ~= nil and button ~= nil and rawget(button, "DisplayMessages") == ours end

-- While on, ours back on top when it was lost (see HookNext).
function W.Check()
    if ns.On() and not W.Wrapped() then W.Install() end
end
