-- Step 16 of flow_gb.lua (lines Glowing Bars glues from its own texts: UADD_GlowingBars/Glued.lua, lesson 6), on a label of
-- the settings window. Run right after flow_gb.lua; it adds R[16] and uses that file's helpers (M._). Made-up English in
-- the addon's shapes (its bullet, colours and icon marks), but the short labels "Automatic" and "Sample message": the
-- module knows those two by their hash. M.glued(en): the module's Ukrainian for a real glued line (flow_gb_real.py).
local H = HARNESS
local M = H.gb
local R, X = M.R, M._

local GOLD, GREY = "|cffffd100", "|cff808080"
local ICON = "|TInterface\\Buttons\\Gizmo:16|t "
local WORDS = {
    ["Plonk a gizmo by hand. Type its number."] = "Плонкніть гаджет руками. Введіть його номер.",
    ["Or drop the whatsit in. Its number shows up."] = "Або киньте штуковину сюди. Її номер з’явиться.",
    ["Zorps the gizmo twice."] = "Двічі зорпає гаджет.",
    ["Plonk (wide)"] = "Плонк (широкий)",
}
local HINT, DROP, HELP, WIDE = "Plonk a gizmo by hand. Type its number.", "Or drop the whatsit in. Its number shows up.",
    "Zorps the gizmo twice.", "Plonk (wide)"
local AUTO, SAMPLE = "Automatic", "Sample message"

local function Key(en) return "Code." .. X.U.Hash(en) end

function M.glued(en) return X.ns.Words.Translate(en) end

-- { name, English, ours (nil: whole English) }
local function Cases()
    local T, UK, SP, W = X.T, X.UK, X.SP, WORDS
    local auto, sample = X.ns.GB[Key(AUTO)], X.ns.GB[Key(SAMPLE)]
    local a, ua = T.colB, UK.colB
    return {
        { "hint", HINT .. " " .. DROP, W[HINT] .. " " .. W[DROP] },
        { "hint, 2nd unknown", HINT .. " Or wobble the whatsit." },
        { "hint, 1st unknown", "Wobble a gizmo. " .. DROP },
        { "bullet", "•  " .. GOLD .. a .. "|r: " .. HELP, "—  " .. GOLD .. ua .. "|r: " .. W[HELP] },
        { "bullet, a mark", "•  " .. GOLD .. "X|r: " .. HELP, "—  " .. GOLD .. "X|r: " .. W[HELP] },
        { "bullet, times", "•  " .. GOLD .. "5 wobs, 10 wobs|r: " .. HELP, "—  " .. GOLD .. "5 вобів, 10 вобів|r: " .. W[HELP] },
        { "bullet, a time unknown", "•  " .. GOLD .. "5 wobs, 10 zorps|r: " .. HELP },
        { "bullet, label unknown", "•  " .. GOLD .. "Wibble|r: " .. HELP },
        { "bullet, help unknown", "•  " .. GOLD .. a .. "|r: Wibbles the gizmo." },
        { "bullet, colour never closed", "•  " .. GOLD .. a .. ": " .. HELP },
        { "icon", ICON .. HINT, ICON .. W[HINT] },
        { "icon, unknown", ICON .. "Wobble a gizmo." },
        { "added row", "|T134400:16|t Wobble Bolt (" .. a .. ")", "|T134400:16|t " .. SP["Wobble Bolt"] .. " (" .. ua .. ")" },
        { "added row, an ID", "|T134400:16|t #123 (" .. a .. ")", "|T134400:16|t #123 (" .. ua .. ")" },
        { "added row, a name no source has", "|T134400:16|t Gizmo Zap (" .. a .. ")" },
        { "added row, type unknown", "|T134400:16|t Wobble Bolt (wibble)" },
        { "table row with a group name", "Wobble Bolt (" .. a .. ")" },
        { "note", "CDM: |cffff8800" .. a .. "|r", "CDM: |cffff8800" .. ua .. "|r" },
        { "note, unknown", "CDM: |cffff8800Wibble|r" },
        { "choice with its reason", GREY .. a .. " (" .. T.colC .. ")|r", GREY .. ua .. " (" .. UK.colC .. ")|r" },
        { "choice with brackets of its own", GREY .. WIDE .. " (" .. T.colC .. ")|r", GREY .. W[WIDE] .. " (" .. UK.colC .. ")|r" },
        { "choice, reason unknown", GREY .. a .. " (wibble)|r" },
        { "choice, more text after", GREY .. a .. " (" .. T.colC .. ")|r wibble" },
        { "automatic", AUTO .. " (Wobble Bolt)", auto .. " (" .. SP["Wobble Bolt"] .. ")" },
        { "our word with a name after it", a .. " (Wobble Bolt)" },
        { "automatic, a name no source has", AUTO .. " (Gizmo Zap)" },
        { "samples", SAMPLE .. ", " .. HELP, sample .. ", " .. W[HELP] },
        { "samples, 2nd unknown", SAMPLE .. ", wibble" },
        { "two of ours by a comma", a .. ", " .. T.colC },
    }
end

R[16] = function()
    local out, S, U, ns = {}, X.S, X.U, X.ns
    for en, uk in pairs(WORDS) do ns.GB[Key(en)] = uk end
    ns.GB[Key("%d wobs")], ns.SORT[Key("%d wobs")] = "%d {воб|воби|вобів}", "v"
    ns.Words.Forget() ns.Screen.W.Forget()
    S.OpenOptions()
    M.wait(0.3)
    local fs, was = S.title, S.title:GetText()
    local bad = {}
    for _, c in ipairs(Cases()) do
        fs:SetText(c[2])
        local got = fs:GetText()
        if got ~= (c[3] or c[2]) then bad[#bad + 1] = c[1] .. "=" .. tostring(got) end
    end
    X.Res(out, "glued lines: every part ours, or the exact English", #bad == 0, table.concat(bad, " ; "))
    -- hold and off give the English back (off: their own bullet too), release and on ours
    bad = {}
    for _, c in ipairs({ Cases()[1], Cases()[4] }) do
        fs:SetText(c[2])
        local function Is(when, want) if fs:GetText() ~= want then bad[#bad + 1] = c[1] .. " " .. when .. "=" .. tostring(fs:GetText()) end end
        M.key(true) Is("held", (c[2]:gsub("^•", "—")))       -- drawn in our font, which may lack their mark (U.Glue, lesson 51)
        M.key(false) Is("released", c[3])
        X.Uadd("off") Is("off", c[2])
        X.Uadd("on") Is("on", c[3])
        if not X.CyrFont(fs) then bad[#bad + 1] = c[1] .. " font" end
    end
    X.Res(out, "glued lines: English held and off, ours again after, in a Cyrillic font", #bad == 0, table.concat(bad, " ; "))
    -- a name that says "not now": English, never kept, ours on the next look
    local RT, wait = UADD.UALL, true
    local spell = RT.Spell
    RT.Spell = function(en)
        if wait and en == "Wobble Bolt" then return nil, true end
        return spell(en)
    end
    U.NameForget() ns.Words.Forget() ns.Screen.W.Forget()
    local line = AUTO .. " (Wobble Bolt)"
    local first, waited = ns.Words.Translate(line), ns.Words.Waited()
    wait = false
    local again = ns.Words.Translate(line)
    RT.Spell = spell
    X.Res(out, "glued lines: a name that said \"not now\" is asked again", first == nil and waited == true
        and again == ns.GB[Key(AUTO)] .. " (" .. X.SP["Wobble Bolt"] .. ")", tostring(first) .. " | " .. tostring(waited) .. " | " .. tostring(again))
    -- a long odd line asks a bounded number of lookups (lesson 22)
    local most, asked = 0, 0
    local function Count() asked = asked + 1 return nil end
    for _, s in ipairs({ ("a. "):rep(3000), GREY .. ("a ("):rep(3000) .. ")|r", ICON .. ("a ("):rep(3000) .. ")", "•  " .. ("|cffffd100a|r: "):rep(900),
        ("a, "):rep(3000) }) do
        asked = 0
        ns.Glued.Read(s, Count, Count, function() end)
        most = math.max(most, asked)
    end
    X.Res(out, "glued lines: a long odd line asks at most 10 lookups", most <= 10, tostring(most))
    fs:SetText(was)
    return out
end
