-- UADD glossary, fitness terms, shared by every fitness module (Flight Path Fitness first), 2026-12-15.
-- One line per meaning. Rules: docs/GLOSSARY.md. Terms the glossary already had are not repeated here.
local E = UADD.Glossary.Add
local N = "Flight Path Fitness, 2026-12-15."
local T = "Flight Path Fitness, shared fitness table, 2026-12-15."

-- Shared fitness table words (ids agreed by four sessions)
E{ id = "fit.workout", en = "Workout", uk = "Тренування", note = "A session of exercises; also a tab. " .. T }
E{ id = "fit.exercise", en = { "Exercise", "Exercises" }, uk = "Вправа", note = "One kind of movement (plural: Вправи). " .. T }
E{ id = "fit.pushups", en = { "Push-ups", "Pushups", "Push-Ups" }, uk = "Віджимання", note = "Exercise name. " .. T }
E{ id = "fit.squats", en = "Squats", uk = "Присідання", note = "Exercise name. " .. T }
E{ id = "fit.situps", en = "Sit-ups", uk = "Підйоми тулуба", note = "Exercise name. " .. T }
E{ id = "fit.crunches", en = "Crunches", uk = "Скручування", note = "Exercise name. " .. T }
E{ id = "fit.plank", en = "Plank", uk = "Планка", note = "Exercise name. " .. T }
E{ id = "fit.side_plank", en = "Side Plank", uk = "Бічна планка", note = "Exercise name. " .. T }
E{ id = "fit.jumping_jacks", en = "Jumping Jacks", uk = "Стрибки-зірочки", note = "Exercise name. " .. T }
E{ id = "fit.lunges", en = { "Lunges", "Lunge" }, uk = "Випади", note = "Singular: Випад. " .. T }
E{ id = "fit.calf_raises", en = "Calf Raises", uk = "Підйоми на носки", note = "Exercise name. " .. T }
E{ id = "fit.burpees", en = "Burpees", uk = "Берпі", note = "Exercise name; indeclinable. FitCraft. " .. T }
E{ id = "fit.mountain_climbers", en = "Mountain Climbers", uk = "Біг у планці", note = "The floor exercise. Counted: «%d {крок|кроки|кроків} бігу в планці», or «Біг у планці: %d» when it does not fit; in lists «біг у планці». Owner, 2026-12-16: «скелелаз» and «альпініст» both unknown; descriptive name. FitCraft. " .. T }
E{ id = "fit.wall_sit", en = "Wall Sit", uk = "Стільчик біля стіни", note = "Exercise name. FitCraft. " .. T }
E{ id = "fit.water_break", en = "Water Break", uk = "Перерва на воду", note = "A short pause to drink. FitCraft. " .. T }
E{ id = "fit.eye_break", en = "Eye Break", uk = "Перерва для очей", note = "A short pause to rest the eyes. FitCraft. " .. T }
E{ id = "fit.water_eye_break", en = "Water & Eye Break", uk = "Перерва: вода й очі", note = "FitCraft's one trigger for both pauses; keeps 'break' and fits its 110 px label (2026-12-16; was «Вода й очі», which lost 'break'). " .. T }
E{ id = "fit.stretch", en = "Stretch", uk = "Розтяжка", note = "Not meter.stretch (a bar setting). " .. T }
E{ id = "fit.reps", en = { "Reps", "Repetitions" }, uk = "Повторення", note = "Count of moves in a set. " .. T }
E{ id = "fit.per_side", en = { "per side", "each side" }, uk = "на кожен бік", note = "Reps per side: Повторень на кожен бік. " .. T }
E{ id = "fit.sec", en = "Seconds", uk = "Секунди", note = "Unit word in a list; after a number the short form is «с». " .. T }

-- Flight length (general words such as Beginner, Short or Hard stay out: other modules use them in other senses)
E{ id = "fit.short_flight", en = "Short flight", uk = "Короткий політ", note = "Uses map.flight. " .. N }
E{ id = "fit.medium_flight", en = "Medium flight", uk = "Середній політ", note = "Uses map.flight. " .. N }
E{ id = "fit.long_flight", en = "Long flight", uk = "Довгий політ", note = "Uses map.flight. " .. N }
E{ id = "fit.extra_long_flight", en = "Extra-long flight", uk = "Дуже довгий політ", note = "Uses map.flight. " .. N }
E{ id = "fit.routes_recorded", en = "Routes recorded", uk = "Записані маршрути", note = "Stat; uses map.route. " .. N }
E{ id = "fit.estimated_active_time", en = "Estimated active time", uk = "Орієнтовний активний час", note = "Stat. " .. N }

-- Lists, gear, categories
E{ id = "fit.custom_exercises", en = "Custom exercises", uk = "Власні вправи", note = "Exercises the player made. " .. N }
E{ id = "fit.exercise_library", en = "Exercise Library", uk = "Бібліотека вправ", note = "List of all exercises. " .. N }
E{ id = "fit.bodyweight_only", en = "Bodyweight only", uk = "Лише вага тіла", note = "The no-gear option. " .. N }
E{ id = "fit.dumbbells", en = { "Dumbbells", "Dumbbell" }, uk = "Гантелі", note = "Singular: Гантель. " .. N }
E{ id = "fit.band", en = "Resistance band", uk = "Еспандер", note = "Gear (lead settled); short Band is a FPF sense (word_allow), not ui.band. " .. N }
E{ id = "fit.upper_body", en = "Upper body", uk = "Верх тіла", note = "Category. " .. N }
E{ id = "fit.lower_body", en = "Lower body", uk = "Низ тіла", note = "Category. " .. N }
E{ id = "fit.cardio", en = "Cardio", uk = "Кардіо", note = "Category. " .. N }
E{ id = "fit.each_direction", en = "each direction", uk = "в кожен бік", note = "Circles or steps; not на кожен бік (a side of the body). " .. N }
E{ id = "fit.warm_up", en = "Warm-up", uk = "Розминка", note = "Fitness word. " .. N }
E{ id = "fit.cool_down", en = "Cool-down", uk = "Заминка", note = "Fitness word. " .. N }

-- Body parts
E{ id = "fit.trunk", en = "Trunk", uk = "Корпус", note = "Body part. " .. N }
E{ id = "fit.rib_cage", en = "Rib cage", uk = "Грудна клітка", note = "Fitness word. " .. N }
E{ id = "fit.pelvis", en = "Pelvis", uk = "Таз", note = "Where the text means the pelvis. " .. N }
E{ id = "fit.hip", en = "Hip", uk = "Стегно", note = "The thigh and hip joint; the pelvis is fit.pelvis. " .. N }
E{ id = "fit.spine", en = "Spine", uk = "Хребет", note = "Fitness word. " .. N }
E{ id = "fit.shoulder_blade", en = "Shoulder blade", uk = "Лопатка", note = "Fitness word. " .. N }
E{ id = "fit.forearm", en = "Forearm", uk = "Передпліччя", note = "Fitness word. " .. N }
E{ id = "fit.ankle", en = "Ankle", uk = "Щиколотка", note = "Forms: щиколотка, у щиколотці, на щиколотки. Plain word, 2026-12-16: owner asked for words an ordinary Ukrainian knows. " .. N }
E{ id = "fit.heel", en = "Heel", uk = "П'ята", note = "Fitness word. " .. N }
E{ id = "fit.toe", en = "Toe", uk = "Носок", note = "Fitness word. " .. N }
E{ id = "fit.glute", en = "Glute", uk = "Сідничні м'язи", note = "Muscle. " .. N }
E{ id = "fit.calf", en = "Calf", uk = "Литка", note = "Muscle (литкові м'язи). " .. N }
E{ id = "fit.hamstring", en = "Hamstring", uk = "Задня поверхня стегна", note = "Muscle. " .. N }
E{ id = "fit.hip_flexor", en = "Hip-Flexor", uk = "Згинач стегна", note = "Muscle. " .. N }
E{ id = "fit.quadriceps", en = "Quadriceps", uk = "Квадрицепс", note = "Muscle; all forms (квадрицепса, квадрицепсів). Plain word, 2026-12-16: owner asked for words an ordinary Ukrainian knows. " .. N }
E{ id = "fit.triceps", en = "Triceps", uk = "Трицепс", note = "Muscle. " .. N }
E{ id = "fit.biceps", en = "Biceps", uk = "Біцепс", note = "Muscle. " .. N }

-- Exercise words
E{ id = "fit.reverse_lunges", en = "Reverse Lunges", uk = "Випади назад", note = "Fitness word. " .. N }
E{ id = "fit.forward_lunges", en = "Forward Lunges", uk = "Випади вперед", note = "Fitness word. " .. N }
E{ id = "fit.side_lunges", en = "Side Lunges", uk = "Бічні випади", note = "Fitness word. " .. N }
E{ id = "fit.glute_bridge", en = "Glute Bridge", uk = "Сідничний місток", note = "Not the Russian-like ягодичний. " .. N }
E{ id = "fit.heel_raises", en = "Heel Raises", uk = "Підйоми на носки", note = "Also «…сидячи», «…з утриманням рівноваги». Plain word, 2026-12-16: owner asked for words an ordinary Ukrainian knows (the move rises onto the toes). " .. N }
E{ id = "fit.toe_raises", en = "Toe Raises", uk = "Підйоми носків догори", note = "Shin exercise. " .. N }
E{ id = "fit.knee_raises", en = "Knee Raises", uk = "Підйоми колін", note = "Fitness word. " .. N }
E{ id = "fit.leg_raises", en = "Leg Raises", uk = "Підйоми ніг", note = "Fitness word. " .. N }
E{ id = "fit.arm_raises", en = "Arm Raises", uk = "Підйоми рук", note = "Fitness word. " .. N }
E{ id = "fit.front_raise", en = "Front Raise", uk = "Підйом перед собою", note = "Fitness word. " .. N }
E{ id = "fit.lateral_raise", en = "Lateral Raise", uk = "Підйом убік", note = "Fitness word. " .. N }
E{ id = "fit.march_in_place", en = "March in Place", uk = "Марш на місці", note = "Fitness word. " .. N }
E{ id = "fit.high_knee_march", en = "High-Knee March", uk = "Марш з високим підняттям колін", note = "Fitness word. " .. N }
E{ id = "fit.arm_circles", en = "Arm Circles", uk = "Обертання руками", note = "Fitness word. " .. N }
E{ id = "fit.ankle_circles", en = "Ankle Circles", uk = "Обертання стопами", note = "Fitness word. " .. N }
E{ id = "fit.hip_circles", en = "Hip Circles", uk = "Обертання тазом", note = "The pelvis moves, so таз. " .. N }
E{ id = "fit.wrist_circles", en = "Wrist Circles", uk = "Обертання зап'ястями", note = "Fitness word. " .. N }
E{ id = "fit.shoulder_rolls", en = "Shoulder Rolls", uk = "Обертання плечима", note = "Fitness word. " .. N }
E{ id = "fit.trunk_rotations", en = "Trunk Rotations", uk = "Повороти корпусу", note = "Fitness word. " .. N }
E{ id = "fit.thoracic_rotation", en = "Thoracic Rotation", uk = "Повороти верхньої частини спини", note = "Plain word, 2026-12-16: owner asked for words an ordinary Ukrainian knows. " .. N }
E{ id = "fit.shoulder_blade_squeezes", en = "Shoulder-Blade Squeezes", uk = "Зведення лопаток", note = "Fitness word. " .. N }
E{ id = "fit.wall_pushups", en = "Wall Push-Ups", uk = "Віджимання від стіни", note = "Fitness word. " .. N }
E{ id = "fit.knee_pushups", en = "Knee Push-Ups", uk = "Віджимання з колін", note = "Fitness word. " .. N }
E{ id = "fit.incline_pushups", en = "Incline Push-Ups", uk = "Віджимання від опори", note = "Fitness word. " .. N }
E{ id = "fit.half_squats", en = "Half Squats", uk = "Напівприсідання", note = "Fitness word. " .. N }
E{ id = "fit.goblet_squat", en = "Goblet Squat", uk = "Присідання з гантеллю біля грудей", note = "No transliteration «Гоблет-». Plain word, 2026-12-16: owner asked for words an ordinary Ukrainian knows. " .. N }
E{ id = "fit.forearm_plank", en = "Forearm Plank", uk = "Планка на передпліччях", note = "Fitness word. " .. N }
E{ id = "fit.knee_plank", en = "Knee Plank", uk = "Планка на колінах", note = "Fitness word. " .. N }
E{ id = "fit.reverse_crunches", en = "Reverse Crunches", uk = "Зворотні скручування", note = "Fitness word. " .. N }
E{ id = "fit.sit_to_stand", en = "Sit-to-Stand", uk = "Підйом зі стільця", note = "Fitness word. " .. N }
E{ id = "fit.step_ups", en = "Step-Ups", uk = "Підйоми на сходинку", note = "Fitness word. " .. N }
E{ id = "fit.step_jacks", en = "Step Jacks", uk = "Зірочка кроком", note = "No jump: step out and back; one word family with «Стрибки-зірочки». Plain word, 2026-12-16: owner asked for words an ordinary Ukrainian knows. " .. N }
E{ id = "fit.shadow_boxing", en = "Shadow Boxing", uk = "Бій з тінню", note = "Fitness word. " .. N }
E{ id = "fit.alternating_punches", en = "Alternating Punches", uk = "Почергові удари", note = "Fitness word. " .. N }
E{ id = "fit.dead_bug", en = "Dead Bug", uk = "Мертвий жук", note = "The name gyms use. " .. N }
E{ id = "fit.bird_dog", en = "Bird Dog", uk = "Птах-собака", note = "The name gyms use. " .. N }
E{ id = "fit.cat_cow", en = "Cat-Cow", uk = "Кішка-корова", note = "Fitness word. " .. N }
E{ id = "fit.childs_pose", en = "Child's Pose", uk = "Поза дитини", note = "Fitness word. " .. N }
E{ id = "fit.hip_hinge", en = "Hip Hinge", uk = "Нахил з відведенням таза назад", note = "Instruction: «нахиліться, відводячи таз назад». Plain word, 2026-12-16: owner asked for words an ordinary Ukrainian knows. " .. N }
E{ id = "fit.hip_extension", en = "Hip Extension", uk = "Розгинання стегна", note = "Fitness word. " .. N }
E{ id = "fit.hamstring_curls", en = "Hamstring Curls", uk = "Згинання ніг", note = "Fitness word. " .. N }
E{ id = "fit.biceps_curls", en = "Biceps Curls", uk = "Згинання рук на біцепс", note = "Fitness word. " .. N }
E{ id = "fit.hammer_curls", en = "Hammer Curls", uk = "Згинання рук молотковим хватом", note = "Plain word, 2026-12-16: owner asked for words an ordinary Ukrainian knows. " .. N }
E{ id = "fit.triceps_kickbacks", en = "Triceps Kickbacks", uk = "Розгинання рук назад", note = "Fitness word. " .. N }
E{ id = "fit.triceps_extension", en = "Triceps Extension", uk = "Розгинання рук на трицепс", note = "Fitness word. " .. N }
E{ id = "fit.overhead_press", en = "Overhead Press", uk = "Жим над головою", note = "Fitness word. " .. N }
E{ id = "fit.shoulder_press", en = "Shoulder Press", uk = "Жим на плечі", note = "Fitness word. " .. N }
E{ id = "fit.chest_press", en = "Chest Press", uk = "Жим для грудей", note = "Fitness word. " .. N }
E{ id = "fit.floor_press", en = "Floor Press", uk = "Жим з підлоги", note = "Fitness word. " .. N }
E{ id = "fit.reverse_fly", en = "Reverse Fly", uk = "Розведення в нахилі", note = "Fitness word. " .. N }
E{ id = "fit.bent_over_row", en = "Bent-Over Row", uk = "Тяга в нахилі", note = "Fitness word. " .. N }
E{ id = "fit.towel_row", en = "Towel Row", uk = "Тяга рушника", note = "Fitness word. " .. N }
E{ id = "fit.romanian_deadlift", en = "Romanian Deadlift", uk = "Румунська тяга", note = "Fitness word. " .. N }
E{ id = "fit.suitcase_hold", en = "Suitcase Hold", uk = "Утримання «валіза»", note = "Fitness word. " .. N }
E{ id = "fit.farmer_carry", en = "Farmer Carry", uk = "Прогулянка фермера", note = "Fitness word. " .. N }
E{ id = "fit.pallof_press", en = "Pallof Press", uk = "Утримання еспандера від повороту", note = "Plain word, 2026-12-16: owner asked for words an ordinary Ukrainian knows. " .. N }
E{ id = "fit.pull_aparts", en = "Pull-Aparts", uk = "Розведення еспандера", note = "Fitness word. " .. N }
E{ id = "fit.wall_angels", en = "Wall Angels", uk = "Ангели біля стіни", note = "Fitness word. " .. N }
E{ id = "fit.thread_the_needle", en = "Thread the Needle", uk = "Нитка в голку", note = "Short plain name, as the Ukrainian idiom. " .. N }
E{ id = "fit.open_book", en = "Open Book", uk = "Розкрита книга", note = "Fitness word. " .. N }
E{ id = "fit.chin_tucks", en = "Chin Tucks", uk = "Втягування підборіддя", note = "Fitness word. " .. N }
E{ id = "fit.ankle_pumps", en = "Ankle Pumps", uk = "Згинання стоп", note = "Fitness word. " .. N }
E{ id = "fit.finger_opens_fists", en = "Finger Opens and Fists", uk = "Долоня й кулак", note = "Plain word, 2026-12-16: owner asked for words an ordinary Ukrainian knows. " .. N }
E{ id = "fit.heel_taps", en = "Heel Taps", uk = "Дотики до п'ят", note = "Fitness word. " .. N }
E{ id = "fit.heel_dig_steps", en = "Heel Dig Steps", uk = "Кроки з виставленням п'яти", note = "Fitness word. " .. N }
E{ id = "fit.toe_tap", en = "Toe Tap", uk = "Дотик носком", note = "Fitness word. " .. N }
E{ id = "fit.step_touches", en = "Step-Touches", uk = "Приставні кроки", note = "Fitness word. " .. N }
E{ id = "fit.side_shuffles", en = "Side Shuffles", uk = "Бічні човникові кроки", note = "Fitness word. " .. N }
E{ id = "fit.fast_feet", en = "Fast Feet", uk = "Швидкі кроки", note = "Fitness word. " .. N }
E{ id = "fit.single_leg_stand", en = "Single-Leg Stand", uk = "Стійка на одній нозі", note = "Fitness word. " .. N }
E{ id = "fit.single_leg_balance", en = "Single-Leg Balance", uk = "Баланс на одній нозі", note = "Fitness word. " .. N }
E{ id = "fit.tandem_stance", en = "Tandem Stance", uk = "Стійка п'ята до носка", note = "Plain word, 2026-12-16: owner asked for words an ordinary Ukrainian knows. " .. N }
E{ id = "fit.heel_to_toe_walk", en = "Heel-to-Toe Walk", uk = "Ходьба з п'яти на носок", note = "Fitness word. " .. N }
E{ id = "fit.weight_shifts", en = "Weight Shifts", uk = "Перенесення ваги", note = "Fitness word. " .. N }
E{ id = "fit.clock_reach", en = "Clock Reach", uk = "Годинник", note = "Short plain name. " .. N }
E{ id = "fit.chest_opener", en = "Chest Opener", uk = "Розкриття грудей", note = "Fitness word. " .. N }
E{ id = "fit.doorway_stretch", en = "Doorway Stretch", uk = "Розтяжка в дверях", note = "Fitness word. " .. N }
E{ id = "fit.neck_side_tilt", en = "Neck Side Tilt", uk = "Нахили голови вбік", note = "Fitness word. " .. N }
E{ id = "fit.side_bend", en = "Side Bend", uk = "Нахили в боки", note = "Fitness word. " .. N }
E{ id = "fit.cross_body", en = "Cross-Body", uk = "Навхрест", note = "Prefix word of a stretch. " .. N }
E{ id = "fit.figure_four", en = "Figure-Four", uk = "Фігура «четвірка»", note = "Stretch. " .. N }
E{ id = "fit.quadruped_rock_back", en = "Quadruped Rock Back", uk = "Відкат у позі на чотирьох", note = "Fitness word. " .. N }
E{ id = "fit.hollow_hold", en = "Hollow Hold", uk = "Утримання «човник»", note = "Fitness word. " .. N }

-- Hints
E{ id = "fit.non_slip", en = "Non-slip", uk = "Неслизький", note = "Fitness word. " .. N }
E{ id = "fit.range_of_motion", en = "Range of motion", uk = "Амплітуда", note = "Fitness word. " .. N }
E{ id = "fit.low_impact", en = "Low-impact", uk = "Без ударного навантаження", note = "Fitness word. " .. N }
