-- The player's side of flow_rarescanner_settings.py: opens RareScanner's own settings window (the real one), goes over
-- its pages, menus and tooltips, and reads what is drawn. S.L: RareScanner's English by key, S.key: English -> key.
local H = HARNESS
local S = { errors = 0 }
H.rss = S
local W = RSSettingsFrame
local U = UADD
QUEST_SUGGESTED_GROUP_NUM = QUEST_SUGGESTED_GROUP_NUM or "Suggested Players [%d]"   -- the client's own text
function S.wait(s) for _ = 1, math.ceil(s / 0.05) do H.step(0.05) end end

local L = LibStub("AceLocale-3.0").apps.RareScanner
local en, key = {}, {}
local function ReadEnglish()                         -- with the key down or the module off: its table holds its English
    for k, v in pairs(L) do
        if type(v) == "string" then en[k] = v if #v > 2 and v:find("%a%a") then key[v] = key[v] or k end end
    end
end
S.L, S.key = en, key

local function Plain(t) return (tostring(t):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function Cyr(t) return t:find("[\208-\210]") ~= nil end

-- Every text drawn under frame f now: fn(fontString, text, its frame). An edit box's own text is the player's.
local function Each(f, fn, seen)
    if seen[f] or not f:IsVisible() then return end
    seen[f] = true
    for _, r in ipairs({ f:GetRegions() }) do
        if r.__type == "FontString" and r:IsVisible() and r ~= rawget(f, "__fs") then
            local t = r:GetText()
            if type(t) == "string" and t ~= "" then fn(r, t, f) end
        end
    end
    local own = f.__type ~= "EditBox" and rawget(f, "__fs")
    if own and own.__shown and type(own:GetText()) == "string" and own:GetText() ~= "" then fn(own, own:GetText(), f) end
    for _, c in ipairs({ f:GetChildren() }) do Each(c, fn, seen) end
end
function S.each(fn, f) Each(f or W, fn, {}) end

-- What is drawn: { [text] = true }, and its English texts by key / its texts in Ukrainian letters.
function S.look(f, got)
    got = got or { en = {}, uk = {}, n = 0 }
    S.each(function(_, t)
        local p = Plain(t)
        got.n = got.n + 1
        if Cyr(p) then got.uk[p] = true elseif key[p] then got.en[key[p]] = true end
    end, f)
    return got
end

function S.sections()
    local out = {}
    for _, b in ipairs(W.menuNodes) do if b.section then out[#out + 1] = b.section end end
    return table.concat(out, " ")
end
function S.open() H.call("open", W.Open, W) H.pump(6) return W:IsVisible() end
function S.close() W:Hide() H.pump(2) end
function S.show() W:Show() H.pump(6) end
function S.go(section) H.call("page " .. section, W.SelectSection, W, section) H.pump(5) end

-- Each dropdown shown now, opened: its rows' texts. Each shown widget with a tooltip, the mouse over it.
function S.menus(got)
    local list, n = {}, 0
    for _, d in ipairs(H.bbfMenus.list) do if d:IsVisible() then list[#list + 1] = d end end
    for _, d in ipairs(list) do
        for _, r in ipairs(H.bbfMenus.Open(d)) do
            local t = r[1] and r[1]:GetText()
            if type(t) == "string" and t ~= "" then
                n = n + 1
                local p = Plain(t)
                if Cyr(p) then got.uk[p] = true elseif key[p] then got.en[key[p]] = true end
            end
        end
        H.pump(1)
        H.bbfMenus.Close()
    end
    return n
end
local function Tips(f, got, seen)
    if seen[f] or not f:IsVisible() then return end
    seen[f] = true
    local fn = f:GetScript("OnEnter")
    if fn then
        H.call("enter", fn, f, true) H.pump(1)
        for _, tip in ipairs({ GameTooltip, rawget(_G, "RSSettingsSampleTooltip") }) do if tip:IsVisible() then S.look(tip, got) end end
        for _, l in ipairs(H.bbfTip() or {}) do
            local p = type(l) == "string" and Plain(l)
            if p and Cyr(p) then got.uk[p] = true elseif p and key[p] then got.en[key[p]] = true end
        end
        local out = f:GetScript("OnLeave")
        if out then H.call("leave", out, f, true) end
        GameTooltip:Hide()
    end
    for _, c in ipairs({ f:GetChildren() }) do Tips(c, got, seen) end
end
function S.tips(got) Tips(W, got, {}) end

function S.hold(on)
    H.keys.SHIFT = on
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", on and 1 or 0)
    S.wait(0.6)
    return (U.originalShown and true or false) == on
end
function S.slash(on) SlashCmdList.UADD("rarescanner " .. (on and "on" or "off")) S.wait(0.6) end

function S.words(t)
    local out = {}
    for k in pairs(t) do out[#out + 1] = tostring(k) end
    table.sort(out)
    return table.concat(out, " | ")
end

-- ── Compared text by text with a game where the module does nothing ──────────────────────────

-- What the shown page draws, sorted: "text", or "text <its font>" with font. Its dropdowns' rows too with rows.
function S.sig(font, rows)
    local out = {}
    S.each(function(fs, t) out[#out + 1] = font and t .. " <" .. tostring((fs:GetFont())) .. ">" or t end)
    if rows then
        local list = {}
        for _, d in ipairs(H.bbfMenus.list) do if d:IsVisible() then list[#list + 1] = d end end
        for i, d in ipairs(list) do
            for _, r in ipairs(H.bbfMenus.Open(d)) do
                local t = r[1] and r[1]:GetText()
                if type(t) == "string" then out[#out + 1] = "row " .. i .. ": " .. t end
            end
            H.pump(1)
            H.bbfMenus.Close()
        end
    end
    table.sort(out)
    return table.concat(out, "\2")
end
-- Every page of the list in turn (or those named): "page\3its sig" each.
function S.all(font, rows, only)
    local out = {}
    for sec in (only or S.sections()):gmatch("%S+") do S.go(sec) out[#out + 1] = sec .. "\3" .. S.sig(font, rows) end
    return table.concat(out, "\4")
end

-- The player's side: a text box with the keyboard, typed text; a fight.
local typing
function GetCurrentKeyBoardFocus() return typing end
local function Find(f, want)
    if not f:IsVisible() then return end
    if want(f) then return f end
    for _, c in ipairs({ f:GetChildren() }) do
        local got = Find(c, want)
        if got then return got end
    end
end
function S.typeIn(text)                              -- into the page's box of many lines; true: found one
    S.box = Find(W, function(f) return f.__type == "EditBox" and f:GetParent().CharCount ~= nil end)
    if S.box then
        S.box:SetText(text) typing = S.box
        local fn = text ~= "" and S.box:GetScript("OnTextChanged")
        if fn then H.call("typed", fn, S.box, true) end          -- by the player: its Accept button wakes up
    end
    return S.box ~= nil
end
function S.typed() return S.box and S.box:GetText() end
function S.leaveBox() typing = nil end
function S.saved()                                   -- its text taken: the Accept button clicked
    for _, b in ipairs({ S.box:GetParent():GetParent():GetChildren() }) do
        if b.__type == "Button" then b:Disable() end
    end
end
function S.search(text)                              -- the window's own search box: set once, then only read
    local b = Find(W, function(f) return f.__type == "EditBox" and rawget(f, "Instructions") ~= nil end)
    if b and (text == "" or S.found ~= b) then S.found = b b:SetText(text) end
    return b and b:GetText()
end
-- Keys of its locale whose English is drawn on the pages, but the made-up nothing: "KEY KEY".
function S.left(only)
    local got = { en = {}, uk = {}, n = 0 }
    for sec in (only or S.sections()):gmatch("%S+") do S.go(sec) S.look(nil, got) end
    local out = {}
    for k in pairs(got.en) do out[#out + 1] = k end
    return table.concat(out, " ")
end
function S.accept()                                  -- the button under that box (the game's word): "text|cyr", shown or not
    local b = S.box and S.box:GetParent():GetParent()
    b = b and Find(b, function(f) return f.__type == "Button" and f:GetFontString() ~= nil end)
    local fs = b and b:GetFontString()
    return fs and (fs:GetText() or "") .. "|" .. (U.IsCyrFont((fs:GetFont())) and "cyr" or "lat") or "none"
end
function S.fight(on)
    H.combat = on
    H.fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
    H.pump(3)
    return W:IsVisible() and true or false
end
function S.start() S.hold(true) ReadEnglish() S.hold(false) return next(key) ~= nil end
