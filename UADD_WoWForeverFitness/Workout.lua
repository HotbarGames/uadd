-- UADD - WoW Forever Fitness: two readers for Words.lua (split off for its 300-line budget, lesson 29).
--   ns.Workout(s, Exact, T, Key): ours for a workout text, or nil. A workout is saved and compared English (lesson 14):
--     lines "<count> <exercise>" joined by line breaks or ", " (the bankruptcy list), its counts rescaled at run time
--     (WFF_GetScaledWorkout), so never a whole row. Each line is read by its shape ("%d", "%dx%d", "%dx%ds", "%ds",
--     a count in seconds or in miles):
--     the counts are values, the exercise name is asked through its own row (Exact), the count form is one of the
--     generator's own templates (tools/wff_source.py QTY, keyed by the hash of the template). A form with no word in
--     it ("%d %s", "%dx%d %s") is filled as it is; a form with a word needs its row. A boss head line is a row of its
--     own. One unknown part keeps the whole text English (lessons 6, 7).
--   ns.Unlight(s): the F.A.Q. search's own marks taken out (FAQ.lua HighlightText: its colour, the match, "|r", the
--     colour it was in), so the body reads as the addon's text again.

local _, ns = ...
local U = UADD
local find, sub, match, gsub = string.find, string.sub, string.match, string.gsub

local MAXLEN, MAXONE, MAXPARTS = 600, 80, 30
local PLAIN = { ["%d %s"] = true, ["%dx%d %s"] = true }   -- forms with no word: only digits and marks

-- One count line ("3x10 <name>"), no edge spaces: ours or nil.
local function One(l, Exact, T, Key)
    if #l > MAXONE then return nil end
    local n, rest = match(l, "^(%d+)(.+)$")
    if not n then return nil end
    local nums, form, name = { n }, nil, nil
    local m, s
    m, s, name = match(rest, "^x(%d+)(s?) (%u.*)$")
    if m then
        form, nums[2] = (s == "s") and "%dx%ds %s" or "%dx%d %s", m
    else
        local unit
        unit, name = match(rest, "^ (Seconds?) (%u.*)$")
        if not unit then unit, name = match(rest, "^ (Miles?) (%u.*)$") end
        if unit then
            form = "%d " .. unit .. " %s"
        else
            name = match(rest, "^s (%u.*)$")
            if name then form = "%ds %s" else form, name = "%d %s", match(rest, "^ (%u.*)$") end
        end
    end
    if not name then return nil end
    local uname = Exact(name)
    if type(uname) ~= "string" or uname == "" then return nil end
    local uform = PLAIN[form] and form or T[Key(form)]
    if type(uform) ~= "string" or uform == "" then return nil end
    local d, sl = 0, 0
    local out = gsub(uform, "%%([ds%%])", function(c)
        if c == "%" then return "%" end
        if c == "s" then sl = sl + 1 return uname end
        d = d + 1
        return nums[d] or ""
    end)
    if d ~= #nums or sl ~= 1 then return nil end
    return U.Plural(out, true)
end

-- A whole workout text: every part a count line of ours (or a boss head row), at least one count line.
function ns.Workout(s, Exact, T, Key)
    if type(s) ~= "string" or #s > MAXLEN or not match(s, "^%s*%d") then return nil end
    local out, n, pos, len, counted = {}, 0, 1, #s, false
    while pos <= len + 1 do
        local a, b = find(s, "\n", pos, true)
        local c, e = find(s, ", ", pos, true)
        if c and (not a or c < a) then a, b = c, e end
        local part = sub(s, pos, (a or len + 1) - 1)
        local lead, core, tail = "", part, ""
        if find(part, "^%s") or find(part, "%s$") then
            lead, tail = match(part, "^%s*"), match(part, "%s*$")
            core = #lead >= #part and "" or sub(part, #lead + 1, #part - #tail)
            if core == "" then lead, tail = part, "" end
        end
        local uk
        if core == "" then
            uk = ""
        else
            uk = One(core, Exact, T, Key)
            if uk then counted = true else uk = Exact(core) end
            if not uk then return nil end
        end
        n = n + 1
        if n > MAXPARTS then return nil end
        out[n] = lead .. uk .. tail .. (a and sub(s, a, b) or "")
        if not a then break end
        pos = b + 1
    end
    return counted and table.concat(out) or nil
end

local HL = "|cffff8000"
function ns.Unlight(s)
    if not find(s, HL, 1, true) then return s end
    local out, n, pos, len, current = {}, 0, 1, #s, nil
    while pos <= len do
        if sub(s, pos, pos + 9) == HL then
            local e = find(s, "|r", pos + 10, true)
            if not e then return s end
            n = n + 1 out[n] = sub(s, pos + 10, e - 1)
            pos = e + 2
            if current and sub(s, pos, pos + 9) == current then pos = pos + 10 end
        else
            local c = match(s, "^|c%x%x%x%x%x%x%x%x", pos)
            if c then
                current = c
                n = n + 1 out[n] = c
                pos = pos + 10
            elseif sub(s, pos, pos + 1) == "|r" then
                current = nil
                n = n + 1 out[n] = "|r"
                pos = pos + 2
            else
                local e = find(s, "|", pos + 1, true) or (len + 1)
                n = n + 1 out[n] = sub(s, pos, e - 1)
                pos = e
            end
        end
    end
    return table.concat(out)
end
