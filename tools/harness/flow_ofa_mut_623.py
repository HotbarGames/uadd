"""The mutants of flow_ofa.py's steps 33 to 35 (OneForAll 6.23.0), merged by flow_ofa_mut_sets.py."""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # a source's "not now" (Later.lua, Trained.lua, Screen.lua)
    "latemiss": ("Screen.lua", "        if not uk and ns.Later.Miss(fs, s) then return nil, false end\n", "", 33),
    "latefalse": ("Screen.lua", "if item == false then ns.Later.Miss(fs, s) return nil, false end", "", 33),
    "latenote": ("Later.lua", "if ok and wait == true then P.late = true end", "", 33),
    "latefight": ("Later.lua", "if U.AfterCombat(Tick) then armed = true return end", "", 33),
    "latetries": ("Later.lua", "RETRY, TRIES = 3, 10", "RETRY, TRIES = 3, 1000", 33),
    "lateask": ("Joined.lua", "W.Late(pcall(route, p, id))", "pcall(route, p, id)", 33),
    "trainedid": ("Trained.lua", 'J.Spell(s, okn and s == name and rawget(r, "id") or nil)', "J.Spell(s)", 33),
    "trainedidrow": ("Trained.lua", "local uk = J.Spell(head, id)", "local uk = J.Spell(head)", 33),
    "booksfour": ("Books.lua", "ROUTED[#ROUTED + 1] = Four\n", "", 28),
    # its gear set texts (SetWords.lua), each reader, each name as typed
    "settip": ("SetWords.lua", "table.insert(ROUTED, 1, Tip)\n", "", 34),
    "settipgate": ("SetWords.lua", "    if sub(s, 1, #NAMES) == NAMES then return true end\n", "", 34),
    "settipnames": ("SetWords.lua", "local head = Sets(names) and P.Exact(SET)", "local head = P.Exact(SET)", 34),
    "setguard": ("SetWords.lua", "table.insert(ROUTED, 1, Guard)\n", "", 34),
    "setswitch": ("SetWords.lua", "table.insert(ROUTED, 1, Switch)\n", "", 34),
    "setputset": ("SetWords.lua", "return what and IsSet(x) and Fill(", "return what and Fill(", 34),
    "setdone": ("SetWords.lua", 'return IsSet(x) and Fill(DONE .. "%s"', 'return Fill(DONE .. "%s"', 34),
    "setanswer": ("Screen.lua", "if uk and ns.SetWords.Answer(fs, s) then keep = false end", "", 34),
    "setanswerback": ("SetWords.lua", 'if type(f) == "table" and rawget(f, "text") == stand then f.text = fs end', "", 34),
    "setanswerheld": ("SetWords.lua", "return r and t == r.uk and r.en or t", "return r and r.uk or t", 34),
    "setrow": ("SetWords.lua", 'if b ~= nil and rawget(rows[i], "set") == b then return false end', "", 34),
    "setpeople": ("SetWords.lua", "find(path, PAGE_FONT, 1, true) then return false end", "false then return false end", 34),
    "setpeoplefont": ("SetWords.lua", "find(path, PAGE_FONT, 1, true) then return false end", "true then return false end", 34),
    "setroot": ("Screen.lua", '    "OneForAllGearSwitch", ', "    ", 34),
    "setnote": ("Born.lua", 'or ((w or f:GetWidth()) == 320 and', "or (false and", 34),
    # the review of 2026-12-29 (flow_ofa_again.lua): the same question again; each kind of name that waits
    "askedagain": ("Screen.lua", "ns.SetWords.Answer(fs, s) then keep = false end", "ns.SetWords.Answer(fs, s) then keep = nil end", 35),
    "waititem": ("CodeText.lua", "if ok and wait == true then H.waits = H.waits + 1 end", "", 35),
    "waitlink": ("CodeText.lua", "        if wait == true then H.waits = H.waits + 1 end", "", 35),
    "waitspec": ("Gear.lua", "if ok and later then P.late = true end", "", 35),
    "waitcount": ("Later.lua", "if not P.late and P.waits == mark then", "if not P.late then", 35),
}
