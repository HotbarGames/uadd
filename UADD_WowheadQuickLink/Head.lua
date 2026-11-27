-- UADD - Wowhead Quick Link: the link popup's header in our words (Module.lua uses it). Loads before Module.lua.

local _, ns = ...
local U = UADD

local T = ns.AL or {}
ns.AL = T
-- By the hash of the English: site-name headers (as they are), a type kept as it is.
local SITE = { a7caebbf = true, ["4a342bc2"] = true }
local ASIS = { ["0b880946"] = true }
local MAXLEN = 200

local function Fill(tpl, v)       -- tpl with its one %s filled by v (no pattern: v may hold any sign)
    local a = tpl:find("%s", 1, true)
    if not a or type(v) ~= "string" then return nil end
    return tpl:sub(1, a - 1) .. v .. tpl:sub(a + 2)
end
ns.Fill = Fill

-- The popup's header in our words: a site name as it is, else our head words and our link type; nil if any
-- part has no Ukrainian.
function ns.Head(h)
    local hh = U.Hash(h)
    if not hh then return nil end
    if SITE[hh] then return h end
    local q = h:find(" ", 1, true)
    if not q then return nil end
    local tpl = T["Head." .. U.Hash(h:sub(1, q) .. "%s")]
    local word = h:sub(q + 1)
    local wh = U.Hash(word)
    local w = wh and (T["Type." .. wh] or (ASIS[wh] and word))
    if not tpl or not w then return nil end
    return Fill(tpl, w)
end

-- (template, header) of the popup's text: its first line is the header, then the template's words.
function ns.SplitPopup(now)
    if type(now) ~= "string" or #now > MAXLEN then return nil end
    local nl = now:find("\n", 1, true) or #now
    local p = now:find(" ", 1, true)
    while p and p < nl do
        local tpl = T["Pop." .. U.Hash("%s" .. now:sub(p))]
        if tpl then return tpl, now:sub(1, p - 1) end
        p = now:find(" ", p + 1, true)
    end
end
