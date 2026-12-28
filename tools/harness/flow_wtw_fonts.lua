-- flow_wtw_fonts.py: the font picked in the real WhatTheWhisper's settings, with our module on it. Every step returns
-- "" or what is wrong. No text of the addon here.
local H = HARNESS
local M = { cut = nil, wasCut = false }
H.wtwfonts = M

local FRIZ, ARIAL = "Fonts\\FRIZQT__.TTF", "Fonts\\ARIALN.TTF"
local MORPHEUS, SKURRI = "Fonts\\MORPHEUS.TTF", "Fonts\\SKURRI.TTF"

local runFile = H.runFile
function H.runFile(addon, path, code)
    local cut = M.cut
    if cut and addon == "UADD_WhatTheWhisper" and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, M.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
function M.setCut(file, old, new)
    M.cut = { file = file, old = old, new = new }
    H.boxQuiet = true                                        -- its boxes are wanted
end

local function Ukrainian(fs)
    if rawget(fs, "__type") ~= "FontString" or rawget(fs, "__parent") == UADD.BoxProbes then return false end
    local ok, t = pcall(H.Widget.GetText, fs)
    return ok and type(t) == "string" and t:find("[\208\209][\128-\191]") ~= nil
end
local function Boxed(fs) return not H.drawsCyr(fs) and not H.boxAddonFileCyr((H.Widget.GetFont(fs))) end

-- Its texts in Ukrainian now, and how many of them, shown or hidden, are boxes.
local function Count()
    local n, bad = 0, 0
    for _, w in ipairs(H.widgets()) do
        if Ukrainian(w) then
            n = n + 1
            if Boxed(w) then bad = bad + 1 end
        end
    end
    return n, bad
end

-- The files of its font objects: { [file] = how many }, and each one's size by name.
local function Files()
    local files, sizes = {}, {}
    for name, o in pairs(WhatTheWhisper.Theme.fonts) do
        local p, s = o:GetFont()
        files[p] = (files[p] or 0) + 1
        sizes[name] = s
    end
    return files, sizes
end

local bad
local function Want(ok, what) if not ok then bad[#bad + 1] = what end return ok end
-- All its objects have one file: `file`, or ours (nil).
local function All(file, what)
    local files = Files()
    for p, n in pairs(files) do
        local ok = file and p == file or not file and UADD.IsCyrFont(p)
        Want(ok and n == 12, what .. ": " .. n .. " objects on " .. p:match("[^\\]+$"))
    end
end
local function NoBoxes(what, least)
    local n, boxes = Count()
    Want(boxes == 0, what .. ": " .. boxes .. " of " .. n .. " texts are boxes")
    Want(n >= (least or 30), what .. ": only " .. n .. " Ukrainian texts, the check would prove nothing")
end
local function Pick(font) WhatTheWhisper.Options.Set("appearance.font", font) end
local function Uadd(cmd) H.call("uadd " .. cmd, SlashCmdList.UADD, cmd) end
local function Hold(down)                                    -- the original-text key (Shift)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    for _ = 1, 8 do H.step(0.05) end
end

function M.open()
    WhatTheWhisper.UI.Show()
    WhatTheWhisper.SettingsUI.Show()
    WhatTheWhisper.SettingsUI.SelectCategory("appearance")
end

local S = {}
M.steps = S

-- A click on a font with none of our letters: no box in the same call, hidden texts too, ours at its size.
function S.pick()
    for _, f in ipairs({ FRIZ, MORPHEUS, SKURRI }) do
        Pick(f)
        NoBoxes(f:match("[^\\]+$"))
        All(nil, f:match("[^\\]+$"))
    end
    local _, was = Files()
    WhatTheWhisper.Options.Set("appearance.fontScale", 3)
    NoBoxes("its size changed")
    for name, s in pairs(select(2, Files())) do
        Want(s == math.min(28, was[name] + 3), name .. " is " .. tostring(s) .. ", it was " .. tostring(was[name]))
    end
end

-- Its fonts with our letters stay as they are.
function S.own()
    for p in pairs(Files()) do Want(p:find("Manrope", 1, true), "its own font: " .. p) end
    Pick(ARIAL)
    All(ARIAL, "Arial Narrow")
    NoBoxes("Arial Narrow")
end

-- Friz picked in an earlier session (flow_wtw_fonts.py starts the game with it saved): the first look at its window.
function S.login()
    Want(WhatTheWhisper.Options.Get("appearance.font") == FRIZ, "the setup: Friz is not the saved font")
    All(nil, "after the login")
    NoBoxes("its window opened")
end

-- The hold key keeps our font (lesson 32), also for a font picked while it is held.
function S.hold()
    Pick(FRIZ)
    local n = Count()
    Hold(true)
    Want(Count() < n / 2, "the setup: its English does not show while held")
    All(nil, "held")
    Pick(MORPHEUS)
    All(nil, "picked while held")
    Hold(false)
    NoBoxes("released")
end

-- A fight: a pick is safe at once; an off waits for its end with the words, and so does the font.
function S.fight()
    H.combat = true
    Pick(FRIZ)
    NoBoxes("picked in a fight")
    Uadd("wtw off")
    Pick(SKURRI)
    NoBoxes("off and a pick in a fight")
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    for _ = 1, 40 do H.step(0.05) end                        -- the wait looks once a second (U.AfterCombat)
    All(SKURRI, "off, after the fight")
    Uadd("wtw on")
end

-- Off: its own file, the one picked last; a pick while off stays its own; on: ours again.
function S.off()
    Pick(FRIZ)
    Uadd("wtw off")
    All(FRIZ, "off")
    Pick(MORPHEUS)
    All(MORPHEUS, "picked while off")
    Uadd("wtw on")
    All(nil, "on again")
    NoBoxes("on again")
    -- its theme is not built again (an error of its own): our file goes on and off all the same
    local T = WhatTheWhisper.Theme
    local refresh = T.Refresh
    T.Refresh = function() end
    Uadd("wtw off")
    All(MORPHEUS, "off, its theme not built again")
    Uadd("wtw on")
    All(nil, "on, its theme not built again")
    T.Refresh = refresh
    Pick(ARIAL)
    T.Refresh = function() end
    Uadd("wtw off")
    All(ARIAL, "off after a font with our letters")
    T.Refresh = refresh
    Uadd("wtw on")
end

-- German picked in its list: its own file; ours when «Українська» is picked again.
function S.german()
    Pick(FRIZ)
    WhatTheWhisper.Options.Set("appearance.locale", "deDE")
    All(FRIZ, "German")
    Pick(MORPHEUS)
    All(MORPHEUS, "a font picked in German")
    WhatTheWhisper.Options.Set("appearance.locale", "ukUA")
    All(nil, "Ukrainian again")
    NoBoxes("Ukrainian again")
end

-- Off: no text a player can see is Ukrainian, on any settings page and with its list's picking bar out (what stays
-- are hidden pooled rows, written again before they show).
function S.left()
    Uadd("wtw off")
    local function Look(where)
        H.pump(3)
        for _, w in ipairs(H.widgets()) do
            if Ukrainian(w) and w:IsVisible() then Want(false, where .. ": a shown text is Ukrainian") return end
        end
    end
    for id in M.pages:gmatch("%a+") do
        WhatTheWhisper.SettingsUI.SelectCategory(id)
        Look("page " .. id)
    end
    local list
    for _, w in ipairs(H.widgets()) do if rawget(w, "selectBar") then list = w end end
    if not Want(list, "the setup: no conversation list") then return end
    list:StartSelecting()
    Want(list.selectBar:IsShown(), "the setup: the picking bar is not out")
    Look("the picking bar")
end

function M.run(name)
    bad = {}
    local ok, err = pcall(S[name])
    if not ok then bad[#bad + 1] = "threw: " .. tostring(err) end
    return table.concat(bad, "; ")
end
