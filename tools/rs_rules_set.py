"""Slot sorts of RareScanner's own settings window (1.60: Core/Plugins/SettingsPlugin). tools/rs_rules.py takes them in;
the letters are explained there. Keys only: RareScanner's English is all rights reserved."""

G, S = "DESIGNER_GROUP_", "DESIGNER_SECTION_"
BEHAVIOR = (G + "GENERAL", G + "ALERTBEHAVIOR", S + "ALERTBEHAVIOR")
KINDS = tuple("DESIGNER_ALERT_KIND_" + k for k in ("NPC", "CONTAINER", "EVENT"))

SORTS = {
    # a settings path is several of our texts joined with an arrow (RSSettingsSections.GetMenuPath)
    "DESIGNER_BLIZZARD_ICONS_NOTE": "t", "DESIGNER_CNPC_EXPORT_HELP": "t", "DESIGNER_DISABLED_NOTE": "tt",
    "DESIGNER_MINIMAP_ICONS_NOTE": "t", "DESIGNER_MINIMAP_ROUTES_NOTE": "t", "DESIGNER_TIMER_DESC": "tt",
    "DESIGNER_ALERT_KIND_WARNING": "t",           # what kind of alert is edited, plural
    "DESIGNER_BUTTON_LABEL_DESC": "t",
    "DESIGNER_COPY_FROM_CONFIRM": "tt",
    "DESIGNER_LOOT_EXPLORER_NOTE": "t",
    "MAP_MENU_FILTER_MINIEVENT": "t", "MAP_MENU_SHOW_MINIEVENT": "t",
    "DESIGNER_ADDON_MISSING": "f",                # an addon's name
    "DESIGNER_CNPC_CURRENT_MAP": "nv",            # map name, map id
    "DESIGNER_CNPC_NOT_FOUND": "vv", "DESIGNER_CNPC_SEARCHING": "v",      # NPC id, seconds
    "DESIGNER_DELETE_CONFIRM": "f", "DESIGNER_IMPORT_OK": "f",            # a theme's name
    "DESIGNER_OVERWRITE_STYLE": "f", "DESIGNER_STYLE_SAVED": "f",
    "DESIGNER_FONT_ADDON": "ff",                  # font, addon
    "DESIGNER_FONTS_MISSING": "f", "DESIGNER_FONTS_REQUIRED": "f",        # font names
    "DESIGNER_GUIDE_NOTE": "n",                   # RSNpcDB.GetNpcName
    "DESIGNER_SOUND_ADDED": "f",                  # the sound's name as typed
    "LOOT_CATEGORY_FILTERED_PATH": "nn",          # item class, item subclass (game API)
    "LOOT_INDIVIDUAL_FILTERED_PATH": "n",         # item link
}

# One item per t slot: the AL key RareScanner fills in, or every key it may fill in (another one each time, or
# the parts of a settings path).
INNER = {
    "DESIGNER_BLIZZARD_ICONS_NOTE": ((G + "GENERAL", G + "MAP", S + "BLIZZARDICONS"),),
    "DESIGNER_CNPC_EXPORT_HELP": ((G + "CUSTOMNPCS", S + "CUSTOMNPCSIMPORT"),),
    "DESIGNER_DISABLED_NOTE": (("SHOW_CHAT_ALERT", "NAVIGATION_ENABLE", "DISPLAY_BUTTON"),
                               (G + "CUSTOMIZATION", S + "CHAT", G + "ALERT", S + "ARROWS") + BEHAVIOR),
    "DESIGNER_MINIMAP_ICONS_NOTE": ((G + "CUSTOMIZATION", G + "MAP", S + "MAPICONS"),),
    "DESIGNER_MINIMAP_ROUTES_NOTE": ((G + "CUSTOMIZATION", G + "MAP", S + "ROUTES"),),
    "DESIGNER_TIMER_DESC": ("AUTO_HIDE_BUTTON", BEHAVIOR),
    "DESIGNER_ALERT_KIND_WARNING": (tuple(k + "_PLURAL" for k in KINDS),),
    "DESIGNER_BUTTON_LABEL_DESC": (("STOP_BUTTON_TEXT", "RESUME_BUTTON_TEXT"),),
    "DESIGNER_COPY_FROM_CONFIRM": (KINDS, KINDS),
    "DESIGNER_LOOT_EXPLORER_NOTE": ("LOOT_EXPLORER_FILTER",),
    "MAP_MENU_FILTER_MINIEVENT": ("MAP_MENU_MINIEVENT_FACTION_LIBRARIAN",),
    "MAP_MENU_SHOW_MINIEVENT": ("MAP_MENU_MINIEVENT_FACTION_LIBRARIAN",),
}
# Templates whose words a string.format line of the addon does not name (a table, a built key, a helper).
INNER_BUILT = ("DESIGNER_ALERT_KIND_WARNING", "DESIGNER_BUTTON_LABEL_DESC", "DESIGNER_COPY_FROM_CONFIRM",
               "MAP_MENU_FILTER_MINIEVENT", "MAP_MENU_SHOW_MINIEVENT")
