"""Plain words in the fitness modules (owner, 2026-12-16: words an ordinary Ukrainian knows; lesson 100).

test_banned_words.py adds PLAIN to BANNED and PLAIN_IN to BANNED_IN for each folder in FITNESS: words that mean
something else elsewhere (a person, a cup) are banned only in the fitness folders.
"""
_PLAIN = "plain word, 2026-12-16: owner asked for words an ordinary Ukrainian knows"
PLAIN = {
    r"гомілковостоп": ("щиколотка (fit.ankle)", _PLAIN),
    r"квадріцепс": ("квадрицепс (fit.quadriceps)", "spelling, " + _PLAIN),
    r"тазостегн": ("нахил з відведенням таза назад (fit.hip_hinge)", _PLAIN),
    r"паллоф": ("утримання еспандера від повороту (fit.pallof_press)", _PLAIN),
    r"гоблет": ("присідання з гантеллю (fit.goblet_squat)", _PLAIN),
    r"степ-джек": ("зірочка кроком (fit.step_jacks)", _PLAIN),
    r"спліт-присід": ("болгарські випади (fit.bulgarian_split_squat)", _PLAIN),
    r"захльост": ("біг із закиданням гомілок (fit.butt_kick)", _PLAIN),
    r"\bспрол": ("берпі без віджимання (fit.sprawl)", _PLAIN),
    r"тюлень-джек": ("стрибки-зірочки з оплеском (fit.seal_jack)", _PLAIN),
    r"жим диявол": ("берпі з гантелями над головою (fit.devil_press)", _PLAIN),
    r"тяга ренегат": ("тяга гантелей у планці (fit.renegade_row)", _PLAIN),
    r"планка-джек": ("стрибки ногами в планці (fit.plank_jack)", _PLAIN),
    r"гуд морнінг": ("нахили з еспандером (WoW Fitness)", _PLAIN),
    r"тяга тазом": ("сідничний місток з опорою спиною (fit.hip_thrust)", _PLAIN),
    r"горизонтальна тяга лежачи": ("австралійські підтягування (fit.inverted_row)", _PLAIN),
    r"жим паллоф": ("утримання еспандера від повороту (fit.pallof_press)", _PLAIN),
    r"ротація грудн": ("повороти верхньої частини спини (fit.thoracic_rotation)", _PLAIN),
    r"молоткові згинання": ("згинання рук молотковим хватом (fit.hammer_curls)", _PLAIN),
    r"розтяжка кобра": ("поза кобри (fit.cobra_stretch)", _PLAIN),
    r"сніжні ангел": ("зворотний сніговий ангел (fit.reverse_snow_angel)", _PLAIN),
    r"віджимання кутом": ("віджимання гіркою (fit.pike_pushup)", _PLAIN),
    r"ходьба ведмедя": ("ведмежа хода (fit.bear_crawl)", _PLAIN),
    r"пулловер": ("пуловер (fit.dumbbell_pullover)", "spelling, " + _PLAIN),
    r"розкривання пальців": ("долоня й кулак (fit.finger_opens_fists)", _PLAIN),
    r"підйом\w* на п.ятк": ("підйоми на носки (fit.heel_raises)", "wrong movement, " + _PLAIN),
    r"(?<!на )(?<!\w)носки з (?:гантел|еспандер|гумк)": ("підйоми на носки / на носки з … (WoW Fitness)", _PLAIN),
    r"згинання з (?:гантел|еспандер|рушник|гумк)": ("згинання рук з … (WoW Fitness)", _PLAIN),
    r"трицепс вниз": ("руки вниз з … (WoW Fitness)", _PLAIN),
    r"обіприться": ("обіпріться", "spelling"),
    r"віджмітеся": ("віджміться", "spelling"),
    r"\bстрибок-зірка\b": ("стрибок-зірочка (fit.star_jump)", _PLAIN),
}
PLAIN_IN = {
    r"скелелаз": ("біг у планці (fit.mountain_climbers)", "owner, 2026-12-16: «скелелаз» is unknown; a person elsewhere"),
    r"альпініст": ("біг у планці (fit.mountain_climbers)", "owner, 2026-12-16: «альпініст» is unknown; a person elsewhere"),
    r"кубков": ("присідання з гантеллю (fit.goblet_squat)", _PLAIN + "; a cup elsewhere"),
    r"тандемн": ("стійка п'ята до носка (fit.tandem_stance)", _PLAIN + "; a tandem elsewhere"),
    r"\bлягніть": ("ляжте", "grammar"),
    r"мобільність": ("рухливість", _PLAIN + "; mobility elsewhere"),
}
FITNESS = ("UADD_FlightPathFitness", "UADD_WoWFitness", "UADD_FitCraft", "UADD_WoWForeverFitness")
# Wuber only (BANNED_IN["UADD_Wuber"]): words a translator writes by mistake for its ride terms (2026-12-24).
_RU = "Russian or a calque, 2026-12-24"
WUBER_IN = {
    r"\bзаказ": ("замовлення, замовити (glossary ride.booking)", _RU),
    r"скидк": ("знижка", _RU),
    r"\bчаєв": ("чайові (glossary prof.tip)", _RU),
    r"\bпризов|\bпризив": ("виклик, викликати (glossary ui.summon)", _RU),
    r"доставщик": ("маг на доставці, кур'єр (terms.txt)", _RU),
    r"безплатн": ("безкоштовно (glossary ride.no_charge)", "one word everywhere, 2026-12-24"),
    r"\bпіонер": ("першопроходець (glossary ride.pioneer)", "sounds Soviet, 2026-12-24"),
}
