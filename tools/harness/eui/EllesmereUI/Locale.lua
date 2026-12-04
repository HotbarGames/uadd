-- Harness stand-in for the translation engine of EllesmereUI (its own words, not the addon's code; made-up English).
-- The shape is the real engine's: EllesmereUI.L / .Lf / .EnKey close over local upvalues (no way in but replacing
-- the three functions), the font fallback is two fields and one Refresh call, and the engine itself never draws
-- Ukrainian: with the client on enUS no catalog is active, so L is the identity.
EllesmereUI = {}
local E = EllesmereUI
local activeCatalog          -- nil on enUS
local reverse = {}           -- shown text -> English key

E.OWN_FONT = "Fonts\\SKURRI.TTF"                                    -- the addon's own face: Latin only (a file the harness opens)
E.BLIZZ_FONT = "Fonts\\FRIZQT__.TTF"                                -- the game's default pick: no Cyrillic either

-- Guards: a value that is not a string (nil, a number, a secret value, a table) comes back as it is.
local function L(s)
    if type(s) ~= "string" then return s end
    local c = activeCatalog
    if not c or s == "" then return s end
    local t = c[s]
    if t == nil then return s end
    reverse[t] = s
    return t
end
function E.L(s) return L(s) end
function E.Lf(s, ...) return L(s):format(...) end
function E.EnKey(s)
    if type(s) ~= "string" then return s end
    return reverse[s] or s
end
-- Only for the stand-in's own proof of the engine's behaviour (a catalog of made-up words).
function E.StandSetCatalog(c) activeCatalog = c end

-- Fonts: every face resolves to itself, unless a fallback is set (then to the fallback: ruRU's way).
E._localeFont, E._localeScript = nil, nil
local strings = {}
function E.ResolveFont(kind)
    if E._localeFont and E._localeScript == "cyrillic" then return E._localeFont end
    return kind == "blizz" and E.GetBlizzardFontPath() or E.OWN_FONT
end
function E.GetBlizzardFontPath() return E.BLIZZ_FONT end
-- A font string of the addon: font set now; again only where its own code sets it again (S.Draw's redraw).
function E.Font(fs, kind, size)
    strings[fs] = { kind = kind, size = size or 12 }
    fs:SetFont(E.ResolveFont(kind), size or 12, "")
    return fs
end
function E.Restyle(fs)
    local r = strings[fs]
    if r then fs:SetFont(E.ResolveFont(r.kind), r.size, "") end
end
-- As the real one (EllesmereUI.lua RefreshLocaleFontFallback): it sets fields and drops a cache, and touches no
-- drawn string. A string drawn before keeps its font until the addon's own code sets one again.
function E.RefreshLocaleFontFallback() end
