"""The mutants of flow_ofa.py's step 31 (Feed.lua: its loot lines; ButtonRoom.lua: its gold buttons' room), merged into
flow_ofa_mut.MUTANTS."""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # the owner's shots of 2026-12-28: each looted item's name English in the loot feed
    "feedloot": ("Cards.lua", "    if not name then return W.FeedLoot(fs, s) end", "    if not name then return nil end", 31),
    "feedborn": ("Born.lua", " or p:GetName() == FEED then", " then", 31),
    "feedcount": ("Feed.lua", '        uk = "+" .. n .. uk\n', '        uk = "+" .. uk\n', 31),
    "feedten": ("Feed.lua", '        uk = Ask(all)\n        if uk then n, name = "", all end\n', "", 31),
    "feedroom": ("Feed.lua", "        if not ns.Fit.Room(fs, s, uk, room) then return false end", "", 31),
    "feedwiden": ("Feed.lua", "        Widen(fs, uk, room)\n", "", 31),
    "feedback": ("Feed.lua", "elseif e.w then want = BASE end", "end", 31),
    "feededge": ("Feed.lua", "math.floor(right * us / fs - left - ICON - EDGE)", "MOST", 31),
    "feedid": ("Feed.lua", "return T.IdOf(links[name], name) or T.ItemId(nil, name)", "return T.ItemId(nil, name)", 31),
    "feedidlate": ("Feed.lua", "        if next(waits) then Waiting(name) end\n", "", 31),
    "feedidof": ("CardWait.lua", ' and n ~= "" and n ~= en then return nil end', " and false then return nil end", 31),
    "feedafter": ("Feed.lua", "        if not after then after = true AfterFight() end\n", "", 31),
    # the same day: «Інструменти» past the right edge of its button
    "goldroom": ("Screen.lua", "        if uk and not ns.Words.ButtonRoom.Note(fs, s, uk) then return nil, false end", "", 31),
    "goldnoroom": ("ButtonRoom.lua", "not ns.Fit.Room(fs, s, uk, math.max(pb - EDGE, w) - Icon(b)) then", "false then", 31),
    "goldicon": ("ButtonRoom.lua", "    if words + icon + PAD <= base then return nil end", "    if words + PAD <= base then return nil end", 31),
    "goldplace": ("ButtonRoom.lua", "    if t then b:SetLabel(t) end\n", "", 31),
    "goldback": ("ButtonRoom.lua", "if math.abs((need or base) - (Num(b, \"GetWidth\") or w)) >= 0.5 then", "if need then", 31),
    "goldname": ("ButtonRoom.lua", "    Name(b, e, need ~= nil)\n", "", 31),
    "goldnameback": ("ButtonRoom.lua", "    Name(b, e, need ~= nil)\n", "    if need then Name(b, e, true) end\n", 31),
    "goldparent": ("ButtonRoom.lua", "    if parent and parent >= base then", "    if false then", 31),
    "goldfull": ("ButtonRoom.lua", "    if parent and parent >= base then", "    if parent and parent > base then", 31),
    "goldfullroom": ("ButtonRoom.lua", "pb >= w and not", "pb > w and not", 31),
    "goldreal": ("ButtonRoom.lua", 'type(rawget(b, "SetLabel")) ~= "function"', 'type(rawget(b, "_place")) ~= "function"', 31),
    "goldwidth": ("ButtonRoom.lua", '    hooksecurefunc(b, "SetWidth", function() Look(fs) end)\n', "", 31),
}
