"""The mutants of flow_ofa.py's step 28 (OneForAll 6.13.0: books, quest prep, tracker), merged into
flow_ofa_mut.MUTANTS."""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # its 6.13.0 lines (Books.lua): the server flag's head, the book row, the place line, the dungeon lines, the root
    "flaghead": ("Routed.lua", ', "Server completion flag: " }', " }", 28),
    "bookrow": ("Screen.lua", "        if item == nil then item = ns.Words.BookRow(fs, s) end", "", 28),
    # its book row's name in a 300-wide box with no wrap (lesson 5, the self-test of 2026-12-11): too wide, English
    "bookfit": ("Fit.lua", "        return F.Room(fs, s, uk, box)\n    end\n    -- a rare tame",
                "        return true\n    end\n    -- a rare tame", 28),
    # its list's column heads (Caps.lua, the owner's shot of 2026-12-11): ours within its column; the holder's width;
    # lesson 5 again (2026-12-20): its arrow only on a column that has one, a right-aligned head as OneForAll's (999),
    # placed late: asked again, never a final no
    "headroom": ("CapsRoom.lua", "    local arrow = head and Arrow(parent) or 0\n", "    local arrow = ARROW\n", 28),
    "headwidth": ("Caps.lua", "    if Num(holder, \"GetWidth\") ~= w then holder:SetWidth(w) end\n", "", 28),
    "headopen": ("CapsRoom.lua", "        if head then return OPEN end\n", "", 28),
    "headlate": ("Caps.lua", "    if v == nil then Later(holder, r) return end\n",
                 "    if v == nil then v = false end\n", 28),
    "fitunknown": ("Fit.lua", "    if not room then return nil end\n", "    if not room then return false end\n", 28),
    "booksource": ("Books.lua", 'local book = okp and type(r) == "table" and rawget(r, "book")',
                   'local book = okp and type(r) == "table" and { name = s }', 28),
    "zonesub": ("Books.lua", "ROUTED[#ROUTED + 1] = ZoneSub\n", "", 28),
    "zonesubhalf": ("Books.lua", "    return Keep(s, rk and (lk .. DASH .. rk))\n",
                    "    return Keep(s, lk and (lk .. DASH .. (rk or r)))\n", 28),
    "zonesubgate": ("Books.lua", "    return places ~= nil and (places[s] or names[s]) == true\n", "    return false\n", 28),
    "dungeoned": ("Books.lua", "ROUTED[#ROUTED + 1] = Dungeoned\n", "", 28),
    "dungeonedhalf": ("Books.lua", "    return Good(uk, name) and uk or nil\n", "    return uk or name\n", 28),
    "preproot": ("Screen.lua", '"OneForAllQuestPrep", ', "", 28),
    # cost (lessons 12, 84): the old gate let every dashed line in; ZoneSub asked any; a missed book line asked again
    "widegate": ("Books.lua", "    local places, names = Books()\n    return places ~= nil and (places[s] or names[s]) == true\n",
                 '    return find(s, DASH, 1, true) ~= nil and not find(s, "[|%d]")\n', 28),
    "zonesubany": ("Books.lua", "    if not places or not places[s] then return nil end", "", 28),
    "bookmemo": ("Books.lua", "    local m = Memo(s)\n    if m ~= nil then return m end\n", "", 28),
    # its book tooltip's name and zone-alone lines (tooltip only)
    "booktip": ("Chat.lua", "    if uk == nil and W.BookTip then uk = W.BookTip(s) end\n", "", 28),
    "booktipzone": ("Books.lua", "or (place and J.Zone(s))", "", 28),
    # its tracker: the title's dungeon or wing, ready with its place, accept with its place; quest prep's zone headers
    "quests": ("Books.lua", "ROUTED[#ROUTED + 1] = Quests\n", "", 28),
    "wing": ("Books.lua", '    if not uk and find(name, ": ", 1, true) and J.Place then uk = J.Place(name) end\n', "", 28),
    "tracked": ("Words.lua", "        if t ~= nil then return t or nil end\n", "", 28),
    "trackedplace": ("Books.lua", "    return zk and (wk .. \", \" .. zk) or nil\n", "    return wk .. \", \" .. (zk or zone)\n", 28),
    "acceptplace": ("Books.lua", "    if place and not pk then return false end\n", "", 28),
    "prepzone": ("Screen.lua", "        if item == nil then item = ns.Words.PrepZone(fs, s) end", "", 28),
    "prepzonerow": ("Books.lua", 'or rawget(r, "e") ~= nil then return nil end', "then return nil end", 28),
}
