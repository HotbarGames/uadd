"""A bag tooltip filled again and again costs almost nothing the second time (docs/LESSONS6.md, lesson 53).

While a ring in the bags is hovered, the game fills its tooltip (and the two compare tooltips) again about 5 times
a second. Each of our tooltip hooks asked its words for every line each time (a full Index:Match), and with
/uadd missed on also walked the stack (debugstack) for every English line: ~5-9 ms per fill with seven modules,
an FPS drop. Now Mastercraft's Maybe (UADD_Mastercraft/Tooltip.lua) and U.TipLines with `memo` (UADD/Lines.lua)
keep their answer by the line's text (U.TextMemo), and the stack's answer for a missed text (U.SourceMemo; in
U.TipLines through U.DirectSource, UADD/TipWait.lua).

On the stand-ins of Mastercraft and OneForAll with both modules (one client):
  * a fill the same as the last one makes no Index:Match, missed off and on, and with missed on no more
    debugstack calls than with it off; our line is Ukrainian on every fill, a made-up line stays English;
  * /uadd missed notes Mastercraft's English line once per fill, as before (missed.py reads the same `n`), and
    never a line the game wrote;
  * W.Forget (Mastercraft's and OneForAll's) empties the kept answers; a secret text is never kept;
  * U.TextMemo keeps at most its bound, never a non-string, a long or a secret text.
Mutants: each kept answer cut out of the code (read at load, the file on disk unchanged) makes its check fail.

Needs lupa and the installed Mastercraft (its English is read at test time, never kept here); skips without them.
python3 -m unittest tools.test_tip_memo
"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
HARNESS = os.path.join(HERE, "harness")
sys.path.insert(0, HERE)
sys.path.insert(0, HARNESS)

try:
    import lupa  # noqa: F401
    HAVE_LUPA = True
except ImportError:
    HAVE_LUPA = False

LUA = r"""
local H = HARNESS
local R = {}
H.tipmemo = R
local nM, nDS, nH = 0, 0, 0
local mt, realM, realDS, realH
local function Count(on)
  if on then
    mt = getmetatable(UADD.TextIndex({}))
    realM, realDS, realH = mt.Match, debugstack, UADD.Hash
    mt.Match = function(...) nM = nM + 1 return realM(...) end
    debugstack = function(...) nDS = nDS + 1 return realDS(...) end
    UADD.Hash = function(...) nH = nH + 1 return realH(...) end     -- OneForAll's words: a key by hash
  else
    mt.Match, debugstack, UADD.Hash = realM, realDS, realH
  end
end
-- Lines the game writes (made up), and the lines "Mastercraft's code" writes: a chunk named as its file.
local GAME = { {"Band of the Quixling"}, {"Quixly bound when picked"}, {"Finger"}, {"+7 Stamina"},
  {"Requires Level 52"}, {"Equip: Wobbles the wearer by up to 12."}, {"Item Level 58"}, {"Sell Price", "1g 20s"},
  {"Restoration: your best", "123.4"}, {"Hoba", "1 (Bags)"} }
-- As the client: the line's font strings get the text, then the post-hooks run (the stand-in has 8 lines).
local ADD = [[
local tip, lines = ...
local name = tip:GetName()
for i = 1, #lines do
  local l, n = lines[i], tip:NumLines() + 1
  local fl, fr = _G[name .. "TextLeft" .. n], _G[name .. "TextRight" .. n]
  if fl then fl:SetText(l[1]) end
  if fr then fr:SetText(l[2]) end
  if l[2] then tip:AddDoubleLine(l[1], l[2]) else tip:AddLine(l[1]) end
end]]
local MC = (loadstring or load)(ADD, "@Interface/AddOns/Mastercraft/TipMemoTest.lua")
local Game = (loadstring or load)(ADD, "@Interface/FrameXML/TipMemoTest.lua")
R.ours, R.odd = nil, "Wobbly gizmo of the quick bench"
function R.pick(list)
  local W = H.ns.UADD_Mastercraft.Words
  for i = 1, #list do
    local uk = W.Translate(list[i])
    if type(uk) == "string" and uk:find("[\208-\210]") then R.ours = list[i] return list[i] end
  end
end
local function Fill(tip, extra)
  if not tip then return end
  tip:SetOwner(UIParent, "ANCHOR_NONE")
  tip:ClearLines()
  MC(tip, { {R.ours}, {R.odd}, {"Wobbles kept in the bench", "2"} })
  Game(tip, GAME)
  if extra then MC(tip, extra) end
  tip:Show()
end
function R.fill(extra)
  Fill(GameTooltip, extra)
  Fill(rawget(_G, "ShoppingTooltip1"))
  Fill(rawget(_G, "ShoppingTooltip2"))
end
-- One fill, counted: Index:Match and U.Hash calls (the words asked), debugstack calls.
function R.counted(extra)
  nM, nDS, nH = 0, 0, 0
  Count(true)
  local ok, err = pcall(R.fill, extra)
  Count(false)
  if not ok then error(err, 0) end
  return nM + nH, nDS
end
function R.lines()
  local out = {}
  local name = GameTooltip:GetName()
  for i = 1, GameTooltip:NumLines() do
    local fs = _G[name .. "TextLeft" .. i]
    if fs then out[#out + 1] = fs:GetText() or "" end
  end
  return table.concat(out, "\n")
end
function R.noted(text)
  local db = rawget(_G, "UADD_DB")
  local m = db and db.missed and db.missed.mods and db.missed.mods.mastercraft
  for _, e in pairs(m and m.texts or {}) do if e.t == text then return e.n end end
  for _, e in pairs(m and m.names or {}) do if e.t == text then return e.n end end
  return 0
end
function R.memoSize() return H.ns.UADD_Mastercraft.Tooltip.Memo.Size() end
function R.forgetMC() H.ns.UADD_Mastercraft.Words.Forget() end
function R.forgetOFA() H.ns.UADD_OneForAll.Words.Forget() end
function R.secret(s)
  H.secret[s] = true
  H.Secret(true)
  local before = R.memoSize()
  local ok, err = pcall(R.fill, { {s} })
  H.Secret(false)
  return ok and (R.memoSize() - before) or ("error: " .. tostring(err))
end
function R.bound()
  local m = UADD.TextMemo(3)
  for i = 1, 5 do m.Put("text number " .. i, true) end
  local afterFive = m.Size()
  m.Wipe()
  m.Put(("x"):rep(600), true)
  m.Put(42, true)
  local long = m.Size()
  H.secret["secret words"] = true
  m.Put("secret words", true)
  H.secret["secret words"] = nil
  return afterFive, long, m.Size(), m.Get("secret words")
end
"""

# Cuts for the mutants: (file in the game, text, the same with the kept answer cut out).
CUTS = {
    "mc maybe": ("UADD_Mastercraft", "Tooltip.lua", "    local v = memo.Get(s)\n    if v ~= nil then return v end\n"
                 "    return memo.Put(s, Maybe(s, 0) and true or false)", "    return Maybe(s, 0)"),
    "lines maybe": ("UADD", "Memo.lua", "        local v = memo.Get(s)\n        if v ~= nil then return v end\n", ""),
    "mc source": ("UADD_Mastercraft", "Tooltip.lua", "local source = U.SourceMemo()",
                  "local source = { Get = function() return nil end, Put = function() end }"),
    # U.TipLines' missed note asks the stack through U.DirectSource (TipWait.lua), its own kept answers.
    "direct source": ("UADD", "TipWait.lua", "local v = memo.Get(text)", "local v = nil"),
}


def candidates():
    import flow_mastercraft as F
    return F, [en for en, kind in F.rows() if kind == "exact" and 4 <= len(en) <= 60
               and not any(c in en for c in "|%\n")][:200]


def game(F, cut=None):
    from loader import Addon, Client, lua_str
    import session
    ofa = Addon("OneForAll", os.path.join(HARNESS, "ofa", "OneForAll"), session.FLAVOR)
    c = Client([F._stand_in(), ofa, F._addon("UADD"), F._addon(F.MODULE), F._addon("UADD_OneForAll")], None, "enUS")
    if cut:
        addon, path, old, new = cut
        c.lua.eval("function(A, P, O, N)\n"
                   "  local H = HARNESS\n  local runFile = H.runFile\n  H.tipcut = 0\n"
                   "  function H.runFile(addon, path, code)\n"
                   "    if addon == A and path == P then\n"
                   "      local a, b = code:find(O, 1, true)\n"
                   "      if a then code = code:sub(1, a - 1) .. N .. code:sub(b + 1) H.tipcut = H.tipcut + 1 end\n"
                   "    end\n"
                   "    return runFile(addon, path, code)\n"
                   "  end\n"
                   "end")(*(lua_str(x) for x in (addon, path, old, new)))
    c.lua.execute(LUA)
    c.start()
    c.H.pump(60)
    return c


def warm(c, R, mode):
    c.slash("missed " + mode)
    for _ in range(3):
        R.fill()
    return R.counted()


@unittest.skipUnless(HAVE_LUPA, "lupa is not installed (pip install lupa)")
class TipMemo(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.F, cls.list = candidates()
        if not cls.list:
            raise unittest.SkipTest("Mastercraft is not installed")
        cls.c = game(cls.F)
        cls.R = cls.c.H.tipmemo
        cls.ours = cls.R.pick(cls.c.lua.table_from(cls.list))
        if not cls.ours:
            raise unittest.SkipTest("no plain text of Mastercraft's that we translate")

    def test_1_refill_is_free(self):
        R = self.R
        m_off, ds_off = warm(self.c, R, "off")
        self.assertEqual(m_off, 0, "a fill the same as the last one asked the words again (missed off)")
        m_on, ds_on = warm(self.c, R, "on")
        self.assertEqual(m_on, 0, "a fill the same as the last one asked the words again (missed on)")
        self.assertLessEqual(ds_on, ds_off, "missed on walks the stack again for every English line")
        self.c.slash("missed off")

    def test_2_lines_the_same(self):
        R = self.R
        R.fill()
        first = R.lines()
        for _ in range(4):
            R.fill()
        again = R.lines()
        self.assertEqual(first, again)
        uk = self.c.H.ns.UADD_Mastercraft.Words.Translate(self.ours)
        self.assertIn(uk, again.split("\n"), "our line is not Ukrainian")
        self.assertIn(R.odd, again.split("\n"), "the made-up line is not English as it was")
        self.assertNotIn(self.ours, again.split("\n"))

    def test_3_missed_counts_as_before(self):
        R = self.R
        self.c.slash("missed clear")
        self.c.slash("missed on")
        before = R.noted(R.odd)
        for _ in range(70):         # past U.SourceMemo's ask-again count
            R.fill()
        self.assertEqual(R.noted(R.odd) - before, 70 * 3, "one note per fill of each of the 3 tooltips")
        self.assertEqual(R.noted("Quixly bound when picked"), 0, "a line the game wrote was noted")
        self.c.slash("missed off")

    def test_4_forget_empties(self):
        R = self.R
        warm(self.c, R, "off")
        self.assertGreater(R.memoSize(), 0)
        R.forgetMC()
        self.assertEqual(R.memoSize(), 0, "Mastercraft's W.Forget left the kept answers")
        R.fill()
        R.forgetOFA()
        m, _ = R.counted()
        self.assertGreater(m, 0, "OneForAll's W.Forget left U.TipLines' kept answers")
        m, _ = R.counted()
        self.assertEqual(m, 0)

    def test_5_secret_never_kept(self):
        got = self.R.secret("Secret wobble of the bench")
        self.assertEqual(got, 0, "a secret text was kept (or threw)")

    def test_6_bound(self):
        five, long, secret, get = self.R.bound()
        self.assertLessEqual(five, 3)
        self.assertEqual(long, 0, "a long text or a non-string was kept")
        self.assertEqual(secret, 0, "a secret text was kept")
        self.assertIsNone(get)

    def test_7_no_errors(self):
        errs = self.c.errors()
        self.assertEqual(errs, [], "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))


@unittest.skipUnless(HAVE_LUPA, "lupa is not installed (pip install lupa)")
class Mutants(unittest.TestCase):
    """Each kept answer cut out: the check it backs must fail."""

    def run_cut(self, name):
        F, lst = candidates()
        if not lst:
            self.skipTest("Mastercraft is not installed")
        c = game(F, CUTS[name])
        self.assertEqual(c.H.tipcut, 1, f"cut {name}: its text is not in the file any more")
        R = c.H.tipmemo
        R.pick(c.lua.table_from(lst))
        return c, R

    def maybe_cut(self, name):
        c, R = self.run_cut(name)
        self.assertGreater(warm(c, R, "off")[0], 0)

    def source_cut(self, name):
        c, R = self.run_cut(name)
        self.assertGreater(warm(c, R, "on")[1], warm(c, R, "off")[1])

    def test_mc_maybe_cut(self): self.maybe_cut("mc maybe")
    def test_lines_maybe_cut(self): self.maybe_cut("lines maybe")
    def test_mc_source_cut(self): self.source_cut("mc source")
    def test_direct_source_cut(self): self.source_cut("direct source")


if __name__ == "__main__":
    unittest.main()
