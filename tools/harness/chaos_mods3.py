"""The chaos test's module builders, part 3 (chaos_mods.py imports them for its RECIPES): OneForAll, Leatrix Plus and
Leatrix Maps, each on its stand-in under tools/harness/. Split out of chaos_mods.py for the size budget.
"""


def _ofa():
    """OneForAll: the stand-in (tools/harness/ofa/) with made-up Ukrainian in ns.OFA, its late window and a chat
    line shown, so the module has changed texts. Its tooltip line is filled, then cleared and hidden, as the game does on hide: U.TipLines leaves a
    tooltip already shown as it is until it is shown again (UADD/Lines.lua), which off cannot see.
    First a shake of its small-caps wrap (UADD_OneForAll/Caps.lua) in a game of its own: 300 random acts (odd texts
    through OneForAll.UI.SmallCaps: nil, "", 10 KB, Cyrillic, `|` codes, a number; off, on, the hold key, another
    addon's wrapper set and let go; flow_ofa_pets.lua `capsShake`). A problem (an error such as a stack overflow,
    two twins in one title, its own function not back on off) raises, so chaos.py shows it with the seed."""
    import flow_ofa as F
    from chaos_steps import SEED
    if not F.module_there():
        return None
    import chaos_ofa_lang                   # its language list shaken first (Language.lua, lesson 101)
    bad = chaos_ofa_lang.shake()
    if bad:
        raise AssertionError(f"OneForAll language list shake (seed {SEED}, {len(bad)}): " + "; ".join(bad))
    c, M, _ = F.game()
    M.inject()
    bad = M.capsShake(SEED)
    if bad:
        raise AssertionError(f"OneForAll small-caps shake (seed {SEED}): {bad[:600]}")
    del c
    c, M, _ = F.game()
    M.inject()
    c.lua.execute("OneForAllStandIn.Late() OneForAllStandIn.Tip() GameTooltip:ClearLines() GameTooltip:Hide() "
                 "OneForAllStandIn.Say(OneForAllStandIn.T.say)")
    # its Characters page and recipe lines (UADD_OneForAll/Chars.lua): odd values straight into each reader (an error
    # raises here, Translate would hide it) and on labels of its window, left shown for the chaos steps
    bad = c.lua.execute(_OFA_CHARS)
    if bad:
        raise AssertionError(f"OneForAll Characters readers: {bad[:600]}")
    M.wait(0.5)
    return c


_OFA_CHARS = r"""
local W = HARNESS.ns.UADD_OneForAll.Words
local D, big = "  \194\183  ", string.rep("Zorp ", 4000)
local odd = { "\194\183", D, D .. D, "Level 50" .. D, "Level 50" .. D .. D, "Level 50" .. D .. big, ("Level 50" .. D):rep(12),
    "Level 50" .. D .. "Troll" .. D .. "Hunter" .. D .. D .. "Horde", "Level 50" .. D .. "Horde", "Level 50" .. D .. "?" .. D .. "Horde",
    "Level 50" .. D .. "Troll" .. D .. "Zorp%1" .. D .. "Alliance", "Level -1" .. D .. "Server " .. ("9"):rep(400),
    "|cff4d8cffRested |r", "|cff4d8cffRested ~%|r" .. D .. "?", "|cff4d8cffRested ~37%" .. D .. "3 h ago|r", "Rested ~~37%",
    "|cff4d8cff~37%|r  |cff9d9d9d()|r", "|cff4d8cff~37%|r  |cff9d9d9d(|cff4d8cff)|r", "|cZZ~37%|r  |cff9d9d9d(out in the world)|r",
    "|cff9d9d9dAs of the last visit to the bank ().|r", "As of the last visit to the bank (", "As of the last visit to the bank ().",
    "|cff9d9d9dAs of the last visit to the bank (" .. big .. ").|r", "+ ", "+ +", "+ |cff40ff60|r", ("+ "):rep(3000),
    "   ", "   |cff59ff73", "   |cff59ff73|r", "Fireworks   ", "   |cff59ff73Known|r   |cff59ff73Known|r", big .. "   |cffffd926Known|r",
    "|c", "|cff" .. D .. "|r", "|r" .. D .. "|c", "\208\160" .. D .. "Level 50", "Level 50" .. D .. "\0" .. D .. "Horde" }
-- its 6.10 lines (UADD_OneForAll/Extras.lua): the flight reminder and the XP rate, odd, through every routed reader
local FA, FB = "You have not learned the flight path of this zone yet: ", " (see the world map)."
for _, v in ipairs({ FA .. FB, FA .. "Zorp%1" .. FB, FA .. big .. FB, FA .. "|cff00ff00Zorp|r" .. FB, FA, FB, FA .. FA .. FB,
    " XP/h", "- XP/h", "k XP/h", "12.3k XP/h", "1.2.3k XP/h", "|cff40ff60 XP/h|r", "|cff40ff6012k XP/h", "|cZZ12 XP/h|r",
    ("9"):rep(60) .. " XP/h", "12 XP/h XP/h", "%s XP/h", "%d XP/h", "leaves in ", "arrives in " .. big, "Mining " .. D }) do
    odd[#odd + 1] = v
end
local probs = {}
for i, s in ipairs(odd) do
    for j, f in ipairs(W.ROUTED) do
        local ok, t = pcall(f, s)
        if not ok then probs[#probs + 1] = "ROUTED[" .. j .. "] #" .. i .. ": " .. tostring(t)
        elseif t ~= nil and t ~= false and type(t) ~= "string" then probs[#probs + 1] = "ROUTED[" .. j .. "] #" .. i .. ": a " .. type(t)
        elseif type(t) == "string" and string.find(t, "Zorp", 1, true) then probs[#probs + 1] = "ROUTED[" .. j .. "] #" .. i .. ": half English" end
    end
    local ok, h = pcall(W.Headed, s)
    if not ok then probs[#probs + 1] = "Headed #" .. i .. ": " .. tostring(h) end
    for name, f in pairs(W.Chars) do
        local ok, t = pcall(f, s)
        if not ok then probs[#probs + 1] = name .. " #" .. i .. ": " .. tostring(t)
        elseif t ~= nil and type(t) ~= "string" then probs[#probs + 1] = name .. " #" .. i .. ": a " .. type(t) end
    end
    local ok, t = pcall(W.Joined, s)
    if not ok then probs[#probs + 1] = "Joined #" .. i .. ": " .. tostring(t) end
    if t and string.find(t, "Zorp", 1, true) and not string.find(s, "Zorp", 1, true) then probs[#probs + 1] = "Joined #" .. i .. ": made up" end
end
local f = CreateFrame("Frame", "OneForAllCharsChaos", OneForAllFrame)
for i, v in ipairs({ odd[2], odd[6], odd[8], odd[14], odd[17], odd[20], odd[25], odd[29], 12, 0.5, odd[35] }) do
    local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetText(v)
end
local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
fs:SetText(nil)
return table.concat(probs, "; ")
"""


def _lp():
    """Leatrix Plus: the stand-in (tools/harness/lp/) with made-up Ukrainian in ns.LP: its panels (a late one and a hidden
    page shown), a glued tip hovered then hidden, a print of its own and one with a game name, so the module has
    changed texts. The tooltip is hidden as the game does, because U.TipLines leaves a shown tooltip as it is."""
    import flow_lp as F
    if not F.module_there():
        return None
    import chaos_lea_lang                   # the Language drop-down of Plus, Maps and Sounds shaken first (lesson 101)
    bad = chaos_lea_lang.shake()
    if bad:
        raise AssertionError(f"language drop-down shake ({len(bad)}): " + "; ".join(bad))
    c, M, _ = F.game()
    M.inject()
    c.lua.execute("local S = Leatrix_PlusStandIn S.Late() S.Panel() S.ShowPage() S.Hover(S.cb) GameTooltip:ClearLines() "
                  "GameTooltip:Hide() S.Print(S.T.say) S.PrintQuest('Zorp', 1)")
    M.wait(0.5)
    return c


def _lmaps():
    """Leatrix Maps: the stand-in (tools/harness/lm/) with made-up Ukrainian in ns.LM: a late panel, the pins' three tooltips
    filled (glued names, a level tail, a discovery body), the hover label and a print, so the module has changed texts."""
    import flow_lm as F
    if not F.module_there():
        return None
    c, M, _ = F.game()
    M.inject()
    c.lua.execute("local S = Leatrix_MapsStandIn S.Late() S.Panel() S.ShowPage() S.Hover(S.cb) GameTooltip:ClearLines() "
                  "GameTooltip:Hide() S.Print(S.T.say) "
                  "S.TipDungeon('Zorpwood Hollow', 12, 14) S.TipBoat('Zorpwood Hollow', 'Fizzle Marsh') S.TipLevel('Zorp Gardens') "
                  "S.TipDiscovery('Fizzle Marsh', 'Zorp Gardens') S.HoverLabel('Fizzle Marsh', true) S.ZoneLabel('Fizzle Marsh', 1, 10)")
    M.wait(0.5)
    return c


def _gtfo():
    import flow_gtfo as F
    return F.shown() if F.module_there() else None


def _uwu():
    """Forever UwU: the stand-in with its window built late (first open), the rows refreshed, the popup asked, the bubble
    and the counter drawn, so the module has changed texts on every kind of surface (Mochiy lines stay English)."""
    import flow_uwu as F
    if not F.module_there():
        return None
    c = F.shown()
    c.lua.execute("local S = ForeverUwUStandIn S.Open() S.ShowSounds() S.Refresh() S.Popup() S.Bubble() S.Counter(3)")
    c.H.uwu.wait(0.3)
    return c


def _gb():
    """Glowing Bars: the stand-in (tools/harness/gb) with its table, Profiles, Added spells and canvas shown and a
    notice of odd lines set (|-codes, a 300-character line, a lone colour code, no text), so the module has changed
    texts on every surface (the notice text object is shared; What's New stays English)."""
    import flow_gb as F
    if not F.module_there():
        return None
    c = F.shown()
    c.lua.execute('local S = GlowingBarsStandIn local long = string.rep("Plonk wobbly ", 24):sub(1, 300) '
                  'for _, t in ipairs({ "|cff", "|", "||c12345678||r", "|cffff8800|r", long, "|cffff8800" .. long .. "|r", '
                  '"\\n\\n", "|cffff8800Running low: |r" }) do pcall(S.Notice, { t, "|cffff8800" .. S.T.low .. ": Quix potion (1)|r" }) end')
    c.H.gb.wait(0.3)
    return c


def _ph():
    """PriceHead (the real pinned addon on tools/harness/ph/game.lua): an item tooltip drawn and then cleared (the cases
    fill GameTooltip with other code's lines), the profession window's line and the save prompt shown."""
    import os
    import flow_ph as F
    if not F.module_there() or not os.path.isdir(F.target_dir()):
        return None
    c = F.shown()
    c.lua.execute("GameTooltip:ClearLines() GameTooltip:Hide()")
    return c


def _wub():
    """Wuber (the real pinned addon on tools/harness/wub/before.lua) with its windows toured."""
    import flow_wub
    return flow_wub.shown()


def _ltg():
    """Last Target (the real pinned addon on tools/harness/ltg/game.lua): its window, guide and options page shown."""
    import flow_ltg
    return flow_ltg.shown()
