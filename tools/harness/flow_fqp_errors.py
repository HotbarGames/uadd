"""More steps of flow_fqp.py (its names go into flow_fqp_steps.STEPS): after five errors turned the module off and
"/uadd foreverquestpins on", its hooks work again (lesson 19). (Its quest tracker's "no quest matches the filter"
line was step 6 here until Forever Quest Pins 1.4.0 dropped its tracker.)"""
import flow_fqp_steps as S
from loader import lua_str, txt

S.STEPS.update({
    "guard": "7 after the off for errors, on again: the breadcrumb hook works (ours; an unknown name and an "
             "untitled quest whole English; off whole English), the tracking menu filters and the tips ours (lesson 19)",
})


def guard(check, c, M, K):
    """Run after S.faults: the module is off for errors."""
    off = not M.on()
    M.uadd(lua_str("foreverquestpins on"))
    M.wait(0.3)
    M.known(True)
    full, got = S.body_en(K, "Quix Hunt", "Zorp Trail", "Blatter Vale"), {}
    q = txt(M.word(lua_str("Quest "))) + "5"
    M.setBody(lua_str(full))
    got["full"] = txt(M.body())
    M.setBody(lua_str(S.body_en(K, q, S.STRANGER)))
    got["stranger"] = txt(M.body())
    M.setBody(lua_str(full))
    got["full again"] = txt(M.body())
    menu, (shown, tips) = M.menu(), M.tips()      # each open runs our callback again: ours in a Cyrillic font
    on = M.on()
    M.uadd(lua_str("foreverquestpins off"))
    got["off"] = txt(M.body())
    left, tips_off = M.menu()[2], M.tips()[1]
    ok = (off and on and all(S.cyr(got[k]) and not S.latin(got[k]) for k in ("full", "full again"))
          and got["stranger"] == S.body_en(K, "Quest 5", S.STRANGER) and got["off"] == full
          and menu[1] > 0 and menu[2] == menu[1] and menu[3] == 0 and shown > 0 and tips == shown
          and left == 0 and tips_off == 0)
    check(S.STEPS["guard"], ok, {k: v[:90] for k, v in got.items()} | {
        "off for errors, on": (off, on), "menu": (menu[1], menu[2], menu[3], left), "tips": (shown, tips, tips_off)})
    return ok
