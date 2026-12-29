-- UADD - Shortest Path Forever: its section of the shared Forever tracker (UI/Tracker.lua), read line by line. Screen.lua
-- asks it only for a text under that section's frame (owner proven by its own name; a pooled line or block that moved to
-- another section is never asked: lesson 66). Each form the tracker draws gets its reader (lesson 50); one part that is
-- not ours keeps the whole line English (lesson 6), a game name only through the names core (lesson 20).
--   header   "<Journey>  <m:ss> · <distance>": its template, the clock a value, the distance a text of ours.
--   title    the goal pin's icon, a space, then the block's title ("Journey to <place>", a ride's title): icon kept.
--   row      "<step>   <grey time>" (LegText): the step and the time each ours, the gap and the grey kept. The time may
--            be "<ready in m:ss> · <m:ss>" (Words.lua's dot reader: ours joined with " — ", lesson 51).
--   brackets "<step> (<our word>)" (a walk failure), "%s (<words>)" with a step in its slot, "%s (<words> %s)" with a
--            step and a spell, "<words> %s (<words> %s)" with a zone and its level ("18-30", or one number).
--   lines    the current step, a line break and the guide's instruction: each line ours, or the whole text English.
--   dock     the departures block: a dock's title, "<destination>   <status>" rows (grey while not seen yet), a ride's
--            title; a lift or pier title in a step's slot (Docks.lua).
-- Anything else goes to Words.lua as a whole text.

local _, ns = ...
local U = UADD
local W = ns.Words
local find, sub, byte, match = string.find, string.sub, string.byte, string.match

local J = {}
ns.Journey = J

local CYR = "[\208-\210]"
local DOT, GAP = " \194\183 ", "   "
local MAXLEN, MAXLINES, MAXWORDS, MAXNAME = 400, 6, 8, 80
local WHOLE = { whole = true }                    -- one kept table (Names.lua)
local Key = W.Key
local waited                                      -- a route said "not now": the walker asks again, nothing kept

local function Part(x)
    local uk, keep = W.Translate(x)
    if keep == false then waited = true end
    return uk
end

-- A template's Ukrainian with its %s slots filled in order (plain finds: a name may hold "%").
local function Put(t, ...)
    local out, at = {}, 1
    for i = 1, select("#", ...) do
        local p, q = find(t, "%s", at, true)
        if not p then return nil end
        out[#out + 1] = sub(t, at, p - 1)
        out[#out + 1] = select(i, ...)
        at = q + 1
    end
    if find(t, "%s", at, true) then return nil end
    out[#out + 1] = sub(t, at)
    return table.concat(out)
end

local function Name(x, kind)
    if x == "" or #x > MAXNAME or find(x, "[\n|]") or find(x, "^%s") or find(x, "%s$") then return nil end
    if find(x, "^%d+$") then return x end                -- digits, as U.Shapes' n slot keeps them
    local uk, wait = U.NameText(x, kind, WHOLE)
    if wait then waited = true end
    return uk
end

-- A step that names one thing of one kind after its first word (Journey/JourneySteps.lua: "Use %s" an item, its
-- Hearthstone; "Cast %s" a spell): that route only (lesson 49 again: no zone or NPC of the same English), the name
-- whole. Words.lua's Look asks it first (any window): a template of these that matched answers here, ours or nil (the
-- line stays English), no other try after it (second value true).
local KINDS = { ["Code.d67e73ca"] = "item", ["Code.13e31428"] = "spell" }
function W.Kinded(s)
    local a = find(s, " ", 1, true)
    if not a or a > 12 then return nil, false end
    local k = Key(sub(s, 1, a) .. "%s")
    local kind, t = KINDS[k], ns.SPF[k]
    if not kind or type(t) ~= "string" then return nil, false end
    local x = sub(s, a + 1)
    if find(x, "|", 1, true) then return nil, false end     -- a link knows its own kind: U.Shapes reads it
    if x == "" or #x > 60 or find(x, "\n", 1, true) then return nil, true end
    local uk, wait
    if find(x, "^%d+$") then uk = x else uk, wait = U.NameText(x, kind, WHOLE) end   -- digits as U.Shapes' n
    if wait then W.P.asked = true end
    local p, q = find(t, "%s", 1, true)
    if not uk or not p then return nil, true end
    return sub(t, 1, p - 1) .. uk .. sub(t, q + 1), true
end

local Line

-- A distance with one decimal (Core/Distance.lua: "%.1fk yd", "%.1f km"): its key has "%.1f", which U.Shapes never
-- builds (it reads "1.2" as a %s), so it is read here: the number formatted again into ours.
local function Tenths(x)
    local n, rest = match(x, "^(%d+%.%d)(%D[^%%|]*)$")
    if not n then return nil end
    local t = ns.SPF[Key("%.1f" .. rest)]
    if type(t) ~= "string" then return nil end
    local ok, out = pcall(string.format, t, tonumber(n))
    return ok and out or nil
end

-- header: the last double space before its one dot starts the clock; the distance runs to the end (P.Fill: the
-- template's own slots, v and t; a distance with tenths: its template here, the clock a value as P.Fill has it).
local function Header(s)
    local a, b = find(s, DOT, 1, true)
    if not a or find(s, DOT, b + 1, true) then return nil end
    local g, at = nil, 1
    while true do
        local x = find(s, "  ", at, true)
        if not x or x + 1 >= a then break end
        g, at = x, x + 1
    end
    if not g or b >= #s then return nil end
    local clock, dist = sub(s, g + 2, a - 1), sub(s, b + 1)
    local d = Tenths(dist)
    if d then
        local k = Key(sub(s, 1, g + 1) .. "%s" .. DOT .. "%s")
        local t, v = ns.SPF[k], W.P.Val(clock)
        if type(t) ~= "string" or ns.SORT[k] ~= "vt" or not v then return nil end
        return Put(t, v, d)
    end
    return W.P.Fill(s, { { a = g + 2, b = a - 1, en = clock }, { a = b + 1, b = #s, en = dist } })
end

-- title: "|T<file>:12:12|t " first; the rest a line of ours.
local function Icon(s)
    local _, e = find(s, "^|T[^|]*|t ")
    if not e or e >= #s then return nil end
    local uk = Line(sub(s, e + 1))
    return uk and (sub(s, 1, e) .. uk) or nil
end

-- A dock's title, a departure's destination, a title with a dock in its slot: Docks.lua (lesson 42 again).
J.Put, J.Name, J.Waited, J.Wait = Put, Name, function() return waited end, function(v) waited = v end
local function Dest(x) return J.Dest(x) end
local function Dock(x) return J.Dock(x) end
local function Docked(x) return J.Docked(x) end

-- row: the last wide gap; the time after it in its grey (a |c..|r run with no other code in it) or bare.
local function Time(x)
    local lead, inner, close = match(x, "^(|c%x%x%x%x%x%x%x%x)(.*)(|r)$")
    if not lead or find(inner, "|", 1, true) then lead, inner, close = "", x, "" end
    if not find(inner, "%a") then return x end
    local uk = Part(inner)
    return uk and (lead .. uk .. close) or nil
end
local function Gap(s)
    local g, at = nil, 1
    while true do
        local x = find(s, GAP, at, true)
        if not x then break end
        g, at = x, x + #GAP
    end
    if not g or g == 1 or g + #GAP > #s then return nil end
    local h = sub(s, 1, g - 1)
    local head = Line(h) or Dest(h)                        -- a step, or a departure's destination (Docks.lua)
    if not head then return nil end
    local t = Time(sub(s, g + #GAP))
    return t and (head .. GAP .. t) or nil
end

-- A level as Hazards.lua writes it: one number, or two joined by a hyphen.
local function Level(x) return match(x, "^%d+$") or match(x, "^%d+%-%d+$") end

-- brackets at the end: the last " (" and the ")" that ends the line.
local function Brackets(s)
    if byte(s, #s) ~= 41 then return nil end
    local o, at = nil, 1
    while true do
        local x = find(s, " (", at, true)
        if not x then break end
        o, at = x, x + 2
    end
    if not o or o == 1 then return nil end
    local head, inner = sub(s, 1, o - 1), sub(s, o + 2, #s - 1)
    if inner == "" or find(inner, "[()|\n]") then return nil end
    -- "%s (<words>)": a step in its one t slot
    local k = Key("%s (" .. inner .. ")")
    local t = ns.SPF[k]
    if type(t) == "string" and ns.SORT[k] == "t" then
        local h = Line(head)
        return h and Put(t, h)
    end
    -- "<step> (<our word>)": a walk failure after the step
    local w = W.P.Exact(inner)
    if w then
        local h = Line(head)
        return h and (h .. " (" .. w .. ")") or nil
    end
    -- "... (<words> %s)": the slot in the brackets after their first words
    local sp, n = 0, 0
    while n < MAXWORDS do
        sp = find(inner, " ", sp + 1, true)
        if not sp then return nil end
        n = n + 1
        local words, x = sub(inner, 1, sp), sub(inner, sp + 1)
        local k2 = Key("%s (" .. words .. "%s)")
        local t2 = ns.SPF[k2]
        if type(t2) == "string" and ns.SORT[k2] == "tn" then       -- a step, then its spell
            local h = Line(head)
            local spell = h and Name(x, "spell")
            return spell and Put(t2, h, spell) or nil
        end
        if Level(x) then                                           -- "<words> %s (<words> %s)": a zone and its level
            local hp, m = 0, 0
            while m < MAXWORDS do
                hp = find(head, " ", hp + 1, true)
                if not hp then break end
                m = m + 1
                local k3 = Key(sub(head, 1, hp) .. "%s (" .. words .. "%s)")
                local t3 = ns.SPF[k3]
                if type(t3) == "string" and ns.SORT[k3] == "nv" then
                    local zone = Name(sub(head, hp + 1), "zone")
                    return zone and Put(t3, zone, x) or nil
                end
            end
        end
    end
    return nil
end

-- One line of the tracker, or nil.
Line = function(s)
    if s == "" or not find(s, "%a") then return nil end
    if byte(s, 1) == 124 and byte(s, 2) == 99 then                          -- "|c": a departure not seen yet, in grey
        local lead, inner = match(s, "^(|c%x%x%x%x%x%x%x%x)(.*)|r$")
        if lead and not find(inner, "|", 1, true) then
            local uk = Line(inner)
            return uk and (lead .. uk .. "|r") or nil
        end
    end
    if byte(s, 1) == 124 and byte(s, 2) == 84 then return Icon(s) end      -- "|T": the icon and a line, or nothing
    if find(s, GAP, 1, true) then return Gap(s) end                         -- a step and its time, or nothing
    if find(s, DOT, 1, true) and find(s, "  ", 1, true) then
        local uk = Header(s)
        if uk then return uk end
    end
    if byte(s, #s) == 41 then
        local uk = Brackets(s)
        if uk then return uk end
    end
    return Part(s) or Docked(s) or Dock(s)                  -- a dock's title alone or in a title's slot (Docks.lua)
end

-- Several lines: each one ours (or one with no letters); else the whole text English.
local function Lines(s)
    local out, n, any, pos = {}, 0, false, 1
    while pos <= #s + 1 do
        local e = find(s, "\n", pos, true) or (#s + 1)
        local one = sub(s, pos, e - 1)
        n = n + 1
        if n > MAXLINES then return nil end
        if not find(one, "%a") then
            out[n] = one
        else
            local uk = Line(one)
            if not uk then return nil end
            out[n], any = uk, true
        end
        pos = e + 1
    end
    return any and table.concat(out, "\n") or nil
end

-- Our Ukrainian for one whole text of its tracker section, or nil; a second value false: a route said "not now".
function J.Translate(en)
    local s = U.Plain(en)
    if not s or s == "" or #s > MAXLEN or find(s, CYR) or not find(s, "%a") then return nil end
    waited = false
    local uk = find(s, "\n", 1, true) and Lines(s) or Line(s)
    if type(uk) ~= "string" or uk == "" or uk == s then uk = nil end
    if uk == nil and waited then return nil, false end
    return uk
end
