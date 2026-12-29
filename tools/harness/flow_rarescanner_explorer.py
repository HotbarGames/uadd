"""Step 11 of tools/harness/flow_rarescanner.py (run from flow_rarescanner_qtip.run, after step 10): RareScanner's
Explorer window. The owner's shot showed its search box's hint and its list's NPC and item names English.
UADD_RareScanner/Explorer.lua reads each row by its entry (lessons 13, 56) and asks UADD.UALL.Npc / UADD.UALL.Item
(stubbed here on UADD.UALL, lesson 20); the hint gets the glossary's ui.search (lesson 44). The stand-in's lists
(tools/harness/rarescanner/RareScanner.lua) took their row initializers into closures on the first open (step 7),
after the module's hooks went on at login, as RareScanner does. Every name here is made up.

  11 NPC rows (plain, with the done icon, a level, "??"): ours in the same call, in our font. A loot row: ours
     inside its quality's colour. A container, a custom NPC (the player's own) and an unknown name: English, the
     first two never asked. The detail title: ours. The search hint: ours in our font; the typed text never
     changed. Hold key: rows, title and hint English; up: ours. Off: English in its own font; on: ours. A route
     that says "not now": English, ours a second later. A row the hooks missed: ours once the window shows again.
     A SEARCH already Cyrillic (another addon's): left as it is. The route throws: English, no error.

`prove(run_checks)`: mutants `swap` (Decide never asks Explorer.lua), `rows` (no row initializer hook), `item` (no
loot row), `custom` (containers and custom NPCs asked), `detail` (no selection hook), `hint` (the hint never
ours), `back` (held and off never put the rows' English back), `sync` (Fonts.lua Sync never calls Explorer.lua),
`retry` (no try again after "not now"), `missed` (no reading by the row's element data), `guard` (no pcall
around our part), `gate` (the text test after GetParent, lesson 12), `backword` (no hook on the Back button) and
`group` (the shared word left to the map) each want their step to fail.
Then step 12 (flow_rarescanner_popups: the pop-ups' buttons), run and proved from here.
"""
import os

import flow_rarescanner_popups    # step 12: the pop-ups' buttons
import session
from loader import txt

LUA = r"""
local H, M = HARNESS, HARNESS.rs
local function S() return RareScannerStandIn end
local ANSWER = { Npc = { ["Quillback Ravager"] = "Голкоспин-грабіжник" },
    Item = { ["Sparkwire Coil"] = "Іскродротова котушка" } }
M.exWas, M.exMode, M.exAsked, M.exFs = { Npc = UADD.UALL.Npc, Item = UADD.UALL.Item }, "ok", {}, {}
for route in pairs(M.exWas) do
    UADD.UALL[route] = function(s)
        M.exAsked[#M.exAsked + 1] = s
        if M.exMode == "throw" then error("flow: the route throws") end
        if M.exMode == "wait" then return nil, true end
        return ANSWER[route][s]
    end
end
function M.exText(fs, ok)
    return fs:GetText() or "", UADD.IsCyrFont((fs:GetFont())) and true or false, ok and true or false
end
local function Show(kind, i, d, raw)
    local n0 = #H.errors
    M.exAsked = {}
    local ok = H.call("explorer row", function() M.exFs[kind .. i] = S().Row(kind, i, d, raw) end)
    return M.exText(M.exFs[kind .. i], ok and #H.errors == n0)
end
-- Row i of the NPC list: (its text, in a Cyrillic font?, no error).
function M.exNpc(i, name, level, dead, custom, container, raw)
    local d = { entityID = 700 + i, name = name, level = level, dead = dead }
    if container then d.isContainer, d.custom = true, false else d.isNpc, d.custom = true, custom and true end
    return Show("npc", i, d, raw)
end
function M.exLoot(i, name) return Show("loot", i, { itemID = 9000 + i, name = name, quality = 4 }) end
function M.exGet(kind, i) return M.exText(M.exFs[kind .. i], true) end
function M.exSelect(name)
    local n0, fs = #H.errors
    local ok = H.call("explorer pick", function() fs = S().Select({ entityID = 1, name = name, isNpc = true }) end)
    return M.exText(fs, ok and #H.errors == n0)
end
function M.exHint() return M.exText(S().Hint(), true) end
-- The Back and Delete-a-group buttons: "text|cyr" of each; again: a scan started again sets Back's text anew.
function M.exButtons(again)
    if again then S().Rescan() end
    local out = {}
    for i, b in ipairs({ S().TwoButtons() }) do
        local fs = b:GetFontString()
        out[i] = (fs and fs:GetText() or "") .. "|" .. (fs and UADD.IsCyrFont((fs:GetFont())) and "cyr" or "lat")
    end
    return table.concat(out, "\n")
end
function M.exTitle() return RSExplorerFrame.RareInfo.Name:GetText() or "" end
function M.exType(s) if s then S().Box():SetText(s) end return S().Box():GetText() or "" end
function M.exReopen() RSExplorerFrame:Hide() S().OpenExplorer() end
function M.exWasAsked(s) for _, a in ipairs(M.exAsked) do if a == s then return true end end return false end
function M.exSearch(s) if s then SEARCH = s S().Hint():SetText(s) end return SEARCH end
function M.exDone() for route, f in pairs(M.exWas) do UADD.UALL[route] = f end end
-- Lesson 12: a hooked FontString that is no row, given texts; how many GetParent calls Explorer.lua made for each.
function M.exGate(...)
    local texts, fs, n, out = { ... },RSExplorerFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal"), 0, {}
    local get = fs.GetParent
    fs.GetParent = function(self)
        if debug.traceback():find("Explorer.lua", 1, true) then n = n + 1 end
        return get(self)
    end
    HARNESS.ns.UADD_RareScanner.Fonts.Hook(fs)
    for i, t in ipairs(texts) do n = 0 fs:SetText(t) out[i] = n end
    return table.concat(out, ",")
end
"""

NAME, ITEM, UNKNOWN = "Quillback Ravager", "Sparkwire Coil", "Wobbly Gizmo"
CHEST, MINE = "Mossy Strongbox", "Grumbleguts"          # a container; the player's own custom NPC
TYPED, OTHER = "Wobbly", "Пошукати"                    # typed in the box; another addon's Cyrillic SEARCH
DONE = "|TInterface/RaidFrame/ReadyCheck-Ready:16|t "
EXPL, FONTS = "UADD_RareScanner/Explorer.lua", "UADD_RareScanner/Fonts.lua"
CUT = {"swap": [(FONTS, "    if t and ns.Explorer.Swap(fs, t) then return end", "    if false then return end")],
       "rows": [(EXPL, "                U.SafeCall(Row, type(element) == \"table\" and rawget(element, \"Name\"), "
                       "false, data)", "                local _ = Row")],
       "item": [(EXPL, "    elseif not rec.info and d.itemID ~= nil", "    elseif false and d.itemID ~= nil")],
       "custom": [(EXPL, "    if d.isNpc and not d.custom and not d.isContainer then",
                   "    if d.isNpc or d.isContainer then")],
       "detail": [(EXPL, "            if selected then U.SafeCall(Info, data) end", "            local _ = Info")],
       "hint": [(EXPL, "    if wanted and t == en then", "    if false then")],
       "back": [(EXPL, "        if fs:GetText() == line[2] then fs:SetText(line[1]) end", "        local _ = line")],
       "sync": [(FONTS, "    U.SafeCall(ns.Explorer.Sync)", "    local _ = ns.Explorer.Sync")],
       "retry": [(EXPL, "    if try[2] <= 0 or pending[fs] then return end", "    do return end")],
       "missed": [(EXPL, "    if rec then return rec end", "    do return rec end")],
       "guard": [(EXPL, "    local ok, done = pcall(Swap, fs, t)", "    local ok, done = true, Swap(fs, t)")],
       "gate": [(EXPL, "    if #t > MAX + 40 or t:find(CYR) then return false end", "    local _ = MAX")],
       "backword": [(EXPL, "    U.SafeCall(BackButton)", "    local _ = BackButton")],
       "group": [("UADD_RareScanner/Options.lua", '"CustomLoot.GroupInfo.DeleteGroup text ~DELETE_GROUP", ', "")]}
STEPS = {"swap": "rs: 11 explorer: NPC rows ours in the same call, in our font",
         "rows": "rs: 11 explorer: NPC rows ours in the same call, in our font",
         "item": "rs: 11 explorer: a loot row ours in its colour, in our font",
         "custom": "rs: 11 explorer: a container, a custom NPC, an unknown name English; the first two never asked",
         "detail": "rs: 11 explorer: the detail title ours",
         "hint": "rs: 11 explorer: the search hint ours in our font",
         "back": "rs: 11 explorer: hold key down, rows, title and hint English; up, ours",
         "sync": "rs: 11 explorer: hold key down, rows, title and hint English; up, ours",
         "retry": "rs: 11 explorer: the route says not now: English; a second later ours",
         "missed": "rs: 11 explorer: a row the hooks missed: ours once the window shows again",
         "guard": "rs: 11 explorer: the route throws: English, no error",
         "gate": "rs: 11 explorer: a Cyrillic or long text on a hooked label asks no parent (lesson 12)",
         "backword": "rs: 11 explorer: the Back button (the game's word): ours on, English held and off, set again too",
         "group": "rs: 11 explorer: a button set once whose Ukrainian two keys share: its own English held and off"}


def _t(x):
    t = tuple(x)
    return txt(t[0]), bool(t[1]), bool(t[2])


def _buttons(check, M):
    """Back is the game's word; the other's Ukrainian is another key's too, so no map can give its English."""
    key = "EXPLORER_CUSTOM_ITEMS_DELETE_GROUP"
    en, uk = ("Back", txt(M.english(key))), ("Назад", txt(M.want(key)))

    def view(again=False):
        return [tuple(r.rsplit("|", 1)) for r in txt(M.exButtons(again)).split("\n")]
    on = view(True)
    M.key(True)
    held, held_again = view(), view(True)
    M.key(False)
    up = view()
    M.uadd("rarescanner off")
    off, off_again = view(), view(True)
    M.uadd("rarescanner on")
    ours = [(t, "cyr") for t in uk]
    check(STEPS["backword"][4:], on[0] == up[0] == view()[0] == ours[0] and held[0][0] == held_again[0][0] == en[0]
          and off[0] == off_again[0] == (en[0], "lat"), (on, held, held_again, up, off, off_again))
    check(STEPS["group"][4:], on[1] == up[1] == view()[1] == ours[1] and held[1][0] == en[1]
          and off[1] == (en[1], "lat"), (on[1], held[1], up[1], off[1], en[1]))


def run(check, c, M):
    c.lua.execute(LUA.encode("utf-8").decode("latin-1"))     # the runtime takes bytes as latin-1
    M.explorer()
    en_hint = txt(M.exSearch(None))
    uk, item_uk = "Голкоспин-грабіжник", "Іскродротова котушка"
    heads = [("", None, False), (DONE, None, True), ("12 - ", 12, False), (DONE + "?? - ", "??", True)]
    got = [_t(M.exNpc(i + 1, NAME, lvl, dead)) for i, (_, lvl, dead) in enumerate(heads)]
    want = [(h + uk, True, True) for h, _, _ in heads]
    check(STEPS["swap"][4:], got == want, got)
    got = _t(M.exLoot(1, ITEM))
    check(STEPS["item"][4:], got == ("|cffa335ee" + item_uk + "|r", True, True), got)
    a = _t(M.exNpc(5, CHEST, None, False, False, True))
    a_asked = bool(M.exWasAsked(CHEST))
    b = _t(M.exNpc(6, MINE, 3, False, True))
    b_asked = bool(M.exWasAsked(MINE))
    u = _t(M.exNpc(7, UNKNOWN))
    check(STEPS["custom"][4:], a == (CHEST, False, True) and b == ("3 - " + MINE, False, True)
          and u == (UNKNOWN, False, True) and not a_asked and not b_asked, (a, a_asked, b, b_asked, u))
    got = _t(M.exSelect(NAME))
    check(STEPS["detail"][4:], got == (uk, True, True), got)
    hint = _t(M.exHint())
    M.exType(TYPED)
    check(STEPS["hint"][4:], en_hint != "" and hint[0] not in ("", en_hint) and hint[1], (en_hint, hint))
    uk_hint = hint[0]

    def view():
        return (_t(M.exGet("npc", 2))[0], _t(M.exGet("loot", 1))[0], txt(M.exTitle()), _t(M.exHint())[0])
    M.key(True)
    held = view()
    M.key(False)
    up = view()
    check(STEPS["back"][4:], held == (DONE + NAME, "|cffa335ee" + ITEM + "|r", NAME, en_hint)
          and up == (DONE + uk, "|cffa335ee" + item_uk + "|r", uk, uk_hint), (held, up))
    M.uadd("rarescanner off")
    off, off_font = view(), (_t(M.exGet("npc", 1))[1], _t(M.exHint())[1])
    M.uadd("rarescanner on")
    again = view()
    typed = txt(M.exType(None))
    check("11 explorer: off, English in its own font; on, ours; the typed text never changed",
          off == held and off_font == (False, False) and again == up and typed == TYPED, (off, off_font, again, typed))
    _buttons(check, M)
    M.exMode = "wait"
    waited = _t(M.exNpc(8, NAME))[0]
    M.exMode = "ok"
    M.wait(1.1)
    retried = _t(M.exGet("npc", 8))
    check(STEPS["retry"][4:], waited == NAME and retried[:2] == (uk, True), (waited, retried))
    raw = _t(M.exNpc(9, NAME, None, False, False, False, True))[0]
    M.exReopen()
    later = _t(M.exGet("npc", 9))
    check(STEPS["missed"][4:], raw == NAME and later[:2] == (uk, True), (raw, later))
    M.uadd("rarescanner off")
    M.exSearch(OTHER.encode("utf-8"))
    M.uadd("rarescanner on")
    on = _t(M.exHint())[0]
    M.key(True)
    held = _t(M.exHint())[0]
    M.key(False)
    M.exSearch(en_hint.encode("utf-8"))
    M.uadd("rarescanner off")
    M.uadd("rarescanner on")
    check("11 explorer: a SEARCH already Cyrillic left as it is; ours again after",
          on == OTHER and held == OTHER and _t(M.exHint())[0] == uk_hint, (on, held, _t(M.exHint())))
    M.exMode = "throw"
    thrown = _t(M.exNpc(1, NAME))       # a row hooked before: its own SetText runs our part, not under U.SafeCall
    M.exMode = "ok"
    check(STEPS["guard"][4:], thrown == (NAME, False, True), thrown)
    calls = txt(M.exGate(UNKNOWN, OTHER.encode("utf-8"), "Wobbly " * 40))
    check(STEPS["gate"][4:], calls.split(",")[0] != "0" and calls.split(",")[1:] == ["0", "0"], calls)
    M.exDone()
    flow_rarescanner_popups.run(check, c, M)


def prove(run_checks):
    """Each mutant cuts one fix in memory (loader.read_text serves the cut copy; the file is never changed) and
    wants its step to fail. True when every one does."""
    import loader
    plain, good = loader.read_text, True
    for name, cuts in CUT.items():
        texts = {}
        for rel, old, new in cuts:
            if rel not in texts:
                with open(os.path.join(session.REPO, *rel.split("/")), encoding="utf-8") as f:
                    texts[rel] = f.read()
            assert texts[rel].count(old) == 1, (name, old, texts[rel].count(old))
            texts[rel] = texts[rel].replace(old, new)
        cut = {"/" + rel: t.encode("utf-8").decode("latin-1") for rel, t in texts.items()}

        def read(p, cut=cut):
            q = p.replace("\\", "/")
            return next((t for tail, t in cut.items() if q.endswith(tail)), None) or plain(p)
        loader.read_text = read
        try:
            cs, _ = run_checks()
        finally:
            loader.read_text = plain
        failed = [x for x in cs if x.name == STEPS[name] and not x.ok]
        detail = failed[0].detail[:200] if failed else ""
        print(("proof ok  " if failed else "PROOF BAD ") + f"rs explorer {name}: " + detail)
        good = good and bool(failed)
    return flow_rarescanner_popups.prove(run_checks) and good
