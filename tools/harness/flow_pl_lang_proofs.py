"""The --prove cuts of flow_pl_lang.py: each is a module file with one fix taken out, in memory only."""
import os

import session

MOD = "UADD_Plater"
LANG = os.path.join(session.REPO, MOD, "Language.lua")
MODULE = os.path.join(session.REPO, MOD, "Module.lua")


def _edit(path, pairs):
    """That module file with each (old, new) replaced."""
    with open(path, encoding="utf-8") as f:
        name, text = os.path.basename(path), f.read()
    for old, new in pairs:
        assert old in text, old
        text = text.replace(old, new)
    return name, text


def _lang(*pairs):
    return _edit(LANG, list(zip(pairs[::2], pairs[1::2])))


def _module(*pairs):
    return _edit(MODULE, list(zip(pairs[::2], pairs[1::2])))


def proofs():
    """(step, (file, its text with that step's fix taken out))."""
    return [
        # 1: the list never adopted: no row
        ("pll 1", _lang("    if found then Adopt(found) end\n", "")),
        ("pll 1", _lang('    m.func = function(...) return Rows(theirs, ...) end\n', "")),
        # its row function wrapped but ours not appended
        ("pll 1", _lang("    out[#out + 1] = { value = G.VALUE,", "    local _ = { value = G.VALUE,")),
        # 2: its rows' clicks not telling us; the saved language of Plater not its own
        # (a language of its own seen by Check backs up the row's own tell: both taken out)
        ("pll 2", _lang("                pcall(Other)\n", "",
                        'if type(lang) == "string" and lang ~= "enUS" and lang ~= "enGB" then db.choice = "other" end',
                        "local _ = lang")),
        ("pll 2", _lang('    db.choice = "other"                              -- before its pick',
                        '    db.choice = "uk"                              -- before its pick',
                        'if type(lang) == "string" and lang ~= "enUS" and lang ~= "enGB" then db.choice = "other" end',
                        "local _ = lang")),
        # 3: ours picked without its own English call; our code written into its saved language
        ("pll 3", _lang("        local ok, err = pcall(L.SetCurrentLanguage, TARGET, \"enUS\")",
                        "        local ok, err = true, nil")),
        ("pll 4", _lang('    db.choice = "uk"\n    local L = DFL()',
                        '    db.choice = "uk"\n    PlaterLanguage.language = G.VALUE\n    local L = DFL()')),
        # its framework's font for the language beats our row's: our name left in Friz (boxes), font not read back
        ("pll 3", _lang("    if not (ok and took) then ok, took = pcall(U.CyrOnOwn, lbl, was, tried) end\n", "")),
        ("pll 3", _lang("    local ok, took, tried = pcall(U.CyrOnLocked, lbl)\n", "    local ok, took, tried = true, true\n")),
        ("pll 3", _lang("        pcall(m.Select, m, G.VALUE)\n        Fix(m)\n", "        pcall(m.Select, m, G.VALUE)\n",
                        'pcall(hooksecurefunc, m, "Selected",', 'pcall(function() end, m, "Selected",')),
        # 7: our name's font fixed only by our redraw (which waits for the fight's end), not after each Selected of
        # its: «Українська» in its Latin file through the fight (boxes)
        ("pll 7", _lang('pcall(hooksecurefunc, m, "Selected",', 'pcall(function() end, m, "Selected",')),
        # 4: the module on although its English row was picked after ours
        ("pll 4", _module("db.enabled == true and db.choice ~= \"other\" and english", "db.enabled == true and english")),
        # 5/6: our name shown at once: not selected when the list is adopted
        ("pll 5", _lang("    end\n    Show(m)\nend\n", "    end\nend\n")),
        ("pll 6", _lang("    end\n    Show(m)\nend\n", "    end\nend\n")),
        # the hook installed at login: not at all
        ("pll 6", _module("    U.SafeCall(ns.Lang.Install)                  -- «Українська» in its own language list (Language.lua)\n", "")),
        # 7: a pick refused in combat; the redraw not waiting for the fight's end
        ("pll 7", _lang("local function Pick()\n    local db = ns.db\n",
                        "local function Pick()\n    if InCombatLockdown() then return end\n    local db = ns.db\n")),
        ("pll 7", _lang("    if type(InCombatLockdown) == \"function\" and InCombatLockdown() then\n        if not redrawWait then",
                        "    if false then\n        if not redrawWait then")),
        # 8: our name always Cyrillic (boxes when no font takes)
        ("pll 8", _lang("    if path then return G.NAME, path end\n    return G.EN_NAME, nil", "    return G.NAME, path")),
        # 9: a language of its own seen at login is not the player's pick
        ("pll 9", _lang('if type(lang) == "string" and lang ~= "enUS" and lang ~= "enGB" then db.choice = "other" end',
                        "if false then db.choice = \"other\" end")),
        # 10: a language set outside the list (its callback path) not seen
        ("pll 10", _module("    U.SafeCall(ns.Lang.Check)                     -- a language of its own: the player's pick of another\n", "")),
    ]
