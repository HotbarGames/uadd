-- UADD glossary, unit frame terms (frames, bars, cast bars), Better Blizz Frames, 2026-12-27. Part 2: frames2.lua.
-- One line per meaning. Rules: docs/GLOSSARY.md. Not here: names of single settings only this addon has. Terms the glossary already had are not repeated here
-- (Frame, Border, Pixel Border, Portrait, Health Bar, Cast Bar, Strata, Frame Level and the like).
local E = UADD.Glossary.Add

-- Frames
E{ id = "frames.unit_frame_edge", en = "Unit frame border", uk = "Край рамки", note = "Only a line about the edge OF a unit frame, so it is not «рамка рамки»; Border alone stays ui.border «Рамка». Better Blizz Frames, 2026-12-27." }
E{ id = "frames.player_frame", en = { "Player Frame", "PlayerFrame" }, uk = "Рамка гравця", note = "The player's unit frame. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.target_frame", en = { "Target Frame", "TargetFrame" }, uk = "Рамка цілі", note = "The target's unit frame. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.focus_frame", en = { "Focus Frame", "FocusFrame" }, uk = "Рамка фокуса", note = "The focus unit frame. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.pet_frame", en = { "Pet Frame", "PetFrame" }, uk = "Рамка вихованця", note = "The pet's unit frame. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.party_frames", en = { "Party Frames", "PartyFrame", "PartyFrames" }, uk = "Рамки групи", note = "Party member frames. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.raid_frames", en = { "Raid Frames", "RaidFrame", "RaidFrames" }, uk = "Рамки рейду", note = "Raid member frames. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.boss_frames", en = "Boss Frames", uk = "Рамки босів", note = "Boss unit frames. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.compact_frames", en = "Compact UnitFrames", uk = "Компактні рамки", note = "The game's raid-style frames. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.raid_style", en = "Raid-Style", uk = "У стилі рейду", note = "Party frames drawn like raid frames. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.frame_texture", en = "FrameTexture", uk = "Текстура рамки", note = "The art of a unit frame. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.classic_frames", en = "Classic Frames", uk = "Класичні рамки", note = "The old frame art, as a setting. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.no_portrait", en = "No Portrait", uk = "Без портрета", note = "A mode with portraits removed. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.mini_frame", en = "Mini-Frame", uk = "Міні-рамка", note = "A unit frame cut down to portrait and name. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.mirror", en = { "Mirror", "Flip" }, uk = "Віддзеркалити", note = "Action: flip a frame or portrait left to right. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.mirrored", en = "Mirrored", uk = "Віддзеркалений", note = "A flipped layout. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.symmetrical", en = "Symmetrical", uk = "Симетричний", note = "Player frame matching the target's. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.raise_layer", en = "Raise", uk = "Підняти", note = "Draw a frame above others (layer, strata). Better Blizz Frames, 2026-12-27." }
E{ id = "frames.lower_layer", en = "Lower", uk = "Опустити", note = "Draw a frame below others (layer, strata). Better Blizz Frames, 2026-12-27." }
E{ id = "frames.detach", en = "Detach", uk = "Відокремити", note = "Action: move a part off its frame. Better Blizz Frames, 2026-12-27." }

-- Bars, portrait, level
E{ id = "frames.target_of_target", en = { "Target of Target", "ToT" }, uk = "Ціль цілі", note = "The target's target; same words for the short form. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.target_of_focus", en = { "Target of Focus", "FocusToT" }, uk = "Ціль фокуса", note = "The focus's target. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.mana_bar", en = { "Mana Bar", "Manabar" }, uk = "Смуга мани", note = "Mana bar of a unit frame. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.alt_mana_bar", en = "Alt Manabar", uk = "Додаткова смуга мани", note = "A druid's extra mana bar and similar. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.alt_power_bar", en = "AlternativePowerBar", uk = "Додаткова смуга ресурсу", note = "A second resource bar. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.name_background", en = { "Name Background", "Name Bg" }, uk = "Фон імені", note = "Colour strip behind a unit's name. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.smooth_bars", en = "Smooth Bars", uk = "Плавні смуги", note = "Animated bar changes. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.status_text", en = "Status Text", uk = "Текст стану", note = "Numbers on unit bars; UALL Forever's word. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.numeric_value", en = "Numeric Value", uk = "Числове значення", note = "A status text mode; UALL Forever's word. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.health_loss_fx", en = "Health Loss FX", uk = "Анімація втрати здоров'я", note = "Red flash on lost health. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.full_mana_fx", en = "Full Mana FX", uk = "Анімація повної мани", note = "Flashing on a full mana bar. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.mana_feedback", en = "Mana Feedback", uk = "Анімація витрати мани", note = "Preview of a spell's mana cost. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.heal_prediction", en = "Heal Prediction", uk = "Прогноз зцілення", note = "Incoming heals drawn on the bar. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.temp_max_hp_loss", en = "Temp Max HP Loss", uk = "Тимчасова втрата макс. здоров'я", note = "Maximum health cut for a time. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.hit_indicator", en = "Hit Indicator", uk = "Цифри влучань", note = "Damage and heal numbers on the portrait. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.level_ring", en = { "Level Ring", "Level Circle" }, uk = "Кільце рівня", note = "The circle around the level number. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.difficulty_colors", en = "Difficulty Colors", uk = "Кольори складності", note = "Level number coloured by difficulty. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.elite_dragon", en = "Elite Dragon", uk = "Елітний дракон", note = "Golden dragon around a portrait. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.elite_texture", en = "Elite Texture", uk = "Текстура еліти", note = "The art of the elite dragon. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.class_portraits", en = "Class Portraits", uk = "Портрети класів", note = "Class icon in place of the face. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.spec_icons", en = "Spec Icons", uk = "Значки спеціалізацій", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.spec_name", en = "Spec Name", uk = "Назва спеціалізації", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.rest_glow", en = "Rest Glow", uk = "Сяйво відпочинку", note = "Glow of the player frame while resting. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.combat_glow", en = "Combat Glow", uk = "Бойове сяйво", note = "Red glow of a frame in combat. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.combat_indicator", en = "Combat Indicator", uk = "Індикатор бою", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.corner_icon", en = "Corner Icon", uk = "Кутовий значок", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.group_indicator", en = "Group Indicator", uk = "Індикатор групи", note = "Which group of the raid the player is in, on the player frame. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.multigroup_icon", en = "MultiGroup Icon", uk = "Значок кількох груп", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.range_icon", en = "Range Icon", uk = "Значок дальності", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.leader_icon", en = "Leader Icon", uk = "Значок лідера", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.guide_icon", en = "Guide Icon", uk = "Значок провідника", note = "Dungeon finder guide mark. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.role_icon", en = "Role Icon", uk = "Значок ролі", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.ready_check", en = "Ready Check", uk = "Перевірка готовності", note = "UALL Forever's word. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.phase", en = "Phase", uk = "Фаза", note = "A unit in another phase of the world. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.pvp_icon", en = "PvP Icon", uk = "Значок ПвП", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.prestige_badge", en = "Prestige Badge", uk = "Значок престижу", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.realm_indicator", en = "Realm Indicator", uk = "Позначка реалму", note = "The (*) mark after a name from another realm. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.quest_indicator", en = "Quest Indicator", uk = "Індикатор завдання", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.over_absorb", en = "Over-absorb", uk = "Надлишкове поглинання", note = "Absorb over full health. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.creature_type", en = "Creature type", uk = "Тип істоти", note = "Beast, demon, undead and so on. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.aggro_highlight", en = "Aggro Highlight", uk = "Підсвітка агро", note = "Better Blizz Frames, 2026-12-27." }

-- Cast bars, interrupts
E{ id = "frames.classic_cast_bar", en = "Classic Castbar", uk = "Класична смуга вимови", note = "The old cast bar art. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.cast_edge", en = "Castbar Edge", uk = "Краї смуги вимови", note = "Start and end of the cast on the bar. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.interrupt_cd", en = "Interrupt CD", uk = "Перез. переривання", note = "Cooldown of the player's interrupt. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.interrupt_ready", en = "Interrupt ready", uk = "Переривання готове", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.quick_hide", en = "Quick Hide", uk = "Швидко ховати", note = "Hide the cast bar at once, with no fade. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.cast_shake", en = "Castbar Shake", uk = "Трясіння смуги вимови", note = "Shake is ui.shake. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.cast_sparkles", en = "Cast Finish Sparkles", uk = "Іскри після вимови", note = "Better Blizz Frames, 2026-12-27." }
E{ id = "frames.empowered_casts", en = "Empowered casts", uk = "Посилені вимови", note = "Evoker's charged casts. Better Blizz Frames, 2026-12-27." }
E{ id = "frames.crafting_casts", en = { "Tradeskill casts", "Crafting casts" }, uk = "Виготовлення предметів", note = "Better Blizz Frames, 2026-12-27." }
