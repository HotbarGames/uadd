# Testing in the game: the other addons, part 2

Steps 149-218 of `docs/TESTING.md` (42-148: `docs/TESTING-ADDONS.md`; 219 on: `docs/TESTING-ADDONS3.md`). Install
and turn on Lua errors as `docs/TESTING.md` says. Type `/uadd missed on` first, then `/reload`. Each part needs its
addon on an English client. Only what the real client can show is here; the harness covers the rest.

### Waypoint UI

149. Log in. `/uadd` lists "Waypoint UI". Open its settings and each tab (General, Waypoint, Map, Navigation,
     Appearance, Audio, Extensions, About): every text is Ukrainian, with letters, not boxes, and fits. Open
     the font dropdown and a colour picker: the same.
150. Set a waypoint and walk: the in-world line shows the place, the distance and the arrival time in Ukrainian.
     Point at the map pin on the World Map and the minimap: its tooltip is Ukrainian.
151. Click Reset All (then cancel), and paste with `/way paste` (then cancel): both questions are Ukrainian.
152. Hold Shift: English; let go: Ukrainian. `/uadd waypointui off`: English; `on`: Ukrainian.

### Forever Quest Pins

153. Log in. `/uadd` lists "Forever Quest Pins". On the World Map open its filter menu: Ukrainian, fits.
154. Open the game's Settings, AddOns, Forever Quest Pins and each page under it in the tree: page names,
     checkboxes and their tooltips are Ukrainian, with letters, not boxes. The level range on a checkbox
     stays as the addon shows it.
155. Skip a breadcrumb quest, and abandon a quest: the window and the chat line are whole Ukrainian, or whole
     English when a quest name has no Ukrainian. No "action blocked" message (taint) in the session.
156. Hold Shift with the settings open: English; let go: Ukrainian. `/uadd foreverquestpins off`: English; `on`: Ukrainian.

### LiteMount

157. Log in. `/uadd` lists "LiteMount". Type `/lm`: the page names in the tree (General, Rules, Falling,
     Mounts, Advanced and the rest) are Ukrainian, with letters, not boxes. With ClassicUA alone, too.
158. On the Mounts page open the filter menu: Ukrainian. Mount names stay as the game gives them. The Falling
     dropdown is Ukrainian. The Rename and "Key Binding 1" buttons fit.
159. Click New Profile: the question and its buttons are Ukrainian, and you can type in the box. Cancel it.
160. Hold Shift: English; let go: Ukrainian. `/uadd litemount off`: English; `on`: Ukrainian.

### Popups of all modules

161. With ClassicUA alone (no UALL Forever), open one popup each of Auctionator (the sell question) and one
     more module: the buttons are Ukrainian; Shift shows English; a popup of another addon is not changed.

### Leatrix Plus

162. Log in. `/uadd` lists "Leatrix Plus". Type `/ltp`: each page in its left list is Ukrainian, with letters,
     not boxes; checkbox labels and buttons fit. Its search box stays English (its search knows only English).
163. Click the cog next to two or three options (sell junk, minimap, tooltip): each small window is Ukrainian and
     fits. Point at a checkbox: its tooltip is Ukrainian; a "*" option's reload note too. A greyed option shows
     its reason in Ukrainian, in an order that reads right.
164. Click a button that writes to the chat or shows a message at the screen's middle (copy a link): Ukrainian.
     With the durability option on, die once: the chat says «У вас N% міцності.», whole.
165. Hold Shift: English; let go: Ukrainian. `/uadd lp off`: English; `/uadd lp on`: Ukrainian.

Only in the real client: the font of each window and the message at the screen's middle; box widths (measured
only as a guess); whether its language setting is read in time (a language other than Automatic or English keeps
the module off).

### Leatrix Maps

166. Log in. `/uadd` lists "Leatrix Maps". Type `/ltm`: its options panel is Ukrainian, with letters, not boxes;
     checkbox labels and buttons fit. Click the cog next to two or three options: each small settings window
     (map opacity, icons, discovery) is Ukrainian and fits; the window size switch reads «Розгорнута» / «У вікні».
167. Open the world map with its icons on. Point at a dungeon, a boat, a zeppelin, a tram and a portal pin: the
     first word («Корабель:», «Цепелін:», «Трамвай:», «Портал:») and the place are Ukrainian, or the whole line
     stays English, never a mix. Point at a flight point and a spirit healer too.
168. With its discovery option on, point at an area you have not explored: its label is whole Ukrainian or whole
     English. A button that writes to the chat (reset): Ukrainian.
169. Hold Shift: English; let go: Ukrainian. `/uadd lm off`: English; `/uadd lm on`: Ukrainian. Leatrix Plus
     (`/ltp`) still looks as in 162-165: its panels are not touched by the Leatrix Maps module.

Only in the real client: the font of each window and pin tooltip; box widths (measured only as a guess); whether
its language setting is read in time. The zone and level menus and the map title stay English in this version.

### Leatrix Sounds

170. Log in. `/uadd` lists "Leatrix Sounds". Type `/lts`: its window is Ukrainian, with letters, not boxes, in
     every button state (point at a button, press it). «Назад» and «Далі» fit their buttons. Open its menu: the
     category rows, «Заглушені» and «Недоступні» fit.
171. Open its help page: the whole page is Ukrainian and its version line ends «для World of Warcraft Forever».
     Its settings page: «Типові» fits. Open its language list: «Automatic» is ours, the language names stay as they are.
172. Right-click a sound: «Заглушити звук»; on a muted one, «Зняти заглушення». Sound rows (file names) stay as they
     are. Target a creature and show its sounds: the role labels («Агро», «Насмішка», «Оглуш.») fit; mount, pet and
     creature names stay as the game gives them. Open the mount journal and the pet journal: the row Leatrix Sounds
     adds to their menus is Ukrainian or English, never boxes.
173. Hold Shift: English; let go: Ukrainian. `/uadd ls off`: English; `/uadd ls on`: Ukrainian. Leatrix Plus
     (`/ltp`) and Leatrix Maps (`/ltm`) still look as in 162-169.

Only in the real client: the font of each button state; the widths of its language list and right-click list; the
rows it adds to the game's menus; the help page height; that its two pop-ups are found as they are made.

### Shortest Path Forever

174. Log in. `/uadd` lists "Shortest Path Forever". Open the world map: its services panel (header, groups, rows)
     is Ukrainian, with letters, not boxes. Each row's NPC line is whole Ukrainian (name and title) or whole
     English, never a mix; the dot between name and title is a dot, not a box. Point at its tab and its map button.
175. Open the map's filter menu: the rows Shortest Path Forever adds are Ukrainian and fit. Type `/path` and set a
     destination: the arrow's distance and its lines are Ukrainian, also right after a `/reload` with the arrow up.
176. Open its settings and each sub-page in the game's Options: page names in the left tree, the mage-portal
     checkboxes (capital names) and the Hearthstone line are Ukrainian or whole English. Open Key Bindings: its
     binding names stay English, the list is not broken. Do all of this once in combat and once after.
177. Hold Shift: English; let go: Ukrainian. `/uadd spf off`: English; `/uadd spf on`: Ukrainian.

Only in the real client: the settings sub-page names in the Options tree (renamed after combat, never in it); the
filter menu rows and the gamepad style; that the arrow is found as it is made; the NPC, zone and item names the
UALL Forever and ClassicUA routes give for capitals and service NPCs; the dot swap; that hold and off give back
every text; that Key Bindings and the game's error line stay untouched.

### EllesmereUI

178. Log in with EllesmereUI on. `/uadd` lists "EllesmereUI". Its setup wizard (on a fresh profile, or opened from
     its options) is Ukrainian, with letters, not boxes; its buttons fit. Point at its frames: unit frame, cast bar and
     action bar labels are Ukrainian or whole English, never a mix.
179. Turn on its unlock mode: the labels over each mover are Ukrainian and fit. Open a popup it shows (a reset or a
     reload question): the question and its buttons are Ukrainian.
180. Hold Shift: English, in UADD's font; let go: Ukrainian. `/uadd eui off`: English, in EllesmereUI's own font;
     `/uadd eui on`: Ukrainian. Do it once in combat (it waits for the fight to end) and once after.

Only in the real client: popups and wizard frames with no name that were made before the walk (they turn on their
next draw); the cost of the one scan of its frames and of the walks on hold in a full UI; that off gives EllesmereUI's
own font back on every text; a font a player picked in its options with no Ukrainian letters; texts in a game font
with no Ukrainian letters. Its options pages are still English in this version.

### Details! Damage Meter

181. Log in with Details! Damage Meter on. `/uadd` lists "Details! Damage Meter". Its window title and the toolbar
     menus (mode, segment, display, report, reset) are Ukrainian, with letters, not boxes; point at a bar: the
     tooltip is Ukrainian or whole English, never a mix. Player names and numbers on the bars stay as they are.
182. Open a player's breakdown, the report window and its options (each section): labels fit and read whole. Send
     a report to /say: the chat copy is English. Answer the erase question: the window is Ukrainian.
183. Hold Shift: English, in UADD's font; let go: Ukrainian. `/uadd dt off`: English, in Details' own font;
     `/uadd dt on`: Ukrainian. Do it once in combat (it waits for the fight to end) and once after.

Only in the real client: which breakdown window Forever opens; the options tab names; the font call the shared
tooltip (Cooltip) uses for its lines; that bars, reports and saved settings stay English; the cost of the walks
while Details redraws its bars in a long fight.

### TellMeWhen

184. Log in with TellMeWhen on. `/uadd` lists "TellMeWhen". Type `/tmw`: the chat lines are Ukrainian. Open the
     Interface > AddOns panel and point at its minimap/LDB button: Ukrainian, with letters, not boxes.
185. `/tmw` to unlock, right-click an icon: the Icon Editor. Walk its tabs (Main, Events with Sound, Animation,
     Announcement, Counter, Timer; Conditions; Help), the icon type dropdown and the condition dropdowns: labels
     fit and read whole, tooltips are Ukrainian or whole English, never a mix. Spell and item names stay as the game
     gives them.
186. Open the group and main tabs (groups, profiles, Snippets, Text Layouts), Import/Export, the colour picker and a
     confirm dialog (delete a group): Ukrainian. Key Bindings > TellMeWhen: Ukrainian.
187. With the editor open, hold Shift: English, in UADD's font; let go: Ukrainian. `/uadd tmw off`: English, in
     TellMeWhen's own font; `/uadd tmw on`: Ukrainian. Do it once in combat (it waits for the fight to end).

Only in the real client: the fonts TellMeWhen's options set on its own widgets; the Loss of Control type list and
other tables the options copy at load; that profiles, saved text layouts and chat commands stay English; the cost of
the frame walk when the editor opens a big profile.

### Liminal Passage

188. Log in with Liminal Passage on. `/uadd` lists "Liminal Passage"; its login line in chat is Ukrainian, with "/lp"
     and "Liminal Passage" kept. Type `/lp`: the planner. Pick a destination, search, open a host row's tooltip and
     the footer status tooltip: Ukrainian or whole English, player and zone names as the game gives them.
189. Click "Compact mode" and back: the zone title, the "Not resting" warning and the status line fit their rows.
     Open the whisper template window: labels Ukrainian; the template text itself and the whisper sent stay English.
190. World Map: the Liminal Passage button and a pin's tooltip; the minimap button's tooltip: Ukrainian. On a
     non-mage character the chip reads "Requires a mage" in Ukrainian; on a mage, the scroll count reads right for 0, 1 and 5.
191. Hold Shift over the planner: English, in UADD's font; let go: Ukrainian. `/uadd lim off`: English, in the
     addon's own font; `/uadd lim on`: Ukrainian.

Only in the real client: the /who answers (classes and areas come from the game), the one-second status redraw's
cost while the window is open, the fonts the addon sets on its own labels, and that the whisper to a host goes out
in English.

### Deadly Boss Mods

192. Log in with Deadly Boss Mods on. `/uadd` lists "Deadly Boss Mods". Type `/dbm`: the options window opens; walk
     its tabs and a boss mod's page: labels and check boxes are Ukrainian, with letters, not boxes, and fit their rows.
193. Pull a test: `/dbm pull 10` and `/dbm test`: the warnings, the special warnings and the timer bars are Ukrainian
     or whole English, never a mix; boss and spell names come from the game's translations or stay English. Open the
     range check and the info frame: Ukrainian.
194. Shift+click a timer bar to send it to chat: the sent text is English. Raid warnings and whispers the addon sends
     stay English. Its chat lines on your screen are Ukrainian.
195. Hold Shift: English, in UADD's font; let go: Ukrainian. `/uadd dbm off`: English, in the addon's own font;
     `/uadd dbm on`: Ukrainian. Do it once in combat (it waits for the fight to end) and once after.

Only in the real client: the fonts the options set on their own labels, the height of wrapped check box labels, that a
sent bar text is English, that warnings fade with our font, and the cost while a fight draws many bars.

### GTFO

196. Log in with GTFO on. `/uadd` lists "GTFO". Type `/gtfo options` (or Interface, AddOns, GTFO): the GTFO page and
     its "Special Alerts" page show Ukrainian labels, check boxes and slider names, with letters, not boxes; hover a
     check box: its tooltip is Ukrainian.
197. Press the Test buttons: the chat line about the test sound is Ukrainian. Type `/gtfo`: the command list is
     Ukrainian. `/gtfo ignore` lines: a line with a spell name is Ukrainian only when the spell name is, else whole
     English.
198. Hold Shift: English, in UADD's font; let go: Ukrainian. `/uadd gtfo off`: English, in the addon's own font;
     `/uadd gtfo on`: Ukrainian.

Only in the real client: the fonts GTFO's options set on their own labels, the width of check box labels on the
options page, the reset-settings popup after a new GTFO version, and GTFO's tooltip in the addon compartment menu (by the minimap).

### Forever UwU

199. Log in with Forever UwU on. `/uadd` lists "Forever UwU". Interface, AddOns, Forever UwU: the short page and its
     button are Ukrainian. Type `/uwu`: the window's three tabs (General, Sounds, Emotes), its check boxes, sliders,
     buttons and headings are Ukrainian, with letters, not boxes; hover a check box: its tooltip is Ukrainian. On the
     Sounds tab, Tanking: the small Both/Dodge/Parry buttons fit their words. Press "Reset count": the popup is
     Ukrainian.
200. Turn on "Crit counter on screen": the counter's second line ("total", "best") is Ukrainian; its first line
     ("N crits") and the floating uwu texts stay English on purpose (their font has no Cyrillic). The preview box on
     the General tab: the same. `/uwu spit` with the spit sounds off: the chat line is Ukrainian.
201. Hold Shift: English, in UADD's font; let go: Ukrainian. `/uadd uwu off`: English, in the addon's own font;
     `/uadd uwu on`: Ukrainian.

Only in the real client: the width of the tabs and of the check box labels before the second column, the preview's
second line after it shrinks its font, and the login line about new sounds after a Forever UwU update.

### AtlasLoot Forever

202. Log in with AtlasLoot Forever on. `/uadd` lists "AtlasLoot Forever". Hover the minimap button: its tip is
     Ukrainian. Type `/al`: the main window's module and instance lists, boss list, page title, difficulty buttons
     and item rows are Ukrainian, with letters, not boxes; dungeon, boss and item names are as ClassicUA or UALL
     Forever give them, else English. Hover an item: the lines AtlasLoot adds to its tooltip are Ukrainian.
203. Open a part whose data loads on demand (Crafting, PvP, Factions, Collections) after login: its lists are
     Ukrainian too. Open Favourites and Search: their buttons and texts are Ukrainian. Open the BiS window: its
     side panel and buttons are Ukrainian.
204. Hold Shift: English, in UADD's font; let go: Ukrainian. `/uadd alf off`: English, in AtlasLoot's own font;
     `/uadd alf on`: Ukrainian.

Only in the real client: which of its two TOCs the game reads, the frames a load-on-demand part builds, the page
title and the BiS window after AtlasLoot sets its own font (no boxes), the minimap tip and item tooltip lines
(found by the calling file's path), and the BiS footer and PvP panel on the hold key. English on purpose for now:
the Options window, drop-down menu rows, the `/al` chat help, key bindings and the BiS tooltip lines.

### Plater

205. Log in with Plater on. `/uadd` lists "Plater". Look at the nameplates: unit names, cast bar spell names and
     numbers stay exactly as before, in Plater's own font. Type `/plater`: the options window's tab buttons, labels,
     check boxes, sliders and dropdowns are Ukrainian, with letters, not boxes, and fit their rows. Walk every tab;
     a tab that fills a moment later is Ukrainian too. Hover an option: its tooltip is Ukrainian or whole English.
206. Open the Search tab and type a word: the section headers are whole Ukrainian in UADD's font or whole English,
     never boxes. Open the Scripting and Modding tabs: script and mod names, and your profile names, stay as typed;
     the buttons and labels around them are Ukrainian. Open Import/Export and a confirm prompt (delete a script):
     the message and its Yes/No buttons are Ukrainian together.
207. Type `/plater version`: the command list in chat is Ukrainian, the slash words themselves stay English. If Details! Damage Meter is on
     too, open its menus: they are still Details' own translation, and Plater's popups stay Plater's.
208. With the options open, hold Shift: English, in UADD's font; let go: Ukrainian. `/uadd pl off`: English, in
     Plater's own font; `/uadd pl on`: Ukrainian. Do it once in combat (it waits for the fight to end).

Only in the real client: the Search headers' font and when their rows fill; tab button widths with Ukrainian; which
copy of the shared DF framework owns the tooltip (Cooltip) and the prompt windows when Details is also on; whether
the prompt buttons reset their text on each show; the timers that fill pages after the first walk; that nameplates
are never touched.

### BigWigs

209. Log in with BigWigs on. `/uadd` lists "BigWigs". Go to a dungeon with a boss (or use the test: `/bw`, Options,
     the test button): the boss messages (normal and emphasized) and the timer bars are Ukrainian or whole English,
     never a mix, with letters, not boxes; boss and spell names come from ClassicUA or UALL Forever, else the line
     stays English. Type `/pull 10` and `/break 1`: their bars and the countdown numbers are Ukrainian; let them run
     out or cancel them with `/pull 0` (the bar must stop: it must not stay on screen). Look at the info box and the
     countdown, then a victory and a wipe message, and the BigWigs chat lines.
210. Hover the minimap button (or the LDB display): its tooltip is Ukrainian. Type `/bw`: the options window opens;
     walk the Options tab, the Tools tab, a boss tab and its statistics, and open the share window: labels, check
     boxes and drop-downs are Ukrainian, with letters, not boxes, and fit their rows. Hover an option: its tooltip is
     Ukrainian or whole English. With LittleWigs: its tab lists Pyroguard Emberseer by ClassicUA's or UALL Forever's
     name, and in Upper Blackrock Spire his warmup bar (after his emote) reads «Активний».
211. Check that what BigWigs sends stays English: a raid warning, the pull and break countdown in chat, and an
     auto-invite whisper (if you use it). Raid chat of other players is never changed.
212. Hold Shift: English, in UADD's font; let go: Ukrainian (also while the minimap tooltip or the window is open).
     `/uadd bw off`: English, in BigWigs' own font; `/uadd bw on`: Ukrainian. Do it once in combat (it waits for the
     fight to end) and once after.

Only in the real client: that a bar still stops when its label is Ukrainian, that the plugin frames of BigWigs are
caught when it loads before UADD, capitals in emphasized messages (Ukrainian letters stay small), label widths after
the Ukrainian words, the options window in UADD's font, and the cost while a fight draws many bars. English on
purpose: update and version lines, and the What's New style news.

### SpellActivationOverlay 3.1.5

213. Type `/sao`: the SpellActivationOverlay page opens. Header line, slider titles, Toggle Test, "Spell Alerts" and
     "Glowing Buttons" and the two check boxes are Ukrainian.
214. Scroll the class option lists: spell names (Ukrainian, with icons), stacks words and the "+" glow lines.
215. Switch a parent option off and on: its labels are set again, still Ukrainian.
216. Hold the original-text key on the page: English, in UADD's font; let go: Ukrainian.
217. Press Defaults: the popup stays English (the game's own text).
218. `/reload`: the "SAO:" chat lines are Ukrainian (migration and compatibility lines show only when due).
     `/uadd sao off`: English, in the addon's own font; `/uadd sao on`: Ukrainian.

Only in the real client: spell names from ClassicUA or UALL Forever, the fonts really drawn (no boxes) and the label
widths in the option lists.
