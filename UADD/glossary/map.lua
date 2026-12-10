-- UADD glossary: words first needed by the OpenMap module (UADD_OpenMap):
-- map pins, waypoints, zoom, floors, the quill and the map's own layers.
-- One line per meaning. Rules: docs/GLOSSARY.md.
local E = UADD.Glossary.Add

E{ id = "map.pin", en = "Map pin", uk = "Позначка", note = "a pin the player drops on the map; not «пін», not «шпилька»" }
E{ id = "map.pins", en = "Pins", uk = "Позначки", note = "plural of map.pin; OpenMap's tab and button" }
E{ id = "map.drop_pin", en = "Drop a pin", uk = "Поставити позначку", note = "the action; key binding and menu item" }
E{ id = "map.waypoint", en = "Waypoint", uk = "Точка маршруту", note = "the one tracked point the arrow leads to" }
E{ id = "map.zoom", en = "Zoom", uk = "Наближення", note = "how far in the map is; «масштаб» is the window's scale" }
E{ id = "map.deepest_zoom", en = "Deepest zoom", uk = "Найбільше наближення", note = "slider: how far in the map can go" }
E{ id = "map.floor", en = "Floor %d", uk = "Поверх %d", note = "a level of a dungeon's map" }
E{ id = "map.layer", en = "Layer", uk = "Шар", note = "a drawn layer of the map, not a server layer (that is game.server_layer, «лейер»)" }
E{ id = "map.coordinates", en = "Coordinates", uk = "Координати", note = "x, y on the map" }
E{ id = "map.continent", en = "Continent", uk = "Континент", note = "Kalimdor, Eastern Kingdoms: the map level above a zone" }
E{ id = "map.unexplored", en = "Unexplored areas", uk = "Недосліджені місця", note = "parts of a zone the character has not visited" }
E{ id = "map.fog_of_war", en = "Fog of war", uk = "Туман війни", note = "the same idea as map.unexplored, in other addons" }
E{ id = "map.flight_path", en = "Flight path", uk = "Шлях польоту", note = "a learned flight point or route" }
E{ id = "map.flight_masters", en = "Flight masters", uk = "Майстри польотів", note = "plural of npc.flight_master; could move next to it" }
E{ id = "map.boats", en = "Boats", uk = "Кораблі", note = "boat routes between continents" }
E{ id = "map.zeppelins", en = { "Zeppelins", "Airships" }, uk = "Дирижаблі", note = "airship routes between continents. Owner's choice 2026-12-05 (was «цепеліни»)." }
E{ id = "map.zeppelin", en = { "Zeppelin", "Airship" }, uk = "Дирижабль", note = "one airship. Owner's choice 2026-12-05 (was «цепелін»)." }
E{ id = "map.waypoints", en = "Waypoints", uk = "Точки маршруту", note = "plural of map.waypoint. Lead 2026-12-05 (not «маршрути», which are routes)." }
E{ id = "map.transport_to", en = "To %s", uk = "Напрямок: %s", note = "a boat or zeppelin pin: where it goes (OneForAll, 2026-11-29); not «До %s», which reads as «until»" }
E{ id = "map.transport_to_short", en = "To %s", uk = "Рейс: %s", note = "Short form of map.transport_to for OneForAll's dock window rows only (222 px, one line: of its 16 rows «Напрямок: » fits 10 with UALL Forever's words and 8 with ClassicUA's, «Рейс: » 15 and 14; 2026-12-10). Pins keep the full form: they also mark zone borders." }
E{ id = "map.quill", en = "Quill", uk = "Перо", note = "OpenMap's drawing tool as a whole; its Pen tool is «Олівець»" }
E{ id = "map.line_width", en = "Width", uk = "Товщина", note = "the quill's line width (a stroke is thick or thin); a frame's size across is ui.width «Ширина»" }
E{ id = "map.notes", en = "Map notes", uk = "Нотатки на карті", note = "painted areas with a text note" }
E{ id = "map.zone_levels", en = "Zone levels", uk = "Рівні зон", note = "the level range shown on each zone" }
E{ id = "map.arrow", en = "Arrow", uk = "Стрілка", note = "drawing tool: a pointing arrow. Not the ammo (that is gear.arrow)" }
E{ id = "map.pinpoint", en = "Pinpoint", uk = "Мітка", note = "Waypoint UI: how the waypoint shows once the player is close. The owner's choice, 2026-11-20 (not «Точна позначка»). Not map.pin («Позначка»)" }
E{ id = "map.navigator", en = "Navigator", uk = "Навігатор", note = "Waypoint UI: the arrow at the screen's edge while the target is off-screen. The owner's choice, 2026-11-20 (not «Покажчик»)" }
E{ id = "map.pathfinding", en = "Pathfinding", uk = "Прокладання маршруту", note = "Waypoint UI: building a route to the target. The owner's choice, 2026-11-20 (not «Пошук шляху»)" }
E{ id = "map.context_icon", en = "Context Icon", uk = "Значок цілі", note = "Waypoint UI: the icon above the target (diamond or circle). The owner's choice, 2026-11-20 (not «Контекстний значок»)" }
E{ id = "map.beam", en = "Beam", uk = "Промінь", note = "Waypoint UI: the light beam above the waypoint" }
E{ id = "map.waypoint_arrow", en = { "Crazy Arrow", "Waypoint Arrow" }, uk = "Стрілка", note = "TomTom's on-screen arrow that points to the waypoint. Not the drawing tool (map.arrow), not the ammo (gear.arrow)" }
E{ id = "map.coord_block", en = "Coordinate Block", uk = "Блок координат", note = "TomTom's small movable box that shows the player's x, y" }
E{ id = "map.paste_window", en = "Paste window", uk = "Вікно вставки", note = "TomTom's window where /way lines are pasted; never the English name in a Ukrainian line" }
E{ id = "quest.super_tracked", en = "Super-tracked quest", uk = "Пріоритетне завдання", note = "the one quest the game's own quest arrow follows" }
E{ id = "map.find_me", en = "Find me", uk = "Знайти мене", note = "button: move the map to the player" }
E{ id = "map.classic_map", en = "Classic", uk = "Класична", note = "welcome-page choice of map look: the classic full map (карта, feminine). Not a style name (ui.classic_look)" }
E{ id = "map.teleports", en = "Teleports", uk = "Телепорти", note = "Teleports as a history filter (Road to Sixty, 2026-11-27)." }
E{ id = "map.flight_paths", en = "Flight paths", uk = "Шляхи польоту", note = "plural of map.flight_path (Road to Sixty filter, 2026-11-27)" }
E{ id = "map.area", en = "Area", uk = "Місцевість", note = "A map filter or place kind: open ground, not a building or cave. OpenMap, 2026-12-01." }
E{ id = "map.cave", en = "Cave", uk = "Печера", note = "A map place kind: a cave. OpenMap, 2026-12-01." }
E{ id = "map.terrain", en = "Terrain", uk = "Рельєф", note = "Road to Sixty: the journey map's terrain button («Рельєф: увімк.»). Not a zone, 2026-12-01." }
E{ id = "map.trams", en = "Trams", uk = "Трамваї", note = "the Deeprun tram routes, next to map.boats and map.zeppelins. Leatrix Maps, 2026-12-01." }
E{ id = "map.route_to", en = "To", uk = "Куди:", note = "the destination of a route (where to), with its colon; the end of a range is rts.range_to «До». OpenMap, 2026-12-05." }
E{ id = "map.flight_points", en = "Flight points", uk = "Точки польотів", note = "flight masters' points on the map; UALL Forever's word. Not «пункти польоту». Leatrix Maps, 2026-12-01." }
E{ id = "map.travel_head", en = { "Boat to", "Zeppelin to", "Tram to", "Portal to" }, uk = "Корабель: / Дирижабль: / Трамвай: / Портал:", note = "a travel pin's head before a zone name in the nominative («Корабель: Оргріммар»), so no «до» with a genitive. Leatrix Maps, 2026-12-01." }
E{ id = "map.discovery_area", en = "Discovery area", uk = "Ділянка відкриття", note = "a spot that reveals part of the map when you step in; «досліджено» when done. Leatrix Maps, 2026-12-01." }
E{ id = "map.opacity", en = "Map Opacity", uk = "Непрозорість карти", note = "slider: how solid the map is. The map is always «карта», never «мапа». Leatrix Maps, 2026-12-01." }
E{ id = "map.maximised", en = { "Maximised", "Windowed" }, uk = "Розгорнута / У вікні", note = "the two sizes of the world map (карта, feminine). Leatrix Maps, 2026-12-01." }

-- Shortest Path Forever (SPF, own picks 2026-12-03)
E{ id = "spf.nearby_services", en = "Nearby services", uk = "Послуги поблизу", note = "SPF: the panel and filter that list services near you (bank, repair, trainers). Not npc.townsfolk («Міські служби», all town services). SPF, own pick 2026-12-03." }
E{ id = "spf.farming_tour", en = "Farming tour", uk = "Обхід збору", note = "SPF: a walk through the recorded gathering locations. Not «обхід точок збору». SPF, own pick 2026-12-03." }
E{ id = "spf.recorded_locations", en = "Recorded locations", uk = "Записані точки", note = "SPF: gathering spots saved by GatherMate2 that a farming tour visits. SPF, own pick 2026-12-03." }
E{ id = "spf.journey", en = "Journey", uk = "Подорож", note = "SPF: one planned trip to a destination (подорожі, подорожжю). Not a quest and not a route line (spf.walking_route). SPF, own pick 2026-12-03." }
E{ id = "spf.guide", en = "Guide", uk = "Посібник", note = "SPF: a travel or levelling guide addon (RestedXP, Guidelime, Dugi, Zygor). Same word as prof.guide, not gear.guide («Гід», a person). SPF, own pick 2026-12-03." }
E{ id = "spf.stop", en = "Stop", uk = "Зупинка", note = "SPF: one place on a multi-place journey («Зупинка 2 з 5»). The verb on a button is «Зупинити». SPF, own pick 2026-12-03." }
E{ id = "spf.leg", en = "Leg", uk = "Відрізок", note = "SPF: one piece of a journey (walk, flight, boat, portal); plural «відрізки». SPF, own pick 2026-12-03." }
E{ id = "spf.dock", en = "Dock", uk = "Причал", note = "SPF: where a boat or zeppelin leaves. Not ui.dock («Приєднати», a window put back as a tab). SPF, own pick 2026-12-03." }
E{ id = "spf.destination", en = "Destination", uk = "Призначення", note = "SPF: where a journey ends («місце призначення»). SPF, own pick 2026-12-03." }
E{ id = "spf.walking_route", en = "Walking route", uk = "Піший маршрут", note = "SPF: the line of the walked part drawn on the map («шлях пішки» in short messages). SPF, own pick 2026-12-03." }
E{ id = "spf.guidance", en = "Guidance", uk = "Навігація", note = "SPF: the settings group of arrow, compass and tracker. SPF, own pick 2026-12-03." }
E{ id = "spf.line_dotted", en = "Dotted", uk = "Пунктирна", note = "SPF: line style, feminine (a line). SPF, own pick 2026-12-03." }
E{ id = "spf.line_solid", en = "Solid", uk = "Суцільна", note = "SPF: line style, feminine (a line). Not the slider sense of map.opacity. SPF, own pick 2026-12-03." }
E{ id = "spf.nameplate", en = "Nameplate", uk = "Табличка імені", note = "SPF: one NPC's name bar (many: game.nameplates, «Таблички імен»). SPF, own pick 2026-12-03." }
E{ id = "spf.off_path_tolerance", en = "Off-path tolerance", uk = "Допуск відхилення", note = "SPF: how far you may step off the path before a new one is found. Not game.attunement («Допуск»). SPF, own pick 2026-12-03." }
E{ id = "spf.avoided_transport", en = "Avoided transport", uk = "Оминуті рейси", note = "SPF: lifts, boats and so on the planner skips; the action is «Оминати». SPF, own pick 2026-12-03." }
E{ id = "spf.time_saved", en = "Time saved", uk = "Виграш", note = "SPF: how much faster a choice makes the journey («швидше на ...»). SPF, own pick 2026-12-03." }
E{ id = "spf.cast_prompt", en = "Cast prompt", uk = "Підказка чарів", note = "SPF: the hint under the arrow to cast a spell (teleport, portal). SPF, own pick 2026-12-03." }
E{ id = "spf.lift", en = { "Lift", "Lifts" }, uk = "Підйомник", note = "SPF: a lift, generic (many: підйомники). SPF, own pick 2026-12-03." }
E{ id = "spf.trainers", en = "Trainers", uk = "Тренери", note = "SPF: a group of nearby services (class and other trainers); same «Тренер» as npc.class_trainer. SPF, own pick 2026-12-03." }
E{ id = "spf.colour_magenta", en = "Magenta", uk = "Пурпуровий", note = "SPF: a colour choice. SPF, own pick 2026-12-03." }
E{ id = "spf.colour_cyan", en = "Cyan", uk = "Блакитний", note = "SPF: a colour choice. SPF, own pick 2026-12-03." }
