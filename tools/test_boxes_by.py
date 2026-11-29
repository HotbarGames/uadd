"""tools/harness/boxes_by.lua: who put UADD's Cyrillic file on a text, for the glyph rule of boxes.lua (lesson 51).

UALL Forever's Welcome window draws an en dash in the same game file through its own font object: that box is
UALL Forever's, not UADD's, so the glyph rule leaves it. Each case runs from a chunk named like the addon file that
makes the call, in a small stand-in of the widgets (a font object by template, SetFont); boxes.lua's SetFont and
SetFontObject wrapper is copied here. Each mutant cuts one part of boxes_by.lua and wants a case to fail.
Alone: python3 -m unittest tools.test_boxes_by
"""
import os
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "harness", "boxes_by.lua")

STAND_IN = r"""
CYR, LAT = "Fonts\\FRIZQT___CYR.TTF", "Fonts\\FRIZQT__.TTF"
UADD = { IsCyrFont = function(p) return p == CYR end }
local W = {}
HARNESS = { Widget = W }
local objects = { UALLF_GameFontHighlight = { __name = "UALLF_GameFontHighlight", __font = { CYR, 12, "" } },
    UADD_CyrFont1 = { __name = "UADD_CyrFont1", __font = { CYR, 12, "" } },
    GameFontNormal = { __name = "GameFontNormal", __font = { LAT, 12, "" } } }
function W.CreateFontString(self, name, layer, template)
    local fs = { __font = { LAT, 12, "" } }
    local o = objects[template]
    if o then fs.__fontObject, fs.__font = o, { unpack(o.__font) } end
    return fs
end
function W.SetFont(fs, p, s) fs.__font = { p, s, "" } end
function W.SetFontObject(fs, name) local o = objects[name] fs.__fontObject, fs.__font = o, { unpack(o.__font) } end
"""

# As boxes.lua: after each SetFont and SetFontObject, H.boxFileBy with the file before.
WRAP = r"""
local H, W = HARNESS, HARNESS.Widget
for _, m in ipairs({ "SetFont", "SetFontObject" }) do
    local was = W[m]
    W[m] = function(self, ...)
        local f0 = rawget(self, "__font")
        local r = { was(self, ...) }
        pcall(H.boxFileBy, self, type(f0) == "table" and f0[1] or nil)
        return unpack(r)
    end
end
"""


def At(source, body):
    """A Lua chunk run as if from that addon file: function(...) body end. A `return f()` would be a tail call, its
    file gone from the stack, so a made text is kept in a local first."""
    if body.startswith("return "):
        body = "local fs = " + body[len("return "):] + " return fs"
    return source, "return function(W, CYR, LAT, a, b) " + body + " end"


CALLS = {
    "uallf_new": At("@AddOns/UALLF/Welcome.lua",
                    'return W.CreateFontString({}, nil, "OVERLAY", "UALLF_GameFontHighlight")'),
    "uallf_set": At("@AddOns/UALLF/Welcome.lua", "W.SetFont(a, CYR, 12)"),
    "addon_new": At("@AddOns/OneForAll/UI/MainFrame.lua",
                    'return W.CreateFontString({}, nil, "OVERLAY", "GameFontNormal")'),
    "addon_uaddobj": At("@AddOns/OneForAll/UI/MainFrame.lua",
                        'return W.CreateFontString({}, nil, "OVERLAY", "UADD_CyrFont1")'),
    "uadd_set": At("@AddOns/UADD/Font.lua", "W.SetFont(a, CYR, 13)"),
    "addon_readback": At("@AddOns/OneForAll/UI/MainFrame.lua", "W.SetFont(a, a.__font[1], 10)"),
    "addon_latin": At("@AddOns/OneForAll/UI/MainFrame.lua", "W.SetFont(a, LAT, 12)"),
    "nobody_set": At("@harness/wow_button.lua", "W.SetFont(a, CYR, 12)"),
}

# name: (old text in boxes_by.lua, new text, the case that must fail)
MUTANTS = {
    "template": ("    if type(fs) == \"table\" then pcall(FileBy, fs, nil) end\n", "", "UALL Forever's template"),
    "readback": ("if not (type(p0) == \"string\" and isCyr(p0)) then", "if true then", "read back"),
    "uaddobj": ('    if type(o) == "table" and tostring(rawget(o, "__name") or ""):find("^UADD") then theirs[fs] = nil'
                ' return end\n', "", "a UADD object"),
    "uadd": ('        if s:find("^@AddOns/UADD") then theirs[fs] = nil return end\n', "", "UADD's SetFont"),
}


def lua51():
    try:
        from lupa import lua51 as lupa
    except ImportError:
        return None
    return lupa


def cases(src):
    """[(name, ok)] for the boxes_by.lua source `src`."""
    lupa = lua51()
    L = lupa.LuaRuntime(unpack_returned_tuples=True)
    L.execute(STAND_IN)
    L.eval("function(s, n) return assert(loadstring(s, n))() end")(src, "@harness/boxes_by.lua")
    L.execute(WRAP)
    load = L.eval("function(s, n) return assert(loadstring(s, n))() end")
    G = L.globals()
    W, cyr, lat = G.HARNESS.Widget, G.CYR, G.LAT
    theirs = G.HARNESS.boxTheirFile

    def call(name, a=None):
        source, body = CALLS[name]
        return load(body, source)(W, cyr, lat, a)

    out = []
    welcome = call("uallf_new")
    out.append(("UALL Forever's template: its file, theirs", theirs(welcome)))
    row = call("addon_new")
    call("uallf_set", row)
    out.append(("UALL Forever's SetFont of that file on a Latin text: theirs", theirs(row)))
    call("uadd_set", row)
    out.append(("UADD's SetFont of that file after it: ours again", not theirs(row)))
    tab = call("addon_new")
    call("uadd_set", tab)
    out.append(("UADD's SetFont on an addon's text: ours", not theirs(tab)))
    call("addon_readback", tab)
    out.append(("the addon's SetFont of ours read back (OneForAll's tab bar): still ours", not theirs(tab)))
    call("addon_latin", tab)
    out.append(("its own Latin file back: nothing to say", not theirs(tab)))
    out.append(("a UADD object by the addon's template: ours", not theirs(call("addon_uaddobj"))))
    plain = call("addon_new")
    call("nobody_set", plain)
    out.append(("set by no addon code: ours (strict)", not theirs(plain)))
    return [(n, bool(ok)) for n, ok in out]


def read():
    with open(SRC, encoding="latin-1") as f:
        return f.read()


@unittest.skipIf(lua51() is None, "lupa (Lua 5.1) is not installed")
class BoxesBy(unittest.TestCase):
    def test_cases(self):
        bad = [n for n, ok in cases(read()) if not ok]
        self.assertEqual(bad, [])

    def test_mutants(self):
        src = read()
        for name, (old, new, case) in MUTANTS.items():
            with self.subTest(mutant=name):
                self.assertEqual(src.count(old), 1, f"{name}: its part is in boxes_by.lua once")
                failed = [n for n, ok in cases(src.replace(old, new)) if not ok]
                self.assertTrue(any(n.startswith(case) or case in n for n in failed),
                                f"{name}: cut, yet no case about {case!r} fails ({failed})")


if __name__ == "__main__":
    unittest.main()
