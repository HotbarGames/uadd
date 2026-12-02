"""Step 20's mutants (flow_rts_mod8.lua): merged into flow_rts_mod.MUTANTS. name: (file, old text, new text, step)."""

MUTANTS = {
    # 2026-12-03: the Life page all English. Its place test (a pane with the page's title over the body) cut: the
    # same word off the body turns ours; the walker's hook into Life.lua cut: the profession and standing stay English
    "lifeplace": ("Life.lua", ' or not Body(fs) then return nil end', " then return nil end", 20),
    "lifehook": ("Screen.lua", "        if not uk and ns.Life then uk = ns.Life.Read(en, fs) end\n", "", 20),
}
