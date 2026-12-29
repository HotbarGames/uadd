"""Step 14 of tools/harness/flow_rarescanner.py (run from flow_rarescanner_popups): RareScanner's own settings window,
the real one of the pinned addon (rarescanner_real.py), with UADD_RareScanner/Settings.lua and Fonts.lua on it.

What it should read is never written here: a second game, where the module does nothing (REF), draws the same pages, and
each page of ours held or off is compared with it text by text, its dropdowns' rows and (off) its fonts too.

  on      every page: no text of RareScanner's locale left English, but those LEFT (each with its reason).
  held    every page and row: RareScanner's own words. Released: ours again.
  off     the same words in RareScanner's own fonts. On again: ours.
  accept  the button under a box of many lines (the game's word): ours on, English held and off.
  typing  text typed in that box, one of RareScanner's own words: never changed by the hold key, while it has the
          keyboard and after (a text not saved yet); in the window's search box too.
  fight   a fight closes the window; the key pressed and off/on in it: the next opening shows the right words.
  first   the window opened for the first time while the key is held, and while the module is off.
  and no box (boxes.lua) and no Lua error in any of it. More steps, a player's acts in it: flow_rarescanner_window.py.

`--prove`: each cut (CUT) takes one fix away in memory and wants its step to fail. Without the pin: a named skip."""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [p for p in (os.path.dirname(HERE), HERE) if p not in sys.path]
import boxes  # noqa: E402
import flow_rarescanner_window as more  # noqa: E402
import rarescanner_real as real  # noqa: E402
from loader import read_text, txt  # noqa: E402

REF = {"Module.lua": ("function ns.On() return ready and", "function ns.On() return false and ready and")}
LEFT = {"DESIGNER_ICON_TYPE_DEFAULT",            # the about page's title: the addon's name
        "EXPLORER_LOOT_FILTER_CATEGORY",         # the about page: a label of the library LibAboutPanel, not this key's
        "CUSTOM_NPC_GROUP_DEFAULT", "EXPLORER_CUSTOM_ITEMS_GROUP_DEFAULT"}   # kept in its saved data (STAY in Module.lua)
FEW = "about catalog zoneFilters chat"           # the pages for a cut, a fight and a first opening
BOX = "catalog"                                  # its page with a box of many lines

SETS = "Settings.lua"
CUT = {
    "filled": ("held", more.WIN,"    if not (en and ns.Templates[key]) then return end", "    do return end"),
    "about": ("held", SETS, "if ns.WordsWanted() then Known() Word(r.Label) end", "local _ = Word"),
    "once": ("held", SETS, "if fs:GetText() == p[2] then fs:SetText(p[1]) end", "local _ = p"),
    "lists": ("held", SETS, "            U.SafeCall(ListsBack)", "            local _ = ListsBack"),
    "again": ("held", SETS, "        U.SafeCall(Again)\n    end\n    sync()", "    end\n    sync()"),
    "menus": ("boxes", SETS, "        if x == w then Known() return Rows(root, 1) end", "        if x == w then return end"),
    "words": ("on", more.WIN,"        fs:SetText(uk)", "        local _ = uk"),
    "alert": ("held", SETS, '"RefreshPreview", "RefreshOptions", "UpdateStatus" }) do   -- the first: its alert too, on',
              '"RefreshPreview", "RefreshOptions", "UpdateStatus", "RefreshAlert" }) do   -- on'),
    "accept": ("accept", SETS, 'if w.type == "RSSettingsMultiLine" and w.button then', "if false then"),
    "typing": ("typing", SETS, "or ns.On() and Typing(w) then", "then"),
    "unsaved": ("typing", SETS, "    if INPUT[w.type] then inputs[w] = true end", "    local _ = INPUT"),
    "hidden": ("fight", SETS, "    if Win() then\n        if not on then", "    if Win() and Win():IsVisible() then\n        if not on then"),
    "font": ("boxes", SETS, "    for _, app in ipairs(APPS) do UADD.AceFont.Register(app, ns.On) end", ""),
}
STEPS = {
    "on": "every page on: no text of its locale left English",
    "held": "held, each page and menu row as without UADD; released, ours",
    "off": "off, each page as without UADD, in its own fonts; on again, ours",
    "accept": "the Accept button: ours on, English held and off",
    "typing": "typed text (one of its own words), not saved yet: unchanged by the hold key",
    "fight": "a fight: the window closes; held or off in it, the next opening is right",
    "first": "first opened held, and first opened off: as without UADD; then ours",
    "boxes": "no box in any of it",
    "errors": "no Lua errors",
    **more.STEPS,
}
_ref = {}


def _start(cut=None, saved=None):
    c = real.game(cut=cut, saved=saved)
    c.H.boxQuiet = bool(cut)
    c.lua.execute(read_text(os.path.join(HERE, "flow_rarescanner_settings.lua")))
    return c, c.H.rss


def _pages(S, only, font=False):
    """{page: its texts}: with their fonts, or with the menus' rows. The preview's chat lines carry the time."""
    got = re.sub(r"\[\d\d:\d\d:\d\d\]", "[time]", txt(S.all(font, not font, only)))
    return {k: v.split("\2") for k, v in (p.split("\3") for p in got.split("\4"))}


def _shown(S, page="zoneFilters"):
    return {page: txt(S.sig(False, True)).split("\2")}


def _reference():
    """Every page as RareScanner draws it with the module asleep: (texts and rows, texts with fonts)."""
    if not _ref:
        _, S = _start(REF)
        S.open()
        S.all(False, False)                    # its list of pages opens as they are visited: once over it first
        _ref["text"], _ref["font"] = _pages(S, None), _pages(S, None, True)
    return _ref["text"], _ref["font"]


def _open_list(S, wanted=True):
    """Its list of pages opens as they are visited; held, a page is drawn five times faster."""
    if wanted:
        S.hold(True)
        S.all(False, False)
        S.hold(False)


def _other(got, want):
    """What differs, short: "page: here / there", for the first pages. The list of pages is compared too."""
    out = []
    for page in got:
        here, there = list(got[page]), list(want[page])
        for t in got[page]:
            if t in there:
                here.remove(t)
                there.remove(t)
        if here or there:
            out.append(f"{page}: {[t[:60] for t in here[:3]]} / {[t[:60] for t in there[:3]]}")
    return "; ".join(out[:4])


def _fight(S, ref, on, only):
    S.go("zoneFilters")
    closed = not S.fight(True)
    S.hold(True)
    S.fight(False)
    S.show()                                   # shown again as it was, no page chosen
    bad = _other(_shown(S), ref) or _other(_pages(S, only), ref)
    S.go("zoneFilters")
    S.fight(True)
    S.hold(False)
    S.slash(False)
    S.slash(True)
    S.fight(False)
    S.show()
    return closed, bad, _other(_shown(S), on) or _other(_pages(S, only), on)


def _typing(S, check):
    S.go(BOX)
    word = S.L["DESIGNER_GRID"]
    found = bool(S.typeIn(word))
    accept = [txt(S.accept())]
    typed = []
    for act in (lambda: S.hold(True), lambda: S.hold(False), S.leaveBox, lambda: S.hold(True), lambda: S.hold(False)):
        act()
        typed.append((txt(S.typed()), txt(S.search(word))))
    check("typing", found and all(t == (word, word) for t in typed), typed)
    S.saved()
    S.hold(True)
    S.typeIn("")
    accept.append(txt(S.accept()))
    S.leaveBox()
    S.hold(False)
    S.slash(False)
    S.typeIn("")
    accept.append(txt(S.accept()))
    S.leaveBox()
    S.slash(True)
    S.typeIn("")
    accept.append(txt(S.accept()))
    S.leaveBox()
    S.search("")
    check("accept", [a.split("|")[0] for a in accept] == ["Прийняти", "Accept", "Accept", "Прийняти"]
          and accept[0].endswith("|cyr") and accept[2].endswith("|lat"), accept)


def steps(check, cut=None):
    """The steps; cut: a mutant's { file: (old, new) }, on FEW pages."""
    only = FEW if cut else None
    ref, fonts = _reference()
    c, S = _start(cut)
    games = [c]
    S.start()
    S.open()
    S.all(False, False, only)                  # these pages first made while on; the rest of the list opened
    _open_list(S, cut)
    on = _pages(S, only)
    left = {k for k in txt(S.left(only)).split() if k not in LEFT}
    keys = {txt(t) for t, k in S.key.items() if k not in LEFT}
    english = [t for p in on for t in on[p] if t.startswith("row ") and t.split(": ", 1)[1] in keys]
    check("on", not left and not english, (sorted(left)[:8], english[:4]))
    S.hold(True)
    bad = [_other(_pages(S, only), ref)]
    S.hold(False)
    bad.append(_other(_pages(S, only), on))
    S.go("zoneFilters")                        # the page as it stands: nobody opens another one
    S.hold(True)
    bad.append(_other(_shown(S), ref))
    S.hold(False)
    bad.append(_other(_shown(S), on))
    check("held", not any(bad), bad)
    S.slash(False)
    bad = [_other(_pages(S, only, True), fonts), _other(_pages(S, only), ref)]
    S.slash(True)
    bad.append(_other(_pages(S, only), on))
    check("off", not any(bad), bad)
    _typing(S, check)
    got = _fight(S, ref, on, FEW)
    check("fight", got == (True, "", ""), got)
    if not cut:
        bad = []
        for down, up in ((lambda s: s.hold(True), lambda s: s.hold(False)),
                         (lambda s: s.slash(False), lambda s: s.slash(True))):
            c, S = _start(cut)
            games.append(c)
            down(S)
            S.open()
            S.all(False, False)
            bad.append(_other(_pages(S, FEW), ref))
            up(S)
            bad.append(_other(_pages(S, FEW), on))
        check("first", not any(bad), bad)
        games += more.steps(check, _start, REF)
    hits = [h for g in games for h in g.H.boxHits.values()]
    check("boxes", not hits, f"{len(hits)}: " + "; ".join(f"{txt(h.name)} {txt(h.sample)}"[:120] for h in hits[:3]))
    errs = [f"{w}: {m[:160]}" for g in games for w, m, _ in g.errors()]
    check("errors", not errs, errs[:3])


def run(check, c=None, M=None):
    """All steps, for flow_rarescanner's suite run."""
    if not real.folder():
        return check("14 settings window: SKIPPED: the pinned RareScanner is not here (tools/pin_addons.py)", True)
    return steps(lambda step, ok, detail="": check("14 settings window: " + STEPS[step], ok, detail))


def prove(run_checks=None):
    """Each cut wants its step to fail; True when every one does."""
    good = True
    if not real.folder():
        print("proof ok  rs settings: SKIPPED, no pinned RareScanner")
        return True
    for name, (step, rel, old, new) in {**CUT, **more.CUT}.items():
        got = {}

        def note(s, ok, detail="", got=got):
            got[s] = bool(ok), str(detail)
        if name in more.CUT:
            more.steps(note, _start, REF, {rel: (old, new)}, step)
        else:
            steps(note, {rel: (old, new)})
        failed = not got[step][0]
        print(("proof ok  " if failed else "PROOF BAD ") + f"rs settings {name} ({step}): {got[step][1][:200]}")
        good = good and failed
    return good


if __name__ == "__main__":
    if "--prove" in sys.argv:
        sys.exit(0 if prove() else 1)
    seen = []

    def note(name, ok, detail=""):
        seen.append(bool(ok))
        print(("ok    " if ok else "FAIL  ") + name + (f"  [{detail}]" if detail and not ok else ""))
        return ok
    run(note)
    boxes.segment("rarescanner settings", note)
    print(f"{sum(seen)}/{len(seen)} passed")
    sys.exit(0 if all(seen) else 1)
