-- The chaos test's blocked tables (tools/harness/chaos_blocked.py; lesson 98 again): every way the game hands our code
-- a frame addons may not read (H.BlockedTable, wow_api2.lua). Runs before the flow, so its low-level makers sit under
-- UADD's hooks: the client itself makes a frame or a text on such a parent, only its Lua readers fail.
local H = HARNESS
local C = CHAOS
local W = H.Widget
local OTHER = "ChaosOther"
local TIMES = 6                       -- each case: over Safe.lua's limit of 5 errors

-- Plain Lua reads past the metatable here; the client throws on these too.
for _, name in ipairs({ "rawget", "rawset", "next", "pairs", "ipairs" }) do
    local fn = _G[name]
    _G[name] = function(t, ...)
        if H.IsBlocked(t) then
            error("attempted to index a table that cannot be accessed while tainted (" .. name .. ")", 2)
        end
        return fn(t, ...)
    end
end

local function Give(v) return function() return v end end
local make, text = CreateFrame, W.CreateFontString
CreateFrame = function(kind, name, parent, ...)
    if type(parent) == "string" and H.IsBlocked(_G[parent]) then parent = _G[parent] end
    if not H.IsBlocked(parent) then return make(kind, name, parent, ...) end
    local f = make(kind, name, UIParent, ...)
    f.GetParent = Give(parent)
    return f
end
W.CreateFontString = function(self, ...)
    if not H.IsBlocked(self) then return text(self, ...) end
    local fs = text(UIParent, ...)
    fs.GetParent = Give(self)
    return fs
end

-- Every error UADD counts, with the case it came in: C.badList.
C.badList, C.badCount = {}, 0
local case = "?"
local function Bad(err)                      -- each case and text once in the list, all of them in the count
    C.badCount = C.badCount + 1
    local line = case .. ": " .. tostring(err):sub(1, 170)
    if not C.badList[line] then C.badList[line] = true C.badList[#C.badList + 1] = line end
end
local function Listen()
    if C.listening then return end
    C.listening = true
    for _, name in ipairs({ "ReportError", "Fault" }) do
        local was = UADD[name]
        UADD[name] = function(a, b)
            Bad(name == "Fault" and b or a)
            return was(a, b)
        end
    end
end

-- A listener of our own at the core's two fans: how many such parents (or texts' frames) reached the handlers. The
-- modules' own fixes hide a lost core guard, this does not.
C.reached = 0
local function Probe()
    if C.probed then return end
    C.probed = true
    UADD.OnNewFrame(function(_, _, parent)
        if type(parent) == "string" then parent = _G[parent] end
        if H.IsBlocked(parent) then C.reached = C.reached + 1 end
    end)
    UADD.OnNewFontString(function(self) if H.IsBlocked(self) then C.reached = C.reached + 1 end end)
end

-- Fields set on real frames for one case, then put back.
local put = {}
local function Put(t, k, v) put[#put + 1] = { t, k, rawget(t, k) } rawset(t, k, v) end
local function PutBack()
    for i = #put, 1, -1 do rawset(put[i][1], put[i][2], put[i][3]) put[i] = nil end
end

-- One case, TIMES times, from the addon's code and from another's; an error that reaches the caller counts too.
local watch, was, first = {}, {}, {}  -- the module's texts, what each showed before and after C.Plain
local function Lost()                 -- C.lost: the case that changed one
    for i, fs in ipairs(watch) do
        local t = fs:GetText()
        if not C.lost and t ~= first[i] and t ~= was[i] then C.lost = case .. ": " .. tostring(t) end
    end
end
local function Case(name, addon, fn)
    case = name
    for i = 1, TIMES do
        for _, who in ipairs({ addon, OTHER }) do
            local ok, err = C.As(who, fn, i, who)
            if not ok then Bad("(reached the caller) " .. tostring(err)) end
        end
        H.pump(3)
    end
    PutBack()
    H.pump(5)
    Lost()
end

local function Key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    H.pump(8, function() return false end, 0.1)
end

-- The addon's own frames (up to `most`, named first), and name stems of its frames: a handler that leaves early
-- by name must be reached too.
local function Own(addon, most)
    local list, stems = {}, {}
    for f, a in pairs(C.frames) do if a == addon and rawget(f, "GetParent") == nil then list[#list + 1] = f end end
    table.sort(list, function(x, y)
        local a, b = x:GetName(), y:GetName()
        if (a ~= nil) ~= (b ~= nil) then return a ~= nil end
        return tostring(a or "") < tostring(b or "")
    end)
    while #list > most do list[#list] = nil end
    for i = 1, math.min(#list, 6) do stems[i] = list[i]:GetName() end
    return list, stems
end

-- The control: each text set again on its own readable parent. A plain SetText leaves some English until the next walk
-- (a menu's row, a window's title): both what it showed before this and after it are right for the cases below.
function C.Plain(addon, fss, ens)
    watch, was = fss, {}
    for i, fs in ipairs(fss) do was[i] = fs:GetText() end
    C.As(addon, function() for i, fs in ipairs(fss) do fs:SetText(ens[i]) end end)
    H.pump(20)
end

-- Every case for one module's game. key: the module's; fss, ens: its texts on screen and their English.
-- Returns how many errors were counted, and the first of them.
function C.Blocked(key, addon, fss, ens)
    Listen()
    Probe()
    C.badList, C.badCount, C.lost, C.reached = {}, 0, nil, 0
    first = {}
    for i, fs in ipairs(fss) do first[i] = fs:GetText() end
    local B = H.BlockedTable
    local frames, stems = Own(addon, 10)
    local en = ens[1] or "Zorp Blatter"
    local n = 0
    local function Name(i) n = n + 1 return stems[i] and (stems[i] .. "Zz" .. n) or ("ChaosBlocked" .. n) end
    -- A readable frame whose GetParent gives a blocked one; `deep`: a child of such a frame.
    local function Under(deep)
        local p = make("Frame", nil, UIParent)
        p.GetParent = Give(B())
        return deep and make("Frame", nil, p) or p
    end

    Case("CreateFrame", addon, function()
        for _, kind in ipairs({ "Frame", "Button", "CheckButton", "ScrollFrame" }) do
            for _, parent in ipairs({ B(), Under(), Under(true) }) do
                CreateFrame(kind, nil, parent)
                for i = 1, math.max(#stems, 1) do CreateFrame(kind, Name(i), parent) end
            end
        end
        _G.ChaosBlockedParent = B()
        CreateFrame("Frame", nil, "ChaosBlockedParent")
        _G.ChaosBlockedParent = nil
    end)
    Case("CreateFontString", addon, function()
        local mt = UADD.WidgetMethods("Frame")
        for _, f in ipairs({ B(), Under(), Under(true), make("Button", nil, Under()) }) do
            mt.CreateFontString(f, nil, "OVERLAY", "GameFontNormal"):SetText(en)
        end
    end)
    Case("own frames under one", addon, function(_, who)
        for _, f in ipairs(frames) do
            Put(f, "GetParent", Give(B()))
            local c = CreateFrame("Button", nil, f)
            local fs = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            if who == addon then fs:SetText(en) end
            c:Hide()
        end
        PutBack()
    end)
    Case("own texts on one", addon, function(_, who)
        if who ~= addon then return end
        for i, fs in ipairs(fss) do
            local p = fs:GetParent()
            Put(fs, "GetParent", Give(B()))
            fs:SetText(ens[i])
            PutBack()
            if type(p) == "table" and rawget(p, "GetParent") == nil then
                Put(p, "GetParent", Give(B()))
                fs:SetText("Zorp Blatter")
                fs:SetText(ens[i])
                PutBack()
            end
            fs:SetText(ens[i])
        end
    end)
    Case("tooltip owner", addon, function(i)
        for _, name in ipairs({ "GameTooltip", "ItemRefTooltip" }) do
            local tip = _G[name]
            for _, owner in ipairs({ B(), Under(), Under(true) }) do
                tip:SetOwner(owner, "ANCHOR_RIGHT")
                tip:SetText(en) tip:AddLine(en) tip:AddDoubleLine(en, "5")
                for j = 2, math.min(#ens, 5) do tip:AddLine(ens[j]) end
                tip:Show()
                if i == 1 then H.pump(3) Key(true) Key(false) end
                tip:ClearLines()
                tip:Hide()
            end
        end
    end)
    local hovered
    local foci, focus = GetMouseFoci, GetMouseFocus
    GetMouseFoci, GetMouseFocus = function() return { hovered } end, function() return hovered end
    Case("hovered frame", addon, function(i, who)
        if i > 2 and who == OTHER then return end
        for _, f in ipairs({ B(), Under() }) do hovered = f Key(true) Key(false) end
    end)
    GetMouseFoci, GetMouseFocus = foci, focus
    -- A walk that meets one: in the children and regions of its windows and of UIParent, and off / on over all of it.
    local each = EnumerateFrames
    Case("walks, off and on", addon, function(_, who)
        if who == OTHER then return end
        local one = B()
        EnumerateFrames = function(f)
            if f == nil then return one end
            if H.IsBlocked(f) then return each() end
            return each(f)
        end
        local function With(f, m)
            local was = f[m]
            Put(f, m, function(self) return one, was(self) end)
        end
        for _, f in ipairs(frames) do With(f, "GetChildren") With(f, "GetRegions") end
        for i, f in ipairs(frames) do if i % 2 == 0 then Put(f, "GetParent", Give(one)) end end
        for i, fs in ipairs(fss) do if i % 2 == 0 then Put(fs, "GetParent", Give(one)) end end
        With(UIParent, "GetChildren")
        SlashCmdList.UADD(key .. " off") H.pump(5)
        SlashCmdList.UADD(key .. " on") H.pump(20)
        Key(true) Key(false)
        PutBack()
        EnumerateFrames = each
        SlashCmdList.UADD(key .. " off") H.pump(5)
        SlashCmdList.UADD(key .. " on") H.pump(20)
    end)
    case = "after"
    return C.badCount, table.concat(C.badList, " || ", 1, math.min(#C.badList, 12))
end

-- The mutants (chaos_blocked.prove): { addon, path, from, to } cut as that file loads; C.wasCutB: found.
local runFile = H.runFile
function H.runFile(addon, path, code)
    local m = C.cutBlocked
    if m and addon == m[1] and path == m[2] then
        local a, b = code:find(m[3], 1, true)
        if a then code, C.wasCutB = code:sub(1, a - 1) .. m[4] .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
