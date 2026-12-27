-- Steps on on/off, the hold key, "English only", a fight, the GUI font, the search and errors, on the real
-- BetterBlizzFrames (flow_bbf_real.py). A snapshot is every text of its pages and windows with its font, colour, width and
-- place; the English to compare with comes from a second game where the module was off from the start (M.base).
local H, M = HARNESS, HARNESS.bbfr
local R, Res = M.R, M.Res

local function All()                              -- the module's roots, and each frame a widget opens, on or off
    local list, had = {}, {}
    local function Go(f, d)
        if d > 40 or type(f) ~= "table" or had[f] then return end
        if f == rawget(_G, "BBFSearchFrame") then return end       -- its rows are what was last searched (step search)
        had[f] = true
        list[#list + 1] = f
        for _, k in ipairs(M.U.Children(f)) do Go(k, d + 1) end
        for p in pairs(type(rawget(f, "bbfPopups")) == "table" and f.bbfPopups or {}) do Go(p, 1) end
    end
    for _, r in ipairs(M.ns.Screen.Roots()) do Go(r, 0) end
    return list
end
M.all = All

local function Num(v) return type(v) == "number" and ("%.1f"):format(v) or tostring(v) end
local function Place(w)
    local out = {}
    for i = 1, w.GetNumPoints and w:GetNumPoints() or 1 do
        local p, _, rp, x, y = w:GetPoint(i)
        out[i] = tostring(p) .. tostring(rp) .. Num(x) .. "," .. Num(y)
    end
    return table.concat(out, ";")
end
local function Obj(o) return o and o.GetName and o:GetName() or "-" end
-- one line for each text, checkbox, button and dropdown
function M.snap()
    local out = {}
    for _, f in ipairs(All()) do
        for _, r in ipairs(M.U.Regions(f)) do
            if r.GetObjectType and r:GetObjectType() == "FontString" and (r:GetText() or "") ~= "" then
                local p, s, fl = r:GetFont()
                local a, b, c = r:GetTextColor()
                out[#out + 1] = table.concat({ r:GetText(), tostring(p), Num(s), tostring(fl or ""), Num(a), Num(b), Num(c),
                    Num(rawget(r, "__w")), Place(r) }, "\1")
            end
        end
        local kind = f:GetObjectType()
        if kind == "CheckButton" or kind == "Button" or kind == "DropdownButton" then
            local terms = rawget(f, "searchExtraTerms")
            out[#out + 1] = table.concat({ "<" .. kind .. ">", Num(f:GetWidth()), Place(f), Obj(f:GetNormalFontObject()),
                Obj(f:GetHighlightFontObject()), Obj(f:GetDisabledFontObject()),
                terms and table.concat(terms, ",") or "-" }, "\1")
        elseif kind == "Slider" then
            out[#out + 1] = table.concat({ "<Slider>", Place(f), tostring(rawget(f, "tooltipCVarName")) }, "\1")
        end
    end
    return out
end
function M.setBase(list) M.base = {} for _, s in ipairs(list) do M.base[s] = (M.base[s] or 0) + 1 end end

local function Same(out, name)                    -- the snapshot now against the module-off game
    local left, extra = {}, {}
    for k, v in pairs(M.base) do left[k] = v end
    for _, s in ipairs(M.snap()) do
        if (left[s] or 0) > 0 then left[s] = left[s] - 1 else extra[#extra + 1] = s end
    end
    local lost = {}
    for s, v in pairs(left) do for _ = 1, v do lost[#lost + 1] = s end end
    table.sort(extra) table.sort(lost)
    local function Show(l) local t = {} for i = 1, math.min(#l, 5) do t[i] = l[i]:gsub("\1", "|") end return M.list(t, 5) end
    return Res(out, name, #extra == 0 and #lost == 0, #extra .. " differ: " .. Show(extra) .. " || wanted " .. Show(lost))
end
M.same = Same
local function Ours() local n = M.count(M.all()) return n.uk end

R.hold = function()
    local out, was = {}, Ours()
    M.key(true)
    M.wait(1)
    local held = Ours()
    local base, bad = {}, {}
    for s, v in pairs(M.base) do local t = s:match("^[^\1]*") base[t] = (base[t] or 0) + v end
    for _, s in ipairs(M.snap()) do
        local t = s:match("^[^\1]*")
        if (base[t] or 0) > 0 then base[t] = base[t] - 1 else bad[#bad + 1] = t end
    end
    M.key(false)
    M.wait(1)
    Res(out, "held: exact English everywhere", held == 0 and #bad == 0, held .. " still ours; other: " .. M.list(bad))
    Res(out, "released: ours again, all of it", Ours() == was, Ours() .. " of " .. was)
    return out
end

R.off = function()
    local out, was = {}, Ours()
    M.uadd("off") M.wait(1)
    Same(out, "off: each text, font, colour, width, place and search word as if we were never there")
    Res(out, "off: no search word of ours is left", M.ns.Search.Left() == 0, M.ns.Search.Left())
    M.uadd("on") M.wait(3)
    Res(out, "on: ours again, all of it", Ours() == was, Ours() .. " of " .. was)
    local t, one = os.clock(), nil
    for i = 1, 100 do
        SlashCmdList.UADD("bbf off") H.step(0.05)
        SlashCmdList.UADD("bbf on") H.step(0.05)
        if i == 10 then one = (os.clock() - t) / 10 end
    end
    local all = (os.clock() - t) / 100
    M.wait(3)
    Res(out, "100 times off and on: ours, nothing grows", Ours() == was and all < one * 1.6 + 0.01,
        ("%d of %d; %.0f ms a round at 10, %.0f at 100"):format(Ours(), was, one * 1000, all * 1000))
    M.uadd("off") M.wait(1)
    Same(out, "off after 100 rounds: the same English")
    M.uadd("on") M.wait(3)
    return out
end

R.english = function()                            -- its own "English only" setting, then the popup that asks for a reload
    local out, was = {}, Ours()
    BetterBlizzFramesDB.forceEnglishGUI = true
    BBF.ShowPopup("BBF_CONFIRM_RELOAD")
    M.wait(2)
    local p = BBF.BBG.IsPopupShown("BBF_CONFIRM_RELOAD")
    Res(out, "English only: its reload popup is English too", p and M.kind(p.Text:GetText()) == "en", p and p.Text:GetText())
    if p then p:Hide() end
    BetterBlizzFramesDB.forceEnglishGUI = false
    Same(out, "English only: nothing of ours is left")
    Res(out, "English only: no search word of ours", M.ns.Search.Left() == 0, M.ns.Search.Left())
    M.ns.Language() M.wait(3)
    Res(out, "English only off: ours again", Ours() == was, Ours() .. " of " .. was)
    return out
end

R.combat = function()
    local out, was = {}, Ours()
    M.uadd("off") M.wait(1)
    H.combat = true
    H.fire("PLAYER_REGEN_DISABLED")
    M.uadd("on") M.wait(3)
    Same(out, "turned on in a fight: nothing is touched")
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(3)
    Res(out, "the fight ends: ours", Ours() == was, Ours() .. " of " .. was)
    return out
end

-- No text of ours outside its own pages, popups, menus and the few texts Hud.lua names; no protected frame walked.
R.stray = function()
    local out, mine, bad, safe = {}, {}, {}, {}
    for _, f in ipairs(All()) do mine[f] = true if f.IsProtected and f:IsProtected() then safe[#safe + 1] = tostring(f:GetName()) end end
    local hud = { [BBF.kickPopupFrame or 0] = true, [GameTooltip] = true, [SettingsPanel.SearchBox] = true,
        [EditModeManagerFrame] = true, [BBFSearchFrame or 0] = true }          -- the slider it adds to the game's edit mode
    for _, w in ipairs(H.widgets()) do
        if w:GetObjectType() == "FontString" and M.Cyr(w:GetText()) then
            local p, ok, up = w:GetParent(), false, ""
            for _ = 1, 40 do
                up = up .. " < " .. tostring(type(p) == "table" and (p:GetName() or p:GetObjectType()))
                if type(p) ~= "table" then ok = true break end     -- hangs on nothing: not on the screen
                if p == UIParent then break end
                if mine[p] or hud[p] or rawget(p, "owner") == BBF.BBG or rawget(p, "fill") then ok = true break end
                p = p:GetParent()
            end
            if not ok then bad[#bad + 1] = w:GetText():sub(1, 30) .. up end
        end
    end
    Res(out, "no text of ours stands outside its own windows", #bad == 0, M.list(bad, 12))
    Res(out, "no protected frame is among them", #safe == 0, M.list(safe))
    return out
end

R.guifont = function()                            -- its GUI font setting: on with a font of its own, a bigger size, off
    local out, was = {}, Ours()
    local LSM = LibStub("LibSharedMedia-3.0")
    local oldFont, oldSize = BetterBlizzFramesDB.guiFont, BetterBlizzFramesDB.guiFontSize
    for _, name in ipairs(LSM:List("font")) do
        if tostring(LSM:Fetch("font", name)):find("Expressway") then BetterBlizzFramesDB.guiFont = name end
    end
    BetterBlizzFramesDB.guiFontEnabled, BetterBlizzFramesDB.guiFontSize = true, 14
    BBF.ApplyGuiFont() M.wait(2)
    Res(out, "GUI font on: ours still", Ours() == was, Ours() .. " of " .. was .. " in " .. tostring(BetterBlizzFramesDB.guiFont))
    BetterBlizzFramesDB.guiFontEnabled = false
    BBF.ApplyGuiFont() M.wait(2)
    Res(out, "GUI font off: ours still", Ours() == was, Ours() .. " of " .. was)
    M.uadd("off") M.wait(1)
    Same(out, "GUI font used, then off: the English in its own fonts")
    -- once used, the addon sets each font again at every opening of a page: the one it first met, often ours
    BBF.ApplyGuiFont() M.wait(1)
    Same(out, "a page opened while off: no font of ours on its English")
    M.uadd("on") M.wait(3)
    BBF.ApplyGuiFont() M.wait(1)
    BBF.ApplyGuiFont() M.wait(1)
    M.uadd("off") M.wait(1)
    Same(out, "pages opened while on, then off: no font of ours is left")
    M.uadd("on") M.wait(3)
    M.key(true) M.wait(1)
    for _, v in ipairs({ true, false }) do BetterBlizzFramesDB.guiFontEnabled = v BBF.ApplyGuiFont() M.wait(1) end
    M.key(false) M.wait(1)
    Res(out, "GUI font on and off while held: ours again after it", Ours() == was, Ours() .. " of " .. was)
    M.uadd("off") M.wait(1)
    Same(out, "GUI font on and off while held, then off: no font of ours is left")
    BetterBlizzFramesDB.guiFont, BetterBlizzFramesDB.guiFontSize = oldFont, oldSize
    M.uadd("on") M.wait(3)
    return out
end

local function Copy(t, d)
    if type(t) ~= "table" or d > 8 then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = Copy(v, d + 1) end
    return out
end
local function Differs(a, b, path, out, d)
    if type(a) ~= "table" or type(b) ~= "table" or d > 8 then if a ~= b then out[#out + 1] = path end return out end
    for k, v in pairs(a) do Differs(v, b[k], path .. "." .. tostring(k), out, d + 1) end
    for k in pairs(b) do if a[k] == nil then out[#out + 1] = path .. "." .. tostring(k) .. " new" end end
    return out
end
-- UADD_BetterBlizzFrames/SelfTest.lua under /uadd audit bbf: every page and window it can open, nothing left behind.
R.audit = function()
    local out, U = {}, M.U
    local recipe = U.SelfTestRecipes and U.SelfTestRecipes().bbf
    if not recipe then return Res(out, "there is a self-test recipe", false) end
    SettingsPanel:Hide()
    for _, name in ipairs(M.ns.Screen.WINDOWS) do local f = rawget(_G, name) if f then f:Hide() end end
    local db, pages = Copy(BetterBlizzFramesDB, 0), #recipe.pages({})
    SlashCmdList.UADD("audit bbf")
    H.pump(30000, function() return not U.SelfTestBusy() end, 0.05)
    M.wait(1)
    local rec = U.SelfTestLast() or {}
    local m = rec.modules and (rec.modules.bbf or rec.modules[1]) or {}
    Res(out, "the run ends and opens every page and window", not U.SelfTestBusy() and not m.err and (m.pages or 0) == pages
        and pages > 14 and pages <= 20, ("%s of %d; %s"):format(tostring(m.pages), pages, tostring(m.err)))
    local diff = Differs(db, BetterBlizzFramesDB, "DB", {}, 0)
    Res(out, "its saved data is as it was", #diff == 0, M.list(diff))
    local left = {}
    for _, name in ipairs(M.ns.Screen.WINDOWS) do local f = rawget(_G, name) if f and f:IsShown() then left[#left + 1] = name end end
    Res(out, "what it opened is closed again", #left == 0 and not SettingsPanel:IsShown(), M.list(left))
    return out
end

-- Odd values where the addon or the game may give them (lesson 21): nothing throws, nothing is half ours.
R.odd = function()
    local out, W, bad, mix = {}, M.ns.Words, {}, {}
    local en = W.Value("Force_English_GUI")
    local secret = H.Secret and H.Secret("wobbly") or nil
    local odd = { false, 0, -1, 1 / 0, "", " ", "\n\n\n", "|", "|c", "|cff", "%", "%s", "%d%s", "\0", "\208", "\255\254", ("x"):rep(5000),
        ("|r"):rep(300), en .. "|", en .. "\n" .. en, "|cffff0000" .. en, ("("):rep(50) .. en, ": " .. en .. " - ", {}, function() end }
    if secret then odd[#odd + 1] = secret end
    local before = #H.errors
    local calls = { Translate = W.Translate, Message = W.Message, Maybe = W.Maybe, Line = M.ns.Chat.Line, English = function(x)
        if type(x) == "string" then return M.ns.Turn.English(x) end end }
    for name, fn in pairs(calls) do
        for i = 1, #odd do
            local ok, got = pcall(fn, odd[i])
            if not ok then bad[#bad + 1] = name .. " " .. i .. ": " .. tostring(got) end
            if ok and type(got) == "string" and M.kind(got) == "mix" then mix[#mix + 1] = got end
        end
        local ok, got = pcall(fn, nil)
        if not ok then bad[#bad + 1] = name .. " nil: " .. tostring(got) end
    end
    local texts = {}
    for i, r in ipairs(M.ns.Screen.Roots()) do if i < 12 then for _, fs in ipairs(M.U.Regions(r)) do if fs.SetText then texts[#texts + 1] = fs end end end end
    local own = {}                                 -- the addon puts its English back, never our words
    M.key(true) M.wait(1)
    for i, fs in ipairs(texts) do own[i] = fs:GetText() end
    M.key(false) M.wait(1)
    for i, fs in ipairs(texts) do
        local was, v = own[i], odd[(i - 1) % #odd + 1]
        if type(v) == "string" or type(v) == "number" then fs:SetText(v) H.step(0.02) fs:SetText(was) end
    end
    M.ns.Screen.Later() M.wait(1)
    for _, x in ipairs({ { "category", false }, { "category", {} }, { "L", false }, { "ICON_NAME", 5 }, { "popupBuilders", 1 } }) do
        local was = BBF[x[1]]                    -- its own table is not as we know it
        BBF[x[1]] = x[2]
        W.Forget() M.ns.Screen.Later() M.wait(0.5)
        pcall(M.ns.Chat.Line, "x") pcall(W.Translate, "Wobbly: gizmo")
        BBF[x[1]] = was
    end
    W.Forget() M.ns.Screen.Later() M.wait(2)
    Res(out, "odd values: no call throws", #bad == 0, M.list(bad))
    Res(out, "odd values: nothing half ours", #mix == 0, M.list(mix))
    Res(out, "odd values: no error in the game, the module is still on", #H.errors == before and M.ns.On(), #H.errors - before)
    local n, _, half = M.count()
    Res(out, "odd values: its pages are ours after them", n.uk > 900 and #half == 0, n.uk .. " ours; half: " .. M.list(half))
    return out
end

-- Five errors inside our code: the module turns itself off and the English is back.
R.errors = function()
    local out, mt = {}, getmetatable(M.ns.BBF)
    local real = M.ns.Turn.Look
    M.ns.Turn.Look = function() error("bbf: planted error") end
    M.ns.Words.Forget()
    for i = 1, 6 do pcall(M.ns.Words.Translate, "Plonk wibble " .. i) end
    M.ns.Turn.Look = real
    setmetatable(M.ns.BBF, mt)
    M.wait(1)
    Res(out, "5 errors turn the module off", not M.ns.On(), tostring(M.ns.On()))
    return Same(out, "and its English is back")
end
