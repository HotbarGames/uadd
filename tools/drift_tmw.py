"""tools/drift.py's extraction for UADD_TellMeWhen (our data is keyed by hashes, so no tracked English). The texts the
generator would translate, from tools/tmw_source.py: the keys of the pinned enUS locale table (new, changed or gone
keys show as drift), as L.<hash>. A text's place is its first place in the code. Standard library only."""
import tmw_source


def extract(path):
    return [("L", key, en, (where[0][0] if where else "built key")) for key, en, _, where, _ in tmw_source.source(path)[0]]
