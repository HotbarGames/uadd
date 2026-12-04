"""tools/harness/render_oracle.lua: the file the client draws each shown character in (render_oracle.py).

Each case builds texts in a bare harness client (no addons) and steps one frame; the oracle must name exactly the
expected hits (setup, character, and "theirs" when the blame is another addon's). Each mutant cuts one part of
render_oracle.lua / render_oracle_look.lua and wants a case to fail.
Alone: python3 -m unittest tools.test_render_oracle
"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
HARNESS = os.path.join(HERE, "harness")
for p in (HERE, HARNESS):
    if p not in sys.path:
        sys.path.insert(0, p)

CYR, LAT, ARIALN = "Fonts\\\\FRIZQT___CYR.TTF", "Fonts\\\\FRIZQT__.TTF", "Fonts\\\\ARIALN.TTF"
UA = "Interface\\\\AddOns\\\\ClassicUA\\\\assets\\\\FRIZQT_UA.ttf"
LEVEL_DOT = "\\208\\160\\209\\150\\208\\178\\208\\181\\208\\189\\209\\140 28\\194\\18338"   # «Рівень 28·38»
NAME_DOT = "\\208\\144\\209\\129\\208\\190 \\194\\183 Arrow"                              # «Асо · Arrow»

# name: (Lua body that makes texts, {(setup, char)} expected; "plain" also when cua is unknown)
CASES = {
    "cyr dot": (f'local fs = NEWFS() fs:SetFont("{CYR}", 12) fs:SetText("{LEVEL_DOT}")',
                {("all", "U+00B7")}),
    "arialn dot": (f'local fs = NEWFS() fs:SetFont("{ARIALN}", 12) fs:SetText("{LEVEL_DOT}")',
                   set()),
    "cut utf8": (f'local fs = NEWFS() fs:SetFont("{CYR}", 12) fs:SetText("\\208\\160\\209")',
                 {("all", "-")}),
    "menu row": ('MenuUtil.CreateContextMenu(UIParent, function(o, root) root:CreateButton("' + LEVEL_DOT + '") end)',
                 {("plain", "U+00B7")}),
    "family line": (f'local fs = NEWFS(nil, "OVERLAY", "GameFontHighlightSmall") '
                    f'fs:SetFontObject(GameFontHighlightSmall) fs:SetText("{NAME_DOT}")', {("plain", "U+00B7")}),
    "family latin": ('local fs = NEWFS() fs:SetFontObject(GameFontHighlightSmall) '
                     'fs:SetText("Arrow \\194\\183 Bow")', set()),
    "latin object": ('local o = CreateFont("OracleAddonFont") o:SetFont("' + LAT + '", 12) '
                     'local fs = NEWFS() fs:SetFontObject(o) fs:SetText("\\208\\144")',
                     {("all", "U+0410")}),
    "hidden": (f'local f = CreateFrame("Frame", nil, UIParent) f:SetPoint("CENTER") f:Hide() local fs = f:CreateFontString() '
               f'fs:SetFont("{CYR}", 12) fs:SetText("{LEVEL_DOT}")', set()),
    "tooltip line": (f'GameTooltip:SetOwner(UIParent) GameTooltip:AddLine("x") GameTooltip:AddLine("{LEVEL_DOT}")',
                     {("plain", "U+00B7")}),
    "chat line": (f'DEFAULT_CHAT_FRAME:AddMessage("{LEVEL_DOT}")', set()),
    "edit box": (f'local e = CreateFrame("EditBox", nil, UIParent) e:SetPoint("CENTER") e:SetFont("{CYR}", 12) e:SetText("{LEVEL_DOT}")',
                 {("all", "U+00B7")}),
    "pinned latin": ('local fs = NEWFS() fs:SetFontObject(GameTooltipText) fs:SetFont("' + LAT + '", 12) '
                     'fs:SetFontObject(GameTooltipText) fs:SetText("\\208\\144")', {("all", "U+0410")}),
    "set later": (f'local fs = NEWFS() fs:SetFont("{CYR}", 12) fs:SetText("{LEVEL_DOT}") '
                  f'fs:SetFont("{ARIALN}", 12)', set()),
    # no object, no hand-set file: the stand-in's default file, which nobody named (a template the stand-in lacks)
    "nobody's font": ('local fs = NEWFS() fs:SetText("\\208\\144")', set()),
    # the enUS client's facts only: another client's families are not modelled (_hits puts enUS back)
    "ruRU client": ('HARNESS.locale = "ruRU" local fs = NEWFS() fs:SetFont("' + LAT + '", 12) fs:SetText("\\208\\145")',
                    set()),
    # a button's own label with a family state object draws the Latin member (lesson 46); ClassicUA re-fonts it
    "button label": ('local b = CreateFrame("Button", nil, UIParent) b:SetPoint("CENTER") '
                     'b:SetNormalFontObject(GameFontNormal) b:SetText("\\208\\146")', {("plain", "U+0412")}),
    # blame: another addon's code set the text and pinned the Latin file itself (its bug, not ours): listed as theirs
    "their own pin": ('ADDON("OtherAddon", [[local fs = NEWFS() fs:SetFont("' + LAT + '", 12) fs:SetText("\\208\\147")]])',
                      {("all", "U+0413", "theirs")}),
    # the same text, but UADD's code pinned the Latin file (a give-back by path): ours
    "our pin on theirs": ('ADDON("OtherAddon", [[ORACLE_FS = NEWFS() ORACLE_FS:SetText("\\208\\148")]]) '
                          'ADDON("UADD_Test", [[ORACLE_FS:SetFont("' + LAT + '", 12)]])', {("all", "U+0414")}),
}

# name: (old text in render_oracle.lua, new text, the case that must fail)
MUTANTS = {
    "member": ("    return m and m[alphabet] or file\n", "    return file\n", "family line"),
    "utf8": ('if not b or b < 0x80 or b > 0xBF then d.bad', 'if false then d.bad', "cut utf8"),
    "sidetable": ("local function F(t, k) return t[k] end", "local function F(t, k) return rawget(t, k) end",
                  "menu row"),
    "hand": ('    if Get(fs, "__hand") and type(f) == "table" then return norm(f[1]) end\n', "", "pinned latin"),
    "tips": ("    pcall(TipLine, self, rawget(self, \"__lines\") or 1, t)\n", "", "tooltip line"),
    "shown": ("        if Shown(fs) then\n", "        if true then\n", "hidden"),
    "nofont": ('    if type(o) ~= "table" then return nil, "no font named" end\n', "", "nobody's font"),
    "locale": ('    if loc ~= "enUS" and loc ~= "enGB" then\n', "    if false then\n", "ruRU client"),
    "blame": ('    return "theirs"\n', '    return "ours"\n', "their own pin"),
    "byfont": ('or not by or NOT_THEIRS[by] then return "ours" end', 'then return "ours" end', "our pin on theirs"),
}


def _client(source=None):
    import loader
    import render_oracle
    render_oracle.MODE = "list"
    was = render_oracle.lua_source
    if source is not None:
        render_oracle.lua_source = lambda: source
    try:
        c = loader.Client([])
    finally:
        render_oracle.lua_source = was
    c.H.oracle.quiet = True
    menu = os.path.join(HARNESS, "menu_compositor.lua")
    with open(menu, encoding="latin-1") as f:
        c.lua.eval("function(c, n) return assert(loadstring(c, n))() end")(f.read(), "@harness/menu_compositor.lua")
    c.start()
    # A FontString on UIParent draws only once placed (boxes.lua Placed).
    c.lua.execute('function NEWFS(...) local fs = UIParent:CreateFontString(...) fs:SetPoint("CENTER") return fs end')
    # Code run as if from an addon's own file (the oracle's blame reads the source on the stack).
    c.lua.execute('function ADDON(name, code) return assert(loadstring(code, "@AddOns/" .. name .. "/x.lua"))() end')
    return c


def _hits(c, body):
    O = c.H.oracle
    n0 = int(c.H.count(O.hits))
    c.lua.execute(body)
    c.H.step(0.016)
    c.H.locale = "enUS"
    out = set()
    for i in range(n0 + 1, int(c.H.count(O.hits)) + 1):
        h = O.hits[i]
        out.add((str(h.setup), str(h.char)) + (("theirs",) if str(h.blame) == "theirs" else ()))
    return out


def _want(c, want):
    """cua is judged only when ClassicUA's fonts.lua was found: else a "plain" hit is all there is."""
    return want


def run_cases(source=None):
    """{case: (got, want)} for each case that differs."""
    import render_oracle
    if render_oracle.has(UA.replace("\\\\", "\\"), 0x41) is None:
        raise unittest.SkipTest("ClassicUA's FRIZQT_UA.ttf not found (pin_addons.py) or no fontTools")
    c = _client(source)
    bad = {}
    for name, (body, want) in CASES.items():
        got = _hits(c, body)
        if got != _want(c, want):
            bad[name] = (got, want)
    return bad


class RenderOracle(unittest.TestCase):
    def test_cases(self):
        self.assertEqual(run_cases(), {})

    def test_mutants(self):
        import render_oracle
        src = render_oracle.lua_source()
        for name, (old, new, case) in MUTANTS.items():
            with self.subTest(mutant=name):
                self.assertIn(old, src)
                bad = run_cases(src.replace(old, new, 1))
                self.assertIn(case, bad, f"mutant {name}: case {case} still passes")

    def test_fail_mode_skips_theirs(self):
        """In "fail" mode an ours hit fails a check (boxes.report); a theirs hit is only listed."""
        import boxes
        import render_oracle as R
        sent, was = [], (R.MODE, boxes.report)

        def no_file(*a, **k):
            raise OSError("test: no hits file")
        R.MODE, boxes.report, R.open = "fail", (lambda *a: sent.append(a)), no_file
        try:
            R.report("all", "OtherAddon", "T.theirs", "f", "U+0413", "test theirs", "w", 1, "OtherAddon", "theirs")
            R.report("all", "OtherAddon", "T.ours", "f", "U+0414", "test ours", "w", 1, "UADD", "ours")
        finally:
            R.MODE, boxes.report = was
            del R.open
        self.assertEqual([a[0] for a in sent], ["oracle[all] OtherAddon T.ours"])


if __name__ == "__main__":
    unittest.main()
