-- The header line of each Questie options tab («Загальні налаштування») gets our Cyrillic font, so
-- "і", "ї", "є" and "ґ" are not boxes.
--
-- Questie draws the tab name with Blizzard's shared font object Game13Font (12.13: one subtitle on
-- canvas.content, QuestieOptionsEngine.lua:211-226; before: "Questie • <name>"). In the client that is a font family whose
-- Cyrillic part has Russian letters only: "Загальн□ налаштування". Copying the family and setting
-- a font on the copy changes only its Latin part, so the boxes stay. What works (UALLF found this
-- in game, UALLF/Fonts.lua) is a brand-new font object with only our font file in it.
--
-- So we make one private font object like Game13Font (same size, outline, colour and shadow) and
-- put it on Questie's own header FontStrings. Game13Font itself is never changed. Questie builds a
-- tab the first time it is shown, a little later (a coroutine), so we look again for a few
-- seconds after each show (12.16 draws the name at once: HeaderBorn.lua). "/uadd questie off"
-- puts Game13Font and the colour back at once.
-- The owner's game (2026-12-02) still drew «Загальн□ налаштування»: the tab name was found only by its font object,
-- and ours was never read back. Now the tab name is found by its place too (canvas.content), what it draws is read
-- back (our object, else our file by hand, U.CyrOnOwn), and no take means the tab's English (Fix).
-- Below: the same for the dropdown lists of the older window. The buttons: HeaderButtons.lua. When we look (after
-- a show, a search, the settings window): HeaderWait.lua (it loads next).

local _, ns = ...
local H = {}
ns.HeaderFont = H

local FONT_OBJECT = "UADD_QuestieHeaderFont"
local MODES = { "Popup", "Blizz" }          -- QuestieOptionsEngine.lua:154
local BULLET = "\226\128\162"               -- "•", the FontString just before the tab name (before 12.13)
local TRIES, STEP = 50, 0.1                 -- look for a new header for up to 5 seconds
H.TRIES, H.STEP = TRIES, STEP

local active = false
local hooked = {}       -- canvas -> true once we hooked its OnShow
local changed = {}      -- FontString -> { font object, r, g, b, a } from before our change
local ours
function H.Active() return active end

local function Engine()
    local ok, mod = pcall(function() return QuestieLoader:ImportModule("QuestieOptionsEngine") end)
    return ok and type(mod) == "table" and mod or nil
end
H.Engine = Engine

local function Shared()
    return rawget(_G, "Game13Font")
end

-- Our copy of Game13Font with only the Cyrillic font file in it. Nil without a Cyrillic font.
-- A font object's SetFont gives back nothing in the client, so we ask GetFont whether ours took.
local function Ours()
    if ours then return ours end
    local base, path = Shared(), UADD.CyrFontPath()
    if not (base and path) then return nil end
    local _, size, flags = base:GetFont()
    local f = rawget(_G, FONT_OBJECT) or CreateFont(FONT_OBJECT)   -- one name, made once
    pcall(UADD.KeepFont, f, path, size or 13, flags or "")         -- kept over another addon's font (lesson 114)
    if not UADD.IsCyrFont((f:GetFont())) then return nil end
    f:SetTextColor(base:GetTextColor())
    f:SetShadowColor(base:GetShadowColor())
    f:SetShadowOffset(base:GetShadowOffset())
    ours = f
    return ours
end

-- content: canvas.content (Questie 12.8+). Its one FontString is the tab name (QuestieOptionsEngine.lua:188; the
-- controls are on the scroll child). Known by that place, never by its font object alone: when the client does not
-- give back the template's object (GetFontObject), the tab name was never found and kept Game13Font: boxes.
local function IsHeaderText(r, base, content)
    if not (r.GetObjectType and r:GetObjectType() == "FontString") then return false end
    local text = UADD.Plain(r:GetText())
    if type(text) ~= "string" or text == "" or text == BULLET then return false end
    if r:GetFontObject() == base then return true end
    if content ~= nil and r:GetParent() == content then return true end
    -- If the client hides the inherited font object, the tab name is still the one after the bullet.
    local _, rel = r:GetPoint(1)
    return type(rel) == "table" and rel.GetText ~= nil and UADD.Plain(rel:GetText()) == BULLET
end

-- The regions that can hold the header: the canvas's own (Questie before 12.8) and those of
-- canvas.content, the frame Questie 12.8 builds the header on (QuestieOptionsEngine.lua:172-193, 280-284).
local function HeaderRegions(canvas)
    local out = UADD.Regions(canvas)                -- a fresh list (lesson 73)
    local content = rawget(canvas, "content")
    if type(content) == "table" and content.GetRegions then
        for _, r in ipairs(UADD.Regions(content)) do out[#out + 1] = r end
    end
    return out
end

local CYR = "[\208-\210]"   -- the first byte of a Cyrillic letter in UTF-8 (А-я, і, ї, є, ґ)

local function ShowsCyr(fs)
    local ok, t = pcall(function() return UADD.Plain(fs:GetText()) end)
    return ok and type(t) == "string" and t:find(CYR) ~= nil
end

-- With us off: Game13Font and the old colour back on a header we changed, unless it still shows
-- Cyrillic (the font follows the text). An error reading the text counts as English.
local function GiveBack(fs)
    local old = changed[fs]
    if active or not old then return end
    if ShowsCyr(fs) then return end
    changed[fs] = nil
    pcall(UADD.FontBack, fs, old.was)             -- its object again (lesson 47); a file set by hand: that file
    pcall(fs.SetTextColor, fs, unpack(old.color))
end

local hookedHeader = {}     -- header FontString -> true once its SetText is hooked
local failed = setmetatable({}, { __mode = "k" })   -- headers no Cyrillic font took on: English, not tried again

-- Our font on one header, read back from what it draws (lesson 2): our object first; when the client keeps another
-- file over it (set by hand, lesson 44) our file by hand at the header's own size (U.CyrOnOwn). Neither took: the
-- tab's English (Questie's own key) and its old font, never Ukrainian in Game13Font (boxes).
local function Fix(canvas, r, font)
    local old = changed[r]
    pcall(r.SetFontObject, r, font)
    pcall(r.SetTextColor, r, unpack(old.color))   -- SetFontObject may reset the colour
    if UADD.IsCyrFont((r:GetFont())) then return true end
    local ok, took = pcall(UADD.CyrOnOwn, r, old.was, true)
    pcall(r.SetTextColor, r, unpack(old.color))
    if ok and took and UADD.IsCyrFont((r:GetFont())) then return true end
    failed[r] = true
    local tab = rawget(canvas, "tab")
    local data = type(tab) == "table" and rawget(tab, "data")
    local english = type(data) == "table" and (rawget(data, "subtitle") or rawget(data, "title"))
    if type(english) == "string" then pcall(r.SetText, r, english) end
    changed[r] = nil
    pcall(UADD.FontsForced, UADD.FontBack, r, old.was)
    pcall(r.SetTextColor, r, unpack(old.color))
    return false
end

-- Puts our font on the header FontStrings of one canvas. Returns true once its header exists.
-- A header we changed is looked at again: shown Ukrainian not in a Cyrillic file (its font set again) gets ours back.
local function Apply(canvas)
    local base, font = Shared(), Ours()
    if not (active and base and font) then return true end
    local found = false
    local content = rawget(canvas, "content")
    for _, r in ipairs(HeaderRegions(canvas)) do
        if failed[r] then
            found = true
        elseif changed[r] then
            found = true
            if ShowsCyr(r) and not UADD.IsCyrFont((r:GetFont())) then Fix(canvas, r, font) end
        elseif IsHeaderText(r, base, content) then
            local was = UADD.SaveFont(r)
            was.object = was.object or base              -- the client gave no object back: Questie's template
            changed[r] = { was = was, color = { r:GetTextColor() } }
            if not hookedHeader[r] then
                hookedHeader[r] = true
                hooksecurefunc(r, "SetText", function(self) pcall(GiveBack, self) end)
            end
            Fix(canvas, r, font)
            found = true
        end
    end
    return found
end
H.Apply = Apply

-- Questie 12.8 builds a tab over several frames: the header first, the buttons later. The build is
-- done once Questie sets its layout function on the canvas: canvas.UpdateLayout since 12.16
-- (QuestieOptionsEngine.lua:344), canvas.UpdateScrollLayout before (12.13: :400). Until then we keep
-- looking for new buttons. A wait on the old name alone never ends on 12.16: every 0.1 s for as long
-- as a tab shows. Questie before 12.8 has no canvas.content: nothing to wait for.
local function Building(canvas)
    return rawget(canvas, "content") ~= nil and rawget(canvas, "UpdateLayout") == nil
        and rawget(canvas, "UpdateScrollLayout") == nil
end
H.Building = Building                       -- HeaderWait.lua's Look keeps looking while this is true

-- ── The rest of Questie's older options window: dropdowns, check boxes, headings ──────────────
-- That window is built by AceConfigDialog (Modules/Options/QuestieOptions.lua:59-67). Its widgets
-- draw with GameFontNormalSmall / GameFontHighlightSmall (a dropdown's list items, its closed
-- value, AceGUIWidget-DropDown-Items.lua:179), which have no "і", "ї", "є", "ґ" on an English
-- client: "Нежить, чоловік" would get boxes. UADD/AceFont.lua puts our font file on each such
-- FontString of Questie's widgets and gives the old font back exactly when AceGUI releases the
-- widget to its shared pool, when its text has no Cyrillic, and on "/uadd questie off".

local AF = UADD.AceFont

-- For the checks: how many dropdown list items have our font now.
function H.ItemCount() return AF.Count("Questie", "^Dropdown%-Item") end

-- Finds Questie's canvases (Blizzard's settings panel and Questie's own window) and hooks them.
-- onlyNew: look at once only at a shown canvas we hook now (an old one's OnShow already looked).
-- H.Look and H.HookPanel: HeaderWait.lua.
function H.Scan(onlyNew)
    if not active then return end
    AF.Hook()
    H.HookPanel()
    local E = Engine()
    if not (E and type(E.tabs) == "table") then return end
    -- The search word of its own window («Пошук»): 12.13-12.15 a label (popup.searchLabel,
    -- GameFontNormalSmall); 12.16 the hint inside the search box (popup.searchBox.Instructions,
    -- SearchBoxTemplate: QuestieOptionsWindow.lua:90-94). Only that hint, never the typed text (lesson 44).
    local popup = rawget(E, "popup")
    if type(popup) == "table" and ns.ControlFont then
        ns.ControlFont.Label(rawget(popup, "searchLabel"))
        local box = rawget(popup, "searchBox")
        if type(box) == "table" then ns.ControlFont.Label(rawget(box, "Instructions")) end
    end
    for key in pairs(E.tabs) do
        for _, mode in ipairs(MODES) do
            local canvas = rawget(_G, "QuestieOptionsTab_" .. mode .. "_" .. tostring(key))
            if type(canvas) == "table" and canvas.HookScript then
                local new = not hooked[canvas]
                if new then
                    hooked[canvas] = true
                    canvas:HookScript("OnShow", function(self)
                        H.Look(self, TRIES)
                        if ns.Original and ns.Original.held then ns.Original.Shown(self) end  -- held: its words too
                    end)
                end
                if (new or not onlyNew) and canvas:IsShown() then H.Look(canvas, TRIES) end
            end
        end
    end
end

local engineHooked = false

-- Called at our start-up when the module is on, and again once Questie is ready.
function H.Start()
    active = true
    if ns.ControlFont then ns.ControlFont.Start() end
    if ns.JourneyFont then ns.JourneyFont.Install() end    -- the Journey's labels
    if ns.Original and ns.Original.WatchJourney then ns.Original.WatchJourney() end    -- OriginalJourney.lua
    AF.Register("Questie", function() return active end)
    -- A tab name gets ours in the SetText that sets it, before it is drawn (HeaderBorn.lua, Questie 12.16).
    -- Its controls get ours in the frame they show in (the tab's scroll box's OnShow: HeaderBorn.lua, H.LookNow).
    ns.HeaderBorn.Install(function() return active end, function(canvas) if active then Apply(canvas) end end,
        function(canvas) H.LookNow(canvas) end)
    local E = Engine()
    if E and not engineHooked and type(E.ShowFrame) == "function" then
        engineHooked = true
        -- Questie's own window makes its canvases on first open and shows the first one at once.
        -- 12.13's window has a search label, 12.16's a search box hint (H.Scan reaches both).
        hooksecurefunc(E, "ShowFrame", function() if active then H.Scan() end end)
        if type(E.SetSearchText) == "function" then
            hooksecurefunc(E, "SetSearchText", function() UADD.SafeCall(H.Searched) end)
        end
    end
    H.Scan()
end

-- "/uadd questie off": Game13Font and the old colour go back on every header we changed that shows
-- English, and the old font on every dropdown item. The font follows the text: a header that still
-- shows our Ukrainian (Questie sets it once, at build; it stays until /reload) keeps ours, and gets
-- Game13Font back from its SetText hook (Apply) once its text turns English. An error: Game13Font back.
function H.Stop()
    active = false
    if ns.ControlFont then ns.ControlFont.Stop() end   -- the labels, values, buttons and menu entries
    AF.Stop("Questie")                  -- the older AceConfigDialog window (before 12.12)
    local list = {}
    for fs in pairs(changed) do list[#list + 1] = fs end
    for _, fs in ipairs(list) do GiveBack(fs) end
end

-- For the checks: how many header FontStrings draw our Cyrillic file now (our object, or our file by hand).
function H.Count()
    local n = 0
    for fs in pairs(changed) do
        if UADD.IsCyrFont((fs:GetFont())) then n = n + 1 end
    end
    return n
end
