"""Last Target's part of the half-translation check (halves_mods.ltg runs it): its lines with a %s, English from the
installed addon (ltg_source), filled as LT.L[key]:format(value) with the module's language on. Names as Last Target
draws them (LT.ShownName, LT.Describe) are flow_ltg's steps.

What a slot holds: a name (KIND name: a player's stays as it is, an NPC's is asked for by its number), or one of Last
Target's own texts (KIND text: step2, step3Pad), which comes by its key and so is never foreign English."""
import hashtext
import ltg_source as S
from halves import tpl
from halves_mods import NAME, SKIP, _t
from halves_shapes import parts as cut
from loader import lua_str

TEXT = {"step2": "save", "step3Pad": "barPing"}


def parts(c, note=""):
    """(templates, translate, note) for halves.run. c None: the addon is not installed (a note)."""
    if c is None:
        return [], None, note or SKIP
    en = S.english(S.addon_dir())
    tps = [tpl(k, t, {} if k in TEXT else {1: NAME}, {1: en[TEXT[k]]} if k in TEXT else {})
           for k, t in en.items() if hashtext.is_template(t)]
    line = c.H.ltg.line

    def tr(tp, t):
        v = cut(tp["en"], t)
        if not v:
            return t
        own = TEXT.get(tp["id"])
        if own and _t(v[0]) != en[own]:
            return t                            # no line Last Target builds: that slot is its own text, by key
        return _t(line(lua_str(tp["id"]), lua_str(own) if own else None, v[0]))
    return tps, tr, note
