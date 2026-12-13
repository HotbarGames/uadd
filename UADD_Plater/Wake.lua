-- UADD - Plater: its window walkers wake only once Plater's windows exist (lesson 84). Every frame the game makes
-- passes each installed walker's new-frame handler (U.Walk's OnNewFrame), and most players never open Plater's
-- windows in a session, so until then no walker of ours is installed: one gate here looks at a new frame's name.
--   * Screen (Screen.lua): one of its roots made (the options window, its alerts, importers, helpers) or found at an
--     install or sync.
--   * Prompt (Prompt.lua): one of the framework's prompt windows made or found.
--   * Cooltip (Cooltip.lua): its first show for a Plater host wakes it there, so no gate here.
-- The gate: a frame with no name leaves at the first test; a named one costs one look-up by its first 13 bytes, and
-- only a name so kept is matched against the prefixes. It never walks or translates: the install goes on the next
-- frame (as the walker's own W.Later did), only while on. Awake, a walker is installed as before (its new-frame
-- handler, its hold-key hook, a walk of its roots) and stays so; the gate then leaves at its first test too.
-- Off, nothing wakes; an install while on (on, Plater's language back to English, after a fight) looks again.

local _, ns = ...
local U = UADD
local sub = string.sub

local K = {}
ns.Wake = K
local KEYLEN = 13
local S, PR = ns.Screen, ns.Prompt
local PARTS = {
    screen = { Install = S.Install, prefix = S.PREFIX, roots = S.ROOTS },
    prompt = { Install = PR.Install, prefix = PR.FRAMES, roots = PR.FRAMES },
}
local keys, asleep, gate = {}, 0, false            -- keys: a name's first 13 bytes -> the parts waiting on it
for _, part in pairs(PARTS) do
    asleep = asleep + 1
    for _, p in ipairs(part.prefix) do
        local k = sub(p, 1, KEYLEN)
        keys[k] = keys[k] or {}
        local list = keys[k]
        if list[#list] ~= part then list[#list + 1] = part end
    end
end

local function Starts(name, list)
    for _, p in ipairs(list) do
        if sub(name, 1, #p) == p then return true end
    end
    return false
end

local function Awake(part)
    if part.awake then return end
    part.awake = true
    asleep = asleep - 1
end

local function Go(part)
    part.soon = false
    if part.awake or not ns.On() then return end
    Awake(part)
    part.Install()
end

local function Gate(_, name)
    if asleep == 0 or name == nil then return end
    name = U.Plain(name)
    local list = name and keys[sub(name, 1, KEYLEN)]
    if not list then return end
    for _, part in ipairs(list) do
        if not part.awake and not part.soon and Starts(name, part.prefix) and ns.On() then
            part.soon = true
            if C_Timer and C_Timer.After then
                C_Timer.After(0, function() U.SafeCall(Go, part) end)
            else
                Go(part)
            end
        end
    end
end

-- Awake already, or its windows exist now (then awake from here on): true, the caller installs. Else false, and the
-- gate is on (called only while on: lesson 37).
function K.Ready(key)
    local part = PARTS[key]
    if part.awake then return true end
    for _, n in ipairs(part.roots) do
        if type(rawget(_G, n)) == "table" then
            Awake(part)
            return true
        end
    end
    if not gate then gate = U.OnNewFrame(Gate) end
    return false
end
function K.Awake(key) return PARTS[key].awake == true end
K.Gate = Gate                                       -- for the checks
