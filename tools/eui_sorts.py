"""What each %s slot of an EllesmereUI template holds (tools/eui_rules.py has the letters and the rules). Keys only:
Code.<hash> of the template. Made from a look at each call site (file, line) of the Lf / format call, first-landing
groups S1-S3, A01-A18, P1 (2026-12-04). One letter per slot in order (a %d slot gets v); a positional %2$s slot is
the letter at position 2. v value (number, money, link, clock), f a name the player (or the game's friends, gear sets,
profiles, categories) gives, n a game name (zone, spell, item, class, profession: the line stays English), t another
text of ours that went through L, u a duration made by the game in English units.
Later groups O0-O5 were looked at on 2026-12-07; the few left unmarked (the "not sorted on purpose" list at the end)
keep the line English (`python3 tools/eui_rules.py` counts them).
"""
SORTS = {
    # S1 setup wizard, S2 popups, S3 unlock mode
    "Code.51035d1c": "f", "Code.32e9c167": "f", "Code.85db78f5": "t", "Code.709be287": "tt",
    "Code.71946588": "t", "Code.c86c76e1": "t", "Code.ce4f5c87": "t", "Code.905d7f6a": "t", "Code.61db7c05": "t",
    "Code.5d33a0d0": "t", "Code.05a407a1": "t", "Code.bfe9f980": "t", "Code.fd3463f9": "t", "Code.25ea1d33": "t",
    "Code.ec823b45": "t", "Code.63358c72": "f", "Code.2d8dabb6": "f",
    # A02 raid and party frames
    "Code.99381d73": "v", "Code.216ccf0a": "t", "Code.64fcbec7": "f", "Code.5864fbd7": "f", "Code.0d0404b2": "t",
    "Code.4c9bb282": "t", "Code.02ee406a": "t", "Code.30f7a42f": "t",
    # A03 action bars
    "Code.5fe0cb91": "v", "Code.fca5436f": "v", "Code.6bea0efe": "v", "Code.28201ff4": "v", "Code.db73aff2": "v",
    "Code.27da6102": "tv", "Code.01a587f6": "t", "Code.cf14f602": "t", "Code.6b625c7f": "v", "Code.fed010d5": "vv",
    "Code.2fb9ace0": "tt", "Code.b3f9c540": "t", "Code.30e3e3d1": "t", "Code.79e5c466": "tt", "Code.624a53d6": "t",
    # A04 bags
    "Code.36c6e161": "f", "Code.e4520f9d": "f", "Code.c8eebfc2": "f", "Code.20383389": "f", "Code.8b5cd503": "ff",
    "Code.0d746642": "f", "Code.fae6fa62": "nv", "Code.d6b2e89a": "nvv", "Code.9bb6277d": "n", "Code.fe4f2e6d": "n",
    "Code.b94a9e89": "u", "Code.c8a8e95a": "f", "Code.43b1b4e8": "f", "Code.38f16030": "f", "Code.77ad0e57": "f",
    "Code.d8efe4c5": "t",
    # A09 forever essentials
    "Code.9022eb13": "n", "Code.27554de9": "nv", "Code.881355b3": "nv", "Code.54a984dc": "v", "Code.0adc327a": "v",
    "Code.7bc713e6": "n", "Code.fec816c7": "n", "Code.2037eb8e": "n", "Code.5e9343d2": "n", "Code.0722f1f4": "n",
    "Code.4fba16f7": "n", "Code.b660eee7": "n", "Code.43c21f99": "nn", "Code.783946df": "n", "Code.b5aa3664": "v",
    "Code.a3473e72": "n", "Code.32891186": "v", "Code.87ee594c": "vt", "Code.379dc38b": "t", "Code.a69e7ac9": "fv",
    "Code.f8b43727": "v", "Code.16c27511": "v",
    # A10 blizzard skin
    "Code.3c0e7561": "vu", "Code.9cd26427": "vnv", "Code.43cc9813": "nvt", "Code.f2e09751": "tvv", "Code.e283b490": "v",
    "Code.63c13044": "v", "Code.a3b02d0f": "vvv", "Code.0adc2e25": "v", "Code.9d0053ae": "vvv", "Code.b4a15f56": "v",
    "Code.cc31f049": "v", "Code.047b15b8": "v", "Code.bda94f61": "v", "Code.fa1d1c5a": "v", "Code.913fda16": "f",
    # A13 quality of life
    "Code.addc9d69": "vv", "Code.687cd9bc": "vv", "Code.b1eecf2b": "v", "Code.f1540512": "f", "Code.a56c65c8": "n",
    "Code.ab0ede87": "f", "Code.ee5bf158": "f", "Code.29f5a81a": "f",
    # A14 cooldown manager, A15 aura and buff reminders, A16 quickdraw, A17 damage meters, A18 group finder
    "Code.ee5adeca": "vv", "Code.a8ad721f": "n", "Code.23fa6e87": "f",
    "Code.057d9828": "v", "Code.43bef0d2": "v", "Code.ed1429f4": "f", "Code.09a82d2e": "fv", "Code.0cd259c2": "f",
    "Code.516abe7c": "ft", "Code.f35c4908": "f", "Code.8ce95335": "v", "Code.2819f33f": "f", "Code.d0ed8773": "f",
    "Code.c00f17bd": "ft", "Code.315b6d29": "f", "Code.4b22f656": "f", "Code.baacc912": "f", "Code.498ec885": "n",
    "Code.ce16fe3d": "n", "Code.2ca54a2b": "f", "Code.5952b93d": "fv", "Code.39182c03": "fv", "Code.ee6ad70d": "f",
    "Code.58f1a49f": "n", "Code.10baee24": "n",
    "Code.23b9c877": "ft", "Code.456b1c7a": "v", "Code.8d1d3dfd": "f", "Code.60d65427": "t",
    "Code.94008232": "v", "Code.862cbf9d": "v",
    # P1 shared parent runtime
    "Code.be8519a0": "f", "Code.c99b18eb": "f", "Code.e53b9fcb": "tt", "Code.b2570a51": "n", "Code.3c74a27a": "f",
    # later groups, the owner's missed list (2026-12-04): each t slot is filled by L() of a fixed label of its own
    # (a module title, a style name, a slot side), so an unknown one keeps the line English
    "Code.07642315": "t", "Code.f9594a3a": "vv", "Code.d632f889": "t", "Code.054244a5": "t",
    # later groups 11 and 13 (2026-12-04, the words build's refusals), each from its call site in the pin.
    # 11 panel, profile sync, presets, profiles, spec overrides: L() of its label = t; a preset, profile, group or
    # conditional name the player made, or the player's search = f; a spec name = n (the line stays English)
    "Code.d5de8d38": "t", "Code.ce0896ad": "tt", "Code.274c51c5": "t", "Code.c11a1bb3": "f", "Code.767efccd": "t",
    "Code.e2970f2f": "t", "Code.755dd705": "f", "Code.a315b695": "f", "Code.2ea4a365": "v", "Code.4a543a42": "n",
    "Code.71c3b0dc": "f", "Code.9db2329f": "f", "Code.9f3f4087": "n", "Code.b27795d3": "f", "Code.a6df1f09": "f",
    "Code.2ac4c643": "f", "Code.0e3bb715": "f", "Code.163e7539": "t", "Code.61e4bcdd": "tt", "Code.0645eb6a": "f",
    "Code.2d50bfd5": "f", "Code.49469047": "f", "Code.307b4cdd": "f",
    # 13 profiles options, fonts, looks, colours, layout: a module title or control label through L/Text = t; a
    # size, count, version or spell ID = v; a key binding's text and a class name = n
    "Code.7d12af0b": "f", "Code.a626a573": "vv", "Code.3b835fe5": "f", "Code.01c830e4": "f", "Code.1b56b402": "t",
    "Code.e9ddfefc": "t", "Code.2e9e75ab": "f", "Code.698ce6aa": "fv", "Code.99024021": "v", "Code.99023fdf": "v",
    "Code.c3d12aa8": "f", "Code.98072800": "v", "Code.a6257461": "v", "Code.43673188": "f", "Code.0ab902e2": "f",
    "Code.5483aec7": "n", "Code.0d3f1436": "t", "Code.9600afcb": "t", "Code.50bdee06": "t", "Code.ee9d65c1": "t",
    "Code.efe86dfe": "t", "Code.58066f2f": "tt", "Code.50add09b": "tt", "Code.f306870a": "t", "Code.6ae1156f": "tt",
    "Code.01daba61": "nv", "Code.0fca939d": "nv", "Code.2dd1b5b9": "v", "Code.74ba5963": "t",
    # 16 themes (2026-12-04, the owner's shot of a half line): a theme's name (its info, L() of a fixed name; an
    # unknown id stays English through t), the name with its edited mark (that template, also t), a module title
    # with a colour code after it (Engine.Arg strips the code; a half of a glued pair keeps the line English)
    "Code.9f97e132": "t", "Code.a79c588d": "t", "Code.f3e885f4": "t", "Code.f2fe4c53": "tt", "Code.2e003b1e": "t",
    # O0 spec overrides, undo, widgets (2026-12-07): a name the player made (group, override, condition, session) = f;
    # a row label through L = t; a raw settings label or a spec name = n; module folder names = f
    "Code.dd844811": "f", "Code.2e9cd87d": "t", "Code.a325939a": "tn", "Code.de0e5af3": "f", "Code.478f932f": "f",
    "Code.047c308b": "f", "Code.4d0a5a01": "f", "Code.2be6fffd": "f", "Code.b51be13b": "f", "Code.3893fa49": "f",
    "Code.9664a12f": "f", "Code.1f6b4d7a": "t", "Code.7af289b4": "tt", "Code.839f92bb": "t", "Code.7bfd3c4f": "t",
    "Code.3f0c015d": "t",
    # O1 colours, profiles, fonts, textures, glows, style: L of a module or style label = t, a profile name = f,
    # a font name = f
    "Code.d0ee5141": "f", "Code.ec33891f": "f", "Code.796b2132": "f", "Code.d87b4cd8": "f", "Code.a100fa42": "f",
    "Code.171f904c": "t", "Code.24f8f998": "tf", "Code.0df42240": "t", "Code.b7df5cae": "t", "Code.2033fca2": "t",
    "Code.534246ab": "t", "Code.04e2e5d5": "t", "Code.8da0b991": "t",
    # O2 bars, unit frames, cooldown manager, raid frames: a bar, preset, group or session name = f; L of a label = t;
    # a stance, spell or Blizzard category name = n; a colour code = v
    "Code.4d1dc783": "f", "Code.cbdae8ef": "v", "Code.5d384ef2": "tt", "Code.d0474e09": "tt",
    "Code.1eb84306": "n", "Code.eb3efcd6": "f", "Code.7e49a817": "tv", "Code.31a73288": "f", "Code.729c4edd": "f",
    "Code.0fe00ff3": "f", "Code.9f2220df": "f", "Code.20a3fb5e": "nnn", "Code.1148dd4e": "n", "Code.2adb87b8": "t",
    "Code.61b0316b": "n", "Code.c710ae80": "n", "Code.8dd19211": "n", "Code.810cd0a6": "n", "Code.80a54c80": "n",
    "Code.3f2958d5": "n", "Code.53dde2a6": "n", "Code.c2e0107b": "n", "Code.581b605c": "t", "Code.11cee706": "t",
    "Code.7bc26a93": "t", "Code.ec2231e0": "n", "Code.8c7d098b": "t", "Code.27b12608": "t", "Code.1673e8b2": "t",
    "Code.b5ea2ebc": "t", "Code.2f14d83e": "t", "Code.10b9cc52": "t", "Code.f292f92c": "f", "Code.96a93759": "ff",
    # O3 aura and buff reminders: a loadout or group name = f, a spell name = n, a number or token = v
    "Code.de4e38d9": "f", "Code.ed6cd44e": "vn", "Code.70a15b99": "f", "Code.dfc3878d": "v", "Code.64c07f8d": "n",
    "Code.37311c54": "vn",
    # O4 quality of life, forever essentials, data bars, quickdraw, party mode: a menu or macro name = f, a key text or
    # number = v, a binding or window name from the game = n, a duration the game writes = u
    "Code.9bb4778f": "v", "Code.7c477f90": "n", "Code.ccf06081": "nn", "Code.bae08043": "f", "Code.505578a2": "f",
    "Code.495f09bb": "f", "Code.621c66e4": "f", "Code.da0deb35": "f", "Code.cd4a7c40": "f",
    "Code.4cda1dd3": "fvf", "Code.9821aa1a": "ff", "Code.7b9f1d58": "f", "Code.17a5e1f6": "vnn", "Code.9ea73970": "f",
    "Code.0e7214fd": "f", "Code.0727612f": "f", "Code.ae1644b3": "f", "Code.c974ac9b": "ff",
    "Code.27b0f0ef": "ttt", "Code.6309a546": "u", "Code.34eeeb36": "f", "Code.6ff1f54e": "f", "Code.511ce900": "nn",
    # O5 Blizzard skin
    "Code.f7a1a68f": "t",
    # Looked at again 2026-12-07 (each call site in the pin): slots that hold a list joined with ", ", a module label
    # glued with its styles or font, a preset owner, a backup label or a bar label with a raw key fallback are t.
    # A t slot is filled only when its whole value is ours (all Cyrillic, or one text of ours); a value with any
    # English in it (one part not ours, a player's own name, a raw key, a font's name) keeps the line English, so
    # no half line. The search's count ("50+") and a backup's date are v.
    "Code.b5520707": "vt", "Code.235b0f50": "t", "Code.098463a7": "t", "Code.9513c5f0": "t", "Code.6850e5b7": "t",
    "Code.561c1023": "tv", "Code.b8bbdc8f": "vtv", "Code.73a4be2f": "t", "Code.672f99ef": "t", "Code.9da743af": "t",
    "Code.a036dd45": "t", "Code.641dda70": "tt", "Code.e05ab5ae": "tt", "Code.1b5fc8c4": "t", "Code.5c2f5a06": "t",
    "Code.ec15e47e": "tt", "Code.5d24161c": "tt", "Code.73b04a52": "t", "Code.a7a62b74": "t", "Code.762fd023": "t",
    # 10.0.8 (2026-12-08): the junk-sell warning's first slot is the game's own button label and the protected
    # item's choice is the game's No (n: the line stays English); a Syndicator character's name; a menu entry's number.
    "Code.7cdc7eff": "nv", "Code.3cde11b4": "vn", "Code.10c59c59": "f", "Code.6add6e70": "v",
    # 10.2.2 (2026-12-22): a count of extra shards, a count of new spells (two forms); a bag section's label or its key,
    # a module's own label (enable, disable, sync tooltips).
    "Code.73f58890": "v", "Code.83a5b82a": "v", "Code.b2c6037d": "v", "Code.1f035113": "t", "Code.d8ea43e6": "t",
    "Code.95ce26b9": "t", "Code.5e5fcd2f": "t",
    # 10.2.2: the restock report (item list, money); "Warn Below %1$s" and "Keep %1$s" hold a number.
    "Code.e370f819": "nv", "Code.ba429143": "v", "Code.aede90f7": "v",
    # a rank list (digits), a blocked function name, a spell name, two bag category names.
    "Code.5c01cf3c": "v", "Code.5d31e750": "f", "Code.819898fc": "n", "Code.ac51e8e9": "ff",
    # 10.2.5 (2026-12-29): the bags' protected items and the fishing gear (item links), the fishing key; the next
    # standing (the game's word) and a number; a spell and our bar label; the class.
    "Code.cd53634b": "v", "Code.24c4d05f": "v", "Code.1a1ec787": "v", "Code.192751df": "v", "Code.85990b69": "v",
    "Code.43aed681": "v", "Code.f5b3ed87": "v", "Code.b1c9ac68": "v", "Code.5bd55e32": "v", "Code.de038ded": "v",
    "Code.779caf96": "v", "Code.27262e93": "v", "Code.dda0e49f": "nv", "Code.dfaee32a": "nt", "Code.6345e319": "n",
    # 10.2.5: profile names, group names, an addon's folder name; a key's own label. The specs of one line are the
    # game's words (n: English when a source lacks one).
    "Code.597a4fa1": "ff", "Code.fd64d2f5": "f", "Code.541cd4f8": "ff", "Code.61de40cd": "ff", "Code.9f72fe8d": "f",
    "Code.41cdccb6": "f", "Code.f81839cd": "vf", "Code.cb101597": "fv", "Code.21d49167": "n",
    # 10.2.7 (2026-12-29), the bags' categories, rules and tooltip: a category or group name, the text of a name rule
    # and the amount to type (its form is fixed) = f; a rule number, a count, an item level, money = v; the upgrade
    # tracks (each through L, joined "/") and the sentence of the turned-off category = t. Fishing gear: item links = v.
    # The sparkles' need: the game's own setting name = n.
    "Code.8584a326": "f", "Code.6faeda48": "f", "Code.9f4413d8": "ft", "Code.6847587a": "f", "Code.77345f4f": "t",
    "Code.2b386827": "v", "Code.2b37b16b": "v", "Code.13e409cd": "v", "Code.13e35311": "v", "Code.e42ee2b0": "f",
    "Code.0fd98c19": "f", "Code.c064e98f": "f", "Code.90bbbe52": "f", "Code.a391e06a": "v", "Code.74fb8e17": "v",
    "Code.12a19c98": "v", "Code.b41c14f2": "v", "Code.e2f1e237": "f", "Code.dc4dfc03": "f", "Code.70468ab6": "n",
    "Code.09152444": "v",
    # Not sorted on purpose (the line stays English): a spec name next to our label in one template: 1f54c5ef;
    # an action menu's name, which falls back to an English "<menu> <n>" when the player gave none: ddfab9d2
}
