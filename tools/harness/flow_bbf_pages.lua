-- Steps on every page and window of the real BetterBlizzFrames (flow_bbf_real.py): built to the end, every window opened,
-- each text whole, its tooltips and its menus. M.seen gathers what was drawn (file, text) for the letters check.
local H, M = HARNESS, HARNESS.bbfr
local R, Res = M.R, M.Res

-- ── What a mixed text is ─────────────────────────────────────────────────────────────────────
-- A Latin word on screen beside ours must be one our own data writes that way (a name: "Masque", "PRD"), else the text
-- is half English. Words of the values the addon puts in (a number, a font's name) are given by the step itself.
local latin
local function Latin()
    if latin then return latin end
    latin = {}
    for _, uk in pairs(M.ns.BBF) do
        if type(uk) == "string" and M.Cyr(uk) then for w in M.Bare(uk):gmatch("%a%a+") do latin[w] = true end end
    end
    return latin
end
M.free = {}                                      -- words of names the addon itself puts into a line
function M.mix(s)
    local ok = Latin()
    if M.Names then M.Names() end
    for w in s:gmatch("%a%a+") do
        if w:find("%l") and not ok[w] and not M.free[w] then return true end
    end
    return false
end

M.seen = {}
function M.look(fs, t)                           -- one drawn text: its file and letters are checked in Python
    local path, size = fs:GetFont()
    local p = fs:GetParent()
    M.seen[tostring(path) .. "\1" .. M.Bare(t)] = p and p:GetObjectType() .. " " .. tostring(p:GetName() or p:GetParent() and p:GetParent():GetName()) or 0
end
-- Texts under `roots` by kind: counts, and the English and mixed ones (each once).
function M.count(roots, note)
    local n, en, mix, had = { uk = 0, en = 0, mix = 0, all = 0 }, {}, {}, {}
    M.each(function(fs, f, page)
        local t = fs:GetText()
        n.all = n.all + 1
        local k = M.kind(t)
        if not k then return end
        n[k] = n[k] + 1
        M.look(fs, t)
        if k ~= "uk" and not had[t] then
            had[t] = true
            local l = k == "en" and en or mix
            l[#l + 1] = t .. (note and " <" .. tostring(page) or "")
        end
    end, roots)
    table.sort(en) table.sort(mix)
    return n, en, mix
end
function M.data()                                -- what was seen, for Python
    local out = {}
    for k, at in pairs(M.seen) do out[#out + 1] = k .. "\1" .. at end
    return out
end

-- Names the addon shows as they are, all read at run time: its profiles and streamers, the fonts, textures and sounds of
-- the media library, its own name, the authors it thanks (a line of its intro with no space), addresses, page names.
local names
local function Names()
    if names then return names end
    names = {}
    local function Add(s)
        if type(s) ~= "string" then return end
        names[M.Bare(s):match("^%s*(.-)%s*$")] = true
        for w in s:gmatch("%a%a+") do M.free[w] = true end
    end
    for _, p in pairs(BBF.ProfileData or {}) do if type(p) == "table" then Add(p.name) Add(p.twitchName) end end
    local LSM = LibStub("LibSharedMedia-3.0")
    for _, kind in ipairs({ "font", "statusbar", "sound", "border", "background" }) do
        for _, n in ipairs(LSM:List(kind)) do names[n] = true end
    end
    for _, r in ipairs(M.ns.Screen.Roots()) do Add(rawget(r, "name")) end
    Add(BBF.ICON_NAME) Add("BetterBlizzFrames") Add("BetterBlizzPlates") Add("Better Blizz Frames")
    for _, n in ipairs({ "Patreon", "Paypal", "SharedMedia", "Skyborne" }) do names[n] = true end   -- sites, a library, a race no source has
    return names
end
M.Names = Names
-- Real gaps, known and reported: the data is rebuilt outside this harness. Printed by the step, never "on purpose".
M.OPEN = { "^Ebon Might" }
local function Open(t) for _, p in ipairs(M.OPEN) do if M.Bare(t):find(p) then return true end end return false end
local function Name(t)
    local s = M.Bare(t):gsub("%s+", " "):match("^%s*(.-)%s*$")
    if s:gsub(" ", ""):find("^BetterBlizzFramesv?%d") then return true end      -- its name and version
    return Names()[s] or Names()[(s:gsub("[: ].*$", ""))] and #s < 40 or s:find("%w%.%a%a%a?/") or s:find("^www%.") or s:find("^https?:")
        or s:find("^[%d%.]+%a?$") or s:find("^v?%d+%.%d")
end
-- English kept on purpose: the module's own rule (Module.lua Keep) and the names above; anything else is a gap.
function M.gaps(en)
    local gaps, kept = {}, {}
    for _, t in ipairs(en) do
        local bare = t:gsub(" <[^<]*$", "")
        local open = Open(bare)
        local l = (open or M.ns.Keep(bare, M.U.Plain(bare)) or Name(bare)) and kept or gaps
        l[#l + 1] = open and "KNOWN GAP " .. t or t
    end
    return gaps, kept
end

R.build = function()
    local out, b = {}, M.build()
    M.Loads(out, Res)  Res(out, "its settings are set up", b[1] == "", b[1])
    Res(out, "every page is built to the end (LoadGUI)", b[2] == "", b[2])
    local n = M.count()
    Res(out, "the walk met its pages", n.all > 3000 and n.uk > 700,
        ("texts %d, ours %d, English %d, mixed %d"):format(n.all, n.uk, n.en, n.mix))
    local pages, empty = 0, {}
    for i, f in ipairs(M.ns.Screen.Roots()) do
        pages = pages + 1
        local c = M.count({ f })
        if c.uk + c.en > 3 and c.uk == 0 then empty[#empty + 1] = tostring(f.GetName and f:GetName() or i) end
    end
    Res(out, "each page and window has ours", #empty == 0, pages .. " roots; none in: " .. M.list(empty))
    return out
end

-- Its sliders (its own mark on each: bbfStep) get "label: value" only once the game has said the saved variables are in.
-- One with no label of its own shows its number alone.
function M.sliders()
    local n, full, uk, rest = 0, 0, 0, {}
    for _, w in ipairs(H.widgets()) do
        if w:GetObjectType() == "Slider" and rawget(w, "bbfStep") then
            local t = w.Text:GetText()
            n = n + 1
            if type(t) == "string" and t:find("%S") then full = full + 1 end
            if M.Cyr(t) then uk = uk + 1 else rest[#rest + 1] = tostring(t) end
        end
    end
    return n, full, uk, rest
end
local function Sliders(out, least)
    local n, full, uk, rest = M.sliders()
    local gaps = {}
    for _, t in ipairs(rest) do                  -- "x: 0" is the axis letter, the same in both languages
        if not t:find("^%-?[%d%.]+$") and not t:find("^[xy]: %-?[%d%.]+$") then gaps[#gaps + 1] = t end
    end
    Res(out, "each slider has its label drawn", n >= least and full == n, full .. " of " .. n)
    Res(out, "each slider's label is ours, or has no words", #gaps == 0 and uk > least * 0.9,
        uk .. " ours, " .. #rest - #gaps .. " a number or an axis letter alone; gaps: " .. M.list(gaps, 20))
end

-- Its windows made on a right click, as a player opens them; then every window by the module's own list.
R.windows = function()
    local out, tried, bad = {}, 0, {}
    local before = #M.ns.Screen.Roots()
    local function Try(f, script, ...)
        local fn = f.GetScript and f:GetScript(script)
        if not fn then return end
        tried = tried + 1
        local ok, err = pcall(fn, f, ...)
        if not ok then bad[#bad + 1] = tostring(err) end
    end
    local list, had = {}, {}
    local function Gather()
        list = {}
        local function Go(f, d)
            if d > 40 or had[f] == 2 then return end
            if not had[f] then list[#list + 1] = f end
            had[f] = 2
            for _, k in ipairs(M.U.Children(f)) do Go(k, d + 1) end
        end
        for f, v in pairs(had) do if v == 2 then had[f] = 1 end end
        for _, r in ipairs(M.ns.Screen.Roots()) do Go(r, 0) end
    end
    for _ = 1, 3 do                              -- a window opened may have right clicks of its own
        Gather()
        for _, f in ipairs(list) do
            if f.SetChecked then f.wasChecked = f:GetChecked() f:SetChecked(true) end
            Try(f, "OnMouseDown", "RightButton")
            Try(f, "OnMouseUp", "RightButton")
            if rawget(f, "bbfRightClick") then Try(f, "OnClick", "RightButton") end
            if f.SetChecked then f:SetChecked(f.wasChecked) end
        end
        M.wait(1.5)
    end
    if rawget(_G, "ChangeIconButton") then Try(ChangeIconButton, "OnClick", "LeftButton") end
    for _, call in ipairs({ "CreateIntroMessageWindow", "OpenDarkModeEliteWindow" }) do
        if type(BBF[call]) == "function" then pcall(BBF[call]) end
    end
    M.wait(2)
    local missing = {}
    for _, name in ipairs(M.ns.Screen.WINDOWS) do if not rawget(_G, name) then missing[#missing + 1] = name end end
    Res(out, "right clicks open its windows", #M.ns.Screen.Roots() > before,
        ("%d clicks, roots %d -> %d, threw %s"):format(tried, before, #M.ns.Screen.Roots(), M.list(bad, 8)))
    Res(out, "each window of the module's list was opened", #missing == 0, "not opened: " .. M.list(missing, 30))
    Sliders(out, 250)
    return out
end

R.whole = function()
    local out = {}
    local n, en, mix = M.count(nil, true)
    local gaps, kept = M.gaps(en)
    Res(out, "no text on any page is half English", #mix == 0, M.list(mix, 12))
    Res(out, "each text left English is kept on purpose", #gaps == 0, M.list(gaps, 60))
    Res(out, "counted", n.uk > 800, ("texts %d, ours %d, English %d (on purpose: %s)"):format(n.all, n.uk, n.en, M.list(kept, 60)))
    return out
end

local function Everyone()
    local list, had = {}, {}
    local function Go(f, d)
        if d > 40 or had[f] then return end
        had[f] = true
        list[#list + 1] = f
        for _, k in ipairs(M.U.Children(f)) do Go(k, d + 1) end
    end
    for _, r in ipairs(M.ns.Screen.Roots()) do Go(r, 0) end
    return list
end
M.everyone = Everyone

local function Look(fs, had, en, mix, from)      -- one drawn line: kept for "letters"; not ours: listed once
    local t = fs:GetText()
    local k = M.kind(t)
    if k then M.look(fs, t) end
    if k and k ~= "uk" and not had[t] then
        had[t] = true
        local l = k == "en" and en or mix
        l[#l + 1] = t .. from
    end
    return t
end

R.tips = function()
    local out, n, lines, en, mix, had, bad = {}, 0, 0, {}, {}, {}, {}
    local tip, box = GameTooltip, nil              -- Chat.lua asks at each SetOwner whose tooltip it is
    for _, f in ipairs(Everyone()) do box = box or f:GetObjectType() == "CheckButton" and rawget(f, "tooltipMainText") and f end
    tip:SetOwner(UIParent, "ANCHOR_NONE") tip:AddLine("Wobbly line")
    pcall(H.hover, box)
    local fs = H.bbfTip()[1]
    Res(out, "right after another's tooltip its own is ours", fs and M.kind(fs:GetText()) == "uk", fs and fs:GetText())
    pcall(H.unhover, box) tip:Hide()
    for _, f in ipairs(Everyone()) do
        if f:GetScript("OnEnter") then
            GameTooltip:Hide()
            GameTooltip:ClearLines()
            local ok, err = pcall(H.hover, f)
            if not ok then bad[#bad + 1] = tostring(err) end
            local got = H.bbfTip()
            if #got > 0 then n = n + 1 end
            for _, fs in ipairs(got) do
                lines = lines + 1
                Look(fs, had, en, mix, "")
            end
            pcall(H.unhover, f)
        end
    end
    GameTooltip:Hide()
    table.sort(en) table.sort(mix)
    local gaps, kept = M.gaps(en)
    Res(out, "its tooltips show", n > 400, ("%d tooltips, %d lines; threw %s"):format(n, lines, M.list(bad)))
    Res(out, "no tooltip line is half English", #mix == 0, M.list(mix, 12))
    Res(out, "each line left English is kept on purpose", #gaps == 0, M.list(gaps, 60) .. " | kept " .. M.list(kept, 20))
    return out
end

R.menus = function()
    local out, menus, rows, en, mix, had, bad = {}, 0, 0, {}, {}, {}, {}
    local word, sides, was = M.U.Glossary.Text, {}, { FACTION_ALLIANCE, FACTION_HORDE }
    local side, tips = { [word("game.alliance")] = 1, [word("game.horde")] = 2 }, 0
    for _, d in ipairs(H.bbfMenus.list) do
        local ok, got = pcall(H.bbfMenus.Open, d)
        if not ok then bad[#bad + 1] = tostring(got) got = {} end
        if #got > 0 then menus = menus + 1 end
        for _, r in ipairs(got) do
            local t, fill = Look(r[1], had, en, mix, " <" .. r[2].kind), rawget(r[2], "tooltip")
            rows = rows + 1
            if t and side[t] then sides[side[t]] = true end
            if fill then
                GameTooltip:SetOwner(r[3], "ANCHOR_RIGHT") fill(GameTooltip, r[2])
                for _, fs in ipairs(H.bbfTip()) do Look(fs, had, en, mix, " <its tooltip") tips = tips + 1 end
                GameTooltip:Hide()
            end
        end
    end
    -- a sound of the media library whose name is also a text of ours: a name in the list and on the closed list
    local none, list, db, sound = BBF.L["None"], BBF.kickPopupSoundNameDropdown, BetterBlizzFramesDB, {}
    for _, r in ipairs(H.bbfMenus.Open(list)) do if r[2].text == none then sound[1] = r[1]:GetText() end end
    H.bbfMenus.Close()
    local name = db.kickPopupSoundName db.kickPopupSoundName = none
    BBF.UpdateKickSoundDropdownText()
    M.wait(0.2)
    sound[2], db.kickPopupSoundName = list.Text:GetText(), name
    BBF.UpdateKickSoundDropdownText()
    Res(out, "a sound named as a text of ours keeps its name", M.Cyr(M.ns.Words.Translate(none)) and sound[1] == none
        and sound[2] == none, tostring(sound[1]) .. " / " .. tostring(sound[2]))
    table.sort(en) table.sort(mix)
    local gaps, kept = M.gaps(en)
    Res(out, "its menus open, their rows' tooltips show", menus > 50 and tips > 20 and #bad == 0,
        ("%d menus, %d rows, %d tooltip lines; threw %s"):format(menus, rows, tips, M.list(bad)))
    Res(out, "no menu row is half English", #mix == 0, M.list(mix, 12))
    Res(out, "each row left English is kept on purpose", #gaps == 0, M.list(gaps, 60) .. " | kept " .. M.list(kept, 20))
    Res(out, "the two sides head the races in our words, the game's own values as they were", sides[1] and sides[2]
        and FACTION_ALLIANCE == was[1] and FACTION_HORDE == was[2] and was[1] ~= nil, tostring(sides[1]) .. " " .. tostring(sides[2]))
    Res(out, "no forbidden call on a lent row", #H.compositor.bad == 0, M.list(H.compositor.bad))
    return out
end
