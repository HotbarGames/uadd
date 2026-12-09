-- An options window of TellMeWhen that is already open when the words change (on, off, the hold key and its
-- release): its texts redrawn in place, so nobody sees the old words until TellMeWhen draws them again
-- (lessons 15, 67, 71).
--   * Most of its labels are set once, when their frame is made (title, tooltip in the frame's __title/__text).
--     A refresh of its own never sets them again, so each label under its windows that shows exactly one text of
--     ours, or its English, is switched to the words of now (exact; a trailing ":" kept). Off and held: English
--     back only where ours still shows (lesson 23). Text boxes are never touched (the player types there).
--   * Then its own cheapest refresh: the shown page's RequestReload (what it runs after a setting changes; no tab,
--     pick or scroll change, no sound: lesson 67), only while its editor is open, set up and not locked.
--   * Only what is shown now; a page or dialog shown later is done when it shows (its OnShow, once per change), so
--     a page built while held is put right on release when it is seen (lesson 71). Never in combat (lesson 36):
--     Module.lua runs it once after the fight, with the last state. The fonts follow (Fonts.Sync, after this).

local _, ns = ...
local U = UADD
local R = {}
ns.Redraw = R

local MAX = 4000
local gen = 0                                            -- one more on each change of words
local done = setmetatable({}, { __mode = "k" })          -- frame -> gen it was last put right for
local hooked = setmetatable({}, { __mode = "k" })
local count = 0

local function Kind(f)
    local ok, k = pcall(f.GetObjectType, f)
    return ok and k or nil
end

local function Visible(f)
    local ok, v = pcall(f.IsVisible, f)
    return ok and v and true or false
end

-- A condition tab's "<its word>: N" (CNDT:GetTabText; the count may be coloured): the word and the count.
local function Count(s)
    local at = s:find(": |c%x%x%x%x%x%x%x%x%d+$") or s:find(": %d+$")
    if not at or at == 1 then return nil end
    return s:sub(1, at - 1), s:sub(at)
end

-- The text the words of now want, or nil (leave it). Exact (a trailing ":" or a tab's count kept); a game global
-- on its frames (Game.lua: a header, its Okay button) too, only on fs at that global's own spot (never on a tip or a
-- name the player typed: lesson 13).
local function Want(s, ours, fs)
    if type(s) ~= "string" or s == "" then return nil end
    local head, tail = s, ""
    if s:sub(-1) == ":" then head, tail = s:sub(1, -2), ":"
    else
        local h, t = Count(s)
        if h then head, tail = h, t end
    end
    local cyr = head:find("[\208\209]") ~= nil
    local to
    if ours and not cyr then
        to = ns.Swap.Translate(head) or ns.Copies.Translate(head) or (fs and ns.Game.LabelAt(fs, head))
    elseif not ours and cyr then
        to = ns.Swap.Back(head) or ns.Copies.Back(head) or ns.Game.Back(head) or (fs and ns.Game.BackAt(fs, head))
    end
    if type(to) ~= "string" or to == head then return nil end
    return to .. tail
end

local function Label(fs, ours)
    local ok, t = pcall(fs.GetText, fs)
    if not ok then return end
    local to = Want(t, ours, fs)
    if not to then return end
    if pcall(fs.SetText, fs, to) then count = count + 1 end
end

-- Its tooltip texts kept on the frame (TMW:TT), read again at each hover.
local function Tips(f, ours)
    for _, field in ipairs({ "__title", "__text" }) do
        local ok, v = pcall(rawget, f, field)
        local to = ok and Want(v, ours)
        if to then rawset(f, field, to) end
    end
end

local function Walk(f, ours, seen)
    if seen.n >= MAX or type(f) ~= "table" or not Visible(f) then return end
    seen.n = seen.n + 1
    local kind = Kind(f)
    if not kind or kind == "EditBox" or kind == "GameTooltip" then return end
    done[f] = gen
    Tips(f, ours)
    for _, r in ipairs(U.Regions(f)) do
        if Kind(r) == "FontString" and Visible(r) then Label(r, ours) end
    end
    for _, c in ipairs(U.Children(f)) do Walk(c, ours, seen) end
end

-- TellMeWhen's editor, when TellMeWhen itself would redraw it: open, set up, not locked.
local function Editor()
    local TMW = rawget(_G, "TMW")
    local IE = type(TMW) == "table" and rawget(TMW, "IE")
    if type(IE) ~= "table" or not IE.Initialized or not Visible(IE) then return nil end
    return IE, TMW
end

-- Its own refresh of the page shown now: the settings and lists it draws from L and its registries.
local function Reload()
    local IE, TMW = Editor()
    if not IE or TMW.Locked then return end
    local tab, group = IE.CurrentTab, IE.CurrentTabGroup
    if type(tab) ~= "table" or type(tab.GetPage) ~= "function" then return end
    if type(group) == "table" and group.identifier == "ICON" and not (TMW.CI and TMW.CI.icon) then return end
    local ok, page = pcall(tab.GetPage, tab)
    if not ok or type(page) ~= "table" or not Visible(page) or type(page.RequestReload) ~= "function" then return end
    pcall(page.RequestReload, page)
end

local function Resize()
    local IE = Editor()
    if IE and type(IE.ResizeTabs) == "function" then pcall(IE.ResizeTabs, IE) end
end

local OnShow = ns.Guard(function(f)
    if done[f] == gen or (type(InCombatLockdown) == "function" and InCombatLockdown()) then return end
    local before = count
    Walk(f, ns.WordsWanted(), { n = 0 })
    if count ~= before then Resize() end
end)

local function Hook(f)
    if hooked[f] or type(f) ~= "table" or type(f.HookScript) ~= "function" then return end
    if pcall(f.HookScript, f, "OnShow", OnShow) then hooked[f] = true end
end

-- OnShow hooks on its window roots and each editor page (only while on: lesson 37; after an off they only give
-- the English back).
function R.Install()
    if not ns.On() then return end
    local roots = ns.Fonts.Roots()
    for _, r in ipairs(roots) do Hook(r) end
    local IE = rawget(_G, "TellMeWhen_IconEditor")
    local pages = type(IE) == "table" and IE.Pages
    if type(pages) == "table" then
        for _, p in ipairs(U.Children(pages)) do Hook(p) end
    end
end

-- The words of now on what is shown, then its own refresh. Callers keep it out of combat.
function R.Run()
    gen = gen + 1
    ns.Game.Refresh()
    R.Install()
    local ours = ns.WordsWanted()
    local before = count
    for _, r in ipairs(ns.Fonts.Roots()) do Walk(r, ours, { n = 0 }) end
    Reload()
    if count ~= before then Resize() end
end

function R.Count() return count end
