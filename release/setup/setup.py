"""Vice Knight setup: puts the mod and the suit on this PC. Started by INSTALL.bat.

It finds the game and the runner by itself, downloads what is missing from the official pages (it asks once, and checks
every file), and saves a copy of each file it replaces in _vice-knight-backup.
    INSTALL.bat            everything
    INSTALL.bat mod        only the mod
    INSTALL.bat suit       only the suit
    INSTALL.bat undo       Jason's normal look again (REMOVE-SUIT.bat)
    INSTALL.bat check      only looks: is the download whole, and what is on this PC? (CHECK.bat)
A folder dropped on INSTALL.bat is used as the runner's folder.
"""
import hashlib, json, os, shutil, struct, subprocess, sys, tempfile, time, urllib.request, zipfile

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))  # the release folder: every path starts from here
J, ENV = os.path.join, os.environ
LOCAL, ROAMING, HOME = ENV.get("LOCALAPPDATA", ""), ENV.get("APPDATA", ""), os.path.expanduser("~")
RUNNERS = ("larp.exe", "larp-znver5.exe", "vodka.exe")
LIST = J(HERE, "setup", "checksums.txt")
LOADER = "vice_knight_files.dll"
CHANGED = J(HERE, "suit", "importer-1.0.6")             # three importer files the winged cape and the cowl need
TOOL = J(LOCAL, "VicePeds", "vice-knight-importer-1.0.6")  # where this setup keeps the importer's building tools
WORK = J(LOCAL, "VicePeds", "installer")                # the importer's own notes, shared with its app
GIT = "https://github.com/"
FILES = {  # name: (address, size, sha256)
    "VISE 1.1.0": (GIT + "letilav0/VISE/releases/download/v1.1.0/VISE-Runner-Bundle-1.1.0-windows-x64.zip", 19094736,
                   "332fa77015bf4265c0bed805743c5cc403760ab1f9b37d01b5d8a366fb8755df"),
    "VISE 0.9.10": (GIT + "letilav0/VISE/releases/download/v0.9.10/VISE-Runner-Bundle-0.9.10-windows-x64.zip", 17798413,
                    "41347f3544e188437c1a8f82ca8f8cfaa033301bb4f0f22086ae75ad530d2468"),
    "VicePeds Importer 1.0.6": (GIT + "FrosttysBots/VicePeds/releases/download/v1.0.6/VicePeds-Importer-1.0.6.zip", 161381235,
                                "56570fc1ad3b7bf28bb693999e83c624b5a2ab6b0bc7ec8c5dddebada77df734")}
WHY = {"VISE 1.1.0": "runs the mod", "VISE 0.9.10": "one file of it, see the README", "VicePeds Importer 1.0.6": "puts the suit on Jason",
       "Pillow": "the importer needs it"}
LUAU = "56441911c7a28698eeb5b6e52d3d7274ac346a69e27d8b42af2d6a8348f5bc17"  # vise-luau.asi of 0.9.10


class Stop(Exception):
    """A reason to stop, in plain words."""


def say(text=""):
    print(" " + text if text else "", flush=True)


def ask(text):
    try:
        return input(" " + text + " ").strip().strip('"').strip()
    except EOFError:
        return ""


def sha(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def suit_info():
    """suit.json: the model, its name and whose place it takes."""
    with open(J(HERE, "suit", "suit.json"), encoding="utf-8") as f:
        d = json.load(f)
    return J(HERE, "suit", d["model"]), d["name"], d["goes on"]


def download_problems():
    """What is missing, damaged or named differently in the release folder, against checksums.txt."""
    try:
        with open(LIST, encoding="utf-8") as f:
            want = dict(reversed(line.rstrip("\r\n").split("  ", 1)) for line in f if line.strip())
    except (OSError, ValueError):
        return ["setup/checksums.txt is missing or damaged"]
    out = []
    for rel, digest in want.items():
        path, folder = J(HERE, *rel.split("/")), HERE
        if not os.path.isfile(path):
            out.append(f"{rel} is missing")
            continue
        for part in rel.split("/"):  # Windows doesn't mind another case, other systems do
            if part not in os.listdir(folder):
                out.append(f"{rel} has other capital letters than it should")
                break
            folder = J(folder, part)
        if sha(path) != digest:
            out.append(f"{rel} is damaged or was changed")
    if not out:
        glb = suit_info()[0]
        with open(glb, "rb") as f:
            magic, _, size = struct.unpack("<4sII", f.read(12))
            doc = json.loads(f.read(struct.unpack("<I4x", f.read(8))[0]))
        if magic != b"glTF" or size != os.path.getsize(glb):
            out.append("the suit's model isn't whole")
        if any("uri" in x for k in ("buffers", "images") for x in doc.get(k, [])):
            out.append("the suit's model points to files outside it")
    return out


def game_open():
    try:
        out = subprocess.run(["tasklist", "/fo", "csv", "/nh"], capture_output=True, timeout=60).stdout.decode(errors="replace").lower()
    except (OSError, subprocess.SubprocessError):
        out = ""
    if '"' not in out:
        raise Stop("Couldn't check whether the game is open. Nothing was changed. Try again.")
    return any(f'"{g}"' in out for g in (*RUNNERS, "game_scarlett_master.exe"))


# ---------- where things are ----------
def find_runner(given="", quiet=False):
    """(the folder with the game's .exe, where VISE goes; the folder with the mods folder)"""
    def look(top):
        for folder in (top, J(top, "bin")):
            if top and any(os.path.isfile(J(folder, n)) for n in RUNNERS):
                return folder, top
        return None
    found = look(given) if given else look(J(LOCAL, "larp-more-better")) or look(J(LOCAL, "VODKA"))
    if not found and not quiet:
        say("LMB isn't in the usual place.")
        say("Not installed yet? Close this window, start the game once with LMB, then run INSTALL.bat again.")
        found = look(ask("Installed somewhere else? Drag the folder with larp.exe onto this window and press Enter:"))
    if not found:
        raise Stop("No larp.exe there. Start the game once with LMB on this PC, then run INSTALL.bat again.")
    exe, top = found
    return exe, os.path.dirname(top) if os.path.basename(os.path.normpath(top)).lower() == "bin" else top


def find_game(root, quiet=False):
    """The game folder (packs.rpf is in it). The runner and the importer wrote down where it is."""
    spots = []
    for n in ("larp-game-dir.txt", "game-dir.txt"):
        try:
            with open(J(root, n), encoding="utf-8-sig") as f:
                spots.append(f.read().strip().strip('"'))
        except (OSError, ValueError):
            pass
    for path, keys in ((J(ROAMING, "characterswap-importer", "settings.json"), ("game",)),
                       (J(ROAMING, "app.skuza.vodka", "launcher-config.json"), ("paths", "gameDir"))):
        try:
            with open(path, encoding="utf-8") as f:
                d = json.load(f)
            for k in keys:
                d = d[k]
            spots.append(d)
        except (OSError, ValueError, KeyError, TypeError):
            pass
    for again in (False, True):
        if again and quiet:
            return ""
        if again:
            spots = [ask("Drag the game folder (the one with packs.rpf in it) onto this window and press Enter:")]
        for s in spots:
            for g in (s, J(s, "game")) if isinstance(s, str) and s else ():
                if os.path.isfile(J(g, "packs.rpf")):
                    return g
    raise Stop("There is no packs.rpf there. Nothing was changed.")


# ---------- files ----------
def fetch(name, folder):
    """The official file, from the Downloads folder if it is there already. Never used unless its checksum is right."""
    url, size, want = FILES[name]
    have = J(HOME, "Downloads", url.rsplit("/", 1)[1])
    if os.path.isfile(have) and os.path.getsize(have) == size and sha(have) == want:
        say(f"{name}: already in Downloads.")
        return have
    to, got, last = J(folder, url.rsplit("/", 1)[1]), 0, -1
    try:
        with urllib.request.urlopen(url, timeout=60) as r, open(to, "wb") as f:
            for block in iter(lambda: r.read(1 << 18), b""):
                f.write(block)
                got += len(block)
                if got * 20 // size != last:
                    last = got * 20 // size
                    print(f"\r {name}: {min(100, got * 100 // size)}%   ", end="", flush=True)
        print()
    except OSError as e:
        print()
        raise Stop(f"{name} didn't download ({e}). Check the internet connection and run INSTALL.bat again.")
    if sha(to) != want:
        raise Stop(f"{name} isn't the file it should be, so it was not used. Run INSTALL.bat again.")
    return to


class Put:
    """Puts files in, and saves a copy of each one it replaces."""
    def __init__(self, top):
        self.top, self.new, self.kept = top, 0, 0
        self.backup = J(top, "_vice-knight-backup", time.strftime("%Y-%m-%d_%H-%M-%S"))

    def file(self, rel, data):
        to = J(self.top, *rel.split("/"))
        if os.path.isfile(to):
            with open(to, "rb") as f:
                if f.read() == data:
                    return
            safe = J(self.backup, *rel.split("/"))
            os.makedirs(os.path.dirname(safe), exist_ok=True)
            shutil.copy2(to, safe)
            self.kept += 1
        os.makedirs(os.path.dirname(to), exist_ok=True)
        with open(to + ".new", "wb") as f:
            f.write(data)
        os.replace(to + ".new", to)
        self.new += 1


def vise_needs(vise):
    """(the whole of VISE, only the file that runs scripts)"""
    try:
        with open(J(vise, "vise-bundle.json"), encoding="utf-8-sig") as f:
            version = tuple(int(x) for x in json.load(f)["version"].split("-")[0].split("."))
    except (OSError, ValueError, KeyError, AttributeError):
        version = ()
    whole = version < (0, 9, 10) or not all(os.path.isfile(J(vise, *n.split("/"))) for n in ("vise_core.dll", "xinput1_4.dll", "plugins/vise-vfs.asi"))
    return whole, whole or not os.path.isfile(J(vise, "plugins", "vise-luau.asi"))


def put_vise(put, whole, luau, folder):
    if whole:
        with zipfile.ZipFile(fetch("VISE 1.1.0", folder)) as z:
            for n in z.namelist():
                rel = n.split("/", 1)[1] if "/" in n else ""
                if rel in ("vise_core.dll", "xinput1_4.dll", "vise-bundle.json", "plugins/vise-vfs.asi") or \
                        rel.startswith(("profiles/", "scripts/lib/")) and not rel.endswith("/"):
                    put.file(rel, z.read(n))
        if not os.path.isfile(J(put.top, "vise.ini")):
            with open(J(HERE, "setup", "vise.ini"), "rb") as f:
                put.file("vise.ini", f.read())
    if luau:
        with zipfile.ZipFile(fetch("VISE 0.9.10", folder)) as z:
            data = z.read("VISE-Runner-Bundle-0.9.10-windows-x64/plugins/vise-luau.asi")
        if hashlib.sha256(data).hexdigest() != LUAU:
            raise Stop("vise-luau.asi isn't the file it should be, so it was not used.")
        put.file("plugins/vise-luau.asi", data)
    if whole or luau:
        say("VISE: in.")


def put_mod(put):
    src, before = J(HERE, "mod"), put.new
    for folder, _, names in os.walk(src):
        for n in names:
            with open(J(folder, n), "rb") as f:
                put.file(os.path.relpath(J(folder, n), src).replace(os.sep, "/"), f.read())
    say("Mod: in." if put.new > before else "Mod: already up to date.")


# ---------- the suit ----------
def tool_ready():
    return os.path.isfile(J(TOOL, "complete.txt"))


def put_tool(folder):
    """The importer's building tools, without its app, and with the three changed files."""
    if not tool_ready():
        with zipfile.ZipFile(fetch("VicePeds Importer 1.0.6", folder)) as z:
            top = "VicePeds Importer/resources/app/"
            for n in z.namelist():
                rel = n[len(top):]
                if n.startswith(top) and rel and not n.endswith("/") and ".." not in rel.split("/"):
                    to = J(TOOL, *rel.split("/"))
                    os.makedirs(os.path.dirname(to), exist_ok=True)
                    with z.open(n) as a, open(to, "wb") as b:
                        shutil.copyfileobj(a, b)
        with open(J(TOOL, "complete.txt"), "w") as f:
            f.write("VicePeds Importer 1.0.6, building tools only\n")
    for n in ("build.py", "wardrobe.py", "writer.py"):
        shutil.copyfile(J(CHANGED, n), J(TOOL, "tools", "zdd", n))


def importer(root, game, *args):
    """Runs the importer's install.py. True when it did what was asked."""
    env = {**ENV, "CHARACTERSWAP_WORK": WORK, "CHARACTERSWAP_GAME": game, "CHARACTERSWAP_VODKA": root}
    os.makedirs(WORK, exist_ok=True)
    os.makedirs(J(root, "mods"), exist_ok=True)
    p = subprocess.Popen([sys.executable, "-X", "utf8", J(TOOL, "tools", "zdd", "install.py"), *args], env=env,
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT, encoding="utf-8", errors="replace")
    done, why, rest = False, "", []
    for line in p.stdout:
        try:
            d = json.loads(line)
        except ValueError:
            d = None
        if not isinstance(d, dict):
            rest.append(line.rstrip())
            continue
        if d.get("text"):
            say(f"      {d['text']}")
        done, why = done or bool(d.get("done")), d.get("error") or why
    p.wait()
    if not done:
        raise Stop("The importer didn't finish, and Jason looks as he did before.\n " + (str(why) or "\n ".join(rest[-6:]) or "No reason was given."))


def check():
    """Only looks. Nothing is downloaded or changed."""
    bad = download_problems()
    say("This download")
    say("  OK       every file is there and whole" if not bad else "  PROBLEM  " + "\n            ".join(bad))
    say()
    say("This PC")
    ok = lambda good, name, no: say(f"  {'OK      ' if good else 'NOT YET '} {name}" + ("" if good else f": {no}"))
    ok("WindowsApps" not in sys.prefix + sys.executable and sys.version_info >= (3, 10), "Python", "get it from https://www.python.org/downloads/")
    ok(not pillow_missing(), "Pillow", "INSTALL.bat gets it")
    try:
        found = find_runner(quiet=True)
    except Stop:
        found = None
    ok(found, "LMB", "you bring this. Start the game once with LMB")
    if found:
        vise, root = found
        whole, luau = vise_needs(vise)
        ok(find_game(root, quiet=True), "Game folder", "you bring this. INSTALL.bat asks where it is")
        ok(not whole, "VISE", "INSTALL.bat gets it")
        ok(not luau, "VISE's script file (vise-luau.asi)", "INSTALL.bat gets it")
        n = [J(d, f) for d, _, fs in os.walk(J(HERE, "mod")) for f in fs]
        ok(all(os.path.isfile(J(vise, os.path.relpath(f, J(HERE, "mod")))) for f in n), "Vice Knight mod", "run INSTALL.bat")
        try:
            with open(J(WORK, "installed.json"), encoding="utf-8") as f:
                worn = json.load(f)["installed"]["slots"]["jason"]["name"]
        except (OSError, ValueError, KeyError, TypeError):
            worn = ""
        ok(not loaders(root), "Loader for the suit", "run INSTALL.bat")
        ok(worn == suit_info()[1] and os.path.isfile(J(root, "mods", "rpf", "packs.rpf")), "Suit on Jason", "run INSTALL.bat")
    if bad:
        raise Stop("Download the zip again and extract all of it into a new folder.")


def put_loader(root):
    """Our own loader. LMB reads the big game files in two ways, and the importer's loader sees only one of them."""
    with open(J(HERE, "setup", "loader", LOADER), "rb") as f:
        data = f.read()
    put = Put(root)
    put.file("mods/" + LOADER, data)
    if put.new:
        say("Loader: in.")


def loaders(root):
    """What is missing for the game to see the suit. Leonida Outfitters brings a loader that does the same as ours."""
    own = any(os.path.isfile(J(root, "mods", n)) for n in (LOADER, "WardrobeStudioArchives.dll"))
    return [n for n, there in ((LOADER, own), ("vicerpf_mods.dll", os.path.isfile(J(root, "mods", "vicerpf_mods.dll")))) if not there]


def pillow_missing():
    return subprocess.run([sys.executable, "-c", "import PIL.Image"], capture_output=True).returncode != 0


def main(args):
    say("Vice Knight setup, by Christfitness")
    say()
    words = ("mod", "suit", "undo", "check")
    what = next((a.lower() for a in args if a.lower() in words), "")
    given = next((a for a in args if a.lower() not in words and os.path.isdir(a)), "")
    if what == "check":
        check()
        return
    if "WindowsApps" in sys.prefix + sys.executable:
        raise Stop("This is the Microsoft Store's Python, and Windows keeps its files away from the game.\n"
                   " Get the one from https://www.python.org/downloads/ (tick \"Add python.exe to PATH\") and run this again.")
    if sys.version_info < (3, 10):
        raise Stop("This Python is too old. Get a new one from https://www.python.org/downloads/ and run this again.")
    if game_open():
        raise Stop("The game is open. Close it and run INSTALL.bat again. Nothing was changed.")
    bad = download_problems()
    if bad:
        raise Stop("This download isn't whole, so nothing was changed:\n   " + "\n   ".join(bad) + "\n Download the zip again and extract all of it into a new folder.")
    vise, root = find_runner(given)
    say(f"Runner: {root}")
    suit, mod = what in ("", "suit", "undo"), what in ("", "mod")
    game = find_game(root) if suit else ""
    if suit:
        say(f"Game:   {game}")
    whole, luau = vise_needs(vise) if mod else (False, False)
    need = [n for n, x in (("VISE 1.1.0", whole), ("VISE 0.9.10", luau), ("VicePeds Importer 1.0.6", suit and not tool_ready()),
                           ("Pillow", what in ("", "suit") and pillow_missing())) if x]
    if need:
        say()
        say("Still needed, from the official pages (GitHub, and pypi.org for Pillow):")
        for n in need:
            say(f"  - {n} ({FILES[n][1] / 1e6:.0f} MB): {WHY[n]}" if n in FILES else f"  - {n} (about 7 MB): {WHY[n]}")
        if ask("Download and install these now? (y/n)").lower() not in ("y", "yes"):
            raise Stop("Nothing was downloaded and nothing was changed.")
    say()
    with tempfile.TemporaryDirectory(prefix="vice-knight-") as folder:
        if mod:
            put = Put(vise)
            put_vise(put, whole, luau, folder)
            put_mod(put)
            if put.kept:
                say(f"     The {put.kept} files it replaced are saved in {put.backup}")
        if "Pillow" in need and subprocess.run([sys.executable, "-m", "pip", "install", "--quiet", "pillow"]).returncode:
            raise Stop("Pillow didn't install, so the suit is not in yet. Check the internet connection and run INSTALL.bat again.")
        if suit:
            put_tool(folder)
    if what == "undo":
        importer(root, game, "normal", "--slot", "jason")
        say("Jason has his normal look again.")
        return
    if suit:
        put_loader(root)
        say("Suit: building it now. This takes a few minutes. Leave this window open.")
        model, name, place = suit_info()
        importer(root, game, "install", model, "--name", name, "--slot", place)
        gone = loaders(root)
        if gone:
            raise Stop(f"mods\\{gone[0]} is missing, so the suit can't show. If Windows Security removed it, see \"If Windows removes a file\" in the README.")
        say("Suit: in.")
    if mod and not os.path.isfile(J(vise, "plugins", "vise-luau.asi")):
        raise Stop("Windows Security removed plugins\\vise-luau.asi, so the mod can't run. See \"If Windows removes a file\" in the README.")
    say()
    say("ALL DONE. Start the game with LMB and load a story save as Jason.")


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except Stop as e:
        say()
        say(f"STOPPED: {e}")
        sys.exit(1)
    except KeyboardInterrupt:
        say()
        say("Stopped.")
        sys.exit(1)
    except OSError as e:
        say()
        say(f"STOPPED: Windows didn't allow a step: {e}")
        sys.exit(1)
