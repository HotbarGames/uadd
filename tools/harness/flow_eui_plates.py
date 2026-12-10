"""Mutants of flow_eui.py for its enemy nameplates (UADD_EllesmereUI/Plates.lua, flow_eui9.lua steps 17-18) and
the font pick wrap (Fonts.lua, lesson 85): (file, its fix, the cut, the step that must fail)."""

PLATE_MUTANTS = {
    # its enemy nameplates (Plates.lua, flow_eui9.lua): no wrap (NPC English); the player and pet tests cut (lesson
    # 13); ours while held; off keeps our wrap; a wait kept; the font test cut (boxes); the last-text compare cut; the
    # whole-name test cut (a cut name ours)
    "plate-wrap": ("Plates.lua", "    host.SetNameElementText = mine\n", "", 17),
    "plate-player": ("Plates.lua", '    if UnitIsPlayer(unit) then return false end\n    local pc = rawget(_G, "UnitPlayerControlled")\n',
                     "    local pc = nil\n", 17),     # a player is player-controlled too: both tests out
    "plate-pet": ("Plates.lua", '    if type(pc) == "function" and pc(unit) then return false end\n', "", 17),
    "plate-held": ("Plates.lua", "    if not ns.WordsWanted() or type(unit)", "    if not ns.On() or type(unit)", 17),
    "plate-off": ("Plates.lua", "        host.SetNameElementText = orig\n", "", 17),
    "plate-wait": ("Plates.lua", "        if wait then return nil end", "        if wait then got = nil end", 17),
    "plate-font": ("Plates.lua", "    if not fontCyr[fs] then return nil end\n", "", 17),
    "plate-last": ("Plates.lua", "    if lastEn[fs] == name then", "    if false then", 17),
    "plate-whole": ("Plates.lua", "    return UnitName(unit) == name\n", "    return true\n", 17),
    # a "no" kept for good (no source yet); lesson 85: on again takes another's wrap over ours (a loop); the guard
    # against a call back into ours cut; "on" writes each plate twice
    "plate-nokeep": ("Plates.lua", "    if uk == false and GetTime() >= (noUntil[fs] or 0) then uk = nil end\n", "", 17),
    "plate-chain": ("Plates.lua", "    if inChain then return end", "    if false then return end", 18),
    "plate-loop": ("Plates.lua", "    if depth > 0 then", "    if false then", 18),
    "plate-sync": ("Plates.lua", "    inChain = true\nend", "    inChain = true\n    P.Sync()\nend", 18),
    "font-chain": ("Fonts.lua", "    if chained[name] then return end", "    if false then return end", 18),
}
