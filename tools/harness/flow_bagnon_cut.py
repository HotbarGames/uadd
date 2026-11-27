"""Part of flow_bagnon.py --prove: the mutant `holdback`, in memory only."""
import os

import loader
import session


def holdback():
    """Mutant `holdback`, the old behaviour: UADD_Bagnon/Fonts.lua gives the font back also while the key is held
    (U.FontsForced around AceFont.Back). Only in memory (loader.read_text serves the cut copy); the file is never
    changed. Returns (plain read_text, cut read_text)."""
    with open(os.path.join(session.REPO, "UADD_Bagnon", "Fonts.lua"), encoding="utf-8") as f:
        text = f.read()
    old, new = "UADD.AceFont.Back(fs)", "UADD.FontsForced(UADD.AceFont.Back, fs)"
    assert text.count(old) == 1, text.count(old)
    cut = text.replace(old, new).encode("utf-8").decode("latin-1")   # as read_text: bytes as they are
    plain = loader.read_text

    def read(path):
        return cut if path.replace("\\", "/").endswith("/UADD_Bagnon/Fonts.lua") else plain(path)
    return plain, read
