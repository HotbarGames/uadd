"""The pinned RareScanner loaded whole in the harness, its own settings window built from its XML by its own code (for
flow_rarescanner_settings.py). Its texts are read at run time, never written down (all rights reserved).

fill=True: each of its texts we have no Ukrainian for yet gets a made-up one (the English in Cyrillic look-alikes), so
that a place with no Ukrainian today is checked as well, and the check waits for no words.
The game's parts the harness lacks: rarescanner/real_game.lua, and menu_compositor.lua with bbf/real_menu.lua."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [p for p in (os.path.dirname(HERE), HERE) if p not in sys.path]
import addons_path
import session
from loader import Addon, Client, local_tag, read_text

MODULE, TARGET = "UADD_RareScanner", "RareScanner"
BEFORE = ["menu_compositor.lua", "bbf/real_menu.lua", "rarescanner/real_game.lua"]
WINDOW = "Core/Plugins/SettingsPlugin/RSSettingsTemplate.xml"
KINDS = {"Frame", "Button", "CheckButton", "EditBox", "ScrollFrame", "EventFrame", "Texture", "FontString"}

# Appended to Inner.lua (after the data files, before Module.lua) with fill=True.
FILL = """
do
    local A = { a="а",b="б",c="с",d="д",e="е",f="ф",g="г",h="н",i="і",j="й",k="к",l="л",m="м",n="п",o="о",p="р",q="я",
        r="г",s="ѕ",t="т",u="ц",v="в",w="ш",x="х",y="у",z="з" }
    local function Fake(en)
        local out, i = {}, 1
        while i <= #en do
            local s = en:match("^%%[-+#0]*%d*%.?%d*%a", i) or en:match("^%%%%", i) or en:match("^|c%x%x%x%x%x%x%x%x", i)
                or en:match("^|T.-|t", i) or en:match("^|[Hh].-|h", i) or en:match("^|%a", i)
            if s then out[#out + 1], i = s, i + #s
            else local c = en:sub(i, i) out[#out + 1], i = A[c:lower()] or c, i + 1 end
        end
        return table.concat(out)
    end
    local L = LibStub("AceLocale-3.0").apps.RareScanner
    ns.TestFilled = {}
    for k, en in pairs(L) do
        if type(en) == "string" and ns.AL[k] == nil then ns.AL[k], ns.TestFilled[k] = Fake(en), true end
    end
end
"""


def folder():
    d = addons_path.addons_dir()
    d = os.path.join(str(d), TARGET) if d else None
    return d if d and os.path.isfile(os.path.join(d, WINDOW)) else None


def spec(c, el, layer=None, child=False):
    """An XML element as a table for real_game.lua (H.rsx.Def)."""
    t, parts, scripts = c.lua.table(), c.lua.table(), c.lua.table()
    t["tag"], t["layer"], t["child"], t["parts"], t["scripts"] = local_tag(el.tag), layer, child or None, parts, scripts
    for a, k in (("parentKey", "key"), ("inherits", "inherits"), ("mixin", "mixin")):
        t[k] = el.get(a)
    t["hidden"] = el.get("hidden") == "true" or None
    parts["n"] = scripts["n"] = 0

    def add(to, v):
        to["n"] += 1
        to[to["n"]] = v
    for box in el:
        kind = local_tag(box.tag)
        if kind == "Size":
            t["w"], t["h"] = (float(box.get(k)) if box.get(k) else None for k in "xy")
        elif kind == "Anchors" and len(box):
            a = box[0]
            t["point"], t["rel"] = a.get("point"), a.get("relativePoint")
            t["x"], t["y"] = float(a.get("x") or 0), float(a.get("y") or 0)
        elif kind == "Layers":
            for lay in box:
                for r in lay:
                    if local_tag(r.tag) in KINDS:
                        add(parts, spec(c, r, lay.get("level")))
        elif kind in ("Frames", "ScrollChild"):
            for f in box:
                if local_tag(f.tag) in KINDS:
                    add(parts, spec(c, f, None, kind == "ScrollChild"))
        elif kind == "Scripts":
            for s in box:
                if s.get("method"):
                    one = c.lua.table()
                    one["name"], one["method"] = local_tag(s.tag), s.get("method")
                    add(scripts, one)
    return t


class Real(Client):
    """cut: { file of the module: (old, new) } applied in memory; fill, record: above, real_game.lua X.Record."""
    fill = record = False
    cut = {}

    def run_lua(self, addon, rel):
        name = rel.replace("\\", "/")
        if addon.name != MODULE or not (self.fill and name == "Inner.lua" or name in self.cut):
            return super().run_lua(addon, rel)
        text = read_text(os.path.join(addon.folder, name))
        if name in self.cut:
            old, new = self.cut[name]
            if text.count(old) != 1:
                raise LookupError(f"mutant: {name}: {text.count(old)} times: {old[:60]}")
            text = text.replace(old, new)
        if name == "Inner.lua" and self.fill:
            text += FILL.encode("utf-8").decode("latin-1")      # the runtime takes bytes as latin-1
        self.file_count += 1
        self.H.runFile(addon.name, name, text)

    def run_xml(self, addon, rel):
        super().run_xml(addon, rel.replace("RSTooltip.xml", "RStooltip.xml"))      # its file's name on this disk
        if self.record and rel.replace("\\", "/").endswith("Locales/Locales.xml"):
            self.H.rsx.Record(True)

    def xml_element(self, addon, base, el, rel):
        name = el.get("name")
        here = name and any(p in rel for p in ("SettingsPlugin", "NavPlugin"))
        if here:
            self.H.rsx.Def(name, spec(self, el))
        super().xml_element(addon, base, el, rel)
        if here and el.get("virtual") != "true" and local_tag(el.tag) in KINDS:
            self.H.rsx.Make(name)


def game(fill=True, cut=None, record=False, saved=None, before=()):
    mods = [Addon(TARGET, folder(), session.FLAVOR)]
    mods += [Addon(n, os.path.join(session.REPO, n), session.FLAVOR) for n in ("UADD", MODULE)]
    c = Real(mods, saved, "enUS")
    c.fill, c.cut, c.record = fill, cut or {}, record
    for f in BEFORE + list(before):
        c.lua.execute(read_text(os.path.join(HERE, f)))
    c.start()
    if record:
        c.H.rsx.Record(False)
    c.H.pump(40)
    return c
