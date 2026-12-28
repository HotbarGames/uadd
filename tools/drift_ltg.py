"""tools/drift.py's extraction for UADD_LastTarget: Last Target's English by its own keys (tools/ltg_source.py)."""
import ltg_source


def extract(path):
    return [("C", key, en, ltg_source.LOCALE) for key, en in ltg_source.english(path).items()]
