"""The mutants of flow_ofa.py: each cuts one fix out of UADD_OneForAll (or the core) in memory, and its step
must fail (flow_ofa.mutants, run with --prove)."""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "font": ("Screen.lua", "font = true,", "font = false,", 1),
    "remove": ("Module.lua", "    U.SafeCall(Screen.Remove)\n", "", 3),
    "late": ("Screen.lua", 'prefix = "OneForAll",', 'prefix = "NoSuchPrefix",', 4),
    "chat": ("Chat.lua", "    U.SafeCall(Chat().Install)\n", "", 5),
    "from": ("Chat.lua", "from = FROM,", "", 6),
    "profile": ("Screen.lua", "if not s or ProfileName(s) then", "if not s then", 7),
    "skip": ("Screen.lua", 'local SKIP_PREFIX = { "OneForAllMapPin", "OneForAllTrainerScanTip", "OneForAllWhatsNew", '
             '"OneForAllNewsShot" }',
             "local SKIP_PREFIX = {}", 8),
    "lang": ("Module.lua", 'ofaEnglish = OfaLanguage() == "enUS"', "ofaEnglish = true", 10),
    "hints": ("Screen.lua", "    hints = true,", "    hints = false,", 11),
    "signed": ("Words.lua", " or Signed(one) then", " then", 11),
    "joined": ("Words.lua", "return Atom(s) or (W.Joined and W.Joined(s))\n", "return Atom(s)\n", 12),
    "routed": ("Words.lua", "    if W.Routed then\n", "    if false then\n", 13),
    "unknown": ("Words.lua", "if uk ~= nil then return uk or nil end", "if uk then return uk end", 13),
    "spell": ("Routed.lua", "Decide(s, #CAST + 1, #s, Spell)", "Decide(s, #CAST + 1, #s, P.Item)", 13),
    "players": ("Joined.lua", ', ["Guild:"] = Players, ["Twinks:"] = Players }', " }", 13),
    "levelhead": ("Routed.lua", "    return LevelHead(s)\n", "    return false\n", 13),
    "heads": ("Words.lua", " or (W.Headed ~= nil and W.Headed(s))", "", 13),
    "named": ("Joined.lua", "return Named(s) or Tag(s)", "return Tag(s)", 13),
    # a "not now" from the name sources is never kept (step 13 "target: a long NPC name that must wait": a name Kept
    # does not take, so only Ask marks it asked)
    "npcwait": ("Joined.lua", 'find(p, "%s$") then return nil end\n    P.asked = true',
                'find(p, "%s$") then return nil end\n    local _ = true', 13),
    "tag": ("Joined.lua", " or Tag(s) or Slash(s)", " or Slash(s)", 13),
    "slash": ("Joined.lua", " or Slash(s) or Joined(s)", " or Joined(s)", 13),
    # the 2026-11-29 missed log: "To <zone>", "Library Book (Book)", "<place>, <zone>", the quest counters, a wing
    # in the sources' dash form, a place only the Text route names
    "to": ("Routed.lua", "Coins, To, Book, Node }", "Coins, Book, Node }", 13),
    "book": ("Routed.lua", "To, Book, Node }", "To, Node }", 13),
    "node": ("Routed.lua", "Book, Node }", "Book }", 13),
    "nodehead": ("Routed.lua", " or find(s, NODE) then return true end", " then return true end", 13),
    "counthead": ("Routed.lua", 'if find(s, "^%d+ quests completed of %d") or ', "if ", 13),
    # its talent tooltip's "Rank 0/5" (6.5.0): a %d template's line passes the cheap gate
    "numhead": ("Routed.lua", 'and ns.OFA["Code." .. U.Hash((s:gsub("%d+", "%%d")))] then', "and false then", 13),
    # its 6.5.0 gear tooltip (UI/GearValue.lua): the reader, its gate, a profile the player named, the item note
    "gear": ("Gear.lua", "ROUTED[#ROUTED + 1] = Gear\n", "", 13),
    "geargate": ("Gear.lua", "return (headed ~= nil and headed(s)) or Gated(s)", "return headed(s)", 13),
    "geartyped": ("Gear.lua", "    if Typed(name) then return name end\n", "", 13),
    "gearsense": ("Gear.lua", "if SENSE[en] then return Gloss(SENSE[en]) end", "", 13),
    "gearnote": ("Gear.lua", 'if c == "  " then return Note(s) or Bonus(s) end', 'if c == "  " then return Bonus(s) end', 13),
    "counts": ("Routed.lua", 'TO, BOOK, "Completed: ", "Available: ",', "TO, BOOK,", 13),
    "plannerhead": ("Routed.lua", '"Sources: ", "Suggested: ", "Cheap Upgrades: ", ', "", 13),
    "dash": ("Joined.lua", "return Zone(p) or Zone(dash) or Text(p) or Text(dash)", "return Zone(p) or Text(p)", 13),
    "placetext": ("Joined.lua", "and (Zone(p) or Text(p)) or nil", "and Zone(p) or nil", 13),
    "age": ("Joined.lua", " or Age(s) or Spot(s) end", " or Spot(s) end", 13),
    "spot": ("Joined.lua", " or Spot(s) end", " end", 13),
    "hidden": ("Screen.lua", "    return Hidden(f)\n", "    return false\n", 14),
    "showwalk": ("Screen.lua", "if f:IsShown() then pcall(S.W.Walk, f) end", "if f:IsShown() then pcall(S.W.Later) end", 14),
    "rehook": ("Screen.lua", 'if seen == nil or (seen and f:GetScript("OnShow") ~= seen) then', "if seen == nil then", 14),
    "typed": ("Screen.lua", "        if Typed(s) then return nil, false end\n", "", 14),
    "tabhold": ("Screen.lua", 'U.OnOriginal(function() if ns.On() then Queue() end end, "OneForAll tabs")', "local _ = 0", 14),
    "dressed": ("Words.lua", "P.Exact(s) or Dressed(s)", "P.Exact(s)", 14),
    "tabs": ("Screen.lua", "        if uk then TabName(fs) end\n", "", 14),
    # 6.7.1 BiS rows in item tooltips (the 2026-12-02 missed log, step 13): its two readers, its gate, the spec set
    "bisall": ("Bis.lua", "ROUTED[#ROUTED + 1] = All\n", "", 13),
    "bisspec": ("Bis.lua", "ROUTED[#ROUTED + 1] = Spec\n", "", 13),
    "bisgate": ("Bis.lua", "return (headed ~= nil and headed(s)) or Gated(s)", "return headed(s)", 13),
    "bislisted": ("Bis.lua", "    if not Listed(spec, cls) then return nil end\n", "", 13),
    # 6.3.0 pages (step 15): the tooltip heads, and each route of Routed.lua for their glued lines
    "gatherheads": ("Routed.lua", '"Needs skill ", "Keep about ", "Apprentice (", "Journeyman (", "Expert (", "Artisan (",',
                    "", 15),
    "cook": ("Routed.lua", "Recipe, Cook, Beasts, Rank, Hint, Coins, To", "Recipe, Beasts, Rank, Hint, Coins, To", 15),
    "beasts": ("Routed.lua", "Recipe, Cook, Beasts, Rank, Hint, Coins, To", "Recipe, Cook, Rank, Hint, Coins, To", 15),
    "rank": ("Routed.lua", "Beasts, Rank, Hint, Coins, To", "Beasts, Hint, Coins, To", 15),
    "hint": ("Routed.lua", "Beasts, Rank, Hint, Coins, To", "Beasts, Rank, Coins, To", 15),
    "coins": ("Routed.lua", "Beasts, Rank, Hint, Coins, To", "Beasts, Rank, Hint, To", 15),
    # core UADD/Font.lua (lesson 44): a label set by hand gets the Cyrillic file by hand
    "own": ("Font.lua", 'if type(was) ~= "table" or U.Locked(fs) or (U.BoxBad and U.BoxBad(fs)) then return false end',
            "do return false end", 11),
    # core UADD/FontReadBack.lua (lesson 48): its LayoutTabs set our file read back; off and held still give its own
    # off, then on, with the page open (step 16): the deeper walk, and a walk of the open kept pages on each on
    "depth": ("Screen.lua", "    depth = 30,\n", "", 16),
    "onwalk": ("Screen.lua", "    if ns.On() then OpenPages() end\n", "", 16),
    # Hunter Pets > Rare Tames (step 16): its glued row, its zone label
    "tame": ("Tames.lua", "ROUTED[#ROUTED + 1] = Tame\n", "", 16),
    "tamezone": ("Pets.lua", "ROUTED[#ROUTED + 1] = PetZone\n", "", 16),
    # Hunter Pets > Families (step 17, the owner's shot 2026-11-28): small-caps titles, families, abilities, diets,
    # tame rows, every zone of its pet data with its tag
    "smallcaps": ("Caps.lua", "        ui.SmallCaps = t.by[cur] or Make(t, cur)\n", "", 17),
    "capsfont": ("Caps.lua", "        if not U.CyrFix(fs, kept) then r.bad = true return nil end\n", "", 17),
    "capshold": ("Module.lua", "        U.SafeCall(Caps.Sync)                       -- its small-caps", "        --", 17),
    "capsoff": ("Caps.lua", "            tbl.SmallCaps = m.under\n", "", 17),
    # install/undo in any order (step 17 capsOrder): the swapped UI table, a call back through a wrapper set
    # after ours (without it: a stack overflow), off gives back what was right under ours, a wrapper that let go
    # of ours while on (one record for all our wraps: off gave theirs back), a base that leads back into ours
    "capstable": ("Caps.lua", "        local m = mine[tbl.SmallCaps]\n",
                  "        local m = tbl == UI() and mine[tbl.SmallCaps]\n", 17),
    "capsloop": ("Caps.lua", "        if depth > 0 or not ns.On() then\n", "        if not ns.On() then\n", 17),
    "capsback": ("Caps.lua", "            tbl.SmallCaps = m.under\n", "            tbl.SmallCaps = m.t.base\n", 17),
    "capsletgo": ("Caps.lua", "    local m = { t = t, under = under }\n",
                  "    local m = t.m or { t = t } t.m, m.under = m, under\n", 17),
    "capsbase": ("Caps.lua", "        if not t.base or not t.inside then t.base = cur end\n", "        t.base = cur\n", 17),
    "family": ("Pets.lua", "ROUTED[#ROUTED + 1] = Family\n", "", 17),
    "ability": ("Pets.lua", "ROUTED[#ROUTED + 1] = Ability\n", "", 17),
    "diet": ("Pets.lua", "ROUTED[#ROUTED + 1] = Diet\n", "", 17),
    "petzones": ("Pets.lua", "        if k == \"zone\" and type(v) == \"string\" then into[v] = true\n",
                 "        if false then\n", 17),
    "zonetag": ("Pets.lua", "    local word = TAGS[tag] and P.Exact(tag)\n", "    local word = nil\n", 17),
    "petgate": ("Pets.lua", "    return t ~= nil and t ~= false and (t.family[s] or t.ability[s]) == true\n",
                "    return false\n", 17),
    # the 2026-11-28 review (step 18): a twin wider than its English, its Where to tame row
    "capswide": ("Caps.lua", "    if Fit.Wider(w, holder:GetWidth()) then\n", "    if false then\n", 18),
    "where": ("Pets.lua", "table.insert(ROUTED, 1, Where)\n", "", 18),
    "families": ("Pets.lua", "ROUTED[#ROUTED + 1] = Families\n", "", 18),
    "fitzone": ("Screen.lua", "        if uk and not ns.Fit.Label(fs, s, uk) then return nil, keep end",
                "        if false then return nil, keep end", 18),
    "tamelevel": ("Routed.lua", '    if not x and find(inner, "^%d+%-?%d*$") then x = inner end\n', "", 17),
    "tametag": ("Tames.lua", "    local word = tag and TagWord(tag)\n", "    local word = nil\n", 16),
    # the 2026-11-28 missed log (step 16): its trainer tooltip, a zone and coordinates, a dungeon wing, the gate
    "trainer": ("Tames.lua", "ROUTED[#ROUTED + 1] = Trainer\n", "", 16),
    "zonexy": ("Tames.lua", "ROUTED[#ROUTED + 1] = ZoneXY\n", "", 16),
    "wing": ("Joined.lua", "        return Zone(p) or Zone(dash) or Text(p) or Text(dash)\n", "        return nil\n", 16),
    "tails": ("Routed.lua", '    if sub(s, -8) == " trainer" then return true end\n', "", 16),
    "about": ("Routed.lua", '    "About ", "Current size: ",\n', "", 16),
    "readback": ("FontReadBack.lua", "    for _, was in ipairs(take) do was.size, was.flags = size, flags end\n",
                 "", 14),
    # core UADD/Walk.lua (lesson 51): its "  ·  " in our file while held, swapped (U.Glue); released, ours again
    "glue": ("Walk.lua", "        GL.Watch(fs, key)   --", "        --", 15),
    "gluereal": ("Walk.lua", "return GL.Real(fs, U.Plain(t)), true", "return U.Plain(t), true", 15),
    # the owner's shot and missed log of 2026-11-29 (step 19, lesson 50): Rare Tames' data in its other forms
    "tametip": ("Rares.lua", "ROUTED[#ROUTED + 1] = TameTip\n", "", 19),
    "teach": ("Rares.lua", "ROUTED[#ROUTED + 1] = Teach\n", "", 19),
    "beastname": ("Rares.lua", "ROUTED[#ROUTED + 1] = Named\n", "", 19),
    "teachgate": ("Rares.lua", "find(s, TEACHES, 1, true) ~= nil or ns.OFA", "ns.OFA", 19),
    "numgate": ("Rares.lua", 'or ns.OFA["Code." .. U.Hash(LNumKey(s))] ~= nil', "or false", 19),
    "famgate": ("Rares.lua", "    if c and c <= 41 and t.family[sub(s, 1, c - 1)] then return true end\n", "", 19),
    "beastgate": ("Rares.lua", "    if #s <= 60 and t.beast[s] then return true end\n", "", 19),
    "beastset": ("Pets.lua", '        elseif k == "name" and type(v) == "string" then names[v] = true\n', "", 19),
    "npccase": ("Tames.lua", "    return Npc((p:gsub(\"'%u\", string.lower)))\n", "    return nil\n", 19),
    "wherebeast": ("Pets.lua", "W.Beast(sub(s, 1, g - 1)), PetZone(zone)", "J.Npc(sub(s, 1, g - 1)), PetZone(zone)", 19),
    "short": ("Tames.lua", "    local w = full and short and Gloss(SHORT[en])\n", "    local w = nil\n", 19),
    "famword": ("Tames.lua", "local function Fam(f) return J.Text(f) or P.Exact(f) end",
                "local function Fam(f) return J.Text(f) end", 19),
    "tamefit": ("Fit.lua", "        return w <= box + PX or not F.Wider(w, en)\n", "        return true\n", 19),
    # the owner's shots and missed log of 2026-11-29 evening (Readers.lua, Joined.lua Prof; steps 13 and 20)
    "hand": ("Readers.lua", "ROUTED[#ROUTED + 1] = Hand\n", "", 13),
    "handgate": ("Readers.lua", "return sub(s, -#HANDS[1]) == HANDS[1] or sub(s, -#HANDS[2]) == HANDS[2]", "return false", 13),
    "standing": ("Readers.lua", "ROUTED[#ROUTED + 1] = Standing\n", "", 20),
    "standtail": ("Readers.lua", '        if not find(tail, "^  %(%d+ / %d+%)$") then return false end\n', "", 20),
    "who": ("Readers.lua", "ROUTED[#ROUTED + 1] = Who\n", "", 20),
    "whoname": ("Readers.lua", 'local ok, name = pcall(UnitName, "player")', 'local ok, name = true, s:match("^(%S+)")', 20),
    "whoglue": ("Readers.lua", "local okg, glue = pcall(G.Swap, dot)", "local okg, glue = true, dot", 20),
    "prof": ("Joined.lua", "or Zone(core) or Prof(core)", "or Zone(core)", 20),
    # a Gear Planner row's item name never asked of the Item route (lesson 56)
    "rowitem": ("Screen.lua", "if item == nil then item = ns.Words.RowItem(fs, s) end", "", 20),
    # a row known by its words, not by its entry: the same name on a label that is no row would take it
    # its Talent Trees' class list (6.5.0): the glossary's class word on a side-list button's label only
    "navclass": ("Screen.lua", "        if item == nil then item = ns.Words.NavClass(fs, s) end", "", 20),
    "navsource": ("Readers.lua", 'rawget(b, "_label") ~= fs then return nil end', "false then return nil end", 20),
    # its nearest-trainer rows (6.5.0): "<NPC>, <zone>" known by the row's own trainer entry
    "trainerrow": ("Screen.lua", "        if item == nil then item = ns.Words.TrainerRow(fs, s) end", "", 20),
    "trainersource": ("Readers.lua", 'rawget(r, "sub") == fs and rawget(r, "trainer")',
                      'rawget(r, "trainer") or { [2] = "Gizmo Plonker", [8] = "Sprocket Vale" }', 20),
    "rowsource": ("Readers.lua", 'rawget(r, "name") == fs and rawget(r, "e")', 'rawget(r, "e") or { id = 1, name = s }', 20),
    # lesson 57: a window protected only through a secure button inside (step 21). `explicit` is the old F.Protected
    # (any protected frame skipped with all under it); `secure` walks a secure frame too (its label must stay English)
    "explicit": ("WalkFrames.lua", "    return own ~= false\n", "    return true\n", 21),
    "secure": ("WalkFrames.lua", "    if not yes then return false end\n    return own ~= false\n", "    return false\n", 21),
    "pagehook": ("Screen.lua", "    if U.WalkFrames.Protected(f) then return false end\n",
                 '    if type(f.IsProtected) == "function" and f:IsProtected() then return false end\n', 21),
    "boxsleep": ("BoxGuard.lua", "return p:IsForbidden() or U.WalkFrames.Protected(p) end",
                 "return p:IsForbidden() or p:IsProtected() end", 21),
    "boxhook": ("BoxGuard.lua", "(p:IsForbidden() or U.WalkFrames.Protected(p)))", "(p:IsForbidden() or p:IsProtected()))", 21),
    # lessons 6 and 13 again: the owner's check of 2026-11-30, its recipe page (Glued.lua) and the "Default" button (step 22)
    "member": ("Glued.lua", "return Joined(s) or Member(s) or", "return Joined(s) or", 22),
    "barred": ("Glued.lua", "or Barred(s) or Greyed(s)", "or Greyed(s)", 22),
    # OneForAll 6.5.0's professions overview (the owner's shot of 2026-11-30): two texts joined by a grey bar
    "greyed": ("Glued.lua", "or Greyed(s) or Titled(s)", "or Titled(s)", 22),
    "titled": ("Glued.lua", "or Titled(s) or Missing(s)", "or Missing(s)", 22),
    # its quest share popup (the owner's check of 2026-12-04, lesson 6 again): the subtitle and each row's line
    "sharemissing": ("Glued.lua", "or Missing(s) or Subtitled(s)", "or Subtitled(s)", 22),
    "sharesub": ("Glued.lua", " or Subtitled(s)\n", "\n", 22),
    "sharedungeon": ("Glued.lua", '(l == "?" and l or W.Dungeon(l))', "l", 22),
    "sharegrey": ("Glued.lua", "local g = find(body, SHARE_GREY, 1, true)", "local g = nil", 22),
    "sharemate": ("Glued.lua", 'and not find(x, "[%s%(%)%[%]:;,%d%+|]") and x or nil', "and x or nil", 22),
    # small joins of the same sweep: a text and a number, parts and a bar, a tag in a colour after a text
    "numbered": ("Glued.lua", "or Numbered(s) or Piped(s)", "or Piped(s)", 22),
    "piped": ("Glued.lua", "or Piped(s) or Tagged(s)", "or Tagged(s)", 22),
    "tagged": ("Glued.lua", "or Tagged(s) or (find", "or (find", 22),
    "pipednum": ("Glued.lua", 'local uk = find(p, "^%d+$") and p or (p ~= ""', 'local uk = (p ~= ""', 22),
    "sharereply":("Glued.lua", "local uk = name and Mate(name) and P.Exact(reply)", "local uk = name and Mate(name) and reply", 22),
    "dressed": ("Glued.lua", ' or (find(s, "^|c") and Part(s)) or nil', " or nil", 22),
    "whozone": ("Glued.lua", "else uk = J.Zone(core) end", "else uk = core end", 22),
    "default": ("Screen.lua", 'if s == "Default" or type(db)', "if type(db)", 22),
    "membername": ("Glued.lua", "if words > 3 or", "if words > 1 or", 22),
    # OneForAll 6.7.1's Characters page and recipe list (Chars.lua, step 23): one reader per line kind, the realm by place
    "chardotted": ("Chars.lua", " or Dotted(s)", "", 23),
    "charrace": ("Chars.lua", "or Rested(p) or Race(p) or", "or Rested(p) or", 23),
    "charrested": ("Chars.lua", "Atom(p) or Rested(p)", "Atom(p)", 23),
    "charrv": ("Chars.lua", " or RestedValue(s)", "", 23),
    "charbank": ("Chars.lua", " or Bank(s)", "", 23),
    "charplus": ("Chars.lua", " or Plus(s)", "", 23),
    "charcat": ("Chars.lua", " or Category(s)", "", 23),
    # lesson 13: the realm kept by its place, never by its words (a realm named like a text of ours stays as typed)
    "realm": ("Chars.lua", 'uk = find(p, "^Server %d+$") and Atom(p) or Realm(p)', "uk = Bit(p) or Realm(p)", 23),
    "realmplace": ("Chars.lua", "    if Race(p) or J.Class(p) then return nil end", "", 23),
    # its Characters gear rows (the owner's check of 2026-12-01, lesson 56): the item name by the row's link
    "chargear": ("Screen.lua", "        if item == nil then item = ns.Words.CharGear(fs, s) end", "", 23),
    "gearsource": ("Readers.lua", 'rawget(r, "name") == fs and rawget(r, "link")', 'rawget(r, "link") or "|Hitem:1|h[" .. s .. "]|h"', 23),
    "gearmatch": ("Readers.lua", 'if type(name) ~= "string" or name ~= s then return nil end', "name = s", 23),
    "gearlink": ("Readers.lua", "    return e and sub(link, b + 3, e - 1) or nil\n", "    return nil\n", 23),
    # the 2026-12-04 missed log (Cards.lua): buff card titles, the weapon line, loot feed skill-ups, the flight place
    "cards": ("Screen.lua", "        if item == nil then item = ns.Words.Cards(fs, s) end", "", 24),
    "cardsub": ("Cards.lua", "    if uk == nil then uk = W.BuffSub(fs, s) end\n", "", 24),
    "cardfeed": ("Cards.lua", "    if uk == nil then uk = W.FeedSkill(fs, s) end\n", "", 24),
    "cardflight": ("Cards.lua", "    if uk == nil then uk = W.FlightDest(fs, s) end\n", "", 24),
    "cardfield": ("Cards.lua", "rawget(c, field) ~= fs then", "false then", 24),
    "cardroom": ("Cards.lua", "return ns.Fit.Room(fs, s, uk, Width(c) - LEFT - ZZ) and uk or false", "return uk", 24),
    "cardsubroom": ("Cards.lua", "return ns.Fit.Room(fs, s, line, Width(c) - LEFT - 4) and line or false", "return line", 24),
    "cardfeedroom": ("Cards.lua", "return ns.Fit.Room(fs, s, line, Width(fs)) and line or false", "return line", 24),
    "cardflightroom": ("Cards.lua", "return ns.Fit.Room(fs, s, uk, Width(fs)) and uk or false", "return uk", 24),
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
    "cardextra":("Cards.lua", "if not code or not EXTRA[code] or n > 12 then", "if not code or n > 12 then", 24),
    # "Target: <pet or player>" kept by the tooltip's unit (lesson 13), never by its words
    "targetkept": ("Joined.lua", "        local kind = Kept(x)\n", "        local kind = nil\n", 13),
    "targetnow": ("Words.lua", "if (uk and not W.now) or not P.asked then", "if uk or not P.asked then", 13),
    "targetunit":("Joined.lua", "    if UnitName(tu) ~= x then return false end\n", "", 13),
    # the review of 2026-12-04: a pet (a totem) is asked before it is kept; only a player is kept first
    "targetfirst": ("Joined.lua", 'if kind == "player" then return x end', "if kind then return x end", 13),
    # ... and a "Target:" answer is never kept by its words: not an NPC's (W.now only when kept), nor a miss
    "targetnpcnow": ("Joined.lua", '    return okk and (kind == "player" or kind == "pet") and kind or nil\n',
                     '    W.now = okk and (kind == "player" or kind == "pet")\n    return W.now and kind or nil\n', 13),
    "targetasked": ("Joined.lua", "    P.asked, W.now = true, true ", "    W.now = true ", 13),
    # its trainer window (Trained.lua): the title's class, its glued rows, its footer's coins and tail, each in its room
    "trainedtitle": ("Trained.lua", "table.insert(ROUTED, 1, Title)\n", "", 25),
    "trainedrow": ("Trained.lua", "table.insert(ROUTED, 1, Row)\n", "", 25),
    "trainedclass": ("Trained.lua", "            if not uk then return false end",
                     "            if not uk then uk = sub(s, #head + 1) end", 25),
    "trainedspell": ("Trained.lua", "    if not uk then return false end                -- a spell",
                     "    if not uk then uk = head end                -- a spell", 25),
    "trainedtail": ("Trained.lua", "if not hit then return n > 0 and false or nil end", "if not hit then break end", 25),
    "trainedroom": ("Trained.lua", "        return Fit.Room(fs, s, uk, box)\n", "        return true\n", 25),
    "trainedtitleroom": ("Trained.lua", 'return Fit.Room(fs, s, uk, Num(f, "GetWidth") - 74 - 40)', "return true", 25),
    "trainedfit": ("Fit.lua", "    if trained ~= nil then return trained end\n", "", 25),
    "coinstail": ("Routed.lua", "        vals[#vals + 1] = tail\n", "        t = nil\n", 25),
    "fiticons": ("Fit.lua", '    t, n = t:gsub("|T[^|]*|t", "")\n', "    n = 0\n", 25),
    "trainedbare": ("Screen.lua", "        if item == nil then item = ns.Words.TrainedBare(fs, s) end", "", 25),
    "trainedbarerow": ("Trained.lua", 'not okc or c == nil or c ~= rawget(f, "child") then return nil end',
                       "not okc then return nil end", 25),
    "trainedbeside": ("Trained.lua", 'if ok and shown then return room - Num(o, "GetStringWidth") - 24, true end',
                      "if ok and shown then return room, false end", 25),
    "trainedpair": ("Screen.lua", "local keep = not ns.Words.TrainedPair(fs) and nil", "local keep = nil", 25),
    "coinsmarks": ("Routed.lua", 'find(tail, "^[ %+%?]*$")', 'not find(tail, "[%w|%%]")', 25),
    # its 6.9/6.10 lines (Extras.lua): each reader, the tooltip heads, the dock window's root
    "extrasfly": ("Extras.lua", "ROUTED[#ROUTED + 1] = Fly\n", "", 26),
    "extrasnpc": ("Extras.lua", "    if not uk then return false end", "    if not uk then uk = sub(s, #FLY_A + 1, #s - #FLY_B) end", 26),
    "extrasxp": ("Extras.lua", "ROUTED[#ROUTED + 1] = Xp\n", "", 26),
    "extrasheads": ("Extras.lua", '"leaves in ", "arrives in ", "From the addon " }', "}", 26),
    "extrasskill": ("Extras.lua", '"^Herbalism %d+$", "^Mining %d+$" }', "}", 26),
    "dockroot": ("Screen.lua", '"OneForAllDockTimer", ', "", 26),
}
from flow_ofa_mut_sets import MUTANTS as _SETS  # noqa: E402  step 27 (6.11 gear sets, Reals)
MUTANTS.update(_SETS)
from flow_ofa_mut_books import MUTANTS as _BOOKS  # noqa: E402  step 28 (6.13.0 books, quest prep)
MUTANTS.update(_BOOKS)
CORE_CUTS = {"Font.lua", "FontReadBack.lua", "Walk.lua", "WalkFrames.lua", "BoxGuard.lua"}  # in the core UADD folder
