-- Made by tools/make_gb_text.py build from Glowing Bars 4.12.2. Do not edit: change the review files
-- (local/gb/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a
-- template holds, in order: v value, f free (kept as it is), n game name, t our text.
local _, ns = ...
local T = ns.GB or {}; ns.GB = T
local S = ns.SORT or {}; ns.STAY = ns.STAY or {}; ns.SORT = S
for _, k in ipairs({ "Code.02de4784", "Code.0b7fdab5", "Code.23f10cf6", "Code.3d5da83c", "Code.40c389e1", "Code.48116c32" }) do ns.STAY[k] = true end
for _, k in ipairs({ "Code.4c3af1cb", "Code.8fa6e623", "Code.8ff2fbe2", "Code.a00fd414", "Code.a3b2ae0a", "Code.afbce3f9" }) do ns.STAY[k] = true end
for _, k in ipairs({ "Code.b101b6aa", "Code.b155627d", "Code.c5c2deb7", "Code.cd6e08cb", "Code.cf711661", "Code.d7ecdd2d" }) do ns.STAY[k] = true end
for _, k in ipairs({ "Code.e70c3048", "Code.eb66abeb" }) do ns.STAY[k] = true end
