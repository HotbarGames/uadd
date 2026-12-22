"""The mutants of flow_ofa.py's step 24 (Cards.lua: its small windows outside the main one), merged into
flow_ofa_mut.MUTANTS."""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # the 2026-12-04 missed log (Cards.lua): buff card titles, the weapon line, loot feed skill-ups, the flight place
    "cards": ("Screen.lua", "        if item == nil then item = ns.Words.Cards(fs, s) end", "", 24),
    "cardsub": ("Cards.lua", "    if uk == nil then uk = W.BuffSub(fs, s) end\n", "", 24),
    "cardfeed": ("Cards.lua", "    if uk == nil then uk = W.FeedSkill(fs, s) end\n", "", 24),
    "cardflight": ("Cards.lua", "    if uk == nil then uk = W.FlightDest(fs, s) end\n", "", 24),
    "cardfield": ("Cards.lua", "rawget(c, field) ~= fs then", "false then", 24),
    "cardroom": ("Cards.lua", "if ns.Fit.Room(fs, s, uk, ns.Fit.Known(cw, cw - LEFT - Zz(c))) then T.Done(fs) return uk end",
                 "do T.Done(fs) return uk end", 24),
    # the owner's game of 2026-12-20 (U.Lost "width"): the snooze button's room only while it shows, and a "too wide"
    # asked again once QoL.lua checkBuffs has laid the card out (its SetText comes first)
    "cardzz": ("Cards.lua", "return (ok and shown == false) and 0 or ZZ", "return ZZ", 24),
    "cardwidewait": ("Cards.lua", "T.Done(fs) return uk end\n    Later(fs, s)\n", "T.Done(fs) return uk end\n", 24),
    "cardsubroom": ("Cards.lua", "return ns.Fit.Take(fs, s, line, ns.Fit.Known(cw, cw - LEFT - 4))", "return line", 24),
    "cardfeedroom": ("Cards.lua", 'return ns.Fit.Take(fs, s, uk .. " " .. rank, Self(fs))', 'return uk .. " " .. rank',
                     24),
    "cardflightroom": ("Cards.lua", "    return ns.Fit.Take(fs, s, uk, Self(fs))\n", "    return uk\n", 24),
    # lesson 5 again (2026-12-20): its place painted before its width: asked again after the SetWidth (Fit.Again)
    "flightagain": ("Fit.lua", '        pcall(hooksecurefunc, fs, "SetWidth", OnWidth)\n', "", 24),
    # the owner's shot of 2026-12-10: its flight bar's "Next: <stop>" line, and a stop the sources know as "The <stop>"
    "flightnext": ("Cards.lua", "    if uk == nil then uk = W.FlightNext(fs, s) end\n", "", 24),
    "stopthe": ("Cards.lua", "    return J.Zone(THE .. p) or J.Text(THE .. p)\n", "    return nil\n", 24),
    # "To <stop>, <zone>" (2026-12-10): its form, whole taxi name, taxi alias, dock fit, dock rows' short word
    "tostop": ("Routed.lua", ' or find(s, "^To %u[%a\' %-]*%a, %u[%a\' %-]*%a$")', "", 24),
    "placewhole": ("Routed.lua", "    return J.Zone(x) or (AS_TAXI", "    return (AS_TAXI", 24),
    "astaxi": ("Routed.lua", " or (AS_TAXI[x] and J.Zone(AS_TAXI[x]))", "", 24),
    "tofit": ("Fit.lua", "        return F.Room(fs, s, uk, box)\n    end\n    if not (W.IsPetZone",
              "        return true\n    end\n    if not (W.IsPetZone", 24),
    "dockto": ("Cards.lua", "    local uk = W.DockTo(fs, s)\n", "    local uk = nil\n", 24),
    "dockrow": ("Cards.lua", "        if l == fs then return true end\n", "        do return true end\n", 24),
    "cardextra": ("Cards.lua", "if not code or not EXTRA[code] or n > 12 then", "if not code or n > 12 then", 24),
    # the owner's shot of 2026-12-16 («Основна рука  сплив»): its weapon line one sentence, single-spaced
    "subgap": ("Cards.lua", '{ Upper(handUk), ": ", Lower(state), clock }', '{ Upper(handUk), "  ", state, clock }', 24),
    # the owner's shot of 2026-12-17 ("Minor Wizard Oil" English): a title's "not now" asked again
    "cardwait": ("Cards.lua", "        if later then Later(fs, s) end\n", "", 24),
    # lesson 108: why its title ended English, saved while /uadd missed on (route, width)
    "cardlost": ("Cards.lua", 'U.Lost("oneforall", s, later and "later" or "route", fs)', "local _ = later", 24),
    "cardlostwide": ("Fit.lua", "    if v ~= true then F.Lost(fs, s, w, room, en) end\n", "", 24),
    "lostpx": ("Lost.lua", '    if type(px) ~= "table" then return nil end\n', "    do return nil end\n", 24),
    # the owner's shot of 2026-12-20 ("Minor Wizard Oil" English with ClassicUA on): the item's id for ClassicUA's API
    "cardid": ("Cards.lua", "        local ok, v = pcall(P.Item, s, id)\n", "        local ok, v = pcall(P.Item, s)\n", 24),
    "cardidname": ("CardWait.lua", 'and n ~= "" and n ~= en then return nil end', 'and n == "" then return nil end', 24),
    # the owner's shot of 2026-12-20 (the zone line English): with no time under its clock, up to its button
    "flightzone": ("Cards.lua", "    local room = not a and R.Room(bar)\n", "    local room = nil\n", 24),
    "flightwide": ("FlightRoom.lua", "if room and room ~= Num(fs, \"GetWidth\") then", "if false then", 24),
    "flightback": ("FlightRoom.lua", "        if base and base > 0 then Set(fs, base) end\n", "", 24),
    "flighttime": ("FlightRoom.lua", "if now == e.uk and ns.On() and NoTime(e.bar) then",
                   "if now == e.uk and ns.On() then", 24),
    # lesson 53 again (2026-12-22): a title redrawn while its card has no buff (released while hidden) is not kept
    "cardhidden": ("Cards.lua", "    if c == false then return false end            -- a title with no buff now", "    --", 24),
    "subextragap":("Cards.lua", 'out[n + 1], out[n + 2], out[n + 3], out[n + 4] = ", ", code, uk, "|r"',
                    'out[n + 1], out[n + 2], out[n + 3], out[n + 4] = "  ", code, uk, "|r"', 24),
}
