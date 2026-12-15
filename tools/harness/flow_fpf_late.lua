-- Steps 7-10, the box cases and the real texts of flow_fpf.py (after flow_fpf.lua, which holds the helpers in M.h).
local H = HARNESS
local M, R = H.fpf, H.fpf.R
local h = M.h
local Res, Key, Uadd, Cyr, Plain, CyrFont, DB = h.Res, h.Key, h.Uadd, h.Cyr, h.Plain, h.CyrFont, h.DB
local Seen, Shown, Latin, Audit, Show, Has, Page, Clear = h.Seen, h.Shown, h.Latin, h.Audit, h.Show, h.Has, h.Page, h.Clear
local Popup, Chat, TYPED, ORG, TB = h.Popup, h.Chat, h.TYPED, h.ORG, h.TB
local U, ns, S, EN
local function Init() h.Init() U, ns, S, EN = h.U, h.ns, h.S, h.EN end

-- 7  the hold key, off, on
R[7] = function()
    Init()
    local out = {}
    Page(EN.pages[1])
    local function title() return Has(Seen({ "FlightPathFitnessMainFrame" }), EN.title) end
    local ours = Shown(Seen({ "FlightPathFitnessMainFrame" }))
    local _, _, n0 = Audit(ours)
    Res(out, "on: the main window is ours", n0 > 0 and not title(), n0 .. " ours")
    local fontsOn = {}
    for _, x in ipairs(ours) do if Cyr(x[2]) then fontsOn[x[1]] = true end end
    M.key(true)
    local held = Shown(Seen({ "FlightPathFitnessMainFrame" }))
    local cyr = 0
    for _, x in ipairs(held) do if Cyr(x[2]) then cyr = cyr + 1 end end
    Res(out, "held: English back", title() ~= nil and cyr == 0, cyr .. " Cyrillic texts left")
    local kept = true
    for o in pairs(fontsOn) do if not CyrFont(o) then kept = false end end
    Res(out, "held: our font kept on the English (owner, 2026-11-27)", kept, "")
    M.key(false)
    Res(out, "released: ours again", title() == nil and n0 == select(3, Audit(Shown(Seen({ "FlightPathFitnessMainFrame" })))), "")
    Uadd("off")
    local off = Shown(Seen({ "FlightPathFitnessMainFrame" }))
    cyr = 0
    local oursFont = {}
    for _, x in ipairs(off) do
        if Cyr(x[2]) then cyr = cyr + 1 end
        if CyrFont(x[1]) and not Cyr(x[2]) then oursFont[#oursFont + 1] = Plain(x[2]):sub(1, 30) end
    end
    Res(out, "off: English back", title() ~= nil and cyr == 0, cyr .. " Cyrillic texts left")
    Res(out, "off: the addon's own fonts back", #oursFont == 0, Show(oursFont))
    local c0 = #H.chat
    SlashCmdList.FLIGHTPATHFITNESS("difficulty beginner")
    local l = Chat(c0)
    Res(out, "off: a chat line stays English", #l > 0 and not Cyr(l[1]), Plain(l[1]))
    Page(EN.lib)
    Page(EN.pages[1])
    Res(out, "off: a page drawn again stays English", Has(Seen({ "FlightPathFitnessMainFrame" }), EN.title) ~= nil, "")
    Uadd("on")
    M.wait(0.4)
    Res(out, "on: ours again", n0 == select(3, Audit(Shown(Seen({ "FlightPathFitnessMainFrame" })))) and title() == nil, "")
    return out
end

-- 8  GetStringHeight right after SetText sees the Ukrainian length: the popup's scroll child is sized from what is drawn
R[8] = function()
    Init()
    local out = {}
    Clear()
    M.fly(ORG, TB, nil, true)
    local p = Popup()
    if not p then return Res(out, "the popup exists", false, "") end
    local y, n = -4, 0
    for _, x in ipairs(Shown(Seen({ "FlightPathFitnessWorkoutPopup" }))) do
        local fs = x[1]
        if fs:GetParent() == p.child and fs:GetObjectType() == "FontString" then
            local w = fs:GetWidth()
            if w == 330 then y = y - 22
            elseif w == 320 then
                n = n + 1
                -- the addon: description (28 least), then instructions (32 least), 8 and 12 added to the height
                local hh = fs:GetStringHeight()
                y = y - math.max(n % 2 == 1 and 28 or 32, hh + (n % 2 == 1 and 8 or 12))
            end
        end
    end
    local want = math.max(300, -y + 10)
    Res(out, "the scroll child height is the sum of the drawn (Ukrainian) text heights", p.child:GetHeight() == want,
        p.child:GetHeight() .. " vs " .. want .. " (" .. n .. " texts)")
    local fs = p.child:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetWidth(320)
    fs:SetText(EN.disclaimer)
    local hh = fs:GetStringHeight()
    Res(out, "a long text set at once: its height is of what it shows", hh >= 12 and (not Cyr(fs:GetText()) or hh >= 24), hh .. " " .. Plain(fs:GetText()):sub(1, 30))
    H.fire("PLAYER_CONTROL_GAINED")
    p:Hide()
    return out
end

-- 9  a custom exercise the player typed (Cyrillic, and one named like a built-in) stays as typed everywhere
local TYPED_CYR = "Підйом ніг лежачи"
R[9] = function()
    Init()
    local out = {}
    local d = FPFExerciseLibrary.defaults[1]
    local typedCyr, typedName, typedDesc = TYPED_CYR, d.name, d.description
    TYPED[typedCyr], TYPED[typedName], TYPED[typedDesc] = true, true, true
    local lib = DB().exerciseLibrary
    for id in pairs(lib.builtInEnabled) do lib.builtInEnabled[id] = false end
    lib.customExercises = {
        custom_1 = { id = "custom_1", name = typedCyr, description = typedDesc, instructions = typedDesc, difficulty = "beginner",
            category = d.category, position = d.position, equipment = { "none" }, prescription = { amount = 8, unit = "reps" },
            tags = { "custom" }, enabled = true, source = "custom" },
        custom_2 = { id = "custom_2", name = typedName, description = typedDesc, instructions = typedDesc, difficulty = "beginner",
            category = d.category, position = d.position, equipment = { "none" }, prescription = { amount = 8, unit = "reps" },
            tags = { "custom" }, enabled = true, source = "custom" },
    }
    M.wait(0.2)     -- the module reads the saved custom table once a frame (a player adds one, then flies later)
    Clear()
    M.fly(ORG, TB, nil, true)
    local p = Popup()
    Res(out, "a popup with the custom exercises", p ~= nil and p:IsShown(), "")
    if p then
        local list = Shown(Seen({ "FlightPathFitnessWorkoutPopup" }))
        local nameCyr, nameEn, desc = false, false, false
        for _, x in ipairs(list) do
            local t = Plain(x[2])
            if t:find(typedCyr, 1, true) then nameCyr = true end
            if t:find(typedName, 1, true) and t:find("^%d%. ") then nameEn = true end
            if t == typedDesc then desc = true end
        end
        Res(out, "popup: the Cyrillic name as typed", nameCyr, "")
        Res(out, "popup: the name equal to a built-in one as typed", nameEn, "")
        Res(out, "popup: the description equal to a built-in one as typed", desc, "")
        local halves, fonts = Audit(list)
        Res(out, "popup: no half lines, our font on Cyrillic", #halves == 0 and #fonts == 0, Show(halves) .. Show(fonts))
        H.fire("PLAYER_CONTROL_GAINED")
        p:Hide()
    end
    for _, page in ipairs({ EN.lib, EN.custom }) do
        Page(page)
        local list = Shown(Seen({ "FlightPathFitnessMainFrame" }))
        local a, b = false, false
        for _, x in ipairs(list) do
            local t = Plain(x[2])
            if t:find(typedCyr, 1, true) then a = true end
            if t:find(typedName, 1, true) then b = true end
        end
        local halves, fonts = Audit(list)
        Res(out, "page " .. page .. ": the typed names as typed", a and b, "Cyrillic name " .. tostring(a) .. ", built-in name " .. tostring(b))
        Res(out, "page " .. page .. ": whole lines, our font", #halves == 0 and #fonts == 0, Show(halves) .. Show(fonts))
    end
    Page(EN.pages[1])
    return out
end

-- 10 the boxes fix (Born.lua Follow): a Library row set to the player's typed Cyrillic is drawn in a font that has Cyrillic
-- (the harness font model: the addon's GameFont has none), the addon's own font is back at off, ours again at on. Runs on the
-- custom exercises step 9 saved.
R[10] = function()
    Init()
    local out = {}
    Page(EN.lib)
    local function Row()
        for _, x in ipairs(Seen({ "FlightPathFitnessMainFrame" })) do
            local o = x[1]
            if x[3] and o.GetObjectType and o:GetObjectType() == "FontString" and Plain(x[2]):find(TYPED_CYR, 1, true) then return o end
        end
    end
    local fs = Row()
    Res(out, "typed row: found in the Library", fs ~= nil, "")
    if not fs then return out end
    Res(out, "typed row: the text is as typed", Plain(fs:GetText()):find(TYPED_CYR, 1, true) ~= nil, "")
    Res(out, "typed row on: drawn in a font with Cyrillic", CyrFont(fs), tostring(fs:GetFont()))
    fs:SetText("|cff888888" .. TYPED_CYR .. " 2|r")
    Res(out, "typed row set again to typed Cyrillic: a Cyrillic font", CyrFont(fs), tostring(fs:GetFont()))
    -- off with the Library row hidden (another page shown) and the Custom list row shown
    Page(EN.custom)
    local row
    for _, x in ipairs(Shown(Seen({ "FlightPathFitnessMainFrame" }))) do
        if x[1]:GetObjectType() == "FontString" and Plain(x[2]):find(TYPED_CYR .. " \226\128\148 ", 1, true) then row = x[1] end
    end
    Res(out, "typed list row on: our words around the typed name, a Cyrillic font", row ~= nil and not Latin(row:GetText())
        and CyrFont(row), row and Plain(row:GetText()) or "no row")
    Uadd("off")
    Res(out, "typed row off (hidden): the addon's own font back", not CyrFont(fs), tostring(fs:GetFont()))
    Res(out, "typed row off: the text as typed", Plain(fs:GetText()):find(TYPED_CYR, 1, true) ~= nil, "")
    if row then
        local t = Plain(row:GetText())
        Res(out, "typed list row off: the addon's English words back, the name as typed", t:find(TYPED_CYR, 1, true) == 1
            and Latin(t) ~= nil, t)
        -- the font follows the text (lesson 45): the typed Cyrillic still shown keeps a font with Cyrillic (no boxes);
        -- once the addon sets English on that row, its own font is back
        Res(out, "typed list row off, Cyrillic still shown: a Cyrillic font (no boxes)", CyrFont(row), tostring(row:GetFont()))
        row:SetText(EN.enable)
        Res(out, "typed list row off, then English: the addon's own font back", not CyrFont(row), tostring(row:GetFont()))
    end
    Uadd("on")
    fs:SetText(TYPED_CYR)
    Res(out, "typed row on again: a Cyrillic font", CyrFont(fs), tostring(fs:GetFont()))
    Page(EN.pages[1])
    return out
end

-- ── Box cases (seeded by tools/new_module.py), one per risk kind, each through the real draw ─────────────────────────
-- A made-up Ukrainian text (marks our fonts may lack, or 250 letters) is given to a real English text of the addon and the text is
-- drawn by the addon's own SetText: it must come out whole, in a Cyrillic font.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
M.BOX_CASES = {
    { risk = "mark", at = "the window title (M:622 and the stat cards)", role = "title" },
    { risk = "long", at = "the Settings canvas description (M:1820), the Disclaimer (M:1599), data pages (M:1506 1530 1551)", role = "optdesc" },
    { risk = "menu", at = "the dropdown rows (M:895-905 and the 13 menus)", role = "dumbbells" },
    { risk = "setfont", at = "the category check boxes, a font object set after the text (M:1137)", role = "upper" },
    { risk = "input", at = "the custom form's edit boxes (M:1301): typed text is hint only", role = "name" },
}
local function FindFS(en)
    for _, x in ipairs(Seen()) do
        if x[1].GetObjectType and x[1]:GetObjectType() == "FontString" then
            if x[2] == en or x[2] == ns.Words.Translate(en) then return x[1] end
        end
    end
end
-- A character the drawn file lacks, by the game-wide check's own test (boxes.lua H.boxGlyph: "glyph U+00B7"), or false.
local function Box(fs)
    if type(H.boxGlyph) ~= "function" then return "no box test (boxes.lua not loaded)" end
    local ok, hit = pcall(H.boxGlyph, fs)
    return ok and hit or (not ok and "box test error: " .. tostring(hit)) or false
end
-- Returns what the drawn text is, whether its font is ours, what we wanted, and a character its file lacks (or false). Each risk's text is found once, by its
-- real English, and kept: after a case its text is the core's swap of a mark (lesson 76), which no look-up finds again.
local boxfs = {}
-- The text as the core's char fix gives it for the file fs draws in (lesson 76): what a whole draw must show (lesson 96).
-- Menu rows go through CharFix alone, no other font (Menu.lua Drawable); other texts through the core hook (Glue, then CharFix).
local function Want(fs, text, menu)
    local ok, w = pcall(function()
        if menu then return (UADD.CharFix.Fix(text, (fs:GetFont()), true)) end
        return (UADD.CharFix.Fix(UADD.Glue.Swap(text), (fs:GetFont())))
    end)
    return ok and type(w) == "string" and w or text
end

function M.boxcase(text, risk)
    Init()
    local role = ({ mark = "title", long = "optdesc", menu = "dumbbells", setfont = "upper", input = "name" })[risk]
    local en = EN[role]
    if risk == "mark" then Page(EN.pages[1]) elseif risk == "setfont" then Page(EN.lib) elseif risk == "menu" then Page(EN.pages[4])
    elseif risk == "input" then Page(EN.custom) end
    if risk == "input" then
        local box
        for _, x in ipairs(Seen({ "FlightPathFitnessMainFrame" })) do
            if x[1].GetObjectType and x[1]:GetObjectType() == "EditBox" then box = x[1] break end
        end
        if not box then return nil, false, text end
        box:SetText(text)
        return box:GetText(), true, text
    end
    local fs0 = risk ~= "menu" and (boxfs[risk] or FindFS(en)) or nil   -- by its real text, before our made-up one is in
    ns.FPF[Key(en)] = text
    ns.SORT[Key(en)] = nil
    ns.Words.Forget()
    ns.Screen.W.Forget()
    if risk == "menu" then
        S.open(FPFEquipmentDropdown)
        M.wait(0.3)
        local fs = FindFS(text)
        for i = 1, fs and 0 or (tonumber(DropDownList1.numButtons) or 0) do   -- a row whose mark was swapped: by its start
            local b = _G["DropDownList1Button" .. i .. "NormalText"]
            if b and (b:GetText() or ""):sub(1, 12) == text:sub(1, 12) then fs = b break end
        end
        fs = fs or DropDownList1Button2NormalText
        return fs:GetText(), CyrFont(fs), Want(fs, text, true), Box(fs)
    end
    local fs = fs0 or FindFS(en) or FindFS(text)
    if not fs then return nil, false, text end
    boxfs[risk] = fs
    fs:SetText(en)
    M.wait(0.2)
    if risk == "setfont" then fs:SetFontObject("GameFontHighlightSmall") end
    return fs:GetText(), CyrFont(fs), Want(fs, text), Box(fs)
end

-- Real texts of the addon (read at run time by Python) through the module: each is ours exactly as the module's data has it.
function M.real(en)
    Init()
    if en == nil then return false, false end
    local want = ns.FPF[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    return ns.Words.Translate(en), want
end
