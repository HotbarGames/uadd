"""The mutant list of flow_gq_specs.py: CUTS (cut name -> module file, old text, new text, the step that must fail)."""

SP, LC, MD = "Specs.lua", "Locale.lua", "Module.lua"
CUTS = {
    "block": (LC, "pcall(Lc.block or Ours, key)", "pcall(Ours, key)", "sp1"),
    "install": (MD, "    U.SafeCall(ns.Specs.Install)\n", "", "sp1"),
    "noword": (SP, " or NO_WORD[en] then return nil end", " then return nil end", "sp2"),
    "sig": (SP, "    if sig ~= last then\n", "    if false then\n", "sp3"),
    "frame": (SP, "    if now and decided.at == now then", "    if false then", "sp3"),
    "sync": (MD, "    U.SafeCall(ns.Specs.Sync)  ", "  ", "sp4"),
    "restore": (MD, "    U.SafeCall(ns.Specs.Restore)\n", "", "sp4"),
    "spoil": (SP, "    if Spoils(key) then spoiled = true end\n", "", "sp5"),
    "rerun": (SP, '        sp, r = Build("en", nil, own, ...)\n', "", "sp6"),
    "hookerr": (SP, "    Fault(r)\n    spoiled = true\n", "    Fault(r)\n", "sp7"),
    "pref": (LC, 'if ours and type(s) == "string" and s:find("p", 1, true) then pkeys[key], ours = ours, nil end',
             "", "sp8"),
    # wraps each part once ever: on after a later wrapper, ours is not on top again
    "ontop": (SP, '        if type(cur) == "function" and not under[cur] then\n            local mine = Make(p[3])\n'
              '            under[mine] = cur\n            t[p[2]] = mine\n',
              '        if type(cur) == "function" and not under[cur] and not (Sp.made or {})[p[2]] then\n'
              '            local mine = Make(p[3])\n            under[mine] = cur\n            t[p[2]] = mine\n'
              '            Sp.made = Sp.made or {}; Sp.made[p[2]] = true\n', "sp9"),
    "screen": ("Screen.lua", "        local o = ns.Specs.Label(v, toEnglish)\n", "        local o = v\n", "halves"),
    # its off-level rank templates, whose last slot holds a rolled suffix's English name
    "offhi": (SP, ', ["L.2410376d"] = true', "", "sp12"),
    "offlo": (SP, ', ["L.a9d26759"] = true', "", "sp12"),
    "offroll": (SP, ', ["L.035d88f4"] = true', "", "sp12"),
}
