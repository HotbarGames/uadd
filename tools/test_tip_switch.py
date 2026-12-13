"""The hover moving from one bag item to the next stays cheap (docs/LESSONS6.md, lesson 53; docs/HASH.md, Speed).

A new item is a cold fill: every line is new, so no kept answer helps (U.TextMemo works only for the same text).
Each tooltip module then asks its own index (UADD/Hash.lua) for the same line, one after another, and most of
the time went to Hash.lua: the prefix hashes made again by every index, and a 64-bit-safe multiply (MulMod) at
each place a middle piece could start. Now the next index keeps the prefixes of the same text, the last hash is
kept, the suffix hashes need no MulMod, and a middle piece's hash is rolled on from the place before, so the
full check runs only where it fits. The answers are the same (tools/test_hashtext.py, flow_hash.py).

Counted in VM steps, never in ms, so it is the same on any PC:
  * a bare Lua with Hash.lua: the next index on the same text skips the prefix work; U.Hash of the same text
    again is almost free; a loose template over a long text costs few steps a byte;
  * the whole bench (tools/harness/tip_switch.lua, every module flow_focus loads plus DCI and LootTriage, 16
    lines): all of UADD's work per switch, cold and warm, missed off and on, stays under its bound (TOTAL); the
    work in Hash.lua in a cold switch stays under its bound, our line is Ukrainian in a Cyrillic font, the
    made-up lines stay English, and no new error.
Mutants: each speed-up cut out of Hash.lua, and the kept answers cut out (read at load, the file on disk
unchanged), make their check fail.

Needs lupa and the installed Mastercraft for the bench (its English is read at test time, never kept here).
python3 -m unittest tools.test_tip_switch
"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
HARNESS = os.path.join(HERE, "harness")
HASH = os.path.join(HERE, "..", "UADD", "Hash.lua")
HASH_KEYS = os.path.join(HERE, "..", "UADD", "HashKeys.lua")
sys.path.insert(0, HERE)
sys.path.insert(0, HARNESS)
import hash_lua  # noqa: E402

try:
    import lupa.lua51 as lua51
    HAVE_LUPA = True
except ImportError:
    HAVE_LUPA = False

# Cuts for the mutants: the speed-up's text in UADD/Hash.lua, and the same without it.
CUTS = {
    "prefixes": ("    if S == PS then return end\n", ""),
    "last hash": ("    if s == lastS then return lastH end\n", ""),
    "roll": ("(not roll or (base + r) % M == H)", "true"),
    "keys": ("    if rec.kL and not Has(S, SN, rec.kL, rec.kH, POW) then return false end\n", ""),
}
HASH_FILES = "UADD/Hash"         # Hash.lua and HashKeys.lua (the key pieces, lesson 84)
# Hash.lua and HashKeys.lua's work in a cold switch, in samples (one per 100 VM steps): 536 on 2026-12-10, with
# the key pieces (940 before them; missed on: about 30, the game's own lines leave by their source first), about
# 1960 without the rolled hash and the keys.
STEPS_BOUND = 700
# The whole hover: samples (one per 100 VM steps) in all UADD files per switch, all 20 modules of the bench, DCI
# and LootTriage too, in this order on a fresh bench. Measured 2026-12-10: missed off cold 952, warm 356; missed
# on cold 927, warm 391 (cold on is lower: the item lines that repeat are kept from the cold off run). Without
# the kept answers (U.MemoMaybe and Mastercraft's memo): 1642, 1606, 1895, 1669. Bounds: about x1.2-1.3.
TOTAL = {("off", "cold"): 1240, ("off", "warm"): 450, ("on", "cold"): 1210, ("on", "warm"): 480}
# Cuts for the whole-hover mutant: (addon, file, text, the same without it); each must be found once.
WHOLE_CUTS = {
    "kept answers": [
        ("UADD", "Memo.lua", "        local v = memo.Get(s)\n        if v ~= nil then return v end\n", ""),
        ("UADD_Mastercraft", "Tooltip.lua", "    local v = memo.Get(s)\n    if v ~= nil then return v end\n", ""),
    ],
}
# The rolled hash cut: the key pieces (HashKeys.lua) would spare most tries it slows, so they go too.
WHOLE_CUTS["roll"] = [("UADD", "Hash.lua") + CUTS["roll"], ("UADD", "Hash.lua") + CUTS["keys"]]


def bare(cut=None, keys=False):
    """A Lua 5.1 with only UADD/Hash.lua (every text plain), and a VM step counter. keys: UADD/HashKeys.lua loads
    first, as in the game (without it every template is tried)."""
    with open(HASH, "rb") as f:
        src = f.read().decode("utf-8")
    if cut:
        old, new = CUTS[cut]
        assert old in src, f"cut {cut}: its text is not in Hash.lua any more"
        src = src.replace(old, new, 1)
    L = lua51.LuaRuntime(unpack_returned_tuples=True, encoding=None)
    L.execute(b"UADD = { Plain = function(v) if type(v) == 'string' then return v end end }")
    if keys:
        with open(HASH_KEYS, "rb") as f:
            L.execute(f.read())
    hash_lua.load(L, src)               # HashTwins.lua, then Hash.lua (the TOC order)
    L.execute(rb"""
    function STEPS(fn, ...)
        local n = 0
        debug.sethook(function() n = n + 1 end, "", 1)
        fn(...)
        debug.sethook()
        return n
    end
    -- A template record as tools/hashtext.py writes it: pieces' lengths and hashes, slot kinds.
    function TPL(pieces, kinds)
        local len, hash = {}, {}
        for i, p in ipairs(pieces) do len[i] = #p hash[i] = UADD.Hash(p) end
        local uk = { "UK" }
        for i = 1, #kinds do uk[#uk + 1] = i end
        return { id = table.concat(pieces, "_"), len = len, hash = hash, kinds = kinds, uk = uk }
    end
    LONG = string.rep("wobbly gizmo ", 70)
    OTHER = string.rep("quick bench ", 75)
    A = UADD.TextIndex({ templates = { TPL({ "wob", "zz" }, { "s" }), TPL({ "", "!!", "" }, { "s", "s" }) } })
    B = UADD.TextIndex({ templates = { TPL({ "zzzzzz", "" }, { "s" }) } })    -- no piece fits: the prefixes only
    PRE = UADD.TextIndex({ templates = { TPL({ "wobbly", "" }, { "s" }) } })
    LOOSE = UADD.TextIndex({ templates = { TPL({ "", "!!", "" }, { "s", "s" }) } })
    local many = {}       -- 30 loose templates, middle pieces of 5 and 6 bytes that a long text does not hold
    for i = 1, 30 do many[i] = TPL({ "", "qq" .. i .. "zz", "" }, { "s", "s" }) end
    MANY = UADD.TextIndex({ templates = many })
    """)
    return L


# Modules whose stand-in sits one folder deeper (flow_focus does not load them): their tooltip hooks join the bench.
MORE = {"UADD_DeleteCheapestItem": ("deletecheapestitem", "DeleteCheapestItem"),
        "UADD_LootTriage": ("loottriage", "LootTriage")}


def more(Addon):
    import session
    return [Addon(name, os.path.join(HARNESS, d, name), session.FLAVOR) for d, name in MORE.values()]


def bench(cut=None):
    import flow_focus
    import flow_mastercraft as F
    import session
    from loader import Addon, Client, lua_str, read_text
    every, _ = flow_focus.addons()
    every = more(Addon) + every + [Addon(m, os.path.join(session.REPO, m), session.FLAVOR) for m in MORE]
    c = Client(every, None, "enUS")
    c.lua.execute("HARNESS.tipcut = 0")
    for addon, path, old, new in WHOLE_CUTS.get(cut) or ([("UADD", "Hash.lua") + CUTS[cut]] if cut else []):
        c.lua.eval("function(A, P, O, N)\n  local H = HARNESS\n  local runFile = H.runFile\n"
                   "  function H.runFile(addon, path, code)\n"
                   "    if addon == A and path == P then\n"
                   "      local a, b = code:find(O, 1, true)\n"
                   "      if a then code = code:sub(1, a - 1) .. N .. code:sub(b + 1) H.tipcut = H.tipcut + 1 end\n"
                   "    end\n    return runFile(addon, path, code)\n  end\nend")(
            lua_str(addon), lua_str(path), lua_str(old), lua_str(new))
    for lua in ("flow_mastercraft.lua", "flow_whatstraining.lua", "tip_switch.lua"):
        c.lua.execute(read_text(os.path.join(HARNESS, lua)))
    c.start()
    c.H.pump(60)
    load_errors = len(c.errors())    # stand-ins that need a library the harness lacks; not UADD's
    W = c.H.ns.UADD_Mastercraft.Words
    ours = None
    for en, kind in F.rows():
        if kind == "exact" and 4 <= len(en) <= 60 and not any(ch in en for ch in "|%\n"):
            uk = W.Translate(en)
            if isinstance(uk, str) and any(0xD0 <= ord(ch) <= 0xD2 for ch in uk):
                ours = (en, uk)
                break
    B = c.H.tipswitch
    if ours:
        B.extra = c.lua.eval("function(a) return { {a}, {'Wobbly gizmo of the quick bench'} } end")(ours[0])
    B.viaLua = True              # the item's own lines through tip:AddLine too: every tooltip hook sees them
    for i in range(6):
        B.hover(i % 2, True)
    return c, B, ours, load_errors


def whole(c, B):
    """The whole hover's samples per switch, in TOTAL's order: missed off then on, cold then warm."""
    got = {}
    for mode in ("off", "on"):
        c.slash("missed " + mode)
        for kind in ("cold", "warm"):
            got[(mode, kind)] = B.steps(60, kind == "cold")[0]
    c.slash("missed off")
    return got


@unittest.skipUnless(HAVE_LUPA, "lupa is not installed (pip install lupa)")
class HashWork(unittest.TestCase):
    def kept_vs_fresh(self, L):
        kept = L.eval("function() A:Match(LONG) return STEPS(B.Match, B, LONG) end")()
        fresh = L.eval("function() A:Match(OTHER) return STEPS(B.Match, B, LONG) end")()
        return kept, fresh

    def test_1_next_index_keeps_prefixes(self):
        kept, fresh = self.kept_vs_fresh(bare())
        self.assertLess(kept * 2, fresh, "the next index made the prefix hashes of the same text again")

    def test_2_same_hash_again_is_free(self):
        L = bare()
        first = L.eval("function() return STEPS(UADD.Hash, OTHER) end")()
        again = L.eval("function() return STEPS(UADD.Hash, OTHER) end")()
        self.assertLess(again * 10, first, "U.Hash of the same text hashed it again")

    def test_3_loose_template_few_steps_a_byte(self):
        L = bare()
        pre = L.eval("function() return STEPS(PRE.Match, PRE, LONG .. 'x') end")()
        loose = L.eval("function() return STEPS(LOOSE.Match, LOOSE, LONG .. 'y') end")()
        self.assertLess(loose, pre * 4, "a middle piece is checked in full at each place (no rolled hash)")

    def test_4_answers(self):
        L = bare()
        got = L.eval("function() local id, caps = A:Match('wobble zz') "
                     "local id2, c2 = LOOSE:Match('ab!!cd') return id, caps[1], id2, c2[1], c2[2] end")()
        self.assertEqual(got, (b"wob_zz", b"ble ", b"_!!_", b"ab", b"cd"))

    def test_5_key_pieces(self):
        """Loose templates whose middle piece the text lacks are never tried (HashKeys.lua): one window pass per
        piece length, not one scan per template; the answers stay the same."""
        L = bare(keys=True)
        keyed = L.eval("function() return STEPS(MANY.Match, MANY, LONG .. 'k') end")()
        tried = bare().eval("function() return STEPS(MANY.Match, MANY, LONG .. 'k') end")()
        self.assertLess(keyed * 4, tried, "the key pieces did not spare the tries")
        got = L.eval("function() local id, caps = A:Match('wobble zz') local id2, c2 = LOOSE:Match('ab!!cd') "
                     "local id3, c3 = MANY:Match('a qq17zz b') return id, caps[1], id2, c2[1], c2[2], id3, c3[2] end")()
        self.assertEqual(got, (b"wob_zz", b"ble ", b"_!!_", b"ab", b"cd", b"_qq17zz_", b" b"))


@unittest.skipUnless(HAVE_LUPA, "lupa is not installed (pip install lupa)")
class Bench(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.c, cls.B, cls.ours, cls.load_errors = bench()
        if not cls.ours:
            raise unittest.SkipTest("Mastercraft is not installed, or no plain text of it that we translate")

    def test_0_whole_hover(self):                      # first: TOTAL was measured on a fresh bench
        got = whole(self.c, self.B)
        for k, bound in TOTAL.items():
            self.assertLess(got[k], bound, f"the whole hover, missed {k[0]}, {k[1]}: {got}")

    def test_1_hash_share(self):
        for mode in ("off", "on"):
            self.c.slash("missed " + mode)
            mine, all_ = self.B.share(60, HASH_FILES)
            self.assertLess(mine, STEPS_BOUND, f"Hash.lua's work in a cold switch, missed {mode} (of {all_})")
        self.c.slash("missed off")

    def test_2_lines(self):
        self.B.hover(4242, True)
        lines = self.B.lines().split("\n")
        en, uk = self.ours
        self.assertIn(uk + "||Fonts\\FRIZQT___CYR.TTF", lines, "our line is not Ukrainian in a Cyrillic font")
        for keep in ("Wobbly gizmo of the quick bench||", "Band of the Quixling 4242||", "Gizmo price|42g|"):
            self.assertTrue(any(l.startswith(keep) and "CYR" not in l for l in lines), keep)

    def test_3_no_new_errors(self):
        errs = self.c.errors()[self.load_errors:]
        self.assertEqual(errs, [], "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))


@unittest.skipUnless(HAVE_LUPA, "lupa is not installed (pip install lupa)")
class Mutants(unittest.TestCase):
    """Each speed-up cut out of Hash.lua: the check it backs must fail."""

    def test_prefixes_cut(self):
        kept, fresh = HashWork.kept_vs_fresh(None, bare("prefixes"))
        self.assertGreaterEqual(kept * 2, fresh)

    def test_last_hash_cut(self):
        L = bare("last hash")
        first = L.eval("function() return STEPS(UADD.Hash, OTHER) end")()
        again = L.eval("function() return STEPS(UADD.Hash, OTHER) end")()
        self.assertGreaterEqual(again * 10, first)

    def test_roll_cut(self):
        L = bare("roll")
        pre = L.eval("function() return STEPS(PRE.Match, PRE, LONG .. 'x') end")()
        loose = L.eval("function() return STEPS(LOOSE.Match, LOOSE, LONG .. 'y') end")()
        self.assertGreaterEqual(loose, pre * 4)

    def test_roll_cut_bench(self):
        c, B, ours, _ = bench("roll")
        self.assertEqual(c.H.tipcut, 2, "cut roll: its text is not in Hash.lua any more")
        if not ours:
            self.skipTest("Mastercraft is not installed")
        mine, all_ = B.share(60, HASH_FILES)
        self.assertGreaterEqual(mine, STEPS_BOUND)

    def test_keys_cut(self):
        L = bare("keys", keys=True)
        keyed = L.eval("function() return STEPS(MANY.Match, MANY, LONG .. 'k') end")()
        tried = bare().eval("function() return STEPS(MANY.Match, MANY, LONG .. 'k') end")()
        self.assertGreaterEqual(keyed * 4, tried)

    def test_kept_answers_cut_bench(self):
        c, B, ours, _ = bench("kept answers")
        self.assertEqual(c.H.tipcut, len(WHOLE_CUTS["kept answers"]), "a cut's text is not in its file any more")
        if not ours:
            self.skipTest("Mastercraft is not installed")
        got = whole(c, B)
        for k, bound in TOTAL.items():
            self.assertGreaterEqual(got[k], bound, f"missed {k[0]}, {k[1]}: {got}")


if __name__ == "__main__":
    unittest.main()
