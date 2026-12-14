"""More mutants of flow_bw.py (its MUTANTS takes these in): the three gap fixes of 2026-12-12.
name: (file, old text, new text, the step that must fail)
1. Gui.lua: a boss page's label that is a game name alone goes to the name routes (only inside a window of ours,
   never an open list's rows, a "wait" never kept on its text). Step 10.
2. Chat.lua / Swap.lua / Words.lua: the chat copy of a message is the drawn message (a templated one too). Step 1.
3. Gui.lua: a newer AceGUI in a later addon is hooked again at that addon's ADDON_LOADED, with no sync. Step 12.
"""

GAPS = {
    "chat copy: the drawn message not noted": ("Swap.lua", "if plug[fs] then W.Note(t, uk) end", "", 1),
    "chat copy: the gate knows no drawn message": ("Chat.lua", "return W.Maybe(s) or W.Copy(s) ~= nil end",
                                                   "return W.Maybe(s) end", 1),
    "gui: a bare spell label asks no name route": ("Gui.lua", "local name, wait = Name(en, at)",
                                                   "local name, wait = nil, nil", 10),
    "gui: a name not known yet is kept on its text": ("Gui.lua", "return name, false\n", "return name\n", 10),
    "gui: an open list's rows get names": ("Gui.lua", "or not at or lists[at] then return nil end",
                                           "or not at then return nil end", 10),
    # 5. Gui.lua (2026-12-14, the owner saw the options window English): its pages lie deeper than the core's 12 frames;
    # a tree label is an icon before our word; a text left English goes to the miss path. Step 10.
    "gui: the walk stops at the core's 12 frames": ("Gui.lua", "    depth = 30,\n", "", 10),
    "gui: a tree label's icon hides our word": ("Gui.lua", "uk = ns.Words.Text(en)", "uk = ns.Words.Translate(en)", 10),
    "gui: a text left English is never noted missed": (
        "Gui.lua", "if not name and not wait and not waited then Miss(en, fs, at) end", "", 10),
    "gui: a newer AceGUI in a later addon not hooked at its load": (
        "Gui.lua", "if name == OPT then G.Install() elseif installed then U.SafeCall(Hooks) end",
        "if name == OPT then G.Install() end", 12),
    # 4. Chat.lua: a shown tooltip of ours (filled once, on enter) follows the hold key and off with no refill. Step 5.
    "tip: off leaves ours on a shown tooltip": ("Chat.lua", "U.SafeCall(EachLine, Back) wipe(backed)", "wipe(backed)", 5),
    "tip: the hold key leaves ours on a shown tooltip": ("Chat.lua", "    else\n        EachLine(Back)", "    else", 5),
    "tip: ours not back on release": ("Chat.lua", "if next(backed) then EachLine(Again) wipe(backed) end", "", 5),
}
