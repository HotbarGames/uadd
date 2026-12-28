# Testing in the game: the other addons, part 3

Steps 219 and on of `docs/TESTING.md` (steps 149-218: `docs/TESTING-ADDONS2.md`). Install and turn on Lua errors
as `docs/TESTING.md` says. Type `/uadd missed on` first, then `/reload`. Each part needs its addon on an English
client. Only what the real client can show is here; the harness covers the rest.

### WoW Fitness

219. Log in with WoW Fitness on. `/uadd` lists "WoW Fitness". Type `/wf`: the main window. Its five tabs (Summary,
     Challenges, Statistics, Hall of Fame, Settings), buttons, cards and footer are Ukrainian, with letters, not boxes.
     Exercise names in history and challenge rows are Ukrainian; a custom exercise you made keeps its name as typed.
220. Settings: scroll the whole page (presets, check boxes, dropdowns, equipment rows, My exercises, Events). Open
     the preset, difficulty and event dropdowns: their rows are Ukrainian. A preset you named stays as typed.
221. Type `/wf quick`: the quick panel, its Pause and preset menus, rows and quote are Ukrainian. Hover the minimap
     button: its tooltip is Ukrainian. Type `/wf test LEVEL_UP` (or accept a quest): the alert at the top of the
     screen is Ukrainian, big letters whole.
222. Type `/wf help`: the help lines in chat are Ukrainian, with `/wf` commands kept. Hold Shift: English, in UADD's font;
     let go: Ukrainian. `/uadd wfit off`: English, in the addon's own font; `/uadd wfit on`: Ukrainian.

Only in the real client: the MenuUtil menus (Pause, preset, Share) reaching UADD, the alert's huge font, the preset
button's place in Settings, and the width of labels after the Ukrainian words. English on purpose: what Share sends
to other players, plan codes, supporter names, and the addon's name.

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

### WoW Forever Fitness

228. Log in with WoW Forever Fitness on. `/uadd` lists "WoW Forever Fitness". Type `/wff`: the main window. Every
     tab, Settings, History and Achievements are Ukrainian, with letters, not boxes, and fit their tabs. A debt in
     History keeps its row title Ukrainian in its own font. Hover the minimap button: its tooltip is Ukrainian.
229. Type `/wff faq`: the F.A.Q. window, its categories (capital letters) and answers are Ukrainian; search a word: the
     search still works and the found lines stay whole. Type `/wff category` and `/wff recap`: Ukrainian.
230. Type `/wfftracker`, `/wff gamble`, `/wff quick`, `/wff watch`, `/wffheat`, `/wffkos` and `/wffbankruptcy`: each
     window is Ukrainian or whole English, never a mix. A bet you named keeps its name as typed. Move the mouse over
     the heat map: its readout is Ukrainian.
231. Type `/wff help`: the help lines in chat are Ukrainian, with the `[WFF]` mark and `/wff` commands kept. What it
     sends to guild chat, and its news popups, stay English.
232. Hold Shift on an open window: English, in UADD's font; let go: Ukrainian. `/uadd wff off`: English, in the
     addon's own font; `/uadd wff on`: Ukrainian. Do it once in combat (it waits for the fight to end).

Only in the real client: the History and Achievements row fonts, the F.A.Q. capital headers, a skin change
(`/wffskin`) after the Ukrainian words, real popups over a restyled StaticPopup, the glued stat blocks and Live Feed
lines, the fixed-width tabs, the F.A.Q. search marks inside lines, and item-link tooltips. English on purpose: guild
chat lines, addon messages, the export window's text and the news popups. English for now: toasts through the error
line and the Live Feed's options menu.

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

### Baganator

237. Log in with Baganator on. `/uadd` lists "Baganator". Open the bags (B): the window title, the category headers
     with their "(N)" counts, the search box hint and the buttons are Ukrainian, with letters, not boxes, and the
     buttons fit. Item class headers (weapons, armour, trade goods) take UALL Forever's or ClassicUA's words, or stay
     English. A category or section you named yourself keeps its name as typed.
238. Open the bank, and the guild bank if you have one: the tabs, the deposit buttons and the money lines are
     Ukrainian. A guild bank tab keeps its name as typed. Hover the toolbar buttons and a bank tab: the tooltips are
     Ukrainian.
239. Open its options (the cog, or `/bgr`): every tab and its labels, sliders, checkboxes and dropdown menus are
     Ukrainian and fit. On the Layout tab, tick and untick "lock windows": the windows lock and unlock. Change the
     theme once: the new window is Ukrainian too. Type `/bgr help`: the help lines are Ukrainian, with the commands
     kept.
240. Hold Shift on an open window: English, in UADD's font; let go: Ukrainian. `/uadd bgt off`: English, in
     Baganator's own font; `/uadd bgt on`: Ukrainian. Key Bindings > Baganator: Ukrainian.

Only in the real client: the options tab widths with our words, its MenuUtil menus, item class headers through UALL
Forever or ClassicUA, the ElvUI, GW2 and NDui themes' windows, and a guild bank tab named like one of our texts.
English on purpose: search words and keywords you type, the short corner marks (BoE, BoA, BoU, WuE), theme and addon
names, slash command words, and an error popup that lists item names.

### Syndicator

241. Log in with Syndicator on. `/uadd` lists "Syndicator". Hover an item another character of yours holds: the
     count lines (bags, bank, mail, auctions, the guild, all characters) are Ukrainian, the numbers and character
     names kept, with letters, not boxes. Hover a currency: its count line is Ukrainian.
242. Options > AddOns > Syndicator: the page is Ukrainian. Type `/syns <an item you own>`: the header and the
     result lines are Ukrainian, names, links and counts kept, and the links still open on click. Search for
     something nobody holds: the "no results" line is Ukrainian.
243. In Baganator, open its search builder (the button next to the search box): the group headings and menu rows
     are Ukrainian; the search words it puts in the box stay English, and the search still finds items.
244. Hold Shift with a count tooltip shown: English; let go: Ukrainian. `/uadd syn off`: English, in Syndicator's
     own font; `/uadd syn on`: Ukrainian. With `/uadd bgt off`, Syndicator's lines stay Ukrainian.

Only in the real client: the tooltip line widths with our words, other tooltips the count lines go into, the real
Settings page lookup, and menu row widths. English on purpose: search keywords, the `/syn` debug lines, and price
source names. English for now: the Void Storage count line (no source names it).

### Glowing Bars

245. Log in with Glowing Bars on. `/uadd` lists "Glowing Bars". Open its options (`/gb` or its minimap button): the
     tabs, buttons and help pages are Ukrainian, with letters, not boxes.
246. Make a button light up (for example, let a reagent run low): the on-screen notice is Ukrainian, the item or spell
     name kept as UALL Forever or ClassicUA gives it. Hover a lit button: its tooltip is Ukrainian too.
247. Hold Shift on its options: English; let go: Ukrainian. `/uadd gb off`: English, in Glowing Bars' own font;
     `/uadd gb on`: Ukrainian.

Only in the real client: the options window widths with our words, the notices' real positions over the bars, and the
spell and item names through UALL Forever or ClassicUA. English on purpose: its slash command words.

### PriceHead

248. Log in with PriceHead on. `/uadd` lists "PriceHead". Hover an item in your bags: every "PH" line is Ukrainian, with
     letters, not boxes, and the money on the right is as before.
249. Open a profession and pick a recipe: PriceHead's line there ("Вартість виготовлення") is Ukrainian and fits. A line
     with a reagent that has no Ukrainian name stays all English.
250. `/ph` and `/ph help` answer in Ukrainian. Hold the original-text key over an item: English; let go: Ukrainian.
     `/uadd ph off`: English, in PriceHead's own font; `/uadd ph on`: Ukrainian.

Only in the real client: the profession line's room, the save button in the mail, merchant and auction windows, the item
names through UALL Forever or ClassicUA. English on purpose: its log lines and its error report.

### Wuber

251. Log in with Wuber on. `/uadd` lists "Wuber". Open it (`/wuber`): the four tabs, the cards and the buttons are
     Ukrainian, with letters, not boxes, and no word is cut.
252. Open its Settings and hover a few rows: names and tips are Ukrainian. The language row offers «Українська»; pick
     English there: Wuber speaks English; pick «Українська» again: Ukrainian.
253. Hold the original-text key with the window open: English; let go: Ukrainian. `/uadd wub off`: English, in Wuber's
     own font, tips too; `/uadd wub on`: Ukrainian.
254. Whisper yourself or a friend through Wuber (a ride request, a reply): what the other player gets is English.

Only in the real client: how our words look at Wuber's real font sizes, the secure summon button in combat, and what
another player really receives. English on purpose: everything sent to other players, its news card, its bug reports.

### BetterBlizzFrames

255. Log in with BetterBlizzFrames on. `/uadd` lists "BetterBlizzFrames". Open its settings (`/bbf`) and go through the
     pages: headings, checkboxes, sliders, dropdowns and buttons are Ukrainian, with letters, not boxes, and none runs
     into its neighbour.
256. Hover a few settings and open a few dropdowns: tips and menu rows are Ukrainian. Type a Ukrainian word in the
     settings search: the checkbox or dropdown with it is found (sliders are found by their English name only).
257. Hold the original-text key with a page open: English; let go: Ukrainian. `/uadd bbf off`: English, in the addon's
     own font; `/uadd bbf on`: Ukrainian. Tick the addon's own "Force English" setting and reload: its texts are English.
258. In a fight with a target: the unit frames, names, health numbers and auras look and move as they do without UADD.

Only in the real client: how our words fit at the real font sizes, the secure unit frames in combat, and the game's own
settings search. English on purpose: profile and streamer names, its news, its slash command words.

### Last Target

259. Log in with Last Target on. `/uadd` lists "Last Target". Open it (`/lasttarget show`): the window, both tabs and the
     guide are Ukrainian, with letters, not boxes, and no word is cut. Move the mouse over the buttons: still letters.
260. Target an NPC and save it: its name is Ukrainian in the window, the lists and the icon's tooltip; the name field keeps
     the English name, and the ping still finds it. A player's name stays as it is.
261. Options > AddOns > Last Target: three lines and the skull box's tip are Ukrainian. Pick English in its language list:
     English; pick «Українська»: Ukrainian.
262. Hold the original-text key with the window open: English; let go: Ukrainian. `/uadd ltg off`: English, in the addon's
     own font; `/uadd ltg on`: Ukrainian.

Only in the real client: button fonts under the mouse, the font of tooltips. English on
purpose: the name field, the macro, players' names, the name of its key binding.
