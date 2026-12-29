"""A game session with the real Scrap2 (the addon Scrap 1.0 and its two parts that load on demand), run from the pinned or
installed copy at test time: no code or text of it is in this repo. The game around it: tools/harness/scrap/*.lua.

Its windows are built from its own XML (`build`: frames, regions, templates, sizes, scripts), so a click or a tooltip in the
flow is its own code. Scrap_Window and Scrap_Config load when something asks C_AddOns.LoadAddOn for them, as in the game.
"""
import os
import re

import scrap_source as G
import session
from loader import FRAME_TAGS, Addon, Client, is_file, local_tag, read_text

HERE = os.path.dirname(os.path.abspath(__file__))
TARGET, LATER = "Scrap", ("Scrap_Window", "Scrap_Config")
KINDS = FRAME_TAGS | {"EventFrame", "DropdownButton"}
REGIONS = {"Texture": "CreateTexture", "MaskTexture": "CreateMaskTexture", "FontString": "CreateFontString"}
PARTS = ("api.lua", "ui.lua", "templates.lua", "menu.lua")
ITEM = re.compile(r'<Binding\s+name="([^"]+)"([^>]*)>')


def folder(name):
    """The folder of Scrap or one of its parts (next to each other)."""
    return os.path.join(os.path.dirname(str(G.addon_dir())), name)


def installed():
    return all(is_file(os.path.join(folder(n), n + ".toc")) for n in (TARGET,) + LATER)


class ScrapClient(Client):
    """`later`: names of the parts that are installed (a missing one is an addon the player removed)."""

    def __init__(self, addons, saved=None, locale="enUS", later=LATER):
        super().__init__(addons, saved, locale)
        self.virtual, self.later = {}, {}
        self.lua.globals().SCRAP_LATER = self.load_later
        self.lua.execute(read_text(os.path.join(HERE, "menu_compositor.lua")))
        for part in PARTS:
            self.lua.globals().HARNESS.call("scrap/" + part, self.lua.eval("function(c, n) return assert(loadstring(c, n)) end")(
                read_text(os.path.join(HERE, "scrap", part)), "@harness/scrap/" + part))
        self.sc = self.H.sc
        self.sc.xml = self.template
        self.sc.kind = lambda name: local_tag(self.virtual[name][0].tag) if name in self.virtual else "Frame"
        if any(a.name == TARGET for a in addons):
            for n in later:
                self.later[n] = Addon(n, folder(n), session.FLAVOR)
            text = read_text(os.path.join(folder(TARGET), "Bindings.xml"))
            for name, rest in ITEM.findall(text):
                cat = re.search(r'category="([^"]+)"', rest)
                self.sc.bind(name, cat and cat.group(1))
        self.lua.execute("""
            local real = C_AddOns.LoadAddOn
            C_AddOns.LoadAddOn = function(name)
                local ok = SCRAP_LATER(name)
                if ok ~= nil then return ok end
                return real(name)
            end
            LoadAddOn = C_AddOns.LoadAddOn""")

    def load_later(self, name):
        """Loads one of Scrap's parts now. True when it is loaded, None when it is not one of them."""
        if name not in LATER:
            return None
        a = self.later.pop(name, None)
        if a is None:
            return any(x.name == name for x in self.addons)
        self.addons.append(a)
        self.H.addons[a.name] = self.lua.table_from({"meta": self.lua.table_from({}), "metaLower": self.lua.table_from({})})
        self.run_addon_files(a)
        self.H.fire("ADDON_LOADED", a.name)
        return True

    def run_addon_files(self, a):
        if a.name in LATER:                                    # "file.xml [AllowLoadGameType classic]"
            files, kind = [], "classic"
            for rel in a.files:
                m = re.match(r"(.*?)\s*\[AllowLoadGameType\s+([^\]]+)\]$", rel)
                if m is None or kind in m.group(2):
                    files.append(m.group(1) if m else rel)
            a.files = files
        super().run_addon_files(a)

    # ── its XML ───────────────────────────────────────────────────────────────────────────────
    def xml_element(self, addon, base, el, rel):
        tag = local_tag(el.tag)
        if addon.name not in (TARGET,) + LATER or tag not in KINDS | set(REGIONS):
            return super().xml_element(addon, base, el, rel)
        if el.get("virtual") == "true":
            self.virtual[el.get("name")] = (el, addon)
        else:
            self.build(el, self.lua.globals()[el.get("parent") or "UIParent"], addon)

    def template(self, name, w):
        """Builds one of its own templates into the frame w; False when it has none of that name."""
        if name not in self.virtual:
            return False
        self.fill(w, *self.virtual[name])
        return True

    def build(self, el, parent, addon):
        g, tag = self.lua.globals(), local_tag(el.tag)
        w = g.CreateFrame(tag, el.get("name"), parent, el.get("inherits"))
        self.fill(w, el, addon)
        if el.get("parentKey"):
            parent[el.get("parentKey")] = w
        return w

    def region(self, w, el):
        name = REGIONS[local_tag(el.tag)]
        r = w[name](w, None, None, el.get("inherits"))
        for part in el:
            if local_tag(part.tag) == "Size":
                self.size(r, part)
        if el.get("parentKey"):
            w[el.get("parentKey")] = r

    @staticmethod
    def size(w, el):
        if el.get("x"):
            w.SetWidth(w, float(el.get("x")))
        if el.get("y"):
            w.SetHeight(w, float(el.get("y")))

    def fill(self, w, el, addon):
        for part in el:
            tag = local_tag(part.tag)
            if tag == "Size":
                self.size(w, part)
            elif tag == "KeyValues":
                for kv in part:
                    w[kv.get("key")] = kv.get("value")
            elif tag == "Layers":
                for r in (r for layer in part for r in layer):
                    self.region(w, r)
            elif tag == "Frames":
                for f in part:
                    self.build(f, w, addon)
            elif tag == "ButtonText":
                w.SetFontString(w, w.CreateFontString(w, None, "ARTWORK", "GameFontNormal"))
            elif tag == "NormalFont":
                w.SetNormalFontObject(w, self.lua.globals()[part.get("style")])
            elif tag == "Scripts":
                self.scripts(w, part, addon)
        if el.get("hidden") == "true":
            w.Hide(w)

    def scripts(self, w, el, addon):
        make = self.lua.eval("function(c, n) return setfenv(assert(loadstring(c, n)), HARNESS.envFor(n:match('Scrap[%w_]*')))() end")
        for s in el:
            name = local_tag(s.tag)
            if s.get("function"):
                w.SetScript(w, name, self.lua.globals()[s.get("function")])
            elif s.text and s.text.strip():
                w.SetScript(w, name, make("return function(self, button)" + s.text + "\nend", f"@AddOns/{addon.name}/{name}"))
