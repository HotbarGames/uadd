"""Loads WoW addons into a Lua 5.1 state with the harness stubs, the way the client does.

One `Client` is one game session: a fresh Lua state, every addon's files run in TOC order, then
ADDON_LOADED per addon, saved variables restored from the previous session (a /reload).
"""
import gc
import os
import re
import weakref
import xml.etree.ElementTree as ET

import encoding
import tipfont
import tocfields

HERE = os.path.dirname(os.path.abspath(__file__))
STUBS = ["wow_core.lua", "wow_lua.lua", "wow_widgets.lua", "wow_api.lua", "wow_widgets2.lua",
         "wow_glyphs.lua", "wow_focus.lua", "wow_frames.lua",
         "wow_api2.lua", "wow_frames2.lua", "wow_fontfam.lua", "wow_api3.lua", "wow_load.lua",
         "wow_button.lua", "wow_helptip.lua", "wow_fontlive.lua"]
FRAME_TAGS = {"Frame", "Button", "CheckButton", "EditBox", "ScrollFrame", "Slider", "StatusBar",
              "GameTooltip", "MessageFrame", "ScrollingMessageFrame", "Cooldown", "Model",
              "PlayerModel", "ColorSelect", "SimpleHTML"}


def lua_runtime():
    """Returns the lupa Lua 5.1 module, or None when it is not installed."""
    try:
        from lupa import lua51
    except ImportError:
        return None
    return lua51


_TEXT = {}       # path -> (pass, (mtime_ns, size), text): a run reads the same ~1000 files 27k times
_KEEP = 200_000  # bytes: a bigger file is read again each time (1 ms a MB): 20 of them were 45 of the memo's 57 MB
_TOC = {}        # path -> ((mtime_ns, size), tocfields.Fields)
_XML = {}        # file text -> parsed root: keyed by the text, so a flow that serves a cut file gets its own parse
_IS = {}         # path -> (pass, is a file)
WATCH = None     # jobinputs.py's recorder: told of each file asked for here, also when the memo answers
_PASS = [None]   # None: stat on every read; else one stat per path per pass (a stat on /mnt/c costs ~1.6 ms)
# The walks' real-time cap a frame (UADD/WalkJob.lua U.WalkMS, 3 ms) lifted as UADD loads: flows wait a few game
# frames for a walk, and a real-clock cap makes that wait measure the PC's load (lesson 22 again; flow_rts step 14
# failed so under 9 checks at once). The unit cap still slices. tools/test_walk_spread.py proves the cap. None: real.
WALK_MS = 1e9


def fresh():
    """Starts a new pass: from now on each file is stat'ed once (its first read), then served from memory.
    A file edited after its first read in this pass is seen at the next pass. pool.py starts one per run."""
    _PASS[0] = object()


def is_file(path):
    """os.path.isfile, asked once per path per pass (see fresh())."""
    if WATCH is not None:
        WATCH("stats", path)
    if _PASS[0] is None:
        return os.path.isfile(path)
    hit = _IS.get(path)
    if hit is None or hit[0] is not _PASS[0]:
        hit = _IS[path] = (_PASS[0], os.path.isfile(path))
    return hit[1]


def read_text(path):
    if WATCH is not None:
        WATCH("files", path)
    hit = _TEXT.get(path)
    if hit and _PASS[0] is not None and hit[0] is _PASS[0]:
        return hit[2]
    st = os.stat(path)
    key = (st.st_mtime_ns, st.st_size)          # an edit is seen at once (or at the next pass)
    if hit and hit[1] == key:
        _TEXT[path] = (_PASS[0], key, hit[2])
        return hit[2]
    with open(path, "rb") as f:
        data = f.read()
    if data.startswith(b"\xef\xbb\xbf"):
        data = data[3:]
    text = data.decode("latin-1")   # bytes as-is: the Lua state converts strings with latin-1
    if len(text) <= _KEEP:
        _TEXT[path] = (_PASS[0], key, text)
    return text


def parse_xml(text):
    """The XML root of a file's text (comments and stray namespace attributes taken out), parsed once per text.
    Raises ET.ParseError. The root is shared: read it, never change it."""
    root = _XML.get(text)
    if root is None:
        clean = re.sub(r"<!--.*?-->", "", text, flags=re.S)
        clean = re.sub(r'\s[A-Za-z]+:[A-Za-z]+="[^"]*"', '', clean)  # xsi:... without xmlns:xsi
        root = _XML[text] = ET.fromstring(clean)
    return root


def txt(v):
    """A Lua string (latin-1 bytes) as real text."""
    return v.encode("latin-1").decode("utf-8", errors="replace") if isinstance(v, str) else v


def lua_str(text):
    """Real text as the Lua state sees it (UTF-8 bytes)."""
    return text.encode("utf-8").decode("latin-1")


def parse_toc(path):
    """Returns (its fields, list of files) from a .toc: a tocfields.Fields of its own, the file read once per version."""
    if WATCH is not None:
        WATCH("files", path)
    st = os.stat(path)
    key = (st.st_mtime_ns, st.st_size)
    if path not in _TOC or _TOC[path][0] != key:
        _TOC[path] = (key, tocfields.Fields(path))
    return _TOC[path][1].own_copy(), list(_TOC[path][1].files)


def find_toc(folder, name, flavor):
    for candidate in (f"{name}_{flavor}.toc", f"{name}.toc"):
        p = os.path.join(folder, candidate)
        if is_file(p):
            return p
    raise FileNotFoundError(f"no TOC for {name} in {folder}")


def local_tag(tag):
    return tag.split("}")[-1]


class Addon:
    def __init__(self, name, folder, flavor):
        self.name, self.folder = name, folder
        self.toc = find_toc(folder, name, flavor)
        self.meta, self.files = parse_toc(self.toc)

    def list_field(self, key):
        v = self.meta.get(key, "")
        return [x.strip() for x in v.split(",") if x.strip()]

    @property
    def saved(self):
        return self.list_field("SavedVariables") + self.list_field("SavedVariablesPerCharacter")


_GAMES = []      # a weakref to each game's Lua state: which ones this process still has in memory
_STATE = []
_KEPT = [0]      # how many were in memory after the last sweep()


def _state(lua51):
    """LuaRuntime as a class that takes weakrefs (its own does not)."""
    if not _STATE:
        _STATE.append(type("State", (lua51.LuaRuntime,), {}))
    return _STATE[0]


def games():
    """How many games' Lua states are in memory."""
    _GAMES[:] = [g for g in _GAMES if g() is not None]
    return len(_GAMES)


def sweep():
    """Frees the games nobody plays any more. A state goes with its Client by itself, unless a Python function given
    to it holds something of that game (H.x = lambda: c.y): that is a loop only Python's collector ends, and it runs
    too rarely (it counts Python objects, not the 90 MB of Lua behind one): a job of 43 games held 2.6 GB."""
    if games() > _KEPT[0]:
        gc.collect()
    _KEPT[0] = games()


class Client:
    """A game session. `addons` is a list of Addon in load order."""

    def __init__(self, addons, saved_text=None, locale="enUS"):
        lua51 = lua_runtime()
        if lua51 is None:
            raise RuntimeError("lupa (Lua 5.1) is not installed")
        sweep()
        self.lua = _state(lua51)(unpack_returned_tuples=True, encoding="latin-1")
        _GAMES.append(weakref.ref(self.lua))
        # Lua's default is to clean up when its memory has doubled: 320 MB for a game that uses 115. This: 255.
        self.lua.execute("collectgarbage('setpause', 150) collectgarbage('setstepmul', 400)")
        self.addons = addons
        run_stub = self.lua.eval("function(c, n) return assert(loadstring(c, n))() end")
        for stub in STUBS:
            run_stub(read_text(os.path.join(HERE, stub)), "@harness/" + stub)
        encoding.install(self.lua)
        self.H = self.lua.globals().HARNESS
        self.H.locale = locale
        self.H.tipReport = tipfont.report           # the tooltip font check (wow_fontfam.lua)
        # The TOC's fields stay in Python, read when the game asks for one: QuestieDB keeps its database in them
        # (134,753 fields), and a copy in each game's Lua state was 50 MB and a second of every start.
        fields = self.lua.eval("""function(meta, lower)
            local function from(get) return setmetatable({}, { __index = function(_, k) return get(k) end }) end
            return { meta = from(meta), metaLower = from(lower) }
        end""")
        for i, a in enumerate(addons, 1):
            self.H.addons[a.name] = fields(a.meta.get, a.meta.get_any_case)
            self.H.addonOrder[i] = a.name
        self.saved_text = saved_text or {}
        self.file_count = 0

    # ── running files ──────────────────────────────────────────────────────────────────────────
    def run_lua(self, addon, rel):
        path = os.path.join(addon.folder, *rel.replace("\\", "/").split("/"))
        if not is_file(path):
            self.lua.globals().HARNESS.report("missing file", f"{addon.name}/{rel}")
            return
        self.file_count += 1
        self.H.runFile(addon.name, rel.replace("\\", "/"), read_text(path))

    def run_xml(self, addon, rel):
        path = os.path.join(addon.folder, *rel.replace("\\", "/").split("/"))
        if not is_file(path):
            self.H.report("missing file", f"{addon.name}/{rel}")
            return
        base = os.path.dirname(rel.replace("\\", "/"))
        try:
            root = parse_xml(read_text(path))
        except ET.ParseError as e:
            self.H.report('xml ' + addon.name + '/' + rel, str(e))
            return
        for el in root:
            self.xml_element(addon, base, el, rel)

    def xml_element(self, addon, base, el, rel):
        tag = local_tag(el.tag)
        if tag in ("Script", "Include"):
            f = el.get("file")
            if f:
                child = f.replace("\\", "/")
                child = f"{base}/{child}" if base else child
                (self.run_xml if child.lower().endswith(".xml") else self.run_lua)(addon, child)
            elif tag == "Script" and (el.text or "").strip():
                self.H.runSnippet(addon.name, rel, el.text)
        elif tag in FRAME_TAGS and el.get("name") and el.get("virtual") != "true":
            name = el.get("name").replace("$parent", "")
            self.H.xmlFrame(tag, name, el.get("parent"), el.get("hidden") == "true",
                            el.get("autoFocus") == "false")

    def run_addon_files(self, addon):
        state = self.H.addons[addon.name]
        state.loading = True
        for rel in addon.files:
            if rel.lower().endswith(".xml"):
                self.run_xml(addon, rel)
            else:
                self.run_lua(addon, rel)
        state.loading = False
        state.loaded = True

    # ── a session ─────────────────────────────────────────────────────────────────────────────
    def start(self):
        """Loads every addon in order, firing ADDON_LOADED after each, then logs in.

        Saved variables arrive like in the client: right before the addon's ADDON_LOADED, or
        before its first file with LoadSavedVariablesFirst."""
        for a in self.addons:
            first = a.meta.get("LoadSavedVariablesFirst") == "1"
            if first:
                self.H.loadSaved(self.saved_text.get(a.name, ""), a.name)
            self.run_addon_files(a)
            if a.name == "UADD" and WALK_MS is not None:
                self.lua.execute("UADD.WalkMS = %r" % WALK_MS)
            if not first:
                self.H.loadSaved(self.saved_text.get(a.name, ""), a.name)
            self.H.fire("ADDON_LOADED", a.name)
        self.H.loggedIn = True
        self.H.fire("PLAYER_LOGIN")
        self.H.fire("PLAYER_ENTERING_WORLD", True, False)
        self.H.fire("ZONE_CHANGED_NEW_AREA")

    def dump_saved(self):
        """Returns {addon: Lua source of its saved variables}, as written on logout."""
        self.H.fire("PLAYER_LOGOUT")
        return {a.name: self.H.dumpSaved(self.lua.table_from(a.saved)) for a in self.addons if a.saved}

    # ── helpers for the flow ──────────────────────────────────────────────────────────────────
    def errors(self):
        out = []
        errs = self.H.errorList()
        for i in range(1, int(self.H.count(errs)) + 1):
            e = errs[i]
            out.append((txt(e.where), txt(e.msg), txt(e.tb)))
        return out

    def chat(self):
        return [txt(x) for x in self.lines(self.H.chat)]

    def lines(self, lua_table):
        return [lua_table[i] for i in range(1, int(self.H.count(lua_table)) + 1)]

    def ev(self, code):
        return self.lua.eval(code)

    def slash(self, text):
        self.H.call("/uadd " + text, self.lua.globals().SlashCmdList.UADD, text, self.lua.globals().ChatFrame1EditBox)
