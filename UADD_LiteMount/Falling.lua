-- UADD_LiteMount: its "add a spell or item" box (LiteMountFallingAdd, its Falling page). A dropdown built in its
-- OnShow from a file-local list; its one word of ours (LM_EQUIPMENT_SLOT) is swapped as the menu is built, through
-- a stand-in for the menu it fills (lesson 15). Tables.lua calls this on each sync and on off.
-- Another addon may wrap the generator over ours (lesson 85): ours stays in its chain after our off, so ours takes
-- no new function under it then (that wrap calls ours: a loop) and leaves the field to it. Its own generator, put
-- back (its OnShow does that on each show), is taken again. A call back into ours while ours runs goes to the
-- function under ours once, never deeper: never a stack overflow.
local _, ns = ...
local U = UADD
local Lc = ns.Locale
local Guard = Lc.Guard                                -- kept at load (Locale.lua)
local F = {}
ns.Falling = F

local function Want() return ns.WordsWanted() end

local SLOT = "LM_EQUIPMENT_SLOT"
local theirs, ours, broken = nil, nil, false
local inChain = false                         -- ours went in and was not taken out (maybe under another's wrap)
local depth = 0                               -- ours running now

local function Stand(root)
    return setmetatable({}, { __index = function(_, k)
        local v = root[k]
        if k == "CreateRadio" and type(v) == "function" then
            return function(_, text, ...)
                if Want() and text == Lc.En(SLOT) and Lc.Word(SLOT) then text = Lc.Word(SLOT) end
                return v(root, text, ...)
            end
        end
        if type(v) == "function" then return function(_, ...) return v(root, ...) end end
        return v
    end })
end

local function Dropdown()
    local f = rawget(_G, "LiteMountFallingAdd")
    local dd = type(f) == "table" and f.Dropdown
    if type(dd) == "table" and type(dd.SetupMenu) == "function" then return dd end
    return nil
end

local function FallingBuild(owner, root)
    if not Want() then return theirs(owner, root) end
    local ok = pcall(theirs, owner, Stand(root))
    if not ok then broken = true end
end

local function FallingOurs(owner, root)
    if depth > 0 then                         -- back into ours while ours runs: under ours once (lesson 85)
        if depth == 1 then
            depth = 2
            Guard(theirs)(owner, root)
            depth = 1
        end
        return
    end
    depth = 1
    local ok, err = pcall(FallingBuild, owner, root)
    depth = 0
    if not ok then error(err, 0) end          -- its own generator's error on its English, as it threw
end

function F.Falling()
    if broken or not Lc.Word(SLOT) then return end
    local dd = Dropdown()
    local g = dd and rawget(dd, "menuGenerator")
    if type(g) ~= "function" then return end
    if g ~= ours then
        if inChain and g ~= theirs then return end -- another addon's wrap over ours calls ours: ours is in (lesson 85)
        theirs, ours = g, FallingOurs
    end
    if Want() then
        inChain = true
        dd:SetupMenu(ours)
    elseif g == ours then
        dd:SetupMenu(theirs)
        inChain = false
    end
    if broken then
        dd:SetupMenu(theirs)
        inChain = false
    end
end

function F.Back()
    local dd = Dropdown()
    if dd and theirs and rawget(dd, "menuGenerator") == ours then
        dd:SetupMenu(theirs)
        inChain = false
    end
end

local hooked = false
function F.Hook()
    if hooked then return end
    local f = rawget(_G, "LiteMountFallingAdd")
    if type(f) ~= "table" or type(f.HookScript) ~= "function" then return end
    hooked = true
    f:HookScript("OnShow", Guard(function() if Want() then F.Falling() end end))
end

-- On each sync: the box open now is built again with the words of now.
function F.Sync()
    local f = rawget(_G, "LiteMountFallingAdd")
    if type(f) == "table" and f.IsShown and f:IsShown() then U.SafeCall(F.Falling) end
end
