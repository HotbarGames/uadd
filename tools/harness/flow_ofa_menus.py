"""UADD_OneForAll on OneForAll's nameless windows on UIParent (Lesson 2 again: no walk root reaches them): its shared
drop-down list, its cascade menus, its "never suggested" lists, its dungeon map settings popup and its info bar menu
(UADD_OneForAll/Menus.lua, caught at birth by Born.lua). Built by the stand-in (tools/harness/ofa/OneForAll/Menus.lua,
Lang.lua) as the pinned code builds them (SHAPES below checks the pinned files still do; lesson 60). Measured by the
letters drawn (H.glyphWidths): each list must hold its rows of ours (lessons 5, 102).

  ofm dd        first open: each row ours in a Cyrillic font, the list as wide as its longest row (its own measure saw
                ours); a gear set named as a word of ours and made-up English: English; held, opened held then released
                (widened), off (its own font), on again while open
  ofm cascade   its filter menu: ours, wide enough with its arrows; held, released
  ofm never     "<title>  |  <n items>", its hint, its button; a row's item by its id (Item route, its grey count kept),
                an unknown item English, "Item <id>" ours; held, off, on again
  ofm pop       its dungeon map settings: ours, wide enough; opened held then released (widened); off, on again
  ofm bar       its info bar menu: ours, wide enough
  ofm secret    the client's secret sizes and "shown" (lesson 98): no error, the module on, the list as it was
  ofm other     the same list shape made by other code: English
Every step: no Lua error.

python3 tools/harness/flow_ofa_menus.py           the checks
python3 tools/harness/flow_ofa_menus.py --prove   each fix taken out in memory: its check must FAIL
"""
import gc
import os
import sys

import flow_ofa as F
from loader import Client, lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))

# Each window as the pinned code makes it (the stand-in's shape).
SHAPES = {
    "UI/Widgets.lua": ('ddMenu = CreateFrame("Frame", nil, UIParent)', "ddMenu.rows = {}",
                       'r.text = FLT.NewFS(r, nil, "OVERLAY", "GameFontHighlight")',
                       "local need = (r.text:GetStringWidth() or 0) + 22 + (o.remove and 24 or 10) + 8",
                       'm = CreateFrame("Frame", nil, UIParent)', "UI.FramedPanel(m); m.rows = {}; m.level = level",
                       "local need = (r.text:GetStringWidth() or 0) + 22 + (it.children and 24 or 10) + 8"),
    "UI/QoL.lua": ('local m = CreateFrame("Frame", nil, UIParent)', "m.catcher, m.rows, m.offset = catcher, {}, 0",
                   'm.title:SetText(L[src.title] .. "  |  " .. (#ids == 1 and L["1 item"] or string.format(L["%d items"], '
                   '#ids)))',
                   'r.text:SetText((name or (L["Item"] .. " " .. id)) .. (src.label and ("  |cffb8b0a0" .. src.label(id) '
                   '.. "|r") or ""))',
                   'local r = CreateFrame("Frame", nil, m); r:SetSize(280, 22)',
                   'r.x = CreateFrame("Button", nil, r)'),
    "UI/DungeonMap.lua": ('pop = CreateFrame("Frame", nil, UIParent); pop._ofaNoBG = true',
                          'cb.label = FLT.NewFS(pop, nil, "OVERLAY", "GameFontHighlightSmall")',
                          "w = math.max(w, (cb:GetWidth() or 22) + 8 + (cb.label:GetStringWidth() or 0))",
                          "pop:SetSize(math.max(170, w + 26), -y + 8)"),
    "UI/InfoBar.lua": ('local m = CreateFrame("Frame", nil, UIParent)', "UI.FramedPanel(m); m.rows = {}",
                       "local need = (r.text:GetStringWidth() or 0) + 22 + (o.sub and 28 or 12)"),
}

# check name: (file, old text, new text): the fix it stands on, taken out in memory.
PROOFS = {
    "dd first open": ("Menus.lua", "    if ns.On() then ns.Screen.W.Hook(fs) end\n", ""),
    "dd: a gear set": ("Menus.lua", "    return W.IsSet ~= nil and W.IsSet(s) or W.GearTyped ~= nil and W.GearTyped(s) "
                       "or false\n", "    return false\n"),
    "dd opened held": ("Menus.lua", "    for top in pairs(tops) do Refit(top) end\n", ""),
    "dd on again": ("Menus.lua", "    for fs in pairs(texts) do S.W.Hook(fs) end\n", ""),
    "cascade first": ("Born.lua", "        if g == ui then return Top(p) and \"menu\" or nil end\n",
                      "        if g == ui then return nil end\n"),
    "never list: its title": ("Menus.lua", " or Spaced(s)", ""),
    "never list rows": ("Screen.lua", "        if item == nil then item = ns.Menus.Row(fs, s) end", "        local _ = 0"),
    "dungeon map settings opened": ("Menus.lua", "    if rawget(top, \"_ofaNoBG\") == true then return Widen(top) end\n",
                                    ""),
    "dungeon map settings: ours": ("Born.lua", 'return rawget(f, "_ofaNoBG") == true or type(rawget(f, "rows")) == "table"',
                                   'return type(rawget(f, "rows")) == "table"'),
    "secret sizes": ("Menus.lua", "    if type(v) ~= \"number\" or U.Secret(v) then return nil end\n",
                     "    if type(v) ~= \"number\" then return nil end\n"),
    "the same list": ("Born.lua", "        kind = U.CalledFrom(FROM) == true and k\n", "        kind = k\n"),
}


def game(cut=None):
    c = Client([F.STAND_IN, F._addon("UADD"), F._addon(F.MODULE)], None, "enUS")
    c.lua.execute(F.CUT_LUA)
    if cut:
        box = c.H.ofacut
        box.file, box.old, box.new = (lua_str(x) for x in cut)
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_menus.lua")))
    c.H.glyphWidths = True
    c.start()
    c.H.pump(20)
    return c


def shapes(check):
    name = "ofm its windows are built as the flow builds them (the pinned Widgets, QoL, DungeonMap, InfoBar)"
    try:
        import ofa_source
        root = ofa_source.addon_dir()
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: OneForAll not found ({type(e).__name__})")
    missing = []
    for f, want in SHAPES.items():
        path = os.path.join(root, *f.split("/"))
        if not os.path.isfile(path):
            return check(name, None, f"SKIP: OneForAll is not installed (no {f})")
        code = read_text(path)
        missing += [f"{f}: {s}" for s in want if s not in code]
    check(name, not missing, f"not in the addon any more: {missing}")


def run(check, cut=None):
    c = game(cut)
    try:
        res = c.H.ofm.run()
        for r in res.values():
            check("ofm " + txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "")
    except Exception as e:  # noqa: BLE001
        check("ofm the step ran", False, str(e)[:300])
    errs = c.errors()
    check("ofm no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    del c
    gc.collect()


def run_checks(cut=None):
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(F.Check("ofa: " + name, True if skip else bool(ok),
                              ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not F.module_there():
        check("module", None, f"SKIP: {F.MODULE} folder missing")
        return checks, {"module": False}
    run(check, cut)
    if cut is None:
        shapes(check)
    return checks, {"module": True}


def prove():
    bad = 0
    for step, cut in PROOFS.items():
        src = read_text(os.path.join(F.session.REPO, F.MODULE, cut[0]))
        if src.count(cut[1]) != 1:
            print(f"PROOF BAD {step}: its fix is in {cut[0]} {src.count(cut[1])} times")
            bad += 1
            continue
        cs, _ = run_checks(cut)
        failed = [x.name for x in cs if x.name.startswith("ofa: ofm " + step) and not x.ok]
        print(("proof ok  " if failed else "PROOF BAD ") + step + ": " + "; ".join(failed)[:300])
        bad += not failed
    return bad


if __name__ == "__main__":       # alone: python3 tools/harness/flow_ofa_menus.py [--prove]
    if "--prove" in sys.argv:
        sys.exit(1 if prove() else 0)
    cs, fs = run_checks()
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("ok    " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "ok    " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
