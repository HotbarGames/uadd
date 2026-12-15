"""tools/drift.py's extraction for UADD_WoWFitness (our data is keyed by hashes, so no tracked English). The texts the generator
would translate, from tools/wfit_source.py. Standard library only. A text's place is its first place outside a news
file (lesson 43, tools/news_texts.py)."""
import news_texts as N
import wfit_source


def where_of(where):
    """Its first place outside a news file; a text with no place in code (a Russian table key the code builds at run
    time, or a glued line of pieces with no letters) is at Locales.lua."""
    if not where:
        return wfit_source.LOCALE_FILE
    return next((w[0] for w in where if not N.is_news(w[0])), where[0][0])


def extract(path):
    return [("C", key, en, where_of(where)) for key, en, _, where, _ in wfit_source.source(path)[0]]
