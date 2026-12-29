"""Tables of flow_bbf_real.py: the mutants of its --prove run and the Lua of its cost check. Nothing runs from here."""

# name: (file, old text, new text, the step that must fail)
ROWS = "../UADD/TreeRows.lua"       # a file of the core, from the module's folder
MUTANTS = {
    "peel": ("Turn.lua", "uk = Piece(core, d + 1)", "uk = nil", "glue"),
    "head select": ("Turn.lua", '{ "Select", " " }, ', "", "whole"),
    "head classic": ("Turn.lua", '{ "Tooltip_Classic_Frames_Desc", "" },', "", "tips"),
    "head player": ("Turn.lua", '{ "Icon_Tweaks_PlayerFrame", " " }, ', "", "glue"),
    "head party": ("Turn.lua", '{ "Icon_Tweaks_Need_Party", " " }, ', "", "glue"),
    "head spell": ("Turn.lua", '{ "Tooltip_Spell_ID", "" }, ', "", "glue"),
    "head spec": ("Turn.lua", '{ "Tooltip_Show_Spec_Name_Tip_Prefix", "" }, ', "", "glue"),
    "head error": ("Turn.lua", '{ "Error_Decompressing", "" }, ', "", "glue"),
    "slider X": ("Turn.lua", "(Piece(first, d + 1) or Tail(first, d + 1))", "Piece(first, d + 1)", "whole"),
    "queue head": ("Turn.lua", '{ "Chat_QueueTimer_Prefix", "" },', "", "queue"),
    "menu draw": ("Menu.lua", "d:AddInitializer(U.MenuDrawer(KEY, Draw, t, uk, ns.WordsWanted))", "", "menus"),
    "menu factions": ("Menu.lua", "if rawget(_G, k) == en then return U.Glossary.Text(id) end", "", "menus"),
    "menu sound name": ("Menu.lua", "and not (media and media[t]) and", "and", "menus"),
    "menu sound picked": ("Screen.lua", "if not ns.Menu.Sound(fs) then return S.Lookup(en, fs, W) end", "return S.Lookup(en, fs, W)", "menus"),
    "list line after spaces": ("Turn.lua", "match(sub(s, 1, close),", "match(s:gsub(\"^%s+\", \"\"):sub(1, close),", "lists"),
    "popup lent": ("Popups.lua", "not Mine(owner[fs]) then return nil, false end\n        return GameWord(en) or ns.Screen.Lookup(en, fs, W), false",
                   "not Mine(owner[fs]) then return nil end\n        return GameWord(en) or ns.Screen.Lookup(en, fs, W)", "popups"),
    "popup lent font": ("Popups.lua", "if l then W.Hook(l) end", "if l and Mine(owner[l]) then W.Hook(l) end", "popups"),
    "popup words": ("Popups.lua", "    W.Hook(popup.Text)\n", "", "popups"),
    "popup buttons": ("Popups.lua", "return GameWord(en) or ns.Screen.Lookup", "return ns.Screen.Lookup", "popups"),
    "prints": ("Chat.lua", "    U.SafeCall(prints.Start)\n", "", "lists"),
    "queue": ("Chat.lua", "    U.SafeCall(queue.Install)\n", "", "queue"),
    "tips": ("Chat.lua", "    U.SafeCall(Owners)\n", "", "tips"),
    "late text": ("Screen.lua", "fontHook = U.OnNewFontString(NewText) or true", "fontHook = true", "glue"),
    "tip owner": ("Chat.lua", "toggleAuraIcon or ns.Menu.Mine(owner)", "toggleAuraIcon", "tips"),
    "tip aura button": ("Chat.lua", "b and owner == b.toggleAuraIcon or ", "", "outside"),
    "tip xp bar": ("Chat.lua", "U.ParentOf(owner) == bar then", "false then", "outside"),
    "tip rest mark": ("Chat.lua", "owner == UIParent and U.Yes(tick:IsMouseOver())", "false", "outside"),
    "tip whole screen": ("Chat.lua", "owner == UIParent and U.Yes(tick:IsMouseOver())", "owner == UIParent", "outside"),
    "tip of a menu row": ("Menu.lua", "d:AddInitializer(Mn.Take)", "", "menus"),
    "tip heading font": ("Chat.lua", "W.Translate(s)) or Same(s) end", "W.Translate(s)) end", "letters"),
    "font": ("Screen.lua", "font = true, hints", "font = false, hints", "letters"),
    "gui font buttons": ("Screen.lua", "if ok and base ~= o and U.FontObjectOK(nil, base) then", "if false then", "guifont"),
    "gui font labels": ("Screen.lua", "local was = cyr and first[fs]", "local was = nil", "guifont"),
    "gui font again": ("Screen.lua", "ButtonsBack(true) LabelsBack() end", "ButtonsBack(true) end", "guifont"),
    "gui font button record": ("Screen.lua", "if off then pcall(U.FontsForced, U.ButtonBack, f) end", "", "guifont"),
    "gui font while off": ("Screen.lua", "\n    pcall(Own, fs, was)\n", "\n    pcall(U.FontBack, fs, was)\n", "guifont"),
    "kick": ("Hud.lua", "if fs then kick = fs W.Hook(fs) end", "", "kick"),
    "boxes": ("Hud.lua", "if fs and fs.GetText and fs.SetText then W.Hook(fs) end", "", "boxes"),
    "centre": ("Fit.lua", "for f in pairs(windows) do U.SafeCall(Centre, f) end", "", "measured"),
    "beside": ("Fit.lua", "for box, r in pairs(pairsOf) do U.SafeCall(Beside, box, r, grown) end", "", "measured"),
    "beside under": ("Fit.lua", "two and (Width(under[r[1]]) or 0) - RIM or 0", "0", "measured"),
    "row start": ("Fit.lua", "for box, by in pairs(grown) do U.SafeCall(Start, box, by) end", "", "measured"),
    "icon button": ("Fit.lua", "for b, own in pairs(wide) do U.SafeCall(Wide, b, own) end", "", "measured"),
    "icon button back": ("Fit.lua", "math.max(own, (w or 0) + 8)", "math.max(b:GetWidth(), (w or 0) + 8)", "measured"),
    "levels": ("Fit.lua", "for box, r in pairs(levels) do U.SafeCall(Level, box, r) end", "", "measured"),
    "search words": ("Search.lua", "list[#list + 1] = words", "", "search"),
    "search place": ("Search.lua", "    Place(f)\n", "", "search"),
    "search grey": ("Turn.lua", "One(s, 0) or Row(s)", "One(s, 0) or Place(s)", "search"),
    "search half row": ("Screen.lua", " Mixed = function(t) return ns.Turn.Mixed(t) end,", "", "search"),
    "search off": ("Module.lua", "    U.SafeCall(Search.Remove)\n", "", "search"),
    "slider search words": ("Search.lua", "    f.tooltipCVarName = words\n", "", "sliders"),
    "slider search off": ("Search.lua", "then f.tooltipCVarName = nil end", "then end", "sliders"),
    "slider search not ours": ("Search.lua", 'if rawget(f, "tooltipCVarName") == r.words then', "if true then", "sliders"),
    "slider with a main text": ("Search.lua", 'or rawget(f, "tooltipMainText") ~= nil ', "", "sliders"),
    "slider tooltip again": ("Search.lua", "if r and field == r.words then return end", "if r then return end", "sliders"),
    "slider late label": ("Screen.lua", " pcall(ns.Search.Late, fs)", "", "sliders"),
    "slider search english only": ("Search.lua", "then f.tooltipCVarName = nil end", "then end", "english"),
    "off": ("Module.lua", "    U.SafeCall(Screen.Remove)\n", "", "off"),
    "english only": ("Screen.lua", 'Post("ShowPopup", function() ns.Language() end)', "", "english"),
    "row rim": ("Fit.lua", "local RIM = 3", "local RIM = 0", "measured"),
    "line start": ("Fit.lua", "U.SafeCall(Start, box, 2 * Longer(box, r))", "local _ = box", "fit"),
    "words menu": ("data/text06.lua", '"Коли ховати"', '"Коли ховати підказку"', "fit"),
    "words label": ("data/text01.lua", "Без тотемів", "Без рамки тотемів", "fit"),
    "words title": ("data/text02.lua", "Вікно переривання", "Сповіщення про переривання", "fit"),
    "words hint": ("data/text03.lua", "Клацніть повзунок правою кнопкою, щоб ввести число",
                   "Порада: клацніть повзунок правою кнопкою, щоб ввести точне значення", "fit"),
    "tree names": ("Pages.lua", "for _, cat in ipairs(Subs()) do U.SafeCall(Rename, cat, want) end", "", "tree"),
    "tree rows": ("Pages.lua", "    U.TreeRows.Show(KEY, want)\n", "", "tree"),
    # the core's part (each piece of it: flow_tree_rows.py)
    "tree row held": (ROWS, "for _, fs in ipairs(list) do Heard(fs) end", "", "treefight"),
    "tree scrolled": (ROWS, 'hooksecurefunc(box, "Update", Drawn)', "", "treefight"),
    "tree rows in a fight": ("Pages.lua", "    local want = ns.WordsWanted()\n    for _, cat in ipairs(Subs()) do U.SafeCall(Give, cat) end\n",
                             "    if U.AfterCombat(Names) then return end\n    local want = ns.WordsWanted()\n"
                             "    for _, cat in ipairs(Subs()) do U.SafeCall(Give, cat) end\n", "treefight"),
    "tree drawn after off in a fight": (ROWS, "if U.Plain(fs:GetText()) == (want and n.en or n.uk) then",
                                        "if want and U.Plain(fs:GetText()) == n.en then", "treefight"),
    "tree row new font": (ROWS, 'hooksecurefunc(fs, "SetFontObject", Heard)', "", "treefight"),
    "tree row without our font": (ROWS, "if not (ok and took) then fs:SetText(n.en) end", "", "treefight"),
    "tree row font back": (ROWS, "        U.CyrUnfix(fs, rows)\n", "        local _ = fs\n", "treefight"),
    "tree opened": (ROWS, 'shown = U.HookScript(P, "OnShow", Drawn)', "shown = true", "treefight"),
    "hint font back": ("Pages.lua", "        U.CyrUnfix(fs, kept)\n", "        local _ = fs\n", "tree"),
    "line start back": ("Fit.lua", "    if x ~= want then", "    if want < x then", "fit"),
    "fuller window title": ("Fit.lua", "and F.Full(en) or nil", "and nil", "fit"),
    "fuller tooltip title": ("Chat.lua", "(ns.Fit.Full(s) or W.Translate(s))", "(W.Translate(s))", "fit"),
    "tree fight": ("Pages.lua", "if U.AfterCombat(Names) then return end", "", "tree"),
    "tree off": ("Module.lua", "    U.SafeCall(Pages.Remove)\n", "", "tree"),
    "hint": ("Pages.lua", "if U.CyrFix(fs, kept) then fs:SetText(uk) end", "", "tree"),
    "hint of another page": ("Pages.lua", 'moved and ns.Words.Value("Search") or en', "en", "tree"),
    "audit names": ("SelfTest.lua", 'for row in pairs(U.TreeRows.Rows("bbf")) do if Shown(row) then out[#out + 1] = row end end', "", "tree"),
    "audit english": ("SelfTest.lua", 'return type(r) == "table" and r.en or nil', "return nil", "fit"),
    "audit close": ("SelfTest.lua", "if Shown(panel) then pcall(panel.Hide, panel) end", "", "audit"),
}
NOVARS = "no VARIABLES_LOADED"                       # a mutant of the game, not of the module: step windows must fail
FIRST = {"letters": ["tips"]}                      # what a mutant's step needs to have run, besides build and windows

# The first walk of a fresh game, from the addon's own build of its pages. The walker's clock (debugprofilestop) counts
# Lua steps here: 100 000 are its 1 ms, a slow PC. The real clock gave another number of frames each run, down to one: a
# walk over texts already known is done in the command itself, and how much of it was new hung on the PC's speed.
COST = """local H, M = HARNESS, HARNESS.bbfr
local steps, was, set = 0, debugprofilestop, debug.sethook
debug.sethook = function() end                       -- the harness's watchdog would take this count off
set(function() steps = steps + 1 end, "", 100)
debugprofilestop = function() return steps / 1000 end
BBF.InitializeOptions()
BetterBlizzFramesDB.hasNotOpenedSettings = nil
BBF.LoadGUI()
local screen = H.ns.UADD_BetterBlizzFrames.Screen
local n, top, sum, still, last = 0, 0, 0, 0, screen.Count()
local first = last
while still < 60 and n < 5000 do
    local t = steps H.step(0.016) t = (steps - t) / 1000
    n, sum = n + 1, sum + t
    if t > top then top = t end
    local now = screen.Count()
    if now == last then still = still + 1 else still, last = 0, now end
end
set()
debug.sethook, debugprofilestop = set, was
return { n - 60, top, sum, last, first }"""
