"""tools/drift.py's extraction for UADD_LeatrixSounds (our data is keyed by hashes, so no tracked English). The texts the generator
would translate, from tools/ls_source.py. Standard library only. A text's place is its first place outside a news
file (lesson 43, tools/news_texts.py).
`python3 tools/drift_ls.py [DIR]` prints the count of texts and of places per file (no English)."""
import sys

import news_texts as N
import ls_source


def where_of(where):
    return next((w[0] for w in where if not N.is_news(w[0])), where[0][0])


def extract(path):
    return [("C", key, en, where_of(where)) for key, en, _, where, _ in ls_source.source(path)[0]]


if __name__ == "__main__":
    folder = ls_source.addon_dir(sys.argv[1] if len(sys.argv) > 1 else None)
    rows = extract(folder)
    if not rows:
        print(f"Leatrix Sounds not found in {folder}")
        sys.exit(1)
    per = {}
    for _, _, _, f in rows:
        per[f] = per.get(f, 0) + 1
    print(f"{len(rows)} texts from Leatrix Sounds {ls_source.version(folder)}: "
          + ", ".join(f"{f} {n}" for f, n in sorted(per.items())))
