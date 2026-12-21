"""Word consistency for sentences and slot texts: two modules word one English text differently at one place.

Used by tools/word_match.py (follow, rule "text"; docs/LESSONS16.md, lesson 109). Standard library only.
"""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from word_match import compatible, content_words, stem_match  # noqa: E402

PLURAL = re.compile(r"\{([^|}]*)\|[^}]*\}")
SKIP_SWAP = {"цей", "ця", "це", "цю", "цього", "цієї", "цьому", "цим", "ці", "його", "її", "їх", "хв", "шт", "год", "сек",
             "мс", "дн", "тиж"}   # agreeing pronouns and units: a swap of these is a form, not a word choice


def swapped(a, b):
    """One word of `a` has no form in `b` and one word of `b` none in `a`, all the rest match (a `{one|two|many}`
    plural counts as its first form; agreeing pronouns and time units are ignored). A text that two modules word
    differently at one place, e.g. «цей параметр» / «цю опцію»."""
    ca = [w for w in content_words(PLURAL.sub(r"\1", a)) if w.lower() not in SKIP_SWAP]
    cb = [w for w in content_words(PLURAL.sub(r"\1", b)) if w.lower() not in SKIP_SWAP]
    ra = [x for x in ca if not any(stem_match(x, y) for y in cb)]
    rb = [y for y in cb if not any(stem_match(x, y) for x in ca)]
    return len(ra) == 1 and len(rb) == 1


def text_compatible(a, b):
    """Two texts of one English that need no unifying: forms of one text, one says less (compatible), or they
    differ at more than one place (another wording of the sentence, not one word picked two ways)."""
    return compatible(a, b) or not swapped(a, b)
