-- Harness stand-in for a LittleWigs_Forever boss file (the dungeon boss pack on BigWigs' runtime). Its own `L` holds only
-- the boss name (a game name); its option is a BigWigs common option (the core's name and description) and its one bar
-- uses a common word (CL). No English here: flow_bw.py reads them from the installed addons at run time (S.LW); with
-- none read, a made-up set (the step then says it checked no real text).
local S = BigWigsStandIn
local W = S.LW or { boss = "Wibblewarden", active = "Wobbly", option = "Wibble up", optionDesc = "Wibble time." }
local mod = { displayName = W.boss, moduleName = W.boss, isLittleWigs = true, options = { "warmup" } }
S.lw = mod
-- mod:Bar(key, length, text, icon): the bar is the Bars plugin's, its "bigwigs:module" this module (as BossPrototype).
function mod:Bar(key, length, text) return S.Bars:Start(text, nil, self) end
-- GetBossOptionDetails(module, "warmup"): the core's name and description of the common option.
function mod:Option(key) if key == "warmup" then return W.option, W.optionDesc end end
function mod:Warmup() return self:Bar("warmup", 66, W.active) end
