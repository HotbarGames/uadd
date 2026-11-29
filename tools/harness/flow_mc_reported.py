"""UADD_Mastercraft with the installed UALL Forever itself (no stub routes, no ClassicUA), as on the owner's character
of 2026-11-29: every camping object's blueprint line on its Forever tab and in the Codex's recipe tooltip, made the way
Tabs/Forever.lua HowText makes it from the installed CampData.lua (read at test time, never kept here), and a supply
faction's line.

  * A blueprint line whose NPCs and places UALL Forever's routes all answer: the whole line ours, each name UALL
    Forever's word. One name no route answers: the whole line English (lessons 6, 9, 20).
  * A supply faction's line: UALL Forever has the faction's word, but no hook of its looks a faction up by its English
    name (lesson 49), so with UALL Forever alone the line stays whole English. With ClassicUA it is ours
    (flow_mc_sources: the faction through a route).

Alone: python3 tools/harness/flow_mc_reported.py [--prove]; --prove also runs MUTANTS, each must fail its step."""
import gc
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import hashtext  # noqa: E402
import session  # noqa: E402
from loader import Addon, Client, lua_str, read_text, txt  # noqa: E402

REPORT = "29:b1d7669f"
ROUTES = ("Text", "Zone", "Npc", "Item")      # UADD_Mastercraft/Words.lua ROUTES, in its order
LISTS = ((", ", ", "), (" / ", " / "), (" or ", " або "))
# name -> (file, the fix, what it was before, the step that must fail then)
MUTANTS = {
    "blueprint label": ("data/text10.lua", 'E["9:c819507a"] = ', 'E["9:c819507x"] = ',
                        "UALL Forever answers every name: the whole line ours"),
}
ASK = """function(s)
    for _, k in ipairs({ %s }) do
        local look = UADD.UALL and UADD.UALL[k]
        if type(look) == "function" then
            local ua = look(s)
            if type(ua) == "string" and ua ~= "" then return ua end
        end
    end
end""" % ", ".join(f'"{r}"' for r in ROUTES)


def uallf_dir():
    d = os.path.join(session.addons_dir(), "UALLF")
    return d if os.path.isfile(os.path.join(d, "UALLF.toc")) else None


def reported(addon):
    """Each camping object's "reported" (where Wowhead says its blueprint drops), from the installed CampData.lua."""
    try:
        data = (addon / "CampData.lua").read_text(encoding="utf-8", errors="replace")
    except OSError:
        return []
    return sorted(set(re.findall(r'reported = "([^"\\]+)"', data)))


def supply_faction(d):
    """A supply faction UALL Forever has a word for, by its English name (UALLF/Factions.lua, read at test time)."""
    try:
        data = open(os.path.join(d, "Factions.lua"), encoding="utf-8", errors="replace").read()
    except OSError:
        return None
    m = re.search(r'\["([A-Za-z\' ]+ Supply and Logistics)"\] = "[^"]+"', data)
    return m and m[1]


def model(ask, v, i=0):
    """What Words.lua's List gives for a list of names: each name UALL Forever's word, joined back; None if one
    is missing (no counts in these lists)."""
    if i >= len(LISTS):
        return ask(v)
    sep, back = LISTS[i]
    if sep not in v:
        return model(ask, v, i + 1)
    whole = ask(v)
    if whole:
        return whole
    out = [model(ask, part, i + 1) if part else None for part in v.split(sep)]
    return None if None in out else back.join(out)


def _game(F, d, cut=None):
    c = Client([F._stand_in(), F._addon("UADD"), Addon("UALLF", d, session.FLAVOR), F._addon(F.MODULE)], None, "enUS")
    c.lua.execute(read_text(os.path.join(HERE, "flow_mastercraft.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_mc_code.lua")))
    if cut:
        import mc_prove
        c.lua.execute(mc_prove.CUT_LUA)
        m = c.H.mccut
        m.addon, m.file, m.old, m.new = map(lua_str, (F.MODULE,) + tuple(cut))
        c.H.boxQuiet = True
    c.start()
    c.H.pump(200)
    return c, c.H.mcCode


def steps(check, F, src, cut=None):
    import flow_mc_sources as S
    d = uallf_dir()
    if not d:
        check("real UALL Forever (skipped: UALLF is not installed)", True, "")
        return False
    addon = F.addon_dir()
    from pathlib import Path
    label, en = S.code_label(Path(addon), S.BP_LABEL), {hashtext.key(e): e for e, _ in src}
    where, faction = reported(Path(addon)), supply_faction(d)
    check("real UALL Forever: the label, the where-text, the camping objects and a supply faction read from the "
          "installed addons", bool(label) and REPORT in en and len(where) >= 5 and bool(faction),
          (label, REPORT in en, len(where), faction))
    if not (label and REPORT in en and where and faction):
        return False
    c, C = _game(F, d, cut)
    look = c.ev(ASK)

    def ask(s):
        ua = look(lua_str(s))
        return txt(ua) if ua else None
    n = [0]

    def put(text):
        n[0] += 1
        C.text(lua_str(f"rp{n[0]}"))
        return txt(C.set(lua_str(f"rp{n[0]}"), lua_str(text)))
    head = f"{S.BP_WHITE}{label}|r  {S.BP_GREY}-|r  "
    head_uk = f"{S.BP_WHITE}{txt(C.want(lua_str(S.BP_LABEL)))}|r  {S.BP_GREY}-|r  "
    ours, english = [], []
    for v in where:
        uk = model(ask, v)
        line = head + en[REPORT] % v
        want = head_uk + txt(C.fill(lua_str(REPORT), lua_str(uk))) if uk else line
        (ours if uk else english).append((v, line, want, put(line), txt(C.tip(lua_str(line))) if uk else ""))
    check("real UALL Forever: some camping objects with every name known, some with one missing",
          ours and english, (len(ours), len(english)))
    bad = [(v, got) for v, _, want, got, _ in ours if got != want]
    check("real UALL Forever answers every name: the whole line ours (its Forever tab)", ours and not bad, bad[:3])
    bad = [(v, got) for v, _, want, _, got in ours if got != want]
    check("real UALL Forever answers every name: the whole line ours (the Codex's recipe tooltip)",
          ours and not bad, bad[:3])
    bad = [(v, got) for v, line, _, got, _ in english if got != line]
    check("real UALL Forever lacks a name: the whole line English", english and not bad, bad[:3])
    line = f"{faction}  {S.GREY}Neutral  75 / 3000|r"
    got = put(line)
    check("real UALL Forever alone: no route knows a faction by its English (lesson 49), the line stays English",
          ask(faction) is None and got == line, (ask(faction), got))
    was = bool(c.H.mccut.wasCut) if cut else False
    del c, C
    gc.collect()
    return was if cut else True


def run(check, F, src):
    steps(check, F, src)
    gc.collect()


def mutants(check, F, src):
    for name, (f, old, new, step) in MUTANTS.items():
        k = read_text(os.path.join(session.REPO, F.MODULE, *f.split("/"))).count(old)
        if k != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {k} times")
            continue
        got = []
        was = steps(lambda what, ok, detail="": got.append((what, ok)), F, src, (f, old, new))
        bad = [w for w, ok in got if not ok]
        check(f"mutant {name}: {f} fix cut, '{step}' fails", was and any(step in w for w in bad), f"cut={was}; failed: {bad}")


if __name__ == "__main__":
    import flow_mastercraft as F
    out = []

    def check(name, ok, detail=""):
        out.append((name, bool(ok), detail))
    rows = F.rows()
    if not rows:
        check("real UALL Forever (skipped: Mastercraft is not installed)", True)
    else:
        run(check, F, rows)
        if "--prove" in sys.argv:
            mutants(check, F, rows)
    for name, ok, detail in out:
        print(("ok    " if ok else "FAIL  ") + name + (f"  [{detail}]" if detail != "" and not ok else ""))
    print(f"{sum(ok for _, ok, _ in out)}/{len(out)} passed")
    sys.exit(0 if all(ok for _, ok, _ in out) else 1)
