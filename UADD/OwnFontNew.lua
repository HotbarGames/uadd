-- ── What the addon does after OwnFont.lua looked at its text (docs/LESSONS18.md lesson 114) ─────────────────────
-- Loaded before OwnFont.lua, which keeps the records (`lent`: a text -> its own font) and calls these, its tools too.
--   * A new size, outline or Latin file on the object a lent text came from (U.OwnRenew): the text follows an object of
--     ours, so nothing reaches it. Our one copy of that object (U.FontCopyOn) takes them, whatever the size: an object for
--     each size would use up our 64. From the hook on that object in the same call, and from the look once a second.
--   * A later text (U.OwnEar): empty or English when its object went Latin, Ukrainian after it. Only then a hook on that
--     one text (and on its button), never on one that draws, so a busy text or a tooltip's line costs nothing.

local U = UADD
local T = {}
U.OwnTools = T

local MOST = 500                                      -- texts given our copy in one look; the rest in the next one
local weak = { __mode = "k" }
local follow = setmetatable({}, weak)                 -- object -> { texts = the lent ones it drew, key = its font as last seen }
local heard = setmetatable({}, weak)                  -- text -> true once its setters are hooked

function T.Low(path) return type(path) == "string" and (path:gsub("/", "\\"):lower()) or nil end

function T.Try(fn, ...)
    local ok, yes = pcall(fn, ...)
    if not ok then pcall(U.ReportError, tostring(yes)) end
    return ok and yes
end

-- A forbidden or secure frame's text waits for the fight's end (lesson 57). Never asked of a menu row (lesson 38).
function T.Waits(fs)
    if U.Locked(fs) or not (InCombatLockdown and InCombatLockdown()) then return false end
    local p, F = fs:GetParent(), U.WalkFrames
    return F.Forbidden(p) or F.Protected(p)
end

-- OwnFont.lua's two lists of texts to look at, the shown ones first: a text is in one of them at most.
function T.Queues()
    local shown, hidden, queued = { at = 0, n = 0 }, { at = 0, n = 0 }, {}
    local function Put(q, fs)
        if queued[fs] == shown or queued[fs] == q then return end
        queued[fs], q.n = q, q.n + 1
        q[q.n] = fs
    end
    local function Take(q)
        if q.at >= q.n then q.at, q.n = 0, 0 return nil end
        q.at = q.at + 1
        local fs = q[q.at]
        q[q.at] = nil
        if queued[fs] == q then queued[fs] = nil end
        return fs
    end
    return shown, hidden, queued, Put, Take
end

local function Key(p, size, flags) return tostring(p) .. "|" .. tostring(size) .. "|" .. (flags or "") end
local function ByObject(was) return type(was.object) == "table" and not (was.own or was.byhand) end

-- Ours was lent to fs, which followed an object of the addon's till then.
function U.OwnFollow(fs, was)
    if not ByObject(was) then return end
    local r = follow[was.object]
    if not r then
        r = { texts = setmetatable({}, weak), key = Key(was.object:GetFont()) }
        follow[was.object] = r
    end
    r.texts[fs] = true
end

local function Renew(o, r, lent)
    local p, size, flags = o:GetFont()
    local key = Key(p, size, flags)
    if key == r.key or U.IsCyrFont(p) or (tonumber(size) or 0) <= 0 then return end     -- Cyrillic: OwnFont.lua GiveBack
    local file, n = T.Low(U.CyrFontPath()), 0
    for fs in pairs(r.texts) do
        local was = lent[fs]
        if not was or was.object ~= o or not ByObject(was) then
            r.texts[fs] = nil
        elseif n >= MOST or T.Waits(fs) then
            key = nil                                 -- looked at again
        else
            was.path, was.size, was.flags = p, size, flags
            local q, at, how = fs:GetFont()
            if T.Low(q) == file and (math.abs((tonumber(at) or 0) - size) >= 0.05 or (how or "") ~= (flags or "")) then
                n = n + 1
                T.Try(U.FontCopyOn, fs, o)
            end
        end
    end
    r.key = key
end

-- `o`: only that object, else each one.
function U.OwnRenew(lent, o)
    if o then
        if follow[o] then T.Try(Renew, o, follow[o], lent) end
        return
    end
    for x, r in pairs(follow) do T.Try(Renew, x, r, lent) end
end

-- fn(fs) after each later text of fs. Only on a text the font hook is on (Hooks.lua: no menu row, no tooltip's line).
function U.OwnEar(fs, fn)
    if heard[fs] then return true end
    if not (U.Hooks and U.Hooks.Hooked(fs)) then return false end
    heard[fs] = true
    local function On() fn(fs) end
    for _, w in ipairs({ fs, U.LabelButton(fs) }) do   -- a button's own SetText runs no setter of its label
        for _, m in ipairs({ "SetText", "SetFormattedText", "SetTextToFit" }) do
            if type(w[m]) == "function" then pcall(hooksecurefunc, w, m, On) end
        end
    end
    return true
end
