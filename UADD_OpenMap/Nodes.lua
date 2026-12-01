-- Flight masters on the World Map (OpenMap's Map/Flights.lua, NodeEnter): the pin's tooltip shows the node's name
-- as line 1 ("<place>, <zone>", from its data or the client's taxi map: English on Forever), and, when another node
-- is picked, a line from L: "From %s: about %s" with the picked node's short name (the part before the first comma)
-- and a clock. Tooltip.lua calls these two only for a tooltip owned by a node pin (pin.node: known by its source,
-- lesson 13), never by the words.
--   * N.Name(en): each comma part asked alone through UADD.UALL.Zone (ClassicUA first; we write no game names,
--     lesson 9). All parts answered in Cyrillic with no Latin: joined again; one part without: nil, the whole name
--     English (lesson 6). A "wait" is never kept: the next show asks again (lesson 34). Answers are kept by text
--     (U.TextMemo, bounded): the tooltip is refilled on each hover (lesson 53).
--   * N.From(t): our "From" line (L's Ukrainian) whose slot is the short name of a node in OpenMap's table: the slot
--     in Ukrainian through N.Name, else nil (then Words.lua gives the whole line English: the slot is not free).

local _, ns = ...
local U = UADD
local N = {}
ns.Nodes = N

local CYR = "[\208\209]"
local SEP = ", "
local memo = U.TextMemo(200)

-- OpenMap's node table (OpenMap.MapFlights.nodes: id -> { name, ... }), or nil.
local function Nodes()
    local om = rawget(_G, "OpenMap")
    local f = type(om) == "table" and rawget(om, "MapFlights")
    local n = type(f) == "table" and rawget(f, "nodes")
    return type(n) == "table" and n or nil
end

-- The English name of the node the owner (a node pin) shows, or nil.
function N.Of(owner)
    local id = type(owner) == "table" and rawget(owner, "node")
    if type(id) ~= "number" then return nil end
    local nodes = Nodes()
    local n = nodes and nodes[id]
    local en = type(n) == "table" and n[1]
    return type(en) == "string" and en ~= "" and en or nil
end

-- As OpenMap's Short(): the name before its first comma, cut at a full-width comma too.
local function Short(name)
    local s = name:match("^[^,]+") or name
    local i = s:find("\239\188\140", 1, true)
    return i and s:sub(1, i - 1) or s
end

-- One part: its Ukrainian, or nil (and true for a "wait").
local function Part(p)
    if p == "" or #p > 120 or p:find("[%[%(|\n]") or p:find("^%s") or p:find("%s$") or not U.HasLatin(p) then
        return nil
    end
    local route = U.UALL and U.UALL.Zone
    if type(route) ~= "function" then return nil end
    local ok, uk, wait = pcall(route, p)
    if not ok then return nil end
    if wait then return nil, true end
    if type(uk) ~= "string" or uk == "" or U.HasLatin(uk) or not uk:find(CYR) or uk:find("[|\n]") then return nil end
    return uk
end

function N.Name(en)
    if type(en) ~= "string" or en == "" or #en > 240 then return nil end
    local kept = memo.Get(en)
    if kept then return kept end
    local out, i = {}, 1
    for _ = 1, 6 do
        local j = en:find(SEP, i, true)
        local uk = Part(en:sub(i, j and j - 1 or -1))
        if not uk then return nil end             -- one unknown (or a wait): the whole name English
        out[#out + 1] = uk
        if not j then return memo.Put(en, table.concat(out, SEP)) end
        i = j + #SEP
    end
    return nil
end

-- Our "From" line with the slot's name in Ukrainian, or nil.
function N.From(t)
    local fmt = ns.Locale.entries["From %s: about %s"]
    if type(t) ~= "string" or type(fmt) ~= "string" then return nil end
    local a = fmt:find("%s", 1, true)
    local b = a and fmt:find("%s", a + 2, true)
    if not b or b + 1 ~= #fmt then return nil end
    local pre, mid = fmt:sub(1, a - 1), fmt:sub(a + 2, b - 1)
    if mid == "" or t:sub(1, #pre) ~= pre then return nil end
    local m = t:find(mid, #pre + 1, true)
    if not m then return nil end
    local slot, rest = t:sub(#pre + 1, m - 1), t:sub(m + #mid)
    if slot == "" or rest == "" or not ns.Locale.IsValue(rest) then return nil end
    local nodes, known, k = Nodes(), false, 0
    for _, n in pairs(nodes or {}) do
        k = k + 1
        if k > 3000 then break end
        if type(n) == "table" and type(n[1]) == "string" and Short(n[1]) == slot then known = true break end
    end
    local uk = known and N.Name(slot)
    return uk and pre .. uk .. mid .. rest or nil
end
