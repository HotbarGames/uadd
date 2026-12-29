"""Step 12 of tools/harness/flow_rarescanner.py (run from flow_rarescanner_names.run): the rare's name in the title of
the alert window (the scanner button). The owner's shot (2026-12-29): the title was English while the unit tooltip had
the Ukrainian name. UADD_RareScanner/ButtonTitle.lua asks UADD.UALL.Npc (a stub here) by the button's own fields; the
steps set them and the title as RareScanner's ShowButton does.

  12 The name is ours in the same call, in our font; also inside the pre-event line. RareScanner's own name field is
     never changed. RareScanner's skin empties the title and sets the read text again: still ours, and the English
     still comes back. Hold key: the exact English; key up: ours. Off: the exact English in its own font; on: ours.
     A name no source has, a chest's or an event's name (never asked), and a text that is not the name: as they are.
     "Not now": English, ours a few seconds later without a new alert; a title changed meanwhile is left alone. A
     hidden (secret) name or mark: never read, English. Our part throws: English, no error reaches the game.
"""
from loader import txt

LUA = r"""
local H, M = HARNESS, HARNESS.rs
local UK = { ["Zzyzx Fang"] = "Зизиксове Ікло", ["Zzyzx Half"] = "Пів Half" }
local b = RARESCANNER_BUTTON
M.titleWas, M.titleMode, M.titleAsked = UADD.UALL.Npc, "ok", 0
UADD.UALL.Npc = function(s)
    M.titleAsked = M.titleAsked + 1
    if M.titleMode == "throw" then error("flow: the route throws") end
    if M.titleMode == "wait" then return nil, true end
    if s == "Zzyzx Chest" then return "Скриня" end      -- a source might know it: never asked
    return UK[s]
end
-- An alert as RareScanner's ShowButton makes it. True: no error.
function M.alert(name, atlas, pre)
    local n0 = #H.errors
    b.name, b.atlasName, b.preEvent = name, atlas, pre and true or nil
    local ok = H.call("scanner button", function()
        b.Title:SetText(b.preEvent and string.format(M.english("PRE_EVENT"), b.name) or b.name)
        M.early = b.Title:GetText()                      -- what RareScanner measures, before it shows the button
        b:Show()
    end)
    return ok and #H.errors == n0
end
function M.preLine(name) return string.format(M.english("PRE_EVENT"), name) end
function M.skinAgain()                                   -- its skin: the read text set again after an empty one
    local t = b.Title:GetText()
    b.Title:SetText("") b.Title:SetText(t)
end
function M.setTitle(s) b.Title:SetText(s) end
function M.one(name, atlas)
    local n0 = #H.errors
    b.name, b.atlasName, b.preEvent = name, atlas, nil
    return H.call("scanner button", b.Title.SetText, b.Title, name) and #H.errors == n0
end
function M.field() return b.name end
function M.secretAlert(what)
    local v = H.SecretValue()
    b.name, b.atlasName, b.preEvent = what == "name" and v or "Zzyzx Fang", what == "atlas" and v or "VignetteKill", nil
    local n0, faults, was = #H.errors, 0, UADD.Fault
    UADD.Fault = function(...) faults = faults + 1 return was(...) end    -- a secret we touched throws in our part
    local ok = H.call("scanner button", b.Title.SetText, b.Title, "Zzyzx Fang")
    UADD.Fault = was
    b.name, b.atlasName = nil, nil
    return ok and #H.errors == n0 and faults == 0
end
function M.titleBack() UADD.UALL.Npc = M.titleWas b.name, b.atlasName, b.preEvent = nil, nil, nil b:Hide() end
"""

EN, UK = "Zzyzx Fang", "Зизиксове Ікло"
KILL, CHEST, EVENT = "VignetteKill", "VignetteLoot", "VignetteEvent"
NAMES, TITLE, FONTS = ("UADD_RareScanner/" + f for f in ("Names.lua", "ButtonTitle.lua", "Fonts.lua"))
CUT = {"swap": [(NAMES, "    if title then line = ns.ButtonTitle.Line(fs, t) else line = Ours(t) end", "    line = Ours(t)")],
       "install": [(TITLE, "then ns.Fonts.Hook(fs) end", "then return end")],
       "pre": [(TITLE, "    return tpl and tpl:format(uk) or uk", "    return uk")],
       "empty": [(NAMES, "    if title and t == \"\" then return false end", "")],
       "kind": [(TITLE, "or not NPC[U.Plain(b.atlasName) or \"\"] ", "")],
       "whole": [(TITLE, "or uk:find(\"[%a|\\n]\") then", "then")],
       "later": [(TITLE, "        if wait then Later(fs, t, B.tries or TRIES) end", "")],
       "back": [(FONTS, "    U.SafeCall(ns.Names.Back)", "    local _ = ns.Names.Back")],
       "plain": [(TITLE, "local name = b and U.Plain(b.name)", "local name = b and b.name")]}
STEPS = {"swap": "rs: 12 title:the alert's name ours in the same call, its field unchanged",
         "install": "rs: 12 title:the first alert's name is ours at once",
         "pre": "rs: 12 title:the pre-event line whole ours",
         "empty": "rs: 12 title:set again by its skin after an empty text: ours, then the English while held",
         "kind": "rs: 12 title:a chest's and an event's name never asked, English",
         "whole": "rs: 12 title:no source, half an answer, another text: exact English",
         "later": "rs: 12 title:not now: English, ours a few seconds later",
         "back": "rs: 12 title:hold key down, the exact English; up, ours",
         "plain": "rs: 12 title:a secret name or mark: never read, English"}


def _load(c):
    c.lua.execute(LUA.encode("utf-8").decode("latin-1"))     # the runtime takes bytes as latin-1


def run(check, c, M):
    import flow_rarescanner as F                             # it imports this file's caller
    c1, M1 = F._game([F.TARGET])                             # a fresh game: the button was never shown
    _load(c1)
    M1.alert(EN, KILL)
    check(STEPS["install"][4:], txt(M1.early) == UK, txt(M1.early))
    _load(c)
    uk = UK

    def title():
        t = tuple(M.title())
        return txt(t[0]), bool(t[1]), bool(t[2])

    ok = M.alert(EN, KILL)
    got = title()
    check(STEPS["swap"][4:], ok and got == (uk, True, True) and M.field() == EN, (ok, got, M.field()))
    M.key(True)
    held = title()[0]
    M.key(False)
    up = title()[0]
    check(STEPS["back"][4:], held == EN and up == uk, (held, up))
    M.skinAgain()
    again = title()[0]
    M.key(True)
    held = title()[0]
    M.skinAgain()
    kept = title()[0]
    M.key(False)
    check(STEPS["empty"][4:], again == uk and held == EN and kept == EN and title()[0] == uk, (again, held, kept, title()))
    M.uadd("rarescanner off")
    off = title()
    M.alert(EN, KILL)
    offnew = title()
    M.uadd("rarescanner on")
    on = title()
    check("12 title:off, the exact English in its own font; on, ours",
          off[0] == EN and not off[1] and offnew[0] == EN and on[0] == uk and on[1], (off, offnew, on))
    M.alert(EN, KILL, True)
    pre = title()[0]
    M.key(True)
    held = title()[0]
    M.key(False)
    want = txt(M.preLine(EN))
    check(STEPS["pre"][4:], pre.endswith(uk) and pre != uk and not any(ch.isascii() and ch.isalpha() for ch in pre)
          and held == want, (pre, held))
    seen = []
    for name in ("Zzyzx Nobody", "Zzyzx Half"):
        M.alert(name, KILL)
        seen.append(title()[0] == name)
    M.alert(EN, KILL)
    M.setTitle(EN + " more")
    seen.append(title()[0] == EN + " more")
    check(STEPS["whole"][4:], all(seen), seen)
    n = M.titleAsked
    seen = []
    for atlas in (CHEST, EVENT, "wobbly-mark", None):
        M.alert("Zzyzx Chest", atlas)
        seen.append(title()[0] == "Zzyzx Chest")
    check(STEPS["kind"][4:], all(seen) and M.titleAsked == n, (seen, M.titleAsked - n))
    M.titleMode = "wait"
    M.alert(EN, KILL)
    waited = title()[0]
    M.wait(3.5)
    still = title()[0]
    M.titleMode = "ok"
    M.wait(3.5)
    check(STEPS["later"][4:], waited == EN and still == EN and title()[0] == uk, (waited, still, title()))
    seen = []
    for what in ("name", "atlas"):
        ok = M.secretAlert(what)
        seen.append((bool(ok), title()[0] == EN))
    check(STEPS["plain"][4:], all(a and b for a, b in seen), seen)
    M.titleMode = "throw"
    ok = M.one("Zzyzx Other", KILL)              # one set, one error: 5 would turn the module off for the next steps
    thrown = title()[0]
    M.titleMode = "ok"
    check("12 title:our part throws: English, no error reaches the game", ok and thrown == "Zzyzx Other", (ok, thrown))
    M.titleBack()
