# Testing in the game: the other addons, part 3

Steps 223 and on of `docs/TESTING.md` (steps 149-222: `docs/TESTING-ADDONS2.md`). Install and turn on Lua errors
as `docs/TESTING.md` says. Type `/uadd missed on` first, then `/reload`. Each part needs its addon on an English
client. Only what the real client can show is here; the harness covers the rest.

### FitCraft

223. Log in with FitCraft on. `/uadd` lists "FitCraft". Type `/fit`: the options window. Its tabs (Goal, Triggers,
     Exercises, Announcements, Settings, Totals), check boxes, dropdowns and buttons are Ukrainian, with letters, not
     boxes, and fit their buttons. A workout or exercise you named yourself keeps its name as typed.
224. On the Triggers tab press Test on a trigger: the exercise prompt is Ukrainian (title, task, counts with the right
     plural form, Done!, Snooze, Skip). Snooze it: the snooze chip is Ukrainian. Hover the goal bar: bar and tooltip
     are Ukrainian.
225. Open the pop-outs, the share, import, skipped and log windows from the options window: Ukrainian or whole
     English, never a mix. Type `/fit tutorial`: the welcome window and its callouts are Ukrainian.
226. With the Announcements tab set to party or guild, finish a prompt: what FitCraft sends to the chat stays English.
     The FitCraft lines in your own chat are Ukrainian; zone and dungeon names come from ClassicUA or UALL Forever,
     else the line stays English.
227. Hold Shift: English, in UADD's font; let go: Ukrainian. `/uadd fcr off`: English, in FitCraft's own font;
     `/uadd fcr on`: Ukrainian. Do it once in combat (it waits for the fight to end).

Only in the real client: the windows built on the first `/fit` reaching UADD, button widths after the Ukrainian
words, the link row's centring after on/off, and the welcome window on a first install. English on purpose: what
goes to party or guild chat, slash words and share codes, and "day N of 7" lines.

### Flight Path Fitness

233. Log in with Flight Path Fitness on. `/uadd` lists "Flight Path Fitness". Type `/fpf`: the main window. Its eight
     pages (Overview, Routes, History & Stats, Settings, Exercise Library, Custom Exercises, Data Management,
     Disclaimer) are Ukrainian, with letters, not boxes, and the nav buttons fit. Hover the minimap button: its
     tooltip is Ukrainian.
234. Open each dropdown on Settings, Exercise Library and Custom Exercises: the list rows and the chosen text are
     Ukrainian, with letters, not boxes. Filter the library and switch an exercise off and on: the rows stay
     Ukrainian. Add a custom exercise with a name you type: it keeps its name as typed, in Library and in Custom.
235. Take a flight: the chat lines and the workout popup (title, timer, exercises, Start, Complete, Skip, Reroll) are
     Ukrainian, and the text fits the popup. Press Reroll once. Route lines name both places in Ukrainian, or the
     whole line stays English.
236. Hold Shift on the open window: English, in UADD's font; let go: Ukrainian. `/uadd fpf off`: English, in the
     addon's own font; `/uadd fpf on`: Ukrainian. Options > AddOns > Flight Path Fitness: Ukrainian.

Only in the real client: the popup's height after the Ukrainian text, dropdown widths, typed Cyrillic in the Custom
form's edit boxes, and the minimap tooltip over other addons' tips. English on purpose: the two login lines, the
addon's name and the "FPF" mark, and exercises you wrote yourself. English for now: routes with a flight point that
neither UALL Forever nor ClassicUA names.
