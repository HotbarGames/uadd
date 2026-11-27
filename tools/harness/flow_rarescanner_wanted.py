"""Step 8 of tools/harness/flow_rarescanner.py: RareScanner's wanted-rare alerts (since 1.60.1.13), on the stand-in
tools/harness/rarescanner/RSWanted.lua, which glues the lines as RareScanner does, with its own English table.

  8 on: the scanner button's line in each state is ours in our font; the chat line (title, NPC link, text with a
    map pin link, both hints) is whole Ukrainian; its chat lines with a name or the game's time words stay whole
    English; the raid warning ("<title> <name>", a game font) is whole English (UADD_RareScanner/Wanted.lua).
    Held: every line English, the button's line in our font with its record. Off: English, the button's line in
    its own font, RareScanner's own DisplayMessages back (the same function); on: ours again. The countdown line
    flips on the key at once, both ways (UADD_RareScanner/Fonts.lua Flip, number templates). A wrap lost while on
    (another addon puts RareScanner's own function back) comes back before the next alert's raid warning
    (NextButton:AddWanted) and on the hold key.

`prove(run_checks)` (from `flow_rarescanner.py --prove`): mutants `wrap` (no wrap: our title on the raid warning),
`restore` (off leaves our wrap on), `count` (no number-template flip: the countdown waits for a redraw) and
`recount` (release leaves a line drawn again in English while held), `relost` (no wrap again before an alert) and
`keylost` (no wrap again on the hold key) each want their step to fail.
"""
import os
import re

import session
from loader import txt

LUA = r"""
local M = HARNESS.rs
local function S() return RareScannerStandIn end
local function NS() return HARNESS.ns.UADD_RareScanner end
function M.wanted(name, isWanted, combat, state, left)
    S().Wanted({ npcID = 900001, mapID = 1429, name = name, isWanted = isWanted, combat = combat, state = state,
        left = left })
    return S().warnings[#S().warnings], S().chat[#S().chat]
end
function M.wtext(s) S().button:SetWantedText(s) end
function M.wtext_of(state, left) return S().WantedText(state, left) end
function M.wline()
    local fs = S().button.Description_text
    return fs:GetText() or "", UADD.IsCyrFont((fs:GetFont())) and true or false, NS().Fonts.Has(fs) and true or false
end
function M.wchat(name, player, span)
    local n0 = #S().chat
    local r = S().WantedChat(name, player, span)
    local out = {}
    for i = n0 + 1, #S().chat do out[#out + 1] = S().chat[i] end
    return out, r.nobody, r.wait, r.moved, r.moves
end
function M.wown() return S().button.DisplayMessages == S().ownDisplay end
function M.wwrapped() return NS().Wanted.Wrapped() and true or false end
local saw, real
function M.wforeign(on)        -- another addon wraps the function and, letting go, puts back what it saw
    local b = S().button
    if on then saw = b.DisplayMessages; b.DisplayMessages = function(...) return saw(...) end
    else b.DisplayMessages, saw = saw, nil end
end
function M.wlose() S().button.DisplayMessages = S().ownDisplay end  -- another addon puts its own back, while on
function M.wthrow(on)          -- our part throws
    local W = NS().Wanted
    if on then real = W.English; W.English = function() error("flow: Wanted throws") end
    else W.English, real = real, nil end
end
"""

NAME, ADDON = "Quixwood Stalker", "RareScanner: "
LINK = re.compile(r"\|H[^|]*\|h\[[^\]]*\]\|h")
CODES = re.compile(r"\|c[0-9a-fA-F]{8}|\|r|\|A[^|]*\|a|\|T[^|]*\|t")
CUT = {"wrap": ("Wanted.lua", [("    b.DisplayMessages = ours\n", "\n")]),
       "restore": ("Wanted.lua", [("then button.DisplayMessages = Bare(top) end", "then end")]),
       "lost": ("Wanted.lua", [("or (ours and fn == ours) then", "or ours then"),
                               ("    button, theirs, ours = nil, nil, nil\n",
                                "    if mine[top] then button, theirs, ours = nil, nil, nil end\n")]),
       "bare": ("Wanted.lua", [("    while mine[fn] do fn = mine[fn] end\n", "\n")]),
       "fallback": ("Wanted.lua", [("then return nil end\n", "then end\n")]),
       "relost": ("Wanted.lua", [('    hooksecurefunc(nb, "AddWanted", function() U.SafeCall(W.Check) end)\n', "\n")]),
       "keylost": ("Module.lua", [("        U.SafeCall(ns.Wanted.Check)", "        --")]),
       "count": ("Fonts.lua", [("        elseif t then\n", "        elseif false then\n")]),
       "recount": ("Fonts.lua", [("elseif p[3] and", "elseif false and")])}


def _cyr(s):
    return any("Ѐ" <= ch <= "ӿ" for ch in s)


def whole_uk(s):
    """Ukrainian with no English word left, once links, colours and icons are out (a link is a value)."""
    p = CODES.sub("", LINK.sub("", s))
    p = p[len(ADDON):] if p.startswith(ADDON) else p          # the addon's name before its chat lines
    return _cyr(p) and not re.search(r"[A-Za-z]{2,}", p)


def run(check, c, M):
    c.lua.execute(LUA)
    w, en = (lambda k: txt(M.want(k))), (lambda k: txt(M.english(k)))

    def alert(is_wanted=True, combat=False, state="offer", left=0):
        warn, chat = M.wanted(NAME, is_wanted, combat, state, left)
        return txt(warn), txt(chat)

    def line():
        t, cyr, rec = M.wline()
        return txt(t), bool(cyr), bool(rec)
    warn, chat = alert()
    warn2, chat2 = alert(False, True)
    t_on = line()
    check("8 wanted: the button's line ours in our font", t_on == (w("WANTED_POPUP_CLICK"), True, True), t_on)
    check("8 wanted: the raid warning (our title glued to a name) whole English",
          warn == en("WANTED_POPUP_TITLE") + " " + NAME and warn2 == en("WANTED_POPUP_TITLE_UNWANTED") + " " + NAME
          and M.wwrapped(), (warn, warn2))
    check("8 wanted: the chat line, with both hints, whole Ukrainian", whole_uk(chat) and whole_uk(chat2)
          and NAME in chat and w("WANTED_POPUP_UNWANTED_HINT") in chat2, (chat[:90], chat2[-90:]))
    got = []
    for st, left, want in (("requested", 7, w("WANTED_POPUP_WAITING").replace("%d", "7")),
                           ("rejected", 0, w("WANTED_POPUP_NOT_INVITED"))):
        alert(state=st, left=left)
        got.append((line(), want))
    M.wtext(M.L("WANTED_POPUP_NO_MOVES_SHORT"))
    got.append((line(), w("WANTED_POPUP_NO_MOVES_SHORT")))
    bad = [(g, want) for g, want in got if g != (want, True, True)]
    check("8 wanted: the button's line in each state ours in our font", not bad, bad)
    lines, nobody, wait, moved, moves = M.wchat(NAME, "Tharvel", "5 Min")
    lines = [txt(x) for x in lines.values()]
    eng = [x for x in (txt(nobody), txt(wait), txt(moved), txt(moves)) if _cyr(x)]
    check("8 wanted: its chat lines ours; with a name or the game's time words whole English",
          len(lines) == 11 and all(whole_uk(x) for x in lines) and not eng, ([x for x in lines if not whole_uk(x)], eng))
    alert()
    M.key(True)
    warn_h, chat_h = alert(False)
    alert()
    t_held = line()
    M.key(False)
    check("8 wanted held: English everywhere, the button's line in our font with its record",
          t_held == (en("WANTED_POPUP_CLICK"), True, True) and not _cyr(warn_h) and not _cyr(chat_h), (t_held, warn_h))
    check("8 wanted released: ours again", line() == (w("WANTED_POPUP_CLICK"), True, True), line())
    # The countdown line ("<waiting> (7s)", a number template) flips at once on the key, not at RareScanner's next
    # redraw a second later; one drawn again in English while held (6) is ours with its number on release.
    def wait(words, n):
        return (words("WANTED_POPUP_WAITING").replace("%d", str(n)), True, True)
    alert(state="requested", left=7)
    t_ours = line()
    M.key(True)
    t_now = line()
    M.wtext(M.wtext_of("requested", 6))
    t_redraw = line()
    M.key(False)
    t_back = line()
    want = [wait(w, 7), wait(en, 7), wait(en, 6), wait(w, 6)]
    check("8 wanted held: the countdown line English at once, ours at once on release",
          [t_ours, t_now, t_redraw, t_back] == want, [t_ours, t_now, t_redraw, t_back])
    M.uadd("rarescanner off")
    warn_o, chat_o = alert()
    t_off = line()
    check("8 wanted off: English, its own font, no record; its own DisplayMessages back",
          t_off == (en("WANTED_POPUP_CLICK"), False, False) and not _cyr(warn_o + chat_o) and M.wown()
          and not M.wwrapped(), (t_off, M.wown()))
    M.uadd("rarescanner on")
    warn_a, _ = alert()
    check("8 wanted on again: wrapped, ours on the button, the raid warning English",
          M.wwrapped() and line() == (w("WANTED_POPUP_CLICK"), True, True) and not _cyr(warn_a), (line(), warn_a))
    # Another addon wraps over ours and, letting go, puts back the function it saw: RareScanner's own (wrapped
    # while we were off; ours is lost) or our old wrapper (wrapped while on). The next on wraps again, and off
    # gives RareScanner's own back, not an old wrapper of ours.
    got = []
    for first in ("off", "on"):
        M.uadd("rarescanner " + first)
        M.wforeign(True)
        M.uadd("rarescanner " + ("on" if first == "off" else "off"))
        M.wforeign(False)
        M.uadd("rarescanner off")
        M.uadd("rarescanner on")
        warn_f, _ = alert()
        wrapped = M.wwrapped()
        M.uadd("rarescanner off")
        got.append((first, wrapped, not _cyr(warn_f), M.wown()))
        M.uadd("rarescanner on")
    check("8 wanted: another addon's wrap let go, on wraps again and off gives its own back",
          all(g[1:] == (True, True, True) for g in got), got)
    # While on, another addon puts RareScanner's own function back over ours: the next alert wraps again before
    # its raid warning (NextButton:AddWanted comes just before), and so does the hold key.
    M.wlose()
    lost = M.wwrapped()
    warn_l, _ = alert()
    check("8 wanted: wrap lost while on, the next alert wraps again, the raid warning whole English",
          not lost and M.wwrapped() and warn_l == en("WANTED_POPUP_TITLE") + " " + NAME, (lost, warn_l))
    M.wlose()
    M.key(True)
    M.key(False)
    check("8 wanted: wrap lost while on, the hold key wraps again", M.wwrapped(), M.wwrapped())
    # Our part throws: the raid warning is RareScanner's own English line (its alarm text), not our title.
    M.wthrow(True)
    warn_t, _ = alert()
    M.wthrow(False)
    check("8 wanted: our part throws, the raid warning whole English", NAME in warn_t and not _cyr(warn_t), warn_t)


STEPS = {"wrap": "rs: 8 wanted: the raid warning (our title glued to a name) whole English",
         "restore": "rs: 8 wanted off: English, its own font, no record; its own DisplayMessages back",
         "count": "rs: 8 wanted held: the countdown line English at once, ours at once on release",
         "recount": "rs: 8 wanted held: the countdown line English at once, ours at once on release",
         "lost": "rs: 8 wanted: another addon's wrap let go, on wraps again and off gives its own back",
         "bare": "rs: 8 wanted: another addon's wrap let go, on wraps again and off gives its own back",
         "fallback": "rs: 8 wanted: our part throws, the raid warning whole English",
         "relost": "rs: 8 wanted: wrap lost while on, the next alert wraps again, the raid warning whole English",
         "keylost": "rs: 8 wanted: wrap lost while on, the hold key wraps again"}


def prove(run_checks):
    """Each mutant cuts one fix of UADD_RareScanner (Wanted.lua; Fonts.lua's number-template flip) in memory
    (loader.read_text serves the cut copy; the file is never changed) and wants its step to fail. True when every
    one does."""
    import loader
    plain, good = loader.read_text, True
    for name, (file, pairs) in CUT.items():
        with open(os.path.join(session.REPO, "UADD_RareScanner", file), encoding="utf-8") as f:
            text = f.read()
        for old, new in pairs:
            assert text.count(old) == 1, (name, old, text.count(old))
            text = text.replace(old, new)
        cut = text.encode("utf-8").decode("latin-1")
        tail = "/UADD_RareScanner/" + file
        loader.read_text = (lambda c, e: lambda p: c if p.replace("\\", "/").endswith(e) else plain(p))(cut, tail)
        try:
            cs, _ = run_checks()
        finally:
            loader.read_text = plain
        failed = [x for x in cs if x.name == STEPS[name] and not x.ok]
        print(("proof ok  " if failed else "PROOF BAD ") + f"rs {name}: " + (failed[0].detail[:200] if failed else ""))
        good = good and bool(failed)
    return good
