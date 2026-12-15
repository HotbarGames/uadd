-- UADD_ForeverQuestPins: its Quest Finder window (QuestFinder.lua, since 1.2), drawn in our words where it is drawn.
-- The window ("ForeverQuestPinsQuestFinder") is made on its first open, its rows lazily while it lists them; its
-- list code is local, so there is no function to hook: we hook its two public openers (ns.ShowQuestFinder,
-- ns.ToggleQuestFinder), then its OnShow and its count line (set after the rows on every refresh) to find new rows.
-- Each text it draws is followed by a SetText post-hook and swapped whole: all Ukrainian, or the addon's English.
-- Its words and game names are read in FinderWords.lua (only this file draws them), its kept answers and tooltips
-- in FinderTip.lua. A "wait" answer is never kept: that text is read again in 3 s (at most 10 times).
-- Its rows draw in GameFontNormal / GameFontHighlightSmall (no Cyrillic on Forever): our font on each line that
-- shows Ukrainian (U.CyrFix, a tab label in every state by U.ButtonCyr), its own back once it is English again,
-- English first (lesson 45). Its tags are joined by a middle dot our file lacks: ours join with a dash, and
-- U.Glue.Watch swaps its dot on its English drawn in our file while the key is held (lesson 51).
-- Left English this update: its game menu rows (the zone and dungeon drop-downs' lists, the pin menu: lesson 38),
-- its Loremaster bar and tooltip (a game title, no source), its window title (not L), the search box (lesson 44).
local _, ns = ...
local U = UADD
local Lc = ns.Locale
local W = ns.FinderWords
local Ft = ns.FinderTip
local Fd = {}
ns.Finder = Fd

local KEY = "foreverquestpins"
local ROOT = "ForeverQuestPinsQuestFinder"
local MAXROWS = 800                              -- its own cap on rows

local Guard = Lc.Guard                           -- gives English back too, works after an off for errors (lesson 19)
local Ask, Title, Line, Drop, Tab = Ft.Ask, W.Title, W.Line, W.Drop, W.Tab
local Retip, TipOn = Ft.Retip, Ft.TipOn
Fd.Line, Fd.Title = Line, Title

-- ── Its texts, followed ───────────────────────────────────────────────────────────────────────

local how = setmetatable({}, { __mode = "k" })   -- fs -> its reader
local btnOf = setmetatable({}, { __mode = "k" }) -- fs -> the button whose own label it is
local last = setmetatable({}, { __mode = "k" })  -- fs -> { its English, ours }
local kept = setmetatable({}, { __mode = "k" })  -- fs -> its own font (U.SaveFont)
local busy = false
local fontBusy = false  -- set while our own font goes on: its SetFontObject hook then leaves it (no second fix)
local panel

local function Read(fs, t)
    local r = how[fs]
    if r == "title" then
        local row = fs.GetParent and fs:GetParent()
        return Ask("t", Title, t, type(row) == "table" and row.entry or nil)
    elseif r == "drop" then return Ask("d", Drop, t)
    elseif r == "tab" then return Tab(t)
    end
    return Ask("l", Line, t)
end

local function Put(fs, text)
    busy = true
    local ok, err = pcall(fs.SetText, fs, text)
    busy = false
    if not ok then pcall(U.Fault, KEY, tostring(err)) end
    return ok and fs:GetText() == text
end

-- The font follows the text (lesson 45). false: Cyrillic shown and no Cyrillic font took.
local function Font(fs)
    local t = U.Plain(fs:GetText())
    if type(t) ~= "string" then return true end
    local btn = btnOf[fs]
    if t:find("[\208\209][\128-\191]") then
        if btn then U.ButtonCyr(btn) end
        local was = fontBusy
        fontBusy = true
        local ok, fixed = pcall(U.CyrFix, fs, kept)
        fontBusy = was
        if not ok then error(fixed, 0) end
        if fixed then
            U.Glue.Watch(fs, KEY)
            return true
        end
        return false
    elseif kept[fs] then
        U.CyrUnfix(fs, kept)
        if btn and not kept[fs] then U.ButtonBack(btn) end
    end
    return true
end

-- A text whose read met a "wait" (a route not ready yet): read again in 3 s, at most 10 times (lesson 34).
local waits = setmetatable({}, { __mode = "k" }) -- fs -> its English then
local tries, later = 0, false
local Later

-- t: the addon's English on this text now.
local function Draw(fs, t)
    last[fs] = nil
    if not ns.WordsWanted() then Font(fs) return end
    W.Unwait()
    local uk = Read(fs, t)
    local waited = W.Waited()
    if waited then waits[fs] = t Later() end
    if uk and uk ~= t and Put(fs, uk) then
        last[fs] = { t, uk }
        if not Font(fs) then                         -- no Cyrillic font: its English, then its font (lesson 46)
            last[fs] = nil
            Put(fs, t)
            Font(fs)
        end
    else
        Font(fs)
    end
end

Later = function()
    if later or tries >= 10 or not (C_Timer and C_Timer.After) then return end
    later, tries = true, tries + 1
    C_Timer.After(3, Guard(function()
        later = false
        if not ns.WordsWanted() then return end
        local list = waits
        waits = setmetatable({}, { __mode = "k" })
        for fs, t in pairs(list) do
            if U.Plain(fs:GetText()) == t then Draw(fs, t) end   -- still its English: not redrawn since
        end
    end))
end

local function OnText(fs, text)
    if busy or U.Glue.Busy() then return end
    local t = U.Plain(text)
    if type(t) ~= "string" then return end           -- a secret: no op on it (lesson 35)
    Draw(fs, t)
end
local SafeText = Guard(OnText)

-- Its SetRowText puts GameFontNormal back on a row's title right after the text (each refresh since 1.5.2): our
-- font again while ours is shown (lessons 32, 83). The core's font hook leaves it: it counts the game family's
-- Cyrillic member as drawing it, which a font addon that swaps that family's file breaks.
local function OnFontObject(fs)
    if busy or fontBusy or not last[fs] or not ns.WordsWanted() then return end
    fontBusy = true
    local ok, err = pcall(Font, fs)
    fontBusy = false
    if not ok then error(err, 0) end
end
local SafeFontObject = Guard(OnFontObject)

local function Follow(fs, reader, btn)
    if type(fs) ~= "table" or how[fs] or type(fs.SetText) ~= "function" or type(fs.GetText) ~= "function" then
        return
    end
    if U.Locked and U.Locked(fs) then return end
    how[fs] = reader
    if btn and type(btn.GetFontString) == "function" and btn:GetFontString() == fs then btnOf[fs] = btn end
    hooksecurefunc(fs, "SetText", SafeText)
    if reader == "title" and type(fs.SetFontObject) == "function" then
        hooksecurefunc(fs, "SetFontObject", SafeFontObject)
    end
    local t = U.Plain(fs:GetText())
    if type(t) == "string" and t ~= "" then Draw(fs, U.Glue.Real(fs, t)) end
end

-- Every text of its window we follow; new rows since the last look. In combat: once, after it (lesson 36).
local scanWait, SafeScan = false, nil
function Fd.Scan()
    local p = panel
    if type(p) ~= "table" or not ns.On() or scanWait then return end
    if U.AfterCombat(function() scanWait = false SafeScan() end) then scanWait = true return end
    for _, r in ipairs(U.Regions(p)) do
        if r.GetObjectType and r:GetObjectType() == "FontString" then Follow(r, "line") end
    end
    for i = 1, 3 do
        local tab = rawget(_G, ROOT .. "Tab" .. i)
        if type(tab) == "table" then
            local fs = tab.Text or (tab.GetFontString and tab:GetFontString())
            Follow(fs, "tab", tab)
        end
    end
    local sa = p.showAll
    if type(sa) == "table" then
        Follow(sa.Text, "line", sa)
        TipOn(sa)
    end
    for _, dd in ipairs({ p.zoneDropdown, p.dungeonDropdown }) do
        local fs = type(dd) == "table" and dd.Text
        if type(fs) == "table" then
            Follow(fs, "drop")
            -- SetDefaultText may draw without its Lua SetText: look again at each refresh.
            local t = U.Plain(fs.GetText and fs:GetText())
            local l = last[fs]
            if type(t) == "string" and t ~= "" and not (l and t == l[2]) then Draw(fs, U.Glue.Real(fs, t)) end
        end
    end
    local bb = p.backButton                          -- "All dungeons" over a focused dungeon (since 1.5.2)
    if type(bb) == "table" and type(bb.GetFontString) == "function" then Follow(bb:GetFontString(), "line", bb) end
    local sc = p.scrollChild
    if type(sc) == "table" then
        local kids = U.Children(sc)
        for i = 1, math.min(#kids, MAXROWS) do
            local row = kids[i]
            -- its CreateRow: .title and .meta (its subtitle line, since 1.5.2), a Pin button with its own tooltip
            if type(row) == "table" and type(row.title) == "table" and type(row.meta) == "table" then
                Follow(row.title, "title")
                Follow(row.meta, "line")
                TipOn(row)
                if type(row.pin) == "table" then TipOn(row.pin) end
            end
        end
    end
end
SafeScan = Guard(function() return Fd.Scan() end)

local function OnCount() if not busy then Fd.Scan() end end

-- Its window, once made (install only while on: lesson 37).
function Fd.Catch()
    if not ns.On() then return end
    local p = rawget(_G, ROOT)
    if type(p) ~= "table" or type(p.GetObjectType) ~= "function" or p == panel then
        if p == panel then Fd.Scan() end
        return
    end
    panel = p
    U.HookScript(p, "OnShow", Guard(Fd.Scan))
    if type(p.count) == "table" and type(p.count.SetText) == "function" then
        hooksecurefunc(p.count, "SetText", Guard(OnCount))   -- set after the rows on every refresh
    end
    Fd.Scan()
end

local hooked = false
function Fd.Install()
    if hooked or not ns.On() then return end
    local fqp = Lc.Target()
    if type(fqp) ~= "table" then return end
    for _, name in ipairs({ "ShowQuestFinder", "ToggleQuestFinder" }) do
        if type(fqp[name]) == "function" then
            hooked = true
            hooksecurefunc(fqp, name, Guard(Fd.Catch))
        end
    end
    Fd.Catch()
end

-- On, off and the hold key: each text both ways, while it is still the text we know (lessons 15, 23).
function Fd.Switch(want)
    Ft.Forget()
    tries = 0
    if want then
        if not ns.On() then return end
        Fd.Install()
        Fd.Catch()
    end
    for fs in pairs(how) do
        local now = U.Plain(fs:GetText())
        if type(now) == "string" then
            local l = last[fs]
            if want then
                if not (l and now == l[2]) and now ~= "" then Draw(fs, U.Glue.Real(fs, now)) end
            elseif l and now == l[2] then
                last[fs] = nil
                Put(fs, l[1])
                Font(fs)
            else
                Font(fs)
            end
        end
    end
    if not want then pcall(U.Glue.Restore, KEY) end
    pcall(Retip, want)
end

function Fd.Count()
    local n = 0
    for _ in pairs(last) do n = n + 1 end
    return n
end
