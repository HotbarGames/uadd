"""The mutants of flow_ofa.py's step 32 (its player tooltip lines, map pins and trainer row: PlayerTip.lua), merged into
flow_ofa_mut.MUTANTS."""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # the readers: all of them, one part unknown, by its source, the age, the wing, the quest's own route
    "ptipreader": ("PlayerTip.lua", "    if kind then return Read[kind](s) end\n", "", 32),
    "ptipspecsource": ("PlayerTip.lua", "if not name or not IsTree(name) then", "if not name then", 32),
    "ptipspechalf": ("PlayerTip.lua", '    return uk and (uk .. " " .. nums) or false\n',
                     '    return (uk or name) .. " " .. (uk and nums or "(x)")\n', 32),
    "ptipage": ("PlayerTip.lua", '" " .. DAY .. ")|r")', '" d)|r")', 32),
    "ptipwing": ("PlayerTip.lua", "local uk = name and J.Place(name)", "local uk = name and W.Dungeon(name)", 32),
    "ptipquest": ("PlayerTip.lua", "local route = U.UALL and U.UALL.Quest",
                  "local route = U.UALL and function(_, n) return U.UALL.Item(n) end", 32),
    # the cheap gate: ours let in, nothing else
    "ptipgate": ("PlayerTip.lua", "(headed ~= nil and headed(s)) or Shape(s) ~= nil end", "headed(s) end", 32),
    "ptipwidegate": ("PlayerTip.lua", 'return find(s, "^%d", #SCORE + 3) and "score" or nil end\n    if z == 41 then return '
                     'find(s, "^%u[%a ]* %(%d+/%d+/%d+%)$") and "spec" or nil end',
                     'return "score" end\n    if z == 41 then return "spec" end', 32),
    # the lines it writes over: watched, by its field, by its files, the hold key, the font, the clear
    "ptipwatch": ("Chat.lua", "    if uk ~= nil then W.PlayerTip.Watch(s) end", "    if false then W.PlayerTip.Watch(s) end", 32),
    "ptipfrom": ("PlayerTip.lua", " or not U.CalledFrom(FROM) then return end", " then return end", 32),
    "ptipheld": ("PlayerTip.lua", " or not ns.WordsWanted()", "", 32),
    "ptipfont": ("PlayerTip.lua", "not (U.OwnCyr(fs) or U.CyrFix(fs, kept))", "false", 32),
    "ptipclear": ("Chat.lua", "    U.SafeCall(W.PlayerTip.Install) ", "    --", 32),
    "ptipunfix": ("PlayerTip.lua", "        U.CyrUnfix(fs, kept)\n", "", 32),
    "ptipcheap": ("PlayerTip.lua", "    if not field or rawget(tip, field) ~= i or not ns.WordsWanted() or not U.CalledFrom(FROM)",
                  "    if not U.CalledFrom(FROM) or not field or rawget(tip, field) ~= i or not ns.WordsWanted()", 32),
    # its map pin's subzone alone (Books.lua)
    "ptipsubzone": ("Books.lua", "                if sz then places[sz] = true end ", "                --", 32),
}
