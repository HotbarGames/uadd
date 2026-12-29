"""What each slot of a Mastercraft template holds (CLAUDE.md "No half translations"). Used by
tools/make_mc_text.py.

Sorts:
  VALUE  a number, money, a time, a level, a colour: kept, or (a time like "3 hr") put through our own
         texts; the line stays English when Latin words are left in it
  FREE   a name kept as it is: a player or character, another addon, a version, a key binding
  NAME   a game name (item, zone, NPC, spell, profession rank...): the runtime takes UALL Forever's
         Ukrainian, else the whole line stays English
  TEXT   another Mastercraft text: put through our own texts, else the whole line stays English
  EXACT  a whole Mastercraft text, looked up as it is: the short credits template also fits "<words> by <npc> -
         <zone>", and a TEXT slot takes a bare game name too, so the line came out half Ukrainian (lesson 7)
  BLANK  only an English plural ending ("s" or nothing): put in as nothing; our Ukrainian uses {..|..|..}
%d / %f are always VALUE. A %s is sorted by OVERRIDE (by "<bytes>:<hash>" of the English, one letter
per slot: V F N T E, "-" = %d/%f or use the rules) or else by RULES: regexes over the text around the slot
with that slot as "@", the other slots as "#" and colour codes taken out. The first rule that matches
wins. Only short word fragments here (at most 3 words in a row), never Mastercraft's sentences.
"""
import re

import hashtext as H

VALUE, FREE, NAME, TEXT, BLANK, EXACT = "VALUE", "FREE", "NAME", "TEXT", "BLANK", "EXACT"
LETTER = {"V": VALUE, "F": FREE, "N": NAME, "T": TEXT, "B": BLANK, "E": EXACT}
CODE = re.compile(r"\|c[0-9A-Fa-f]{8}|\|c(?=@|#)|\|r|\|T[^|]*\|t")

RULES = [
    # an English plural ending glued to a word ("s" or nothing)
    (r"\b(?:item|step|character|error|member|point|cooldown|result|stack|recipe|zone|node|alt|craft|catch|"
     r"slot)@", BLANK),
    # a colour code or an icon glued before a word or a number; a weekday or "Today" before a date or time
    (r"^@(?:[a-z]|#)", VALUE),
    (r"^@, # (?:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)$|^@ #:# (?:server|your) time", TEXT),
    # more text glued at the end; a reason; a setting's state (our "on" / "off")
    (r"louder splash: @|(?:done|needed|bags\.|#)@$|waypoint there\. @|profession window: @|^imported: #.*, @|usually online @", TEXT),
    # a time, money, a count, a level
    (r"@ ago|\b(?:seen|scan|updated|last|since|answered|are from|contents are from) @|^since @", VALUE),
    (r"\b(?:next|starts|ready|one|bites) in:? @", VALUE),
    (r"@ (?:left|sec|/ hour|this week|each|per |in gold|in materials|gold\b|more than|times\b|items\b)", VALUE),
    (r"(?:worth|cost|costs|pays|paid|profit|loss|lose|saves|about|~|gear for|repair|sells for|disenchants for|"
     r"vendor pays|auction house:|vendor:|vendor all|disenchant all|than|bought for) +\(?@", VALUE),
    (r"\b(?:item )?level @|@ enemies|@ beasts|@ / #|# / @|\(@ of the time\)|\bpays @", VALUE),
    # a version, a key binding, another addon
    (r"\bv@|\bversion @|\(@\) - (?:please|update)|mastercraft @$|is out \(@\)|key: @|open mastercraft: @", FREE),
    (r"^@ is (?:on|off)\b|@ casts (?:and|while)|@ jumps", FREE),
    # a cooldown's name before the character it is ready on (Suggest.lua, Recipes.lua): a game name, never a player
    # (the owner's check 2026-12-21: a half line with the item's English in a FREE slot)
    (r"^@ is ready on", NAME),
    # a player or a character
    (r"^@ (?:knows|can |can't|needs \+|asks|already|is not online|will |marked|is done|is in an? |hasn't|"
     r"accepted|broke|is unblocked|isn't|is fully|is capped|is almost|\(your alt\)|\(on their alt|\(under|'s )", FREE),
    (r"^@  \(you\)|\(@'s alt\)|ready on @|your account: @|learned by: @|"
     r"put @'s|players on @|by @\.?$|all characters: @|is saved - @|\(@\)\. please|"
     r"or here: @|in chat: @|the link: @|first on @", FREE),
    (r"^@'s |@  \(#'s alt\)|# \(on their alt @\)|\bon their alt @|(?:known by|learned by|log in with|whisper|"
     r"mail it to|mailing .* to|asking|online as|crafter:|bank alt:|leave|meet|code sent to|reminder:|"
     r"hides \d+ alts?:|hides # alts:|is ready on|has it|for #'s) @|# - @ has it|^from @$|^to @$|"
     r"remove @ \(level", FREE),
    # a game name; an alt's zone before when it was seen (Alts.lua: the zone, never a player)
    (r"^@  -  (?:online now|seen)", NAME),
    (r"\b(?:sells|sold by|taught by|drops from|found in|in|from the|from|quest|quests:|reward:|recipe item:|"
     r"learn from:|learned from:|requires|needs|track|open your|your|zone:|"
     r"where:|map: @|waypoint:|wants:|watching:|cook now:|smelt now:|fishing:|"
     r"for your|any|every|of your|craft|make|eat|learn|attached .* for|items for|bags:|bags that|"
     r"also needs:|needs #x|recommended for you:|not now:|best spots:|"
     r"teaches it|at your|crafter of|ask for|asks for|make #|can make|can't make|have it -|"
     r"none has|mats for|crafts of|about # crafts of|guide uses all # you have|keep # for your|mats each:|"
     r"guide lists:|extra find:|raid drop  -|your game:|extras:|vendor|recipe:|open map:|found in:|nodes|show|"
     r"see|no|missing|quest:|manual:|holiday recipe:|points here:|buy all|cheapest way:?|instead of|"
     r"materials|camp station nearby:|couldn't find|could not find|haven't learned|link for|turn on|gathered|opens it at|"
     r"opens at|after the fight:|still needed:|lure,|click:|you have|characters has|rate|e\.g\.|"
     r"boss drop -|book|after the quest|learned at|ready:|alts:|trade board:|for|next:|here:|or:|skill-ups:|"
     r"report:|# -|level # beasts -) \"?@", NAME),
    (r"^@:? (?:ready|few reports|choose a)|^@ (?:\(gadgetzan\)|- # merchant's)|^@, (?:both|after)|"
     r"^@\. dense|^@ and other|^@ +x#|^@  ~#|^@ +\(\+# on|^@ #|^@ - # \(skill|^@ - # guide|# - @ guide|"
     r"^@ +-  # each|^@ by #|# \(formerly @\)|ready @", NAME),
    (r"^@ (?:trainer|shopping list|guide|nodes|recipes|camping object|step done|x#|-|\(|  -|,|\.|is in #|"
     r"\(skill|\(rank|\(both|\(gadgetzan|\(formerly|by #|and more|and # more|in booty|in your bags|"
     r"is open|needs one|= same|same materials|on the ah)", NAME),
]
RULES = [(re.compile(p, re.I), s) for p, s in RULES]

# By "<bytes>:<hash>" of the English: one letter per slot (V F N T, "-": a %d/%f).
OVERRIDE = {
    "21:2dffa21a": "T", "30:2b6028d5": "VNV", "25:a416ff5a": "NT", "16:a1183c3f": "N", "36:1a310d98": "N",
    "38:f74706b4": "VV", "34:7aa1bae1": "VN", "31:6f4b569b": "NNV", "52:f79a5080": "NNVV",
    "15:bc090e32": "VN", "18:4a35255c": "VN", "13:b69472a2": "V", "36:25a51017": "FV", "56:2300719d": "F",
    "52:f0542eff": "NN", "116:5daaeed5": "NN", "12:fa0b1e27": "NT", "16:285ec4e8": "NVN",
    "46:56fa984f": "VNV", "49:7ab7ad5e": "VNVV", "39:5ee21ff0": "VN", "46:61ac302f": "VNV",
    "56:9f26585d": "VNVVV", "47:ebb4fe4f": "VV", "27:347a4657": "NVNN", "16:b6ba03c5": "NNN",
    "40:cffe9244": "TVV", "89:280439c8": "FVNN", "21:61ca9680": "F", "14:ea7f7876": "VNN",
    "11:c97b8fde": "VN", "29:b0ee0bab": "FNV", "35:8fad60ae": "FNV", "102:4155d29f": "N",
    "69:05e6a50f": "N", "29:e8f9bd19": "FF", "35:fa8949ac": "T", "32:54df3a13": "T", "33:a8773893": "T",
    "23:73017ff2": "VT", "35:8cfdd55e": "VVT", "41:6c19ffad": "FN", "49:d8831a88": "NN",
    "19:cf254038": "NVT", "25:38aa8b14": "NVN", "14:37601502": "NN", "22:805a5752": "NN",
    "41:03b035e5": "NNVV", "16:3c12c57d": "VT", "15:c240f54a": "VT",
    # Stage 3, read from the code that builds each line: a list of two (never shipped: loose); an icon
    # then mats; char (where) -> char, profession; icon, count, plural, "show"; chance, money, can-make;
    # count, item, crafters; quest, level, needs-level; char, where; profession; rank, level, trainer,
    # zone, note (two); count, step title, count, money; profession, count; credits: addon, author, what
    # for; a character; who, recipe, link; a vendor line from the data, favour count.
    "6:66679401": "TT", "16:cbe63335": "VN", "48:2da42a30": "FTFN", "20:6b8bd5b8": "VVBT",
    "21:d9ebf7b8": "TVT", "15:1e6df1ed": "VNF", "39:d6528a38": "NVT", "18:9436262a": "NT",
    "42:c33a0463": "N", "32:27231f3c": "NVNNT", "21:c858716a": "NNNT", "21:c3a7c5ff": "VNTV",
    "16:589231fd": "NV", "13:e0813675": "FFE", "5:10147f1a": "F", "18:1490fe3a": "FNF",
    "71:eb2d9b36": "NV", "23:cd938ab2": "F",
    # (18:9436262a was "a character; where" (F T). In 2.1.1 no code formats it; the lines of its shape
    # are a recipe or a cooldown's name, then a count or our words in grey: N T, never free (lesson 7 again).)
    # Found by tools/test_mc_slots.py: a vendor and its zone; a recipe (never a player there).
    "10:166ad36a": "N", "11:5f7c4ced": "N",
    # Read from its code (Tabs/Settings.lua): the supporters cut short (players' names joined, then a count);
    # a credits row's addon and its old name (addon names, kept as they are).
    "14:bc3c6cec": "FV", "16:e5407c96": "FF",
    # Texts built in code (IN_CODE below): an icon, a disenchant material, its count, its price; who can
    # craft it (players, kept), the profession; money before "each" / "ea".
    # (Mastercraft 2.4.8: the material row starts with an eye mark or nothing, then the icon.)
    "26:b7ea12e9": "VVNVV", "9:4cd698c9": "VNT", "19:d68addfb": "FN", "7:32a7c1ce": "V",
    # The owner's screenshots (2026-11-20): a step title is a recipe or a guide's own text (T: Words.lua
    # finds a bare game name too); a vendor line from the data holds an NPC and its price. (Built in code
    # and too short to ship: "<count>x <fish>" is Words.lua step 12, the guide's "<label>:  <what>" step 9c.)
    "10:27784c65": "N",
    # Mastercraft 2.0.8, read from the code that fills each slot. Orders and the toast: a recipe or an
    # item (N), the crafter or buyer (F), money or a date (V).
    "29:f6ed2bcb": "V", "58:d65f5259": "N", "29:0fb815bd": "NV", "62:372a5a93": "NVV", "29:005902ce": "NV",
    "41:ea904d2c": "NV", "32:f2775b5a": "N", "36:4967ae44": "NFV", "26:b71e1aa9": "FN",
    # Asking a crafter (Network2): the crafter is F; a state or a reason is ours (T); "Sent <ago>" is T.
    "16:e23a8692": "F", "34:fc3d8c40": "F", "39:c9fdd5ba": "F", "37:1275d045": "T-", "11:f773f36b": "T",
    "20:8f82288f": "F", "51:b087c1bc": "F", "18:d54ea95e": "F", "18:b981b982": "FT", "31:fe4c49f1": "F",
    "29:3a8ee254": "F", "71:749ef707": "F", "28:9f336705": "FN", "7:ec810837": "T",
    # Professions road and art: a material or recipe (N), money and a duration (V), a step title (T), a rank
    # and a guide's own name (N T).
    "13:b7bc081a": "-N", "22:657ca76a": "VV", "12:a9091d68": "-V", "11:13a10516": "-T", "8:bc11fac1": "T",
    "8:3e77406c": "T", "10:bf086172": "T", "29:081eb61d": "--T", "44:9424e42f": "-T", "11:75376cfb": "-N",
    "11:e5b95a33": "NT", "11:9dcae1b3": "NT-", "19:74edb57d": "-N-",
    # The guide's crafts line (a step title, then money); a blocked player (F); the rank help's trainer (N);
    # the debug join line's channel names (F).
    "43:7a72cb6f": "T-V", "31:8de805b9": "T-", "115:d2786336": "F", "36:0b74e2c6": "N", "47:54f3e859": "-F",
    # Mastercraft 2.1.3, Modules.lua and the Settings > Modules cards: each slot is a module's name or a list
    # of them joined with ", " (its own texts, T), never a player.
    "9:f63f2a06": "T", "36:d93097a4": "TT", "28:c60624a6": "TT", "30:19b79e37": "TT", "42:d9b68384": "T",
    "43:7d999022": "T",
    # Mastercraft 2.3.1, RecipeFinder.lua: the trainer row's teacher, glued to its zone ("<npc> - <zone>"): a
    # game name (n), never a player (the line stays English unless UALL Forever has the whole).
    "12:d57b4105": "N",
    # Mastercraft 2.3.1, read from the code that fills each slot. A time or a date (an event's day and clock,
    # "ago"): V; an item, recipe, NPC, rank, faction, event or a list of mats: N; an alt, a player, a key: F.
    "14:5a27fcca": "V", "9:0179781e": "V", "44:0b57c961": "V", "13:342a6b75": "V", "8:9f8debe9": "V",
    "30:1ce4a57f": "V", "70:1ec7fc55": "N", "91:8c91a133": "F", "28:364a701c": "F", "32:66af9f0e": "N",
    "34:84773c5e": "NNN", "37:9b7378a2": "VNNN", "36:0b9ea9a6": "VNV", "31:e1ccc21e": "FV",
    "17:a9853b59": "NN", "79:019c1357": "F", "24:0fd720f1": "NV", "97:76c52927": "F", "24:5cba3a8d": "N",
    "37:2e927391": "N", "34:653b0691": "NN", "51:07c22a04": "N",
    # Mastercraft 2.3.2, read from the code that fills each slot. A cooldown recipe and its hours (Professions.lua
    # timeAlt, GuideLocale TIME); a profession (Open, Forever's "nobody makes it"); a node, an ore or a lure
    # (Tabs/ProfGather.lua) with its skill or count; money (GuideRoute COST_NOTE); an item (SIDE_NOTE).
    "47:0baa61f6": "NV", "7:d19aad4f": "N", "32:bec50883": "NV", "29:3ae1b57a": "N", "10:650b77ba": "NV",
    "14:5a2933c0": "NV", "42:abe522ef": "VN", "63:9d693f05": "VN", "27:7a020bdd": "NV",
    "128:4cbff08b": "NVV", "70:f76b7e26": "VV", "54:828719d4": "N", "51:d79d32ad": "N",
    # Mastercraft 2.3.2, TrainerData.lua (IN_CODE below): a trainer's spell tooltip line, the trainer (an NPC,
    # maybe with its faction in brackets) and its zone, both game names.
    "17:27b1f6aa": "NN",
    # Mastercraft 2.3.3 (the owner's /uadd missed on): the learn-source line holds the recipe-item line (a text
    # of ours with an item inside) or a bare NPC; the learn-first line (DERIVED below) holds a bare NPC.
    # Both T: Words.lua puts a text through our texts, then a bare game name through UALL Forever's routes.
    "14:a3f8b21d": "T", "18:645a7b0e": "T",
    # Mastercraft 2.3.3 drift, read from the code that fills each slot: the mini guide's learn step holds the
    # same learn-source as above (T); a vendor and its zone (Tabs/ProfExtra.lua); a lure (an item) and skills
    # (Fishing.lua LureWhy); a lure, its bonus and the lure you chose; a count (Num); an item and a count.
    "20:1c82e162": "T", "15:d2c5d02f": "NN", "34:8e970106": "NVV", "80:8c7ddf62": "NVN",
    "46:2c99415e": "V", "27:235b1857": "NV",
    # Mastercraft 2.3.7 (2026-12-08). "Enchant: +N <profession>": FishWindow.lua passes the profession's name
    # (a game name, N). The My Ledger texts (price alerts, craft/buy hint, guide, history, big stack, cheapest
    # day) are built by ns.Ledger, whose code is NOT in the pin or the game copy: no call site to read. So only
    # what the text and the other locales' wording make sure is V (money, a link); a guide or item name is N
    # (lesson 52: never free); a slot we cannot tell (the alert's "your <limit>", the net's tail, the day and
    # time of "cheapest on") is N, so the line stays English unless the runtime knows the whole name. Re-sort
    # when Ledger's code is pinned.
    "15:3ffff92c": "-N",
    "59:fd9620eb": "NVN", "58:a8e985a9": "NVN", "68:4cea55ff": "V-", "70:d2061cbf": "V-",
    "50:4080a35e": "N", "74:0bb299a5": "VV", "33:53a904d5": "-VVVN", "95:e7449219": "N-",
    "70:5d9b8b75": "V", "44:32a561bf": "V--", "58:5027c0b7": "NNN--",
    # Mastercraft 2.3.9 (2026-12-10), read from the code that fills each slot. Unpriced mats joined with ", "
    # (Tabs/ProfExtra.lua: items, N); Sell all (Tabs/Gold.lua): ns.Money, V; the loot keep line (Loot.lua): an
    # alt (F) and its guide (N, lesson 52), and the guides list "<who>: <guide> <n>, ..." (N: whole English
    # unless the runtime knows it); the trainer tile (Tabs/Professions.lua): the profession and "<npc> - <zone>"
    # with coordinates (N N); the make-or-buy note (GuideRoute.lua MAKE_PRICE_NOTE): item, money, mats, money.
    "29:74e4b581": "N", "77:0a93341a": "-V", "35:543e7fc1": "-V", "62:c8998cf5": "--V", "53:c2722c5e": "--V",
    "61:ed8bbfd7": "-FN--", "64:12c40058": "-N--", "37:3f77213c": "N-", "28:11cdb3cb": "NN",
    "42:bb6e26e1": "NVNV",
    # Mastercraft 2.4.2 (owner's shot, 2026-12-16), RecipePanel.lua: the recipe card's cost line, by its sale way
    # (sells for, a vendor pays, disenchants for). Both slots ns.Money; the first may end in our "(you paid)" or
    # "(cheapest way)" (Glue.lua Paid), never a game name.
    "29:267abb0e": "VV", "33:3abb9270": "VV", "35:aab6e6bf": "VV",
    # Mastercraft 2.4.8, read from the code that fills each slot. Characters (F): the logins still needed, an
    # order's other player, the alt not on this side (Tabs/Forever.lua); the language codes and a Lua error
    # text (F); money, also per hour (V); a node's or a profession rank's name (N); a module's name, our own
    # text (Main.lua, Tabs/Settings.lua: T).
    "33:bd782afe": "F", "32:e06f263d": "F", "30:0f2e91b1": "F", "53:422340ea": "F", "17:c83013d0": "F",
    "22:e5760644": "F", "26:494f86b8": "V", "4:7c734934": "V", "19:605c5223": "N", "34:30766444": "N--",
    "30:ecf86fc9": "T", "29:497df181": "T",
    # Mastercraft 2.5.4 (2026-12-29), read from the code that fills each slot. N: items, recipes, nodes, ranks, tracking
    # spells, zones, NPCs and lists of them, a side with its server; F: a character, a server, another addon, what the
    # player typed; T: a step title or a list group (our texts, else a bare game name); V: money, a time, a percent.
    "33:2ed9fc32": "N", "33:16bcb9b7": "VN", "17:44de920c": "F", "10:96d481ce": "N", "20:674547a3": "N",
    "29:c90b2fc0": "NV", "34:a8ab0f69": "N", "11:f05c197c": "NV", "10:aa56223a": "N", "49:c62ec10b": "NNV",
    "21:2d2f644a": "V", "31:7744e20d": "VVNV", "12:57fdaa62": "TV", "10:ba18d537": "T", "31:57b71259": "N",
    "71:71c337ad": "NVV", "53:d25a3acf": "NV", "48:86265d13": "N", "33:bd41f0cc": "NV", "54:753009ed": "V",
    "10:3c90cd71": "N", "40:54e27f10": "VV", "27:21d086c9": "V", "90:2e524585": "V", "82:8de03a2a": "F",
    "54:f7cea519": "FF", "106:d7a61941": "V", "98:9baa5b2c": "V", "86:0d990118": "F", "63:c078bd10": "NN",
    "26:8b0a6ed7": "N", "57:16a07cde": "N", "11:367f1352": "N", "12:2adcd7a0": "F", "17:000e9a41": "F",
    "12:1c9105f2": "V", "11:66c0e41e": "V", "29:fdd59a90": "V", "33:25deac15": "V", "23:b72d5465": "V",
    "22:6500e520": "V", "27:7c9d6b5e": "V", "27:7c9d77be": "V", "12:3fdb6b51": "V", "41:83b965e4": "TV",
    "29:67e788ae": "T", "31:8dbdcafd": "TV", "22:38b08486": "N", "19:0d24081a": "V", "77:e7e508ee": "F",
    "69:7d40cee9": "VVNV", "60:be50de32": "VVNV", "52:4be35fbb": "FNV", "34:2bdb8b3e": "FN", "36:9608720c": "N",
    "53:9dae290b": "FNVV", "27:d35b2512": "VT", "155:f9d468a4": "F", "150:06945389": "F", "22:90f523d5": "F",
    "17:4a1167b2": "F", "41:21e3e665": "VN", "47:bb8666e6": "VN", "31:3b3e0227": "VT", "15:3ae86b22": "NV",
    "18:f57040b7": "NV", "24:0accf0d2": "VNV", "19:41b02789": "VN", "17:ffcb20c8": "NNV", "16:062f1ba8": "NV",
    "21:f198da94": "NVNV", "17:90bf0790": "NVV", "54:cd7f2bcf": "VV", "53:25833ba6": "VV", "55:984e0858": "VV",
    "54:f0d4130f": "VV", "9:96d297f5": "N", "37:0b510712": "NNNN", "11:d49acd67": "NN", "54:b93c5be8": "NNNN",
    "65:4ee88bfa": "NVNNN", "14:e97b1eb8": "N", "27:197e9d93": "F", "126:8f4534e0": "NV",
    "8:87ee594c": "NV", "13:8dec2fef": "F", "51:7a38d96a": "F", "55:86d6b59d": "F", "30:c7372bd7": "FN",
    "35:1f018ac7": "FN", "29:3aab492c": "NNN",
}

# Templates Mastercraft glues in code (`<text> .. " " .. <value>`), made from an exact text it has: by the
# "<bytes>:<hash>" of that text, what is put after it (tools/mc_text_lib.py source). No English here.
DERIVED = {"15:8afbd976": " %s"}

# Texts Mastercraft builds in its code, not in its locales (tools/mc_text_lib.py code_rows): by
# "<bytes>:<hash>" of the shape Words.lua sees. Its item tooltip: a disenchant material row, "Crafted by"
# players and profession, money with "each" / "ea" after it. (A chance, "<word> 75%", is Words.lua step 7.)
# Its Forever tab (Tabs/Forever.lua HowText, also the Codex's Recipes page): a camping object's blueprint label,
# glued in white before a grey dash and where it drops (Glue.lua Chip; flow_mc_sources.py `blueprints`).
# Its trainer data (TrainerData.lua, 2.3.2): the line that names who teaches a spell and where.
# One whose shape Mastercraft changed is lost without a word: tools/test_mc_slots.py test_code_texts_are_there.
IN_CODE = {"26:b7ea12e9", "19:d68addfb", "7:32a7c1ce", "17:27b1f6aa"}


def context(en, n):
    """The text with slot n as "@", the other slots as "#", colour codes out."""
    out, i = [], 0
    for t in H.tokens(en):
        if t[0] == "lit":
            out.append(t[1])
        else:
            i += 1
            out.append("@" if i == n else "#")
    return CODE.sub("", "".join(out)).strip()


def sorts(en):
    """[sort or None] for each slot of one line of a template, by slot number."""
    key = H.key(en)
    slots = [t for t in H.tokens(en) if t[0] == "slot"]
    over = OVERRIDE.get(key, "")
    out = []
    toks = H.tokens(en)
    for n, t in enumerate(slots, 1):
        letter = over[n - 1] if n <= len(over) else "-"
        before = "".join(x[1] for x in toks[:toks.index(t)] if x[0] == "lit")
        if t[1] == "s" and re.search(r"\|c(?:ff)?$", before):
            out.append(VALUE)             # |cff%s: a colour, never free (lesson 7), whatever OVERRIDE says
        elif letter in LETTER:
            out.append(LETTER[letter])
        elif t[1] != "s":
            out.append(VALUE)
        else:
            ctx = context(en, n)
            out.append(next((s for rx, s in RULES if rx.search(ctx)), None))
    return out
