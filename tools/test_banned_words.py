"""Fails when a string we ship uses a word we decided against.

BANNED maps a regex (case is ignored) to (the word to use instead, why): it is banned everywhere.
BANNED_IN does the same for one module folder only (UADD_LayerSwap): for a word that is right elsewhere
but wrong in that module («шар» is a map layer, but LayerSwap's server layer is «лейер»). It reads every
string literal in the .lua files each addon's TOC loads (every .toc in the repo, so a new addon is checked
as soon as it has one), each TOC's Title and Notes lines, and the Dungeon Journal texts in
tools/dj_prose/uk_*.lua; a BANNED_IN rule reads only the files and TOC inside its folder. Comments, docs/
and test files are not read. When we (or the owner) decide on a word, add the rejected one to BANNED or
BANNED_IN and put the right word in the glossary (UADD/glossary/*.lua, docs/GLOSSARY.md), in the same
commit. See docs/LESSONS.md, lessons 4 and 8.

python3 -m unittest discover -s tools -p 'test_*.py'
python3 tools/test_banned_words.py          (lists every hit: file:line: text -> use ...)
"""
import glob
import os
import re
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import luatok  # noqa: E402
from test_font_chars import TOC_SHOWN  # noqa: E402
from test_ukrainian_letters import shipped_lua, tocs  # noqa: E402

# regex: (use instead, reason) - banned in every shipped string
BANNED = {
    r"інстанс": ("підземелля (у підземеллі, у підземеллях, поза підземеллям, портал підземелля)",
                 "«інстанс» is slang"),
    r"\bПКМ\b|\bЛКМ\b": ("правий клік / клік (glossary ui.right_click)",
                         "mouse shorthand is slang; the glossary word is «Правий клік» (lead, 2026-11-19, What's Training?)"),
    # Profession words: UALL Forever's word wins (owner 2026-11-20; docs/LESSONS2.md lesson 17).
    r"здиранн[яюі]\w* шкур": ("Білування (prof.skinning)", "not UALL Forever's word for Skinning"),
    r"шкірництв": ("шкіряна справа (prof.leatherworking)", "not UALL Forever's word for Leatherworking"),
    r"гірництв": ("гірнича справа (prof.mining)", "not UALL Forever's word for Mining"),
    r"\bзнав(?:ець|ц)": ("Експерт (prof.rank_expert)", "not UALL Forever's word for the Expert rank"),
    r"каліграф": ("накреслення (prof.inscription)", "not UALL Forever's word for Inscription"),
    r"ювелірн\w* справ": ("ювелірство (prof.jewelcrafting)", "not UALL Forever's word for Jewelcrafting"),
    r"навич\w* зброї": ("володіння зброєю (weapon.skill)", "not UALL Forever's word for Weapon Skills"),
    r"учител\w* рибальств": ("Учитель Риболовлі (npc.trainer_fishing)", "UALL Forever's Fishing Trainer changed (2026-12-01)"),
    # Reputation standings: ClassicUA's words win (2026-11-29, glossary rep.*). «Шанований» stays allowed:
    # it is ClassicUA's Revered (it was our Honored before), so check its meaning by hand.
    r"\bповажан(?:ий|а)\b": ("Шанований / Шанована (rep.revered)", "UALL Forever's Revered; ClassicUA's word wins"),
    r"\bзвеличен(?:ий|а)\b": ("Возвеличений / Возвеличена (rep.exalted)", "UALL Forever's Exalted; ClassicUA's word wins"),
    r"\bнеприязн(?:ий|а)\b": ("Недружній / Недружня (rep.unfriendly)", "UALL Forever's Unfriendly; ClassicUA's word wins"),
    r"\bзненавиджен(?:ий|а)\b": ("Ненависний / Ненависна (rep.hated)", "UALL Forever's Hated; ClassicUA's word wins"),
    # UALL Forever's word, picked for Leatrix Plus (2026-12-01, glossary ui.dressing_room).
    r"примірочн": ("гардеробна (ui.dressing_room)", "UALL Forever's Dressing Room"),
    # Mount: the owner's word in every module (2026-11-20; widened from LiteMount 2026-12-01, RareScanner).
    r"їздов\w* (?:тварин|звір|створін)": ("маунт (маунта, маунти, маунтів; glossary game.mount)",
                                         "the owner's word for a mount, 2026-11-20"),
    r"\bпункт\w* польот": ("точки польотів (map.flight_points)", "UALL Forever's word for flight points"),
    # Not a Ukrainian verb form (Leatrix Plus, 2026-12-02): «приймати» gives «прийматиметься».
    r"приймавати": ("прийматиметься / прийматимуться", "no such verb as «приймавати»"),
    # Glued words (lesson 62): a lost space after «незібрані» ("незібранііграшки").
    r"незібран(?:і(?!й)|их)[а-яіїєґ]": ("a space after «незібрані» / «незібраних»", "two words glued, a lost space"),
    # The owner's words (2026-12-05, docs/LESSONS.md lesson 8). No stem edge: a glued word is caught too (lesson 62).
    r"наб[оі]р\w* екіпірування": ("набір спорядження (glossary gear.equipment_set)", "one thing, two names, 2026-12-29"),
    r"торб": ("сумка (сумки, у сумці, сумочка; glossary item.bag)",
              "the owner's word for a bag is «сумка», 2026-12-05; «торба», «торбинка» banned (a pouch is «сумочка»)"),
    r"цепелін": ("дирижабль (дирижаблі, на дирижаблі; glossary map.zeppelin)",
                 "the owner's word for a zeppelin is «дирижабль», 2026-12-05"),
    # Lead's shared picks (2026-12-05, local/glossary-unify.md), words with no other right sense in our data.
    r"кайм(?!ан)": ("рамка (glossary ui.border); «Frame Border» is one word «рамка»", "lead's choice 2026-12-05: no «кайма»"),
    r"\bаркан(?:а|и|ою)\b": ("таємна магія (glossary school.arcane)", "lead's choice 2026-12-05"),
    r"\bне відомо\b": ("невідомо (glossary ui.unknown)", "lead's choice 2026-12-05: one word"),
    r"боєприпас": ("набої (glossary vendor.ammo)", "lead's choice 2026-12-05, as «Набої» at vendors"),
    r"сеанс": ("сесія (glossary ui.session)", "lead's choice 2026-12-05"),
    r"заблокувати трекер": ("Закріпити трекер (glossary ui.lock_frame: stop a frame from moving)",
                            "SPF's tracker menu, 2026-12-16: the glossary's «Закріпити», as WoW Forever Fitness has it"),
    r"винагород": ("нагорода, нагороди (glossary game.reward, game.rewards)", "lead's choice 2026-12-05"),
    r"розхідн": ("витратні матеріали (glossary bag.consumables)", "lead's choice 2026-12-05"),
    r"соціум": ("спілкування (glossary ui.social)", "lead's choice 2026-12-05"),
    r"\bумінн": ("навичка (glossary game.skill_points); a pet's ability «вміння» is another word", "lead's choice 2026-12-05"),
    r"прошепот": ("шепнути (glossary chat.whisper_verb)", "lead's choice 2026-12-05"),
    r"місцеперебуван": ("розташування (glossary ui.location)", "lead's choice 2026-12-05"),
    r"\bзум(?:у|ом|і|и)?\b": ("наближення (glossary map.zoom)", "lead's choice 2026-12-05"),
    r"\b(?:по)?тягніть\b": ("Перетягніть, щоб перемістити (glossary ui.drag_to_move)", "lead's choice 2026-12-05"),
    r"клікніть": ("клацніть (glossary ui.click)", "ClassicUA's «Клацніть»; lead's choice 2026-12-05"),
    r"аукціонн\w* дім|дім аукціон": ("аукціон (glossary auction.house)", "lead's choice 2026-12-05"),
    r"\bодягнено\b|\bспоряджено\b": ("вдягнено (glossary ui.equipped)", "lead's choice 2026-12-05"),
    r"\bприховано\b|\bприховувати\b|\bприховати\b": ("сховано / сховати (glossary ui.hidden, ui.hide)", "lead's choice 2026-12-05"),
    r"\bвідмінити\b": ("скасувати (glossary ui.undo)", "lead's choice 2026-12-05"),
    r"\bобер(?:іть|и)\b|\bобрати\b|\bобирати\b": ("вибрати, виберіть (glossary ui.select)", "lead's choice 2026-12-05"),
    # Tie picks (Glossary agent 2, 2026-12-05): the other word of a pair two modules split on.
    r"\bпрозор(?:ість|ості|істю)\b": ("непрозорість (glossary ui.opacity; 100% = fully solid)", "lead's choice 2026-12-05"),
    r"стандартн\w* шрифт":("Типовий шрифт (glossary ui.default_font)", "lead's choice 2026-12-05"),
    r"північн\w* сяйв": ("полярне сяйво (glossary world.aurora)", "lead's choice 2026-12-05"),
    r"розіграш\w* здобич": ("розподіл здобичі (glossary game.loot_rolls)", "lead's choice 2026-12-05"),
    r"\bтрима(?:ти|йте) shift": ("утримуйте Shift (glossary ui.hold_shift)", "lead's choice 2026-12-05"),
    r"іконк": ("значки (glossary ui.icons, ui.round_icons)", "lead's choice 2026-12-05"),
    r"радіус\w* кут": ("закруглення кутів (glossary ui.corner_radius)", "lead's choice 2026-12-05"),
    r"відновленн\w* професій": ("перезарядки професій (glossary prof.cooldowns)", "lead's choice 2026-12-05"),
    r"візерунк": ("викрійки (glossary item.patterns, UALL Forever's «Викрійка: ...»)", "lead's choice 2026-12-05"),
    r"\bнавчити все\b": ("Вивчити все (glossary game.train_all: the player learns)", "lead's choice 2026-12-05"),
    r"видалити з друзів":("прибрати друга (glossary ui.remove_friend)", "lead's choice 2026-12-05"),
}
# module folder: {regex: (use instead, reason)} - banned only in that module's files
BANNED_IN = {
    "UADD_PriceHead": {
        r"суфікс": ("варіант (glossary auction.any_suffix)", "2026-12-23: a grammar word; players see variants of one item"),
        r"вартість розчаклування": ("Розчаклування дасть (glossary auction.disenchant_value)", "2026-12-23: reads as what you pay"),
        r"^продають$": ("Купують (glossary auction.sells)", "2026-12-23: the number is how many are bought a day"),
    },
    "UADD_LeatrixPlus": {
        r"\bопці\w*": ("параметр (glossary ui.option)", "2026-12-21: «параметр» is the one word for an option; Leatrix Maps already used it"),
    },
    "UADD_WoWFitness": {
        r"\b(?:ти|тебе|тобі|твій|твоя|твоє|твої|твого)\b": ("Ви, ваш (glossary ui.address_you)", "2026-12-21: the player is addressed as «Ви» in every module"),
    },
    "UADD_WoWForeverFitness": {
        r"\b(?:ти|тебе|тобі|твій|твоя|твоє|твої|твого)\b": ("Ви, ваш (glossary ui.address_you)", "2026-12-21: the player is addressed as «Ви» in every module"),
    },
    "UADD_Mastercraft": {
        r"чатуван": ("табір (Camping is Forever's camp system: Табір)",
                     "lead's choice 2026-11-19, Mastercraft: «чатування» is waiting at a spawn, the wrong meaning"),
        r"принад": ("приманка (Lure)", "lead's choice 2026-11-19, Mastercraft"),
    },
    "UADD_Pawn": {
        r"масштаб": ("шкала (glossary gear.scale)",
                     "lead's choice 2026-11-20, Pawn: a scale values an item; «масштаб» is UALL's word for the UI size"),
    },
    "UADD_WaypointUI": {
        r"точн\w* позначк": ("мітка (glossary map.pinpoint)", "the owner's word for Pinpoint, 2026-11-20"),
        r"покажчик": ("навігатор (glossary map.navigator)", "the owner's word for Navigator, 2026-11-20"),
        r"пошук\w* шлях": ("прокладання маршруту (glossary map.pathfinding)",
                           "the owner's word for Pathfinding, 2026-11-20"),
        r"контекстн\w* знач": ("значок цілі (glossary map.context_icon)",
                               "the owner's word for Context Icon, 2026-11-20"),
    },
    "UADD_LiteMount": {
        r"верхов\w* створін|скакун": (
            "маунт (маунта, маунти, маунтів, на маунті; glossary game.mount)",
            "the owner's word for a mount, 2026-11-20"),
    },
    "UADD_LayerSwap": {
        r"\bшар(?:а|у|ом|і|и|ів|ам|ами|ах|е)?\b": ("лейер (лейера, на лейері, лейерів; glossary game.server_layer)",
                   "the owner's word for a server layer, 2026-11-18; «шар» is a map layer (map.layer)"),
    },
    "UADD_EllesmereUI": {
        # lead's choices 2026-12-04 (EllesmereUI's word sheet)
        r"панел\w* імен": ("таблички імен (nameplates)", "UALL Forever's «Таблички імен», 2026-12-04"),
        r"прочитанн|\bтворити\b": ("вимова (glossary game.cast)", "ClassicUA's word for a cast, 2026-12-04"),
        r"\bпідсиленн|\bпослабленн": ("баф / дебаф (glossary game.buff, game.debuff)", "2026-12-04"),
        r"улюблен": ("вихованець (glossary game.pet); Favorites «Обране»", "ClassicUA's word, 2026-12-04"),
        r"бафф": ("баф (glossary game.buff)", "2026-12-04"),
        r"настройк": ("налаштування", "2026-12-04"),
        r"\bтло\b": ("фон (Background)", "2026-12-04"),
        r"заклинан": ("закляття (glossary game.spell)", "the sheet's word; batch test 2026-12-05 drifted to the ru hint's"),
        # A raid target marker; elsewhere «позначка цілі» may be a waypoint's destination (Forever Quest Pins).
        r"позначк\w* цілі": ("маркер цілі (glossary game.target_marker)", "lead's choice 2026-12-05"),
    },
    "UADD_ShortestPathForever": {
        r"\bпірс": ("причал (glossary spf.dock)", "SPF's own glossary word, 2026-12-03; lead 2026-12-05"),
    },
    "UADD_ForeverXPBar": {
        r"\bперелі?т": ("політ (glossary map.flight)", "lead's choice 2026-12-05 (Leatrix Maps says «Політ»)"),
    },
    "UADD_OneForAll": {
        r"улюблен": ("вихованець (glossary game.pet)", "ClassicUA's word; lead's choice 2026-11-23, OneForAll"),
        r"бафф": ("баф (glossary game.buff)", "lead's choice 2026-11-23, OneForAll"),
        r"\bBiS\b": ("БіС (glossary gear.bis)", "the owner's word for BiS, 2026-11-23"),
        r"\bPvP\b": ("ПвП (glossary game.pvp)", "the owner's word for PvP, 2026-11-23"),
    },
    "UADD_LeatrixMaps": {
        # «карта», as «мінікарта» (owner, 2026-11-13). Road to Sixty and the Dungeon Journal still say «мапа»:
        # move this rule to BANNED once they are changed.
        r"\b(?:міні)?мап(?:а|и|і|у|ою|ам|ами|ах)?\b": ("карта / мінікарта (glossary map.opacity, game.minimap)",
                                                     "the map is «карта»; Leatrix Maps' first texts used «мапа», 2026-12-01"),
    },
    "UADD_LeatrixPlus": {
        r"звільн\w* (?:свій )?дух": ("покинути тіло (glossary game.release_spirit)",
                                     "UALL Forever's Release Spirit, lead's choice 2026-12-01; elsewhere a quest may free a spirit"),
    },
    "UADD_LeatrixSounds": {
        r"увімкн\w* звук": ("зняти заглушення (glossary ui.unmute)",
                            "lead's choice 2026-12-01: it undoes «Заглушити звук»; the game's sound stays on either way"),
    },
    # Baganator + Syndicator word fixes, lead's plain-word pass, 2026-12-17 (stage 6b).
    "UADD_Baganator": {
        r"нещодавності": ("Скільки предмет вважається новим (glossary bag.recent_timer)", "plain word, 2026-12-17"),
        r"Нічого зберігати": ("Немає чого зберегти", "plain word, 2026-12-17"),
        r"Блимати на дублікатах": ("Блимання однакових предметів (glossary bag.flash_duplicates)", "plain word, 2026-12-17"),
        r"улюбленц": ("вихованець (glossary game.pet)", "ClassicUA's word, 2026-12-17"),
        r"Простий режим": ("Текстовий режим (glossary bag.raw_mode)", "plain word, 2026-12-17"),
        r"Кути значка": ("Кутки значка (glossary bag.icon_corners)", "lead's nit, 2026-12-21"),
        r"Реагент для заклять": ("Реагент заклять (glossary bag.spell_reagent)", "cut in the game, 2026-12-21"),
        r"Вікно гнізд": ("Вставлення каменів (UALL Forever's Item Socketing)", "lead's nit, 2026-12-21"),
        r"мотлосі": ("мотлоху (glossary item.junk)", "lead's nit, 2026-12-21"),
    },
    "UADD_GlowingBars": {
        r"мурах": ("пунктир (glossary ui.glow_style_ants)", "lead's choice 2026-12-21, Glowing Bars"),
        r"Непрозорість згасання": ("Непрозорість бляклих панелей (glossary ui.faded_opacity)", "lead's choice 2026-12-21, Glowing Bars"),
    },
    "UADD_Syndicator": {
        r"нещодавності": ("Скільки предмет вважається новим (glossary bag.recent_timer)", "plain word, 2026-12-17"),
        r"улюбленц": ("вихованець (glossary game.pet)", "ClassicUA's word, 2026-12-17"),
        r"Простий режим": ("Текстовий режим (glossary bag.raw_mode)", "plain word, 2026-12-17"),
    },
}
# A global ban that is wrong in one module (word: folder -> the pattern left out there, with why).
# Baganator's slider is named Transparency (how see-through the window is), so «Прозорість» is right there (lead, 2026-12-17).
EXEMPT_IN = {"UADD_Baganator": [r"\bпрозор(?:ість|ості|істю)\b"]}
from banned_plain import FITNESS, PLAIN, PLAIN_IN, WUBER_IN  # noqa: E402  (fitness plain words, lesson 100; Wuber)
BANNED.update(PLAIN)
for _folder, _rules in [(f, PLAIN_IN) for f in FITNESS] + [("UADD_Wuber", WUBER_IN)]:
    BANNED_IN.setdefault(_folder, {}).update(_rules)
RULES = [(re.compile(p, re.IGNORECASE), p, use) for p, (use, _) in BANNED.items()]
RULES_IN = {folder: [(re.compile(p, re.IGNORECASE), p, use) for p, (use, _) in rules.items()]
            for folder, rules in BANNED_IN.items()}


def rules_for(path):
    """[(regex, pattern, use instead)] that apply to a repo-relative path."""
    folder = path.replace("\\", "/").split("/", 1)[0]
    return [r for r in RULES if r[1] not in EXEMPT_IN.get(folder, ())] + RULES_IN.get(folder, [])


def lua_files():
    """Repo-relative .lua files whose strings players can see."""
    prose = sorted(os.path.relpath(p, REPO).replace("\\", "/")
                   for p in glob.glob(os.path.join(REPO, "tools", "dj_prose", "uk_*.lua")))
    return shipped_lua() + [p for p in prose if p not in shipped_lua()]


def hits_in_text(path, text):
    """[(path, line, string, use instead)] for each banned word in the string literals of Lua source text."""
    rules = rules_for(path)
    found = []
    prev = []
    for kind, value, line in luatok.tokens(text):
        prev = (prev + [value])[-3:]
        # A glossary note explains a ban, so it names the banned word.
        if kind == luatok.STR and not (path.startswith("UADD/glossary/") and prev[0] == "note"):
            found += [(path, line, value, use) for rx, _, use in rules if rx.search(value)]
    return found


def hits():
    """Every banned word in what we ship: [(path, line, text, use instead)]."""
    found = []
    for toc in tocs():
        rules = rules_for(toc)
        with open(os.path.join(REPO, toc), encoding="utf-8-sig", errors="replace") as f:
            for n, line in enumerate(f, 1):
                m = TOC_SHOWN.match(line.strip())
                if m:
                    found += [(toc, n, m.group(3).strip(), use) for rx, _, use in rules if rx.search(m.group(3))]
    for path in lua_files():
        full = os.path.join(REPO, path)
        if os.path.isfile(full):
            found += hits_in_text(path, luatok.read(full))
    return found


class BannedWords(unittest.TestCase):
    def test_no_banned_word_is_shipped(self):
        bad = hits()
        detail = "\n".join(f"{p}:{n}: {v!r} -> use {use}" for p, n, v, use in bad[:20])
        self.assertEqual(bad, [], f"{len(bad)} banned words in shipped strings:\n{detail}")

    def test_a_banned_word_is_caught(self):
        src = 'local a = "в інстансі"\n-- інстанс in a comment is fine\nlocal b = "ІНСТАНСАХ"\nlocal c = "підземелля"\n'
        found = hits_in_text("fake.lua", src)
        self.assertEqual([(n, v) for _, n, v, _ in found], [(1, "в інстансі"), (3, "ІНСТАНСАХ")])

    def test_the_owners_words_of_2026_12_05_are_caught(self):
        src = ('local a = "Торба реагентів"\nlocal b = "торбинка"\nlocal c = "Цепелін: Оргріммар"\n'
               'local d = "Корабельцепеліни"\nlocal e = "Сумка"\nlocal f = "Дирижабль"\nlocal g = "Кайма рамки"\n'
               'local h = "Арканні заряди"\n')
        found = hits_in_text("UADD_Fake/data.lua", src)
        self.assertEqual([n for _, n, _, _ in found], [1, 2, 3, 4, 7])

    def test_a_module_ban_stays_in_its_module(self):
        src = 'local a = "Змінити шар"\nlocal b = "ВАШ ШАР"\nlocal c = "Шар B"\nlocal d = "Змінити лейер"\n'
        found = hits_in_text("UADD_LayerSwap/data/words.lua", src)
        self.assertEqual([n for _, n, _, _ in found], [1, 2, 3])
        self.assertEqual(hits_in_text("UADD_OpenMap/Locale.lua", src), [])
        self.assertEqual(hits_in_text("UADD/glossary/map.lua", src), [])

    def test_every_file_is_read(self):
        files = lua_files()
        self.assertIn("tools/dj_prose/uk_1.lua", files)
        self.assertTrue(any(f.startswith("UADD/glossary/") for f in files), files[:5])
        self.assertTrue(any(f.startswith("UADD_Questie/") for f in files))
        for folder in BANNED_IN:
            self.assertTrue(any(f.startswith(folder + "/") for f in files), folder)
        self.assertIn("UADD_LayerSwap/data/words.lua", files)


def main():
    for path, line, value, use in hits():
        print(f"{path}:{line}: {value!r} -> use {use}")


if __name__ == "__main__":
    main()
