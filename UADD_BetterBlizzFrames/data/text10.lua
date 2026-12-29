-- Made by tools/make_bbf_text.py build from BetterBlizzFrames v2.2.6. Do not edit: change the review files
-- (local/bbf/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one whole text). S: what each slot of a template holds, in
-- order: v value, f free (kept as it is), n game name, t our text, u a duration in English units.
local _, ns = ...
local T = ns.BBF or {}; ns.BBF = T
local S = ns.SORT or {}; ns.SORT = S
