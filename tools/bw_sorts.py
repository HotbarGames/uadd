"""What each slot of a BigWigs template holds, for tools/bw_rules.py. By locale path (regex, whole path), one letter
per slot of the drawn form: v value, f free name (kept as it is), n game name (spell, boss, NPC, zone), t our text
glued in. BigWigs is all rights reserved: nothing here names its English (paths and hashes only)."""

SORTS_BY_PATH = {
    # A2 loader, API, popups
    r"L\.(showAddonBar|requestAddonProfile|confirm_profile_swap)": "ff",
    r"L\.(missingAddOn\w*|disabledAddOn)": "f",
    # A4 tools
    r"L\.stage": "v",
    r"L\.customText": "f",
    r"L\.confirmRemoveAuraSound": "nv",
    r"L\.resetAllDesc": "t",
    r"L\.keywordDetectedInvitingPlayer": "f",
    # A1 common words (CL): n a spell, boss or NPC; f a player (coloured by BigWigs)
    r"CL\.(marker|autotalk_notice|autoPlayerChoice_notice|you|you_icon|cast|interrupted|over|underyou|aboveyou)": "n",
    r"CL\.stackyou": "vn",
    r"CL\.buff_other": "tn",
    r"CL\.(marker_player_desc|marker_npc_aura_desc|marker_npc_desc)": "nv",
    r"CL\.stack": "vnf",
    r"CL\.on": "nf",
    r"CL\.custom_start": "nn",
    r"CL\.(custom_min|custom_sec)": "n",
    r"CL\.custom_end": "nn",
    r"CL\.(\w*[dD]ebuff\w*Note)": "n",
    # A3 plugins in play
    r"L\.soundResetPrint": "ff",
    r"L\.chatFrame": "vf",
    r"L\.customBarStarted": "fff",
    r"L\.timerFinished": "ff",
    r"L\.sendCustomBar": "f",
    r"L\.disableAudioDesc": "t",
    r"L\.(pullStartedBy|pullStopped|breakStopped)": "f",
    r"L\.breakStarted": "ff",
    r"L\.disableDesc": "t",
    r"L\.(bossVictoryPrint|bossDefeatPrint)": "nt",
    r"L\.(newFastestVictoryPrint|healthPrint)": "t",
    r"L\.defeated": "n",
    # B2/B3 options and sharing
    r"L\.import_success": "t",
    r"L\.confirm_import": "f",
    r"L\.(confirm_import_disabled_plugin|confirm_export_disabled_plugin)": "t",
    r"L\.confirm_instance_import": "fn",
    r"L\.(exporting_instance|importing_instance)": "n",
    r"L\.parenthesesID": "nv",
    r"L\.(optionsKey|secondary_aura_spellIds)": "v",
    r"L\.(auraDispelType|auraMechanic)": "t",
    r"L\.confirm_import_addon_boss_settings": "fnf",
    r"L\.confirm_import_addon\w*": "ff",
}
SORTS = {           # Code.<hash> -> letters (literals)
    "Code.5f871cc0": "n",   # CL.near: "<spell> near YOU" (Umbrinoth.lua), as CL.on / CL.underyou
}
