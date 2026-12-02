"""tools/drift.py's extraction for UADD_ShortestPathForever (our data is keyed by hashes, so no tracked English). The texts the generator
would translate, from tools/spf_source.py. Standard library only. A text's place is its first place outside a news
file (lesson 43, tools/news_texts.py)."""
import news_texts as N
import spf_source


def where_of(where):
    return next((w[0] for w in where if not N.is_news(w[0])), where[0][0])


def extract(path):
    return [("C", key, en, where_of(where)) for key, en, _, where, _ in spf_source.source(path)[0]]
