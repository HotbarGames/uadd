"""Tables of flow_wub.py: the cuts of its --prove run, Wuber's alerts and our send guards read from the code, and the
spies wub/before.lua does not have. Nothing runs from here."""
import functools
import os
import re

import session
import wub_source as S
from loader import read_text

SENDS = os.path.join(session.REPO, "UADD_Wuber", "Sends.lua")

# name: (module file, old text, new text, the step that must fail)
MUTANTS = {
    "a row's own copy of its words not turned": ("Labels.lua", "if row[COPIES[i]] == was then", "if false then", "hold"),
    "a driver's note 'free' turned": ("Labels.lua", "if up.note == fs then return true end", "", "free"),
    "Settings' kept words not turned": ("Screen.lua", "    pcall(Index, ours, how)\n", "", "index"),
    "late words": ("Net.lua", "if busy or state.on and not state.held then return end", "if true then return end", "tips"),
    "block list not turned": ("Chat.lua", '    ns.Field(ns.W.Drive, "BlockedList", Blocked)\n', "", "blocked"),
    "a block's reason saved Ukrainian": ("Sends.lua", '    { "W.Drive", "Blacklist", Block, "many" },\n', "", "sends"),
    "a send left Ukrainian": ("Sends.lua", '    { "W.Drive", "WritesEnglish", Yes },\n', "", "sends"),
    "shared lines left Ukrainian": ("Sends.lua", '    { "W.UI", "FlexText", Flex },\n', "", "sends"),
    "Cyrillic font never put on": ("Fonts.lua", "T.poppins = false\n", "T.poppins = was\n", "start"),
    "font not given back at off": ("Fonts.lua", "T.poppins = was\n", "T.poppins = false\n", "off"),
    "hold leaves Ukrainian": ("Module.lua", "    ns.LabelsTo(not state.held)\n", "", "hold"),
    "a half line": ("Words.lua", "if missed[a] or T[a] then return nil end", "", "halves"),
    "a filled value in a line made on hold": ("Back.lua", "or depth < 4 and Line(a) and ns.Ukrainian(a, depth + 1) ", "", "halves"),
    "popups not ours": ("Fonts.lua", "    U.Popups.Sync(KEY)\nend", "end", "popups"),
    "a second wrap over another addon's": ("Fields.lua", "f.buried = true\n", "f.buried = nil\n", "wrapped"),
    "off leaves a popup Ukrainian": ("Module.lua", "        ns.Guard(ns.PopupsOut)()", "        ", "popups"),
    # the sends (review of 2026-12-24)
    "an alert not guarded": ("Sends.lua", '    { "W.Drive", "Ring", Ring },\n', "", "bell"),
    "an alert's whole text not noted": ("Sends.lua", '    { "W", "Fire", Fire },\n', "", "bell"),
    "a cut title turned, not the whole one": ("Sends.lua", 'if event == "DRIVE" then', "if false then", "bell"),
    "an alert with no English sent as it is": ("Sends.lua", "(Sent(text) or notes[depth])", "(Sent(text) or text)", "bell"),
    "a rider's typed words turned": ("Sends.lua", 'if Made(line) then return Sent(line) or "Wuber alert" end',
                                     'if true then return Sent(line) or "Wuber alert" end', "bell"),
    "a Cyrillic player's name loses the line": ("Back.lua", "if not named and (s or", "if named and ns.Cyr(a) then return nil end if (s or",
                                                "bell"),
    "guards out at off: the story": ("Fields.lua", 'f.live and f.stays ~= "guard" and', "f.live and", "story"),
    "guards out at off: a block's reason": ("Fields.lua", 'f.live and f.stays ~= "guard" and', "f.live and", "kept"),
    "guards out at off: alerts": ("Fields.lua", 'f.live and f.stays ~= "guard" and', "f.live and", "bell"),
    "the month's kept name": ("Sends.lua", "copy.name = English(r.name)", "copy.name = r.name", "story"),
    "a missing send function not looked for": ("Module.lua", "why = ns.SendsMissing()", "why = nil", "without"),
    "a kept text in a whisper's slot": ("Sends.lua", "args[i] = English(args[i]) or args[i]", "", "kept"),
    "Wuber's function run again after an error": ("Fields.lua", "return ran ~= nil, got\n", "return false\n", "once"),
    "Wuber's own error counted as ours": ("Fields.lua", 'if ran == "threw" then error(got, 0) end\n', "", "once"),
    # players called like our words and typed texts equal to them: flow_wub7.lua
    "names: a posted line dropped for a name in it": ("Sends.lua", " and Made(line)\n", "\n", "names"),
    "names: a name in an alert turned": ("Back.lua", "if not named and (s or", "if (s or", "names"),
    "names: a name in a line made on hold turned": ("Words.lua", "args[i] = named and v or ns", "args[i] = ns", "names"),
    "names: a rider in a whisper's slot turned": ("Sends.lua", "if SAID[key] then", "if false then", "names"),
    "names: a typed block reason turned": ("Sends.lua", "if auto == false then", "if true then", "names"),
    "names: an English alert with a name not known": ("Sends.lua", "if ns.Named(text) then return text end", "", "names"),
    "names: the title not cut as Wuber cuts it": ("Sends.lua", "ns.W.Clean(title, TITLE)", "title", "names"),
    "names: 'Your crew' in a name's slot kept": ("Slots.lua", "if v == ns.T[own] then return own, true end", "", "names"),
    "names: 'your destination' kept": ("Sends.lua", 'Put("dest", "your destination")', "", "names"),
    "names: 'your driver' kept": ("Sends.lua", 'Put("short", ns.W.Short("your driver"))', "", "names"),
    "names: a hidden name in the ride kept": ("Sends.lua", 'Put("short", ns.Alias(rv.short))', "", "names"),
    "names: a hidden summoner in the ride kept": ("Sends.lua", 'Put("summoner", ns.Alias(rv.summoner))', "", "names"),
    "names: a hidden name drawn for others kept": ("Sends.lua", '    { "W", "ShowName", ShowName },\n', "", "names"),
    "names: a dot our font lacks beside a name": ("Net.lua", 'U.Glue.Watch(fs, "wub")', "return", "names"),
    "names: a hidden name in an alert kept": ("Slots.lua", "return ns.Alias(v) or v, true", "return v, true", "names"),
}

# (what is wrong with Wuber, the Lua that breaks it, whether its windows can still be opened)
BROKEN = (("no W.Lf", "Wuber.Lf = nil Wuber.Eats = nil", False),
          ("changed fields", "Wuber.Theme.TipHook = nil Wuber.Eats.RowsText = nil Wuber.Drive.BlockedList = 5", True))

# How many Ukrainian texts a broken Wuber still shows after /uadd wub off.
OFF_LEFT = """function(opens)
    local ns = HARNESS.ns.UADD_Wuber
    local W = Wuber
    if opens then
        pcall(W.UI.Toggle, true) HARNESS.pump(30)
        for _, t in ipairs({ "Ride", "Drive", "Map" }) do pcall(W.UI.SelectTab, t) HARNESS.pump(30) end
    end
    SlashCmdList.UADD("wub off") HARNESS.pump(60)
    local left = 0
    for fs in pairs(W.Theme and W.Theme.allText or {}) do
        local t = fs.GetText and fs:GetText()
        if type(t) == "string" and ns.Cyr(t) and fs:IsVisible() then left = left + 1 end
    end
    SlashCmdList.UADD("wub on") HARNESS.pump(60)
    return left
end"""

# The macro calls of the client, recorded like the other sends (Wuber 2.9.12 calls none; a new one may).
SPIES = """
local sent = HARNESS.wubSent
for _, name in ipairs({ "EditMacro", "CreateMacro" }) do
    local was = rawget(_G, name)
    _G[name] = function(...)
        for i = 1, select("#", ...) do
            local v = select(i, ...)
            if type(v) == "string" then sent[#sent + 1] = { name, v } end
        end
        if was then return was(...) end
        return 1
    end
end
"""

CALL = re.compile(r'W\.(?:(Lf)\((".*?(?<!\\)")|(L)\[(".*?(?<!\\)")\]|(Plural)\(\w+, (".*?(?<!\\)"), (".*?(?<!\\)")\))')


@functools.lru_cache(maxsize=None)
def alerts():
    """HARNESS.wubAlerts: each text on a line of Wuber's code that raises an alert, as { fn, en, two }."""
    rows = []
    for path in sorted((S.addon_dir() / "Drive").glob("*.lua")):
        for line in path.read_text(encoding="utf-8").splitlines():
            at = re.search(r'DR\.Alert\(|W\.Fire\("DRIVE_ALERT"', line)
            for m in CALL.finditer(line, at.start()) if at else ():
                lf, a, word, b, plural, one, many = m.groups()
                row = '{ fn = "%s", en = %s%s }' % (lf or word or plural, a or b or one, f", two = {many}" if many else "")
                if row not in rows:
                    rows.append(row)
    return "HARNESS.wubAlerts = {\n" + ",\n".join(rows) + "\n}"


def missing():
    """[(name, the Lua that takes it out of Wuber)] for every function of the table GUARDS in Sends.lua."""
    text = read_text(SENDS)
    table = text[text.index("local GUARDS = {"):]
    out = []
    for where, name in re.findall(r'^    \{ "([\w.]+)", "(\w+)"', table[:table.index("\n}")], re.M):
        owner = re.sub(r"^W\b", "Wuber", where) if where.split(".")[0] == "W" else f'Wuber.Mod("{where}")'
        out.append((f"{where}.{name}", f"{owner}.{name} = nil"))
    return out
