-- UADD - ForeverXP Bar: «Українська» in ForeverXP Bar's own language menu (the flag button, top right of its
-- options window; lesson 101).
--
-- Its menu is a column of rows (a flag, a name, a gold frame behind the flag of the language in use), made with
-- its options window, which it makes on the first open. We add one more row of that shape under them, with our
-- own two-colour flag (no image file). Its language takes effect after a /reload (it asks for one); ours at once.
--   * Ours picked: its English row is pressed for it when its language is not English already (its own code
--     saves "en" and asks for the reload), our module on. Our choice lives in UADD_DB.modules.fxpb.choice: nil
--     (never picked: ours, as on a first install), "uk" or "other". Its saved language is never written by us.
--   * Another row picked (its English too): choice "other", the module steps aside at once (its words back).
--   * ns.On() holds only while ours is picked and ForeverXP Bar draws English (FXPB_LANG "en", set at its load
--     from its saved language): so after a /reload into French the module is aside, with no word of ours.
--   * Its button shows our flag over its own while ours is in use; the gold frame is ours then, not its English.
--   * A menu that is not the shape we know is left as it was (lesson 19). Nothing of it is protected: a pick in
--     combat is its and ours as out of it; the words' redraw waits for the fight's end (Screen.lua, lesson 36).

local _, ns = ...
local U = UADD
local L = {}
ns.Lang = L

L.NAME = "Українська"
L.EN_NAME = "Ukrainian"                -- the row's name when no Cyrillic font takes (never boxes)
L.FLAG_TOP = { 0, 0x57 / 255, 0xB7 / 255 }
L.FLAG_BOTTOM = { 1, 0xD7 / 255, 0 }

local done = setmetatable({}, { __mode = "k" })      -- its menu -> our row
local buttons = setmetatable({}, { __mode = "k" })   -- its flag button -> our flag on it
local watched = setmetatable({}, { __mode = "k" })
local pressing = false

-- A click hook's guard (lesson 19): not U.Safe, which stops running after 5 errors, and then picking another
-- language would never set "other" or end ours. The error is reported and counted.
local function Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if ok then return end
        U.ReportError(err)
        U.Fault("fxpb", err)
    end
end

-- Ours wanted and ForeverXP Bar on its English (a version with no languages of its own draws English).
function L.Mine()
    local db, lang = ns.db, rawget(_G, "FXPB_LANG")
    return not (db and db.choice == "other") and (lang == nil or lang == "en")
end

-- ── Finding its button and its menu ───────────────────────────────────────────────────────────

local function Tex(t) return type(t) == "table" and type(t.GetObjectType) == "function" and t:GetObjectType() == "Texture" end

-- The flag button: a Button with a .flag texture and a .caret FontString.
local function IsButton(b)
    return type(b) == "table" and type(b.GetObjectType) == "function" and b:GetObjectType() == "Button"
        and Tex(rawget(b, "flag")) and type(rawget(b, "caret")) == "table"
end

-- Its menu: a frame whose rows are Buttons with .code, .flag, .sel, .name; an English row, no Ukrainian of its own.
local function Menu(m)
    if type(m) ~= "table" or type(m.GetObjectType) ~= "function" or done[m] then return end
    local rows, en = {}, nil
    for _, r in ipairs(U.Children(m)) do
        if type(rawget(r, "code")) == "string" then
            if not (Tex(rawget(r, "flag")) and Tex(rawget(r, "sel")) and type(rawget(r, "name")) == "table"
                and type(r.GetScript) == "function" and type(r.HookScript) == "function") then return end
            if r.code == "uk" or r.code == "ua" then return end
            if r.code == "en" then en = r end
            rows[#rows + 1] = r
        end
    end
    if en and #rows >= 2 then return rows, en end
end

-- ── Our row ───────────────────────────────────────────────────────────────────────────────────

-- The row's name as Mastercraft's LangRow.lua does it: our Cyrillic font first, read back; else "Ukrainian".
function L.Name(fs)
    local ok, took = pcall(U.CyrOnLocked, fs)
    if ok and took and U.IsCyrFont((fs:GetFont())) then
        local s, uses, good = L.NAME, nil, true
        if U.CharFix then s, _, uses = U.CharFix.Fix(L.NAME, (fs:GetFont()), true) end
        for _, u in ipairs(uses or {}) do
            if u[2] == "keep" then good = false end
        end
        if good then
            fs:SetText(s)
            if U.Plain(fs:GetText()) == s then return true end
        end
    end
    fs:SetText(L.EN_NAME)
    return false
end

-- Two halves (blue over yellow) on `region`'s place, at its size: the top half over its upper half.
local function Flag(parent, region, layer)
    local w, h = region:GetSize()
    if not (w and w > 0 and h and h > 0) then w, h = 30, 20 end
    local top = parent:CreateTexture(nil, layer or "ARTWORK", nil, 7)
    top:SetColorTexture(L.FLAG_TOP[1], L.FLAG_TOP[2], L.FLAG_TOP[3], 1)
    top:SetSize(w, h / 2)
    top:SetPoint("BOTTOMLEFT", region, "LEFT", 0, 0)
    local bottom = parent:CreateTexture(nil, layer or "ARTWORK", nil, 7)
    bottom:SetColorTexture(L.FLAG_BOTTOM[1], L.FLAG_BOTTOM[2], L.FLAG_BOTTOM[3], 1)
    bottom:SetSize(w, h / 2)
    bottom:SetPoint("TOPLEFT", region, "LEFT", 0, 0)
    return { top, bottom }
end

local function Shown(parts, on) for _, t in ipairs(parts) do t:SetShown(on) end end

-- The tick (its gold frame) and the name colours: ours while ours is in use; else its own (the row of its saved
-- language, as its own paint does them: a pick of the language it has already does not paint again).
local function Paint()
    local on = ns.On()
    local saved = rawget(_G, "ForeverXPBarDB")
    local cur = type(saved) == "table" and saved.language or "auto"
    for _, e in pairs(done) do
        for _, r in ipairs(e.rows) do
            local mine = not on and r.code == cur
            pcall(r.sel.SetShown, r.sel, mine)
            if mine then pcall(r.name.SetTextColor, r.name, 0.56, 0.90, 0.87, 1)
            else pcall(r.name.SetTextColor, r.name, 1, 1, 1, 1) end
        end
        e.sel:SetShown(on)
        if on then e.label:SetTextColor(0.56, 0.90, 0.87, 1) else e.label:SetTextColor(1, 1, 1, 1) end
    end
    for _, parts in pairs(buttons) do Shown(parts, on) end
end
L.Paint = Paint

local function Pick(menu, en)
    local db = ns.db
    if not db then return end
    pcall(menu.Hide, menu)
    db.enabled, db.choice = true, "uk"
    local resolve = rawget(_G, "FXPB_ResolveLanguage")
    local saved = rawget(_G, "ForeverXPBarDB")
    local lang = type(saved) == "table" and saved.language or "auto"
    local ok, code = pcall(resolve, lang)
    if not (ok and code == "en") or rawget(_G, "FXPB_LANG") ~= "en" then   -- its own English row does the switch
        local fn = en:GetScript("OnClick")
        if type(fn) == "function" then
            pressing = true
            pcall(fn, en, "LeftButton", false)
            pressing = false
        end
    end
    if ns.Begin then ns.Begin() end
    Paint()
end

local function Other()
    if pressing or not ns.db then return end
    local was = ns.On()
    ns.db.choice = "other"
    if was and ns.End then ns.End() end
end

local function Add(menu, rows, en)
    local last, first = rows[#rows], rows[1]
    local _, _, _, x, y = last:GetPoint(1)
    local _, _, _, _, y1 = first:GetPoint(1)
    local _, _, _, _, y2 = rows[2]:GetPoint(1)
    local w, h = last:GetSize()
    if type(x) ~= "number" or type(y) ~= "number" or type(y1) ~= "number" or type(y2) ~= "number"
        or not (w and w > 0 and h and h > 0) then return end
    local step = y1 - y2
    if step <= 0 then return end
    local e = CreateFrame("Button", nil, menu)
    e:SetSize(w, h)
    e:SetPoint("TOPLEFT", menu, "TOPLEFT", x, y - step)
    e.hl = e:CreateTexture(nil, "BACKGROUND")
    e.hl:SetAllPoints(e)
    e.hl:SetColorTexture(1, 1, 1, 0.08)
    e.hl:Hide()
    local sw, sh = first.sel:GetSize()
    local _, _, _, sx = first.sel:GetPoint(1)
    e.sel = e:CreateTexture(nil, "BACKGROUND", nil, 1)      -- the gold frame, as its rows have it
    e.sel:SetColorTexture(1, 0.82, 0.2, 1)
    e.sel:SetSize(sw or 34, sh or 24)
    e.sel:SetPoint("LEFT", e, "LEFT", type(sx) == "number" and sx or 3, 0)
    e.sel:Hide()
    local fw, fh = first.flag:GetSize()
    local _, _, _, fx = first.flag:GetPoint(1)
    local holder = CreateFrame("Frame", nil, e)
    holder:SetSize(fw or 30, fh or 20)
    holder:SetPoint("LEFT", e, "LEFT", type(fx) == "number" and fx or 5, 0)
    e.flag = Flag(e, holder)
    e.label = e:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local _, _, _, nx = first.name:GetPoint(1)
    e.label:SetPoint("LEFT", e, "LEFT", type(nx) == "number" and nx or 46, 0)
    L.Name(e.label)
    e.rows = rows
    e:SetScript("OnEnter", function(self) self.hl:Show() end)
    e:SetScript("OnLeave", function(self) self.hl:Hide() end)
    e:SetScript("OnClick", Guard(function() Pick(menu, en) end))
    menu:SetHeight(menu:GetHeight() + step)
    done[menu] = e
    for _, r in ipairs(rows) do
        r:HookScript("PreClick", Guard(Other))
        r:HookScript("OnClick", Guard(Paint))
    end
    return e
end

-- Its options window now: its flag button and its menu (a sibling of the button), once each.
function L.Install()
    if not ns.db then return end
    local root = rawget(_G, "ForeverXPBarOptionsFrame")
    if type(root) ~= "table" then return end
    for _, kid in ipairs(U.Children(root)) do
        if IsButton(kid) and not buttons[kid] then
            buttons[kid] = Flag(kid, kid.flag, "OVERLAY")
            kid:HookScript("OnClick", Guard(Paint))
        end
        local rows, en = Menu(kid)
        if rows then Add(kid, rows, en) end
    end
    Paint()
end

-- Its window is made on the first open: learn of it by its name (one compare per new frame, lesson 35), then
-- each show (its own OnShow paints its rows first; a SetScript of OnShow later drops a hook: ours again).
-- A show hook's guard (lesson 19): not U.Safe, which stops running once the module is off for errors.
local function OnShow()
    local ok, err = pcall(L.Install)
    if ok then return end
    U.ReportError(err)
    U.Fault("fxpb", err)
end
local rehooking = false
local function Watch(root)
    if type(root) ~= "table" or type(root.HookScript) ~= "function" or watched[root] then return end
    watched[root] = true
    root:HookScript("OnShow", OnShow)
    if type(root.SetScript) == "function" then
        hooksecurefunc(root, "SetScript", function(self, kind)
            if kind ~= "OnShow" or rehooking then return end
            rehooking = true
            pcall(self.HookScript, self, "OnShow", OnShow)
            rehooking = false
        end)
    end
end
function L.Watch() Watch(rawget(_G, "ForeverXPBarOptionsFrame")) end

U.OnNewFrame(function(_, name)
    if name ~= "ForeverXPBarOptionsFrame" then return end
    Watch(rawget(_G, "ForeverXPBarOptionsFrame"))
end)

function L.Entry()                                   -- for the harness: our row, if it is there
    for _, e in pairs(done) do return e end
end
