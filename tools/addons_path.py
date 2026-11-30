"""Where the tools read the other addons from (docs/LESSONS7.md lesson 58). The only file that names the game's
AddOns folder (tools/test_addons_path.py checks).

addons_dir(): $UADD_ADDONS_DIR when set, else the pin (local/addons-pinned/, made by tools/pin_addons.py), else
the live game folder, with a note once that there is no pin (a fresh clone still works).
live_dir():   always the live game folder (tools/pin_addons.py copies from it; drift.py compares the pin with it).
pin_dir():    the pin of this checkout, else of the main checkout this copy came from: a git worktree (.git is a
              file), or the pre-push hook's temp copy (its .git/objects/info/alternates names the main
              checkout's objects). None when there is none.

Why: the owner updates the addons in the game every day. Checks that read the live folder failed after each
update, even for work tested and fine; they read the pinned copies the work was tested against, and a newer
addon in the game is a note (python3 tools/drift.py), never a failed push.
"""
import os
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
PIN = Path("local") / "addons-pinned"
LIVE_DIRS = ["/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns",
             "C:/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns",
             "/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns"]
_noted = []


def live_dir():
    """The game's AddOns folder (the first that exists, else the WSL path)."""
    return next((d for d in LIVE_DIRS if os.path.isdir(d)), LIVE_DIRS[0])


def _common_git_dir(root):
    """The checkout's git dir shared by its worktrees, or None."""
    g = root / ".git"
    if g.is_dir():
        return g
    try:
        line = g.read_text(encoding="utf-8").strip()
    except OSError:
        return None
    if not line.startswith("gitdir:"):
        return None
    gd = (root / line[len("gitdir:"):].strip()).resolve()
    cd = gd / "commondir"
    try:
        return (gd / cd.read_text(encoding="utf-8").strip()).resolve()
    except OSError:
        return gd


def roots(root=None):
    """This checkout's root, then the main checkout's (a worktree, the hook's temp copy), each once."""
    root = Path(root or REPO)
    out = [root]
    common = _common_git_dir(root)
    if common is not None:
        out.append(common.parent)
        try:
            alt = (common / "objects" / "info" / "alternates").read_text(encoding="utf-8").splitlines()
        except OSError:
            alt = []
        out += [Path(a.strip()).parent.parent for a in alt if a.strip()]   # <main>/.git/objects -> <main>
    seen, uniq = set(), []
    for r in out:
        key = os.path.normcase(str(r.resolve()))
        if key not in seen:
            seen.add(key)
            uniq.append(r)
    return uniq


def pin_dir(root=None):
    """The pin folder (Path), or None when there is none."""
    return next((r / PIN for r in roots(root) if (r / PIN).is_dir()), None)


def own_pin_dir(root=None):
    """Where tools/pin_addons.py writes: the main checkout's pin (the last root found), so every copy finds it."""
    return roots(root)[-1] / PIN


def addons_dir():
    """$UADD_ADDONS_DIR, else the pin, else the live game folder (a note once). A str."""
    env = os.environ.get("UADD_ADDONS_DIR")
    if env:
        return env
    pin = pin_dir()
    if pin is not None:
        return str(pin)
    if not _noted:
        _noted.append(1)
        print("note: no addon pin (local/addons-pinned/): reading the live game folder. "
              "Make one: python3 tools/pin_addons.py", file=sys.stderr)
    return live_dir()
