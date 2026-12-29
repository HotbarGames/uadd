"""OneForAll 6.13.0's slot sorts, merged into ofa_rules.SORTS (same marks: v value, f free name, n game name,
t our text, u never filled: the whole line stays English, or a whole-line reader of the module takes it)."""

SORTS = {
    # UI/QuestPrep.lua, UI/TrackerQuests.lua: quest names (FLT.Name), a dungeon (FLT.DungeonName), the giver
    "Code.1240f367": "n", "Code.ae76caca": "n", "Code.ce133a2e": "n",
    "Code.ce380a9e": "u",     # "Target: <giver>": never Shapes (the Item route); Joined.lua Target asks the Npc route
    "Code.f06c18f8": "n", "Code.ba8fb4de": "n",   # forNames(e): quest names joined with ", " (stays English)
    "Code.0c1c3fea": "n",     # QoL.lua: "Click: use <item>"
    # UI/Search.lua: a hit's second line
    "Code.3ad997bb": "n", "Code.854eb472": "n",   # "Quest, <dungeon>", "Key, <dungeon>": Books.lua Dungeoned
    "Code.adfcf670": "f",     # what the player typed in the search box (lesson 13)
    "Code.317662a7": "t", "Code.72968726": "t",   # o.cat, L[tab label]: its own words
    "Code.d14f5085": "t", "Code.72bf4ec1": "t", "Code.957d3fd8": "t", "Code.e93462a3": "vt",  # L[prof]
    "Code.688b6993": "t",     # L[f.name]: a pet family, our word (lesson 50)
    "Code.bfaf5431": "n",     # "<class> - <tree>" glued: no source gives it whole, so the line stays English
    # 6.22.0 (u: an NPC, never Shapes' Item route: the line stays English)
    "Code.ac39474a": "u", "Code.bfe008af": "u", "Code.925587bf": "un",   # the quest's giver; a summoned mob; a vendor
    "Code.5112f437": "n", "Code.37716304": "n", "Code.ed8ae88b": "n",    # quest names (several joined: stays English)
    "Code.a72ba014": "n", "Code.6abd2bf5": "n",     # an item; a boss
    "Code.9b89211d": "nvv",   # SkillUp.lua: the game's own spell name
    "Code.4ad783a3": "tv",    # UI/HunterPets.lua: L[ability name], the rank
    "Code.abcdd57f": "f",     # UI/Armory.lua: the name the list has in Auctionator
    # 6.23.0 gear set guard (QoL/SetGuard.lua) and auto switch (UI/GearSwitch.lua): item links; sets' names as typed
    "Code.01273e23": "u",     # UI/Books.lua: the NPC who takes the books (as above)
    "Code.d1eae22c": "nf", "Code.6337c45d": "nf", "Code.64bb9d51": "nf", "Code.6dd7bd0b": "f", "Code.eb9da721": "n",
    "Code.b092b4e2": "n",     # the sold items' links, joined with ", "
    "Code.c6978382": "tf",    # its own row label (L[LABEL]), the set's name
    "Code.13984f01": "f", "Code.d4535c70": "f",
}
