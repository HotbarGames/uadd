"""The --prove cuts of flow_eui_lang.py: each is a module file with one fix taken out, in memory only."""
import os

import session

MODULE = "UADD_EllesmereUI"


def _edit(name, *pairs):
    """(file, its text) of that module file with each (old, new) replaced."""
    with open(os.path.join(session.REPO, MODULE, name), encoding="utf-8") as f:
        text = f.read()
    for old, new in zip(pairs[::2], pairs[1::2]):
        assert text.count(old) == 1, old
        text = text.replace(old, new)
    return name, text


def _lang(*pairs):
    return _edit("Language.lua", *pairs)


def proofs():
    """(step, (file, its text with that step's fix taken out))."""
    return [
        # 1: ours not in the list; the list's hook never installed; the shown pick not ours
        ("eul 1", _lang("    ord[#ord + 1] = G.VALUE\n", "")),
        ("eul 1", _lang('    if name ~= "EllesmereUIOptions" then return end\n', "    if true then return end\n")),
        ("eul 1", _lang("        if G.Ours() then return G.VALUE end\n", "")),
        # 2: another row picked: the module not stepping aside; its setter not reached
        ("eul 2", _lang('    db.choice = "other"                              -- before its setter, so ours is gone first\n', "")),
        ("eul 2", _lang("end)(set(x, ...))\n", "end)()\n")),
        # 2: its page built again by our End before its setter wrote: the row shows the old pick unless built again
        ("eul 2", _lang("if ns.Pages then pcall(ns.Pages) end return ...", "return ...")),
        # 3: ours picked: its English not written; our value passed on to its setter (an unknown code saved)
        ("eul 3", _lang('    if not G.SavedEnglish() then set("enUS") end', "    if false then set(\"enUS\") end")),
        ("eul 3", _lang("        if x == G.VALUE then\n            local ok, err = pcall(Pick, set)",
                        "        if false then\n            local ok, err = pcall(Pick, set)")),
        ("eul 3", _lang('    db.choice = "uk"\n', "")),
        # 4: /reload: a language saved by its own setup not read as the player's pick
        ("eul 4", _lang('if db and db.choice ~= "other" and not G.SavedEnglish() then db.choice = "other" end',
                        "if false then db.choice = \"other\" end")),
        ("eul 4", _edit("Module.lua", 'db.enabled == true and db.choice ~= "other" and english',
                        "db.enabled == true and english")),
        # 5: first install not ours (only a saved choice counts)
        ("eul 5", _lang("function G.Ours() return ns.On and ns.On() == true and G.SavedEnglish() end",
                        'function G.Ours() return ns.On and ns.On() == true and G.SavedEnglish() and ns.db.choice == "uk" end')),
        # 6: a pick refused in combat
        ("eul 6", _lang("local function Pick(set)\n", "local function Pick(set)\n    if InCombatLockdown() then return end\n")),
        ("eul 6", _lang("local function Other()\n", "local function Other()\n    if InCombatLockdown() then return end\n")),
        # 7: our name Cyrillic with no font; the read-back left out
        ("eul 7", _lang("    if path then return own and", "    if true then return own and")),
        ("eul 7", _lang("    if ok and took and U.IsCyrFont((fs:GetFont())) then return end\n", "    if true then return end\n")),
        # 8: the shown row not fixed; our file not put on its label
        ("eul 8", _lang("        if hit then pcall(FixRow, frame, own) end\n", "")),
        ("eul 8", _lang("    local ok, took = pcall(U.CyrOnLocked, fs)\n", "    local ok, took = true, true\n")),
        ("eul 8", _lang("    if not (ok and took) then ok, took = pcall(U.CyrOnOwn, fs, was) end\n", "")),
        # 9: its own Ukrainian not read as another language; ours refused beside it; both rows of one name; our label
        # with that name not looked at; a row of another shape taken for it
        ("eul 9", _lang("zhTW = 1,\n    ukUA = 1 }", "zhTW = 1 }")),
        ("eul 9", _lang("    if rawget(v, G.VALUE) ~= nil then return false end", '    if rawget(v, "ukUA") ~= nil then return false end')),
        ("eul 9", _lang("Name(OwnUk(cfg))", "Name()")),
        ("eul 9", _lang("pcall(FixRow, frame, own)", "pcall(FixRow, frame)")),
        ("eul 9", _lang('rawget(cfg, "type") ~= "dropdown"', 'false')),
        # 10: the list wrapped only by its load event, not when it is already in
        ("eul 10", _lang('    if type(W) == "table" and rawget(W, "DualRow") then Wrap(W) end\n', "")),
        # 11: "/uadd eui on" not taking another language back
        ("eul 11", _edit("Module.lua", '        db.choice = "uk"                         -- "on" also takes back another language picked in its list\n', "")),
    ]
