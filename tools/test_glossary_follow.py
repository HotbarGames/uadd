"""Terms are universal (docs/LESSONS10.md, lesson 79): a short label's Ukrainian is a form of the glossary's word
(UADD/glossary/*.lua), and one English label has one word in every module. Cases in tools/word_allow.py (SENSE,
FORM, NAME, SHORT, each with a reason) pass; a stale entry fails. An addon not installed is a named skip (lesson 63).

python3 -m unittest tools.test_glossary_follow
To see what to fix, by module: python3 tools/word_consistency.py --follow
"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import hashtext as H  # noqa: E402
import word_allow  # noqa: E402
import word_consistency as W  # noqa: E402


def entry(gid, en, uk):
    return {"id": gid, "en": [en] if isinstance(en, str) else list(en), "uk": uk, "note": "", "where": "test"}


def p(module, en, uk, gid=None):
    return W.Pair("UADD_" + module, None, en, uk, gid, "test")


def h(en):
    return H.djb2(W.norm(en))


def got(pairs, entries=(), read=None, skipped=(), broken=()):
    return {"pairs": list(pairs), "entries": list(entries), "read": read or sorted({x.module[5:] for x in pairs}),
            "skipped": list(skipped), "broken": list(broken), "stats": [], "notes": []}


class Mutants(unittest.TestCase):
    """Made-up labels only: each case the check must catch, and each it must let through."""

    def test_two_words_across_modules_fail(self):
        fails, _ = W.follow([p("Aa", "Wobble", "хитання"), p("Bb", "Wobble", "гойдання")], [])
        self.assertEqual({(f.module, f.rule) for f in fails}, {("Aa", "tie"), ("Bb", "tie")})

    def test_majority_names_the_odd_one(self):
        fails, _ = W.follow([p("Aa", "Wobble", "хитання"), p("Bb", "Wobble", "хитанням"),
                             p("Cc", "Wobble", "гойдання")], [])
        self.assertEqual([(f.module, f.uk, f.wanted, f.rule) for f in fails],
                         [("Cc", "гойдання", "хитання", "majority")])

    def test_against_the_glossary_fails(self):
        fails, _ = W.follow([p("Aa", "Gizmo", "штука")], [entry("ui.gizmo", "Gizmo", "пристрій")])
        self.assertEqual([(f.module, f.wanted, f.rule) for f in fails], [("Aa", "пристрій", "glossary")])

    def test_glossary_forms_meanings_and_ids_pass(self):
        entries = [entry("ui.gizmo", "Gizmo", "пристрій"), entry("ui.gizmo_toy", "Gizmo", "іграшка")]
        pairs = [p("Aa", "Gizmo", "Пристрою"), p("Bb", "Gizmo", "іграшки"), p("Cc", "Gizmo", "що завгодно", "ui.gizmo"),
                 p("Dd", "Gizmo", "пристрій зараз")]
        self.assertEqual(W.follow(pairs, entries)[0], [])

    def test_one_module_alone_is_not_this_check(self):
        self.assertEqual(W.follow([p("Aa", "Wobble", "хитання"), p("Aa", "Wobble", "гойдання")], [])[0], [])

    def test_long_texts_and_codes_are_not_labels(self):
        pairs = [p("Aa", "Wobble", "хитання"), p("Bb", "Wobble", "|cffff0000гойдання|r"),
                 p("Cc", "Wobble", "це зовсім інший довгий текст під тим самим ключем")]
        self.assertEqual(W.follow(pairs, [])[0], [])

    def test_allowed_case_passes_and_is_used(self):
        key = ("Aa", h("Gizmo"), "штука")
        fails, used = W.follow([p("Aa", "Gizmo", "штука")], [entry("ui.gizmo", "Gizmo", "пристрій")],
                               {key: ("SENSE", "another meaning")})
        self.assertEqual((fails, used), ([], {key}))

    def test_allow_does_not_cover_other_modules(self):
        allow = {("Aa", h("Gizmo"), "штука"): ("SENSE", "another meaning")}
        fails, _ = W.follow([p("Aa", "Gizmo", "штука"), p("Bb", "Gizmo", "штука")],
                            [entry("ui.gizmo", "Gizmo", "пристрій")], allow)
        self.assertEqual([f.module for f in fails], ["Bb"])

    def test_allowed_word_does_not_win_a_tie(self):
        allow = {("Aa", h("Wobble"), "хитання"): ("SENSE", "another meaning")}
        fails, used = W.follow([p("Aa", "Wobble", "хитання"), p("Bb", "Wobble", "гойдання")], [], allow)
        self.assertEqual(([f.module for f in fails], used), ([], set(allow)))

    def test_stale_entry_fails_only_for_a_read_module(self):
        allow = {("Aa", h("Wobble"), "хитання"): ("SENSE", "x"), ("Zz", h("Wobble"), "хитання"): ("SENSE", "x")}
        fails, stale, lines = W.follow_lines(got([p("Aa", "Wobble", "хитання")]), allow)
        self.assertEqual((fails, stale), ([], [("Aa", h("Wobble"), "хитання")]))
        self.assertTrue(any(line.startswith("stale") for line in lines))

    def test_lines_group_by_module_and_name_skips(self):
        g = got([p("Aa", "Gizmo", "штука")], [entry("ui.gizmo", "Gizmo", "пристрій")],
                skipped=["UADD_Yy: Yy not installed, no review file"])
        fails, _, lines = W.follow_lines(g, {})
        self.assertEqual(len(fails), 1)
        self.assertIn("UADD_Aa: 1 case(s)", "\n".join(lines))
        self.assertIn(f"h:{h('Gizmo')}", "\n".join(lines))
        self.assertIn("NOT CHECKED: UADD_Yy", lines[-1])

    # Sentences and slot texts (rule "text"): one word of the same sentence picked two ways in two modules.
    def test_split_sentence_fails(self):
        en = "Turn this wobble on to change its gizmo."
        fails, _ = W.follow([p("Aa", en, "Увімкніть цей параметр, щоб змінити його."),
                             p("Bb", en, "Увімкніть цю опцію, щоб змінити її.")], [])
        self.assertEqual({(f.module, f.rule) for f in fails}, {("Aa", "text tie"), ("Bb", "text tie")})

    def test_split_slot_text_fails(self):
        fails, _ = W.follow([p("Aa", "Wobble total: %s", "Усього: %s"), p("Bb", "Wobble total: %s", "Разом: %s")], [])
        self.assertEqual(len(fails), 2)

    def test_split_pronoun_register_fails(self):
        en = "You are not in a wobble."
        fails, _ = W.follow([p("Aa", en, "Ви не в групі."), p("Bb", en, "Ти не в групі.")], [])
        self.assertEqual(len(fails), 2)

    def test_forms_rewordings_and_agreement_pass(self):
        en = "Turn this wobble on to change its gizmo."
        same = [p("Aa", en, "Увімкніть цей параметр, щоб змінити його."),
                p("Bb", en, "Увімкніть цього параметра, щоб змінити його.")]   # a form
        self.assertEqual(W.follow(same, [])[0], [])
        other = [p("Aa", "A long wobble sentence here", "Ви можете скасувати це дію у вікні налаштувань"),
                 p("Bb", "A long wobble sentence here", "Скасуйте дію в налаштуваннях")]   # reworded: 2+ places
        self.assertEqual(W.follow(other, [])[0], [])
        units = [p("Aa", "Wobble %s min", "%s хв"), p("Bb", "Wobble %s min", "%sм")]   # units
        self.assertEqual(W.follow(units, [])[0], [])

    def test_text_allow_passes_and_is_used(self):
        en = "Wobble total: %s"
        allow = {("Aa", h(en), "усього: %s"): ("SENSE", "x"), ("Bb", h(en), "разом: %s"): ("SENSE", "x")}
        fails, used = W.follow([p("Aa", en, "Усього: %s"), p("Bb", en, "Разом: %s")], [], allow)
        self.assertEqual((fails, used), ([], set(allow)))

    def test_compatible(self):
        self.assertTrue(W.compatible("перезавантажити", "перезавантажити зараз"))
        self.assertFalse(W.compatible("сховати", "приховати"))


class Allowlist(unittest.TestCase):
    def test_entries_have_a_known_reason_and_a_why(self):
        for key, (reason, why) in word_allow.ALLOW.items():
            self.assertIn(reason, word_allow.REASONS, key)
            self.assertTrue(why.strip(), key)
            mod, hh, uk = key
            self.assertFalse(mod.startswith("UADD_"), key)
            self.assertRegex(hh, r"^[0-9a-f]{8}$", key)
            self.assertEqual(uk, W.norm(uk), key)


class RealModules(unittest.TestCase):
    """The real check over every installed addon: fails on drift, a stale entry or a broken extractor."""

    def test_terms_follow_the_glossary(self):
        g = W.read_all()
        for s in g["skipped"]:
            print("NOT CHECKED: " + s)
        fails, stale, lines = W.follow_lines(g, word_allow.ALLOW)
        if fails or stale or g["broken"]:
            self.fail("words differ from the glossary or between modules; fix the module (not the allowlist unless "
                      "SENSE/FORM/NAME/SHORT), see python3 tools/word_consistency.py --follow\n" + "\n".join(lines))


if __name__ == "__main__":
    unittest.main()
