-- Steps 7-12 for flow_ltg.py (see flow_ltg.lua): another language, a button's states, the fonts of a tooltip and a
-- Settings line, what stays English, the audit. Then M.english, for the games where the module stays out.
local H, G = HARNESS, HARNESS.ltw
local M = H.ltg
local R, List = M.R, M.List

R[7] = function()                                    -- another language of its list, back, and one that is gone
    local out, Res = List()
    local LT = M.LT
    M.save("npc", "Zorpnak", 448)
    M.open(true)
    LT.PickLanguage("deDE")
    M.wait(0.1)
    Res("German picked: its words, its own fonts", LT.language == "deDE" and not M.wrong("en", nil, "own"), M.wrong("en", nil, "own"))
    Res("German: the NPC's name is the game's", M.Row(1):GetText() == "Zorpnak", M.Row(1):GetText())
    Res("Status says so", M.ns.Status():find("іншу мову", 1, true), M.ns.Status())
    M.key(true) M.key(false) M.uadd("off") M.uadd("on")
    Res("held, off and on: still German", LT.language == "deDE" and not M.wrong("en", nil, "own"), M.wrong("en", nil, "own"))
    LT.PickLanguage("ukUA")
    M.wait(0.1)
    Res("«Українська» picked: ours", not M.wrong("uk"), M.wrong("uk"))
    M.key(true)
    LT.PickLanguage("deDE")
    M.key(false)
    Res("German picked while the key is held: its own fonts", LT.language == "deDE" and not M.wrong("en", nil, "own"),
        M.wrong("en", nil, "own"))
    LT.PickLanguage("xxXX")                          -- brought by an addon that is gone: ours is shown
    M.wait(0.1)
    Res("a saved language that is gone: ours", LT.language == "ukUA" and not M.wrong("uk"), M.wrong("uk"))
    M.key(true) M.key(false)
    Res("and after the key: ours, in our font", not M.wrong("uk"), M.wrong("uk"))
    Res("Status then", M.ns.Status():find("українською", 1, true), M.ns.Status())
    LT.PickLanguage(nil)
    Res("nothing is saved but the player's pick", LastTargetDB.language == nil, LastTargetDB.language)
    return out
end

R[8] = function()                                    -- a button under the mouse and switched off (lesson 46)
    local out, Res = List()
    local LT = M.LT
    M.open(true)
    local buttons = {}
    for _, b in ipairs({ LT.window:GetChildren() }) do
        if b.__type == "Button" and b:GetText() and #b:GetText() > 1 then buttons[#buttons + 1] = b end
    end
    local function Look(ours)
        for _, b in ipairs(buttons) do
            local fs = b:GetFontString()
            for _, state in ipairs({ "normal", "hover", "disabled", "normal again" }) do
                if state == "hover" then H.hover(b) elseif state == "disabled" then H.unhover(b) b:Disable()
                elseif state == "normal again" then b:Enable() end
                M.wait(0.05)
                local o = fs:GetFontObject()
                local file = type(o) == "table" and o:GetFont()
                if M.U.IsCyrFont(M.path(fs)) ~= ours or (M.U.IsCyrFont(file) and true or false) ~= ours or M.cyr(fs:GetText()) ~= ours then
                    return state .. ": " .. tostring(fs:GetText()) .. " " .. tostring(file)
                end
            end
        end
    end
    Res("two buttons, each state in our font", #buttons == 2 and not Look(true), Look(true) or #buttons)
    M.key(true) M.key(false)
    Res("the same after the hold key", not Look(true), Look(true))
    M.uadd("off")
    Res("off: English, each state in its own font", not Look(false), Look(false))
    M.uadd("on")
    Res("and on again", not Look(true), Look(true))
    GameTooltip:Hide()
    return out
end

local CUA, LATIN = "Interface\\AddOns\\ClassicUA\\assets\\FRIZQT_UA.ttf", "Fonts\\skurri.ttf"
local CHAT = "Interface\\AddOns\\FlowLtg\\Latin.ttf"  -- made up: a player's own Latin font
R[9] = function()                                    -- the fonts of the game's own lines
    local out, Res = List()
    local LT = M.LT
    M.save("npc", "Zorpnak", 448)
    local _, row = M.Row(1)
    local free = { Zorpnak = true }
    local function Both(want)
        H.hover(row)
        M.wait(0.1)
        local bad = M.tipWrong(want, free)
        H.unhover(row)
        return bad
    end
    Res("the game's own fonts: ours", not Both("uk"), Both("uk"))
    local size = { GameFontNormal:GetFont() }
    local family = rawget(GameFontNormal, "__cyrMember")
    local tipFonts = { Tooltip_Med:GetFont(), GameTooltipHeader:GetFont() }
    local function Put(file)
        rawset(GameFontNormal, "__cyrMember", nil)
        GameFontNormal:SetFont(file, 12, "")
        Tooltip_Med:SetFont(file, 12, "")
        GameTooltipHeader:SetFont(file, 14, "")
    end
    Put(CUA)
    Res("ClassicUA's font on them: ours", not Both("uk"), Both("uk"))
    Res("ClassicUA's font is still there", G.line(1):GetFont() == CUA, G.line(1):GetFont())
    Put(LATIN)
    Res("a font with no Cyrillic on them: English", not Both("en"), Both("en"))
    Res("and that font is still there", G.line(1):GetFont() == LATIN, G.line(1):GetFont())
    Put(tipFonts[1])
    rawset(GameFontNormal, "__cyrMember", family)
    GameFontNormal:SetFont(size[1], size[2], size[3])
    local chat = DEFAULT_CHAT_FRAME
    local was = { chat:GetFont() }
    H.fontFiles[CHAT:lower()] = true
    UADD.GLYPH_HAVE[CHAT:lower()] = { full = true, lack = {}, 32, 126 }
    chat:SetFont(CHAT, 12, "")
    local line = M.said(function() LT.Print("noRoom") end)
    chat:SetFont(was[1] or "Fonts\\ARIALN.TTF", was[2] or 14, was[3] or "")
    Res("a chat window with no Cyrillic: an English line", line ~= "" and not M.cyr(line), line)
    return out
end

R[10] = function()                                   -- odd things handed over
    local out, Res = List()
    local ns = M.ns
    local before = M.errorCount()
    Res("a button with no label: English, no error", ns.Options.font({}, "window") == false
        and ns.Options.font(nil, "window") == false and M.errorCount() == before, M.errorCount() - before)
    return out
end

R[11] = function()                                   -- what Last Target saves and compares never gets our words
    local out, Res = List()
    local bad
    local function Look(t, path)
        for k, v in pairs(t) do
            if type(v) == "table" then Look(v, path .. "." .. tostring(k)) elseif M.cyr(v) or M.cyr(k) then bad = path .. "." .. tostring(k) end
        end
    end
    Look(LastTargetDB, "LastTargetDB")
    Look(M.lists(), "its lists")
    Look(G.macros, "macros")
    Res("no Ukrainian in its saved data or macros", not bad, bad)
    M.open(true)
    M.save("npc", "Plonkus", 449)
    local field
    for _, f in ipairs({ M.LT.window:GetChildren() }) do if f.__type == "EditBox" then field = f end end
    field:SetText("")
    M.LT.WindowTargetChanged("Plonkus")
    Res("the name field has the game's name", field:GetText() == "Plonkus", field:GetText())
    Res("a name as typed is refused in Ukrainian and taken in English", M.LT.TypedName("Гризлик") == nil
        and M.LT.TypedName("Zorpnak") == "Zorpnak", "")
    local name, row = M.Row(1)
    H.hover(row)
    M.wait(0.1)
    local tip = table.concat(G.tip(), " / ")
    Res("a row's tooltip offers the copy in Ukrainian", tip:find(M.ns.TEXTS.copyTip, 1, true), tip)
    row:Click("RightButton")                         -- a small box to copy the name from
    M.wait(0.1)
    local box = M.LT.copyBox
    local label = M.shown(box)[1]
    Res("the copy box: its label is ours, in our font", box:IsShown() and label[2] == M.ns.TEXTS.copyHow
        and UADD.IsCyrFont(M.path(label[1])), label[2])
    Res("the copy box holds the game's name, the row ours", box.field:GetText() == "Plonkus" and M.cyr(name:GetText())
        and not M.touched(box.field), box.field:GetText())
    box:Hide()
    H.unhover(row)
    local gear, opened                               -- the gear: the window's button that opens the options
    for _, b in ipairs({ M.LT.window:GetChildren() }) do
        local icon = rawget(b, "icon")
        if icon and tostring(icon:GetTexture()):find("UI-OptionsButton", 1, true) then gear = b end
    end
    Res("the window has its gear", gear, "")
    if not gear then return out end
    H.hover(gear)
    M.wait(0.1)
    Res("the gear's tooltip is ours", G.tip()[1] == M.ns.TEXTS.options, G.tip()[1])
    H.unhover(gear)
    local open = Settings.OpenToCategory
    Settings.OpenToCategory = function(id) opened = id return true end
    G.fight(true)
    gear:Click()
    local said
    for _, t in ipairs(M.shown(M.LT.window)) do said = said or t[2] == M.ns.TEXTS.optionsLater and t[1] end
    Res("the gear in a fight: our line in our font, nothing opens", said and UADD.IsCyrFont(M.path(said))
        and not opened and M.LT.window:IsShown(), opened)
    G.fight(false)
    gear:Click()
    Settings.OpenToCategory = open
    Res("the gear after it: the options open", opened and not M.LT.window:IsShown(), opened)
    return out
end

local function Copy(t) local o = {} for k, v in pairs(t) do o[k] = type(v) == "table" and Copy(v) or v end return o end
local function Same(a, b)
    for k, v in pairs(a) do if type(v) == "table" and type(b[k]) == "table" then if not Same(v, b[k]) then return false end
        elseif b[k] ~= v then return false, k end end
    for k in pairs(b) do if a[k] == nil then return false, k end end
    return true
end
R[12] = function()                                   -- /uadd audit: the module's SelfTest.lua recipe
    local out, Res = List()
    for _, tab in ipairs({ "seen", "none" }) do      -- "none": a player who never clicked a tab
        M.open(false)
        LastTargetDB.tab, LastTargetDB.learned, LastTargetDB.opened = tab == "seen" and tab or nil, true, nil
        local was = Copy(LastTargetDB)
        H.reloadRequested = nil
        SlashCmdList.UADD("audit ltg shots")
        H.pump(6000, function() return not UADD.SelfTestBusy() end, 0.05)
        local rec = UADD.SelfTestLast()
        local m = rec and rec.modules and rec.modules.ltg
        tab = "saved tab " .. tab .. ": "
        Res(tab .. "the audit ran to its end", rec and rec.done and not rec.err, rec and rec.err)
        Res(tab .. "no error, not skipped", m and not m.err and not m.skip, m and (tostring(m.err) .. " " .. tostring(m.skip)))
        Res(tab .. "three pages", m and m.pages == 3, m and m.pages)
        Res(tab .. "the window is closed again", not M.LT.window:IsShown(), "")
        local same, key = Same(was, LastTargetDB)
        Res(tab .. "its saved data is as before", same, key)
    end
    return out
end

function M.english(what)                             -- a game where the module must stay out: all English
    local out, Res = List()
    M.wait(5)
    G.target("npc", "Zorpnak", 448)
    M.LT.Report(M.LT.SaveTarget())
    M.open(true)
    M.guide(true)
    Res(what .. ": all as it was, its own fonts", not M.wrong("en", nil, "own"), M.wrong("en", nil, "own"))
    M.key(true) M.key(false)
    Res(what .. ": the same after the hold key", not M.wrong("en", nil, "own"), M.wrong("en", nil, "own"))
    return out
end

function M.line(key, inner, value)                   -- for halves_ltg.py: one line as Last Target builds it
    local LT = M.LT
    if inner then return LT.L[key]:format(LT.L[inner]) end
    return LT.L[key]:format(value)
end
