"""The /uadd audit cuts of flow_selftest.py --prove (steps 12 and 13), kept here for size.
name: (file under the repo, its fix, the fix cut, the check that must fail)"""

AUDIT_CUTS = {
    # /uadd audit (UADD/SelfTestAudit.lua): English left and cut text read from what is drawn
    "audit look": ("UADD/SelfTestWalk.lua", "if T.audit and T.AuditLook then T.AuditLook(m, fs, ctx, t, plain) end",
                   "", "st 12 English left"),
    "audit mask": ("UADD/SelfTestAudit.lua", "local masked = MT and MT.Mask and MT.Mask(t) or t", "local masked = t",
                   "st 12 a link"),
    "audit value": ("UADD/SelfTestAudit.lua", 'if not c:find("[A-Za-z][A-Za-z]") or IsValue(c) then return nil end',
                    'if not c:find("[A-Za-z][A-Za-z]") then return nil end', "st 12 a value"),
    "audit player": ("UADD/SelfTestAudit.lua", 'c = c:gsub(w:gsub("%p", "%%%0"), "")', "", "st 12 the player's"),
    "audit trunc": ("UADD/SelfTestAudit.lua", "trunc = fs.IsTruncated and fs:IsTruncated() and true or false,",
                    "trunc = false,", "st 12 cut: a truncated"),
    "audit one line": ("UADD/SelfTestAudit.lua", "if o.one and o.w > o.box + SLACK then return true end", "",
                       "st 12 cut: one line past"),
    "audit wrap": ("UADD/SelfTestAudit.lua", 'if nl == 0 and enW <= box + SLACK then return "wrap" end', "",
                   "st 12 wrap"),
    "audit English cut too": ("UADD/SelfTestAudit.lua",
                              'if box <= SLACK or enW <= box + SLACK or w > enW + WIDER then return "clip" end',
                              'do return "clip" end', "st 12 cut: English cut too"),
    "audit English held": ("UADD/SelfTestAudit.lua", "    pcall(U.OriginalSet, true)\n", "\n",
                           "st 12 cut: a truncated"),
    "audit shots word": ("UADD/SelfTestAudit.lua", 'if T.shots and type(Screenshot) == "function" and',
                         'if type(Screenshot) == "function" and', "st 12 no shots"),
    # st 13: the audit's own hold of the key
    "audit release": ("UADD/SelfTestAudit.lua", "    pcall(U.OriginalSet, false)\n    st.held = false\n    T.Settle(page, true)\n",
                      "    st.held = false\n", "st 13 every text exactly back"),
    "audit back list": ("UADD/SelfTestAudit.lua",
                        'if b and a and (not Bare(U.Plain(a.t) or ""):find(CYR) or a.f ~= b.f) then',
                        "if false then", "st 13 a text not back"),
    # the review's MED 2: an exact compare flags a counter that changed while held
    "audit back exact": ("UADD/SelfTestAudit.lua", '(not Bare(U.Plain(a.t) or ""):find(CYR) or a.f ~= b.f)',
                         "(a.t ~= b.t or a.f ~= b.f)", "st 13 nothing listed as not back"),
    "audit held mark": ("UADD/SelfTestAudit.lua", "    st.held = true\n    pcall(U.OriginalSet, true)\n",
                        "    pcall(U.OriginalSet, true)\n", "st 13 an error mid-hold: the key let go"),
    "audit combat": ("UADD/SelfTestAudit.lua", "or InCombat() or", "or", "st 13 never held in a fight"),
    # the review's MED 3: a wrap alone starts no hold; holds capped per module
    "audit wrap hold": ("UADD/SelfTestAudit.lua", "if #trig == 0 or InCombat()", "if InCombat()",
                        "st 13 a wrap alone holds nothing"),
    "audit hold cap": ("UADD/SelfTestAudit.lua", " or (m.holds or 0) >= HOLDS_CAP then", " then",
                       "st 13 holds capped per module"),
    "audit command": ("UADD/Core.lua", "U.SafeCall(U.SelfTestCommand, rest, true)", "U.SafeCall(U.SelfTestCommand, rest)",
                      "st 12 English left"),
}
