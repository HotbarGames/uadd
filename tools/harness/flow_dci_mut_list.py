"""The mutant list of flow_dci_mut.py: NEW (step name -> step function in its STEPS_LUA) and MUTANTS (cut name ->
module file, old text, new text, the step that must fail)."""
NEW = {
    "m1 the player's profile name stays as typed": "profiles",
    "m2 a game global ours only while Latin": "global",
    "m3 the ignored items window made late is ours": "late",
    "m4 another owner's tooltip line costs no Translate": "maybe",
    "m5 after the off for errors, on: its hooks give ours again": "guard",
    "m6 no font of ours: the English stays": "readback",
    "m7 a secret text: no Translate, nil": "secret",
    "m8 a name cut short keeps the line English": "short",
    "m9 two blocks, one unknown: whole English": "blocks",
    "m10 a name known later: ours then": "later",
    "m11 off: its English back": "remove",
    "m12 held: the English in our font, its record kept": "held",
    "m13 another addon's Ukrainian at off, then English: its own font, no record": "foreign",
    "m14 the Soul Shards chat line and question: ours with their counts": "shards",
}
S = list(NEW)

MUTANTS = {
    "skip": ("Screen.lua", "local SKIP = { DCI_ProfileSelect = true, DCI_ProfileName = true }", "local SKIP = {}", S[0]),
    "global": ("Words.lua", "            if find(g, CYR) then return nil end\n", "", S[1]),
    "later": ("Screen.lua", "    end\n    S.Later()\nend", "    end\nend", S[2]),
    "maybe": ("Words.lua", "function W.Maybe() return ns.Screen ~= nil and ns.Screen.OwnsTip() end",
              "function W.Maybe() return true end", S[3]),
    "guard": ("Screen.lua", "local OnSet = ns.Guard(function(self) Apply(self) end)",
              'local OnSet = U.Safe("dci", function(self) Apply(self) end)', S[4]),
    "readback": ("Screen.lua", "        Put(fs, uk)\n        if Font(fs) then", "        Put(fs, uk)\n        if true then", S[5]),
    "plainapply": ("Screen.lua", "    t = U.Plain(t)\n    local r = rec[fs]", "    local r = rec[fs]", S[6]),
    "plainwords": ("Words.lua", "    s = U.Plain(s)\n", "", S[6]),
    "cutlink": ("Slots.lua", '    if not e or sub(x, e - 3, e - 1) == "..." then return nil end',
                "    if not e then return nil end", S[7]),
    "cutname": ("Slots.lua", 'sub(x, -3) == "..." or ', "", S[7]),
    "blocks": ("Words.lua", "        if not uk then return nil end\n        out[#out + 1] = uk",
               "        out[#out + 1] = uk or part", S[8]),
    "asked": ("Words.lua", "    if not asked then", "    if true then", S[9]),
    "remove": ("Module.lua", "    U.SafeCall(ns.Screen.Remove)\n", "", S[10]),
    # the module gives the font back on the hold key (the old rule, forced past the core's keep)
    "holdback": ("Screen.lua", "    if not fonted[fs] or U.FontsKept(fs) then return end\n"
                 "    if A and A.Back then pcall(A.Back, fs) end\n",
                 "    if not fonted[fs] then return end\n    if A and A.Back then pcall(U.FontsForced, A.Back, fs) end\n",
                 S[11]),
    "record": ("Screen.lua", "    if not (A and A.Original and A.Original(fs)) then fonted[fs] = nil end\n",
               "    fonted[fs] = nil\n", S[12]),
    # the numbers inside a text as slots (the chat line), the whole question before its blocks, its popup name
    "numbered": ("Slots.lua", "    return Numbered(s, d)\nend", "    return nil\nend", S[13]),
    "wholeblock": ("Words.lua", "    local whole = Exact(s) or Sl.Numbered(s, 0)\n", "    local whole = nil\n", S[13]),
    "shardpop": ("Module.lua", "[POPUP] = true, [SHARDS] = true", "[POPUP] = true", S[13]),
}
