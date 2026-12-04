"""What each %s slot of an EllesmereUI template holds (tools/eui_rules.py has the letters and the rules). Keys only:
Code.<hash> of the template. Made from a look at each call site (file, line) of the Lf / format call, first-landing
groups S1-S3, A01-A18, P1 (2026-12-04). One letter per slot in order (a %d slot gets v); a positional %2$s slot is
the letter at position 2. v value (number, money, link, clock), f a name the player (or the game's friends, gear sets,
profiles, categories) gives, n a game name (zone, spell, item, class, profession: the line stays English), t another
text of ours that went through L, u a duration made by the game in English units.
Not yet looked at: the templates of the later groups (O0-O6): their unmarked slots make the line stay English
(`python3 tools/eui_rules.py` counts them).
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
    # Not sorted on purpose (the line stays English): a list joined with ", " (one part may be ours, another English:
    # a half line), a name glued with its styles, a spec name next to our label in one template, a bar label with a
    # raw key fallback, a style or zone name not looked at, a saved backup label: b5520707 235b0f50 1f54c5ef 9513c5f0
    # 6850e5b7 561c1023 b8bbdc8f 672f99ef 9da743af a036dd45 641dda70 e05ab5ae 1b5fc8c4 5c2f5a06 ec15e47e 5d24161c
    # 73b04a52 a7a62b74 762fd023
}
