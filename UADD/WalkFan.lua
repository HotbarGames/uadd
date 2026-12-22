-- UADD core: the walkers' one shared new-frame handler (split out of Walk.lua; docs/LESSONS13.md lesson 89).
-- Walk.lua takes U.WalkFan.KNOWN (the metatable of each walker's `known` frames) and U.WalkFan.Join (FanJoin).

local U = UADD

-- One new-frame handler for all walkers (lesson 89; was 15 handlers, 171,500 steps on 1000 frames). A named frame asks
-- the walkers whose prefix starts with its first byte; a nameless one, all, if a walker knows its parent (anyKnown).
-- Each runs its own test under a pcall (errors to U.SafeCall). A walker joins by FanJoin, never its own U.OnNewFrame.
local byte, fanAll, fanByByte, fanEmpty, joined, fanHooked = string.byte, {}, {}, {}, {}, false
local anyKnown = setmetatable({}, { __mode = "k" })   -- every frame some walker met on a walk
local KNOWN = { __mode = "k", __newindex = function(t, k, v) rawset(t, k, v) if v then anyKnown[k] = true end end }
local function FanThrow(err) error(err, 0) end
local function FanRun(list, kind, name, parent)
    for i = 1, #list do
        local ok, err = pcall(list[i], kind, name, parent)
        if not ok then U.SafeCall(FanThrow, err) end
    end
end
local function Fan(kind, name, parent)
    local pn = name ~= nil and U.Plain(name) or nil
    if pn then
        local list = fanByByte[byte(pn, 1) or -1]
        if list then FanRun(list, kind, name, parent) end
        if fanEmpty[1] then FanRun(fanEmpty, kind, name, parent) end
    elseif anyKnown[parent] then       -- keys are frames: nil, a name or a number reads nil (no type() call: busy path)
        FanRun(fanAll, kind, name, parent)
    end
end
local function FanJoin(fn, prefix)
    if not joined[fn] then
        joined[fn], fanAll[#fanAll + 1] = true, fn
        local bytes = {}
        for _, p in ipairs(type(prefix) == "table" and prefix or { prefix }) do
            if type(p) == "string" then bytes[byte(p, 1) or "any"] = true end
        end
        if bytes.any then fanEmpty[#fanEmpty + 1] = fn end      -- an empty prefix: every name may match
        for b in pairs(bytes.any and {} or bytes) do
            fanByByte[b] = fanByByte[b] or {}
            fanByByte[b][#fanByByte[b] + 1] = fn
        end
    end
    if not fanHooked then fanHooked = U.OnNewFrame(Fan) end
    return fanHooked
end

U.WalkFan = { KNOWN = KNOWN, Join = FanJoin }
