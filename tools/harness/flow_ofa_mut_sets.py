"""The mutants of flow_ofa.py's step 27 (OneForAll 6.11: gear sets and Reals), merged into flow_ofa_mut.MUTANTS."""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # its 6.11 gear sets (Sets.lua, Gear.lua's set line, Screen.lua's Lookup)
    "setsbetter": ("Sets.lua", "ROUTED[#ROUTED + 1] = Better\n", "", 27),
    "setsbetteritem": ("Sets.lua", "not find(uk, CYR) then return false end", "not find(uk, CYR) then uk = name end", 27),
    "setsbettergate": ("Sets.lua", "    if sub(s, 1, #BETTER) == BETTER then return true end\n", "", 27),
    "setspair": ("Gear.lua", "(Label(name) or (W.SetPair and W.SetPair(name, Label)))", "Label(name)", 27),
    "setspairset": ("Sets.lua", "if not t or not IsSet(set) then return nil end", "if not t then return nil end", 27),
    "setspairlong": ("Gear.lua", "if not e or e > 140 then return nil end", "if not e or e > 75 then return nil end", 27),
    "setspairgate": ("Gear.lua", 'find(sub(s, 1, 144), ":|r ", 11, true)', 'find(sub(s, 1, 80), ":|r ", 11, true)', 27),
    "setstext": ("Screen.lua", "local item = ns.Words.SetText(fs, s)", "local item = nil", 27),
    "setsrowname": ("Sets.lua", '        if rawget(p, "name") == fs then return false end\n', "", 27),
    "setsrowtyped": ("Sets.lua", 'if rawget(p, "sub") == fs and Typed(s) then return false end', "", 27),
    "setsgreen": ("Sets.lua", "and Typed(sub(s, #GREEN + 1, -3)) then return false end", "and false then return false end", 27),
    "setsbeside": ("Sets.lua", "if IsSet(s) and Beside(fs, p) then return false end", "", 27),
    "setsbesideline": ("Sets.lua", 'return ok2 and Kind(line, p) == "FontString"', "return true", 27),
    "setsbarcell": ("Sets.lua", "    local bar = BarCell(p, fs, s)\n", "    local bar = nil\n", 27),
    "setspicked": ("Sets.lua", "    if bar == nil then bar = Picked(p, fs, s) end\n", "", 27),
    "setspickedset": ("Sets.lua", "local lab = IsSet(set) and W.GearLabel", "local lab = W.GearLabel", 27),
    "setsnamed": ("Sets.lua", "ROUTED[#ROUTED + 1] = Named\n", "", 27),
    "setsnamedset": ("Sets.lua", '{ "Delete the gear set \\"%s\\"?", IsSet }',
                     '{ "Delete the gear set \\"%s\\"?", function() return true end }', 27),
    "setsmacro": ("Sets.lua", "(IsSet(sub(x, #CMD + 1)) or", "(true or", 27),
    "setstyped": ("Sets.lua", 'if type(name) == "string" and string.lower(sub(name, 1, #x)) == x then',
                  'if type(name) == "string" then', 27),
    "setslist": ("Sets.lua", "        if not IsSet(name) then return false end\n", "", 27),
    "setshead": ("Sets.lua", "ROUTED[#ROUTED + 1] = Head\n", "", 27),
    "setsheadclass": ("Sets.lua", "local uk = t and W.Pieces.Class(cls)", "local uk = t and (W.Pieces.Class(cls) or cls)", 27),
    "setsoption": ("Sets.lua", "table.insert(ROUTED, 1, Option)", "local _ = Option", 27),
    "setsoptionset": ("Sets.lua", "    if not IsSet(set) then return nil end\n", "", 27),
    "setsoptionlabel": ("Sets.lua", "local lab = W.GearLabel and W.GearLabel(sub(s, 1, a - 1))", "local lab = sub(s, 1, a - 1)", 27),
    # its Reals (Reals.lua): the token's name by the Item route, only that name; the rewards line, both parts or English
    "realsname": ("Screen.lua", "if item == nil then item = ns.Words.RealsName(fs, s) end", "", 27),
    "realstoken": ("Reals.lua", "if s == NAME then return true end", "if s then return true end", 27),
    "realsmiss": ("Reals.lua", "or not find(uk, CYR) then return false end", "then return uk end", 27),
    "realsroute": ("Reals.lua", "W.ROUTED[#W.ROUTED + 1] = Rewards", "", 27),
    "realshead": ("Reals.lua", "if not uk then return false end", "if not uk then uk = head end", 27),
}
from flow_ofa_mut_623 import MUTANTS as _623  # noqa: E402  steps 33, 34 (6.23.0: Later.lua, SetWords.lua)
MUTANTS.update(_623)
