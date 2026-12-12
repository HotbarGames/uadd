"""tools/drift.py's extraction for UADD_AtlasLoot (our data is keyed by hashes, so no tracked English). The texts the
generator would translate, from tools/alf_source.py: every AL key of the pinned AtlasLoot* folders (new, changed or
gone keys show as drift) and the literal English of the places alf_source lists, all as C (Code.<hash of the English> in our data).
A text's place is its first place in the code. Standard library only."""
import alf_source


def extract(path):
    return [("C", key, en, where[0][0] if where else "built key")
            for key, en, _, where, _ in alf_source.source(path)[0]]
