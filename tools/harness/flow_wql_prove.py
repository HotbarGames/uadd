"""The --prove mutants of flow_wql.py: each cuts one fix out of the module; its step must fail. F is the flow_wql
module (its game, snap and steps)."""


def cuts(F):
    """name -> (file, the fix as it is, without it, the step that must fail, game made off at login)."""
    return {
        "stay": ("Module.lua", "    return h ~= nil and STAY[U.Hash(h)] == true\n", "    return false\n", F.stays, False),
        "button": ("Module.lua", "    if uk and not popOurs then return nil end\n", "", F.stays, False),
        "bindguard": ("Module.lua", "            if now == uk then _G[name] = en end", "            _G[name] = en",
                      F.bindings, False),
        "getpoint": ("Module.lua", '                if ok and type(y) == "number" and ((p == "TOPLEFT" and y > 0)\n'
                     '                    or (p == "BOTTOMLEFT" and rel == "TOPLEFT" and y >= 0)) then Label(r, out) end\n',
                     "                Label(r, out)\n", F.typed, True),
        # since 2.22 the title is the Text of a DialogHeaderTemplate child: without the walk into it, English
        "header": ("Module.lua", 'then Label(head.Text, out) end', "then end", F.ours, False),
        # the header sized again to our title: without it, the art keeps the English title's width
        "fit": ("Module.lua", "        pcall(head.Setup, head, fs:GetText())\n", "", F.loop, False),
        "urlskip": ("Module.lua", "        if not (r.GetName and r:GetName() == URL) then Label(r, out) end\n",
                    "        Label(r, out)\n", F.typed, True),
        # its font back on the hold key too (the old rule): step 5's held look must fail (owner, 2026-11-27)
        "holdback": ("Module.lua", "if o and IsCyr(fs) then pcall(U.FontBack, fs, o) end",
                     "if o and IsCyr(fs) then pcall(U.FontsForced, U.FontBack, fs, o) end", F.fonts, False),
    }


def prove(F):
    """Each cut: a fresh game without that fix; the step must fail. Returns the exit code."""
    CUTS = cuts(F)
    _, M = F.game(module=False)
    E = F.snap(M)
    cut_args = {k: v[:3] for k, v in CUTS.items()}
    bad = []
    for name, (_, _, _, step, off) in CUTS.items():
        c, M = F.game(cut=name, cuts=cut_args, off=off)
        ok = step(lambda *_: None, c, M, E, None if off else F.snap(M))
        cut = bool(M.wasCut)
        print(("ok    " if cut and ok is False else "FAIL  ") + f"cut {name}: cut={cut}, step {step.__name__} ok={ok}")
        if not (cut and ok is False):
            bad.append(name)
    print(f"{len(CUTS) - len(bad)}/{len(CUTS)} cuts break their step")
    return 1 if bad else 0
