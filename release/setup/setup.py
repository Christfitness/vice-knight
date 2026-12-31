"""Vice Knight setup: puts the mod, the wardrobe and the two suits on this PC. Started by INSTALL.bat.

It finds the game and the runner by itself, and saves a copy of each file it replaces in _vice-knight-backup. Everything it
puts in lies in setup/downloads: the official files, unchanged. It needs no internet. Only if one of them is missing there, it
asks once and gets it from its official page. Python with Pillow lies in setup/python.
    INSTALL.bat            everything
    INSTALL.bat mod        only the mod
    INSTALL.bat wardrobe   only the wardrobe (Leonida Outfitters, by its own installer)
    INSTALL.bat suit       only the two suits, by setup_suits.py beside this file
    INSTALL.bat small      only the suits, with smaller pictures for the 1970s one (SUIT-SMALLER-PICTURES.bat)
    INSTALL.bat back       the suit that was in before (SUIT-BACK.bat)
    INSTALL.bat undo       Jason's normal look again (REMOVE-SUIT.bat)
    INSTALL.bat remove     takes the mod out again, into _vice-knight-backup (REMOVE-MOD.bat). The suits and the wardrobe stay
    INSTALL.bat check      only looks: is the download whole, and what is on this PC? (CHECK.bat)
A folder dropped on INSTALL.bat is used as the runner's folder.
"""
import hashlib, json, os, re, shutil, struct, subprocess, sys, tempfile, time, urllib.request, zipfile

VERSION = "1.4.0"
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))  # the release folder: every path starts from here
J, ENV = os.path.join, os.environ
LOCAL, ROAMING, HOME = ENV.get("LOCALAPPDATA", ""), ENV.get("APPDATA", ""), os.path.expanduser("~")
RUNNERS = ("larp.exe", "larp-znver5.exe", "vodka.exe")
LIST = J(HERE, "setup", "checksums.txt")
SUITS = J(HERE, "setup", "setup_suits.py")              # builds the two suits, a setup of its own
OURS = J(LOCAL, "Vice Knight")                          # the wardrobe's own installer stays here: its Uninstall.bat is needed to take it off
LEONIDA, HOOK = "Leonida Outfitters 2.3.3", "ViceHook 0.33.0"
PACK = J(HERE, "setup", "downloads")                    # the official files, they come with this download
GIT = "https://github.com/"
FILES = {  # name: (address, size, sha256)
    "VISE 1.1.0": (GIT + "letilav0/VISE/releases/download/v1.1.0/VISE-Runner-Bundle-1.1.0-windows-x64.zip", 19094736,
                   "332fa77015bf4265c0bed805743c5cc403760ab1f9b37d01b5d8a366fb8755df"),
    "VISE 0.9.10": (GIT + "letilav0/VISE/releases/download/v0.9.10/VISE-Runner-Bundle-0.9.10-windows-x64.zip", 17798413,
                    "41347f3544e188437c1a8f82ca8f8cfaa033301bb4f0f22086ae75ad530d2468"),
    HOOK: (GIT + "0x000NULL/vicehook/releases/download/v0.33.0/ViceHook-0.33.0-windows-x64.zip", 17366308,
           "fe1a0c6b2d06091e6fbbc8fbf82490d1c0173b8677d25c5ce14e82376d687aa3"),
    LEONIDA: (GIT + "SirReborn/leonida-outfitters/releases/download/v2.3.3/leonida-outfitters-2.3.3.zip", 68477846,
              "549951d3646dcfb0a84a92f73d7995dc58cfe124fcbcac2d7172ddbda24e6688")}
WHY = {LEONIDA: "the wardrobe, by SirReborn", HOOK: "loads the wardrobe", "VISE 1.1.0": "runs the mod", "VISE 0.9.10": "one file of it, see the README",
       "Pillow": "the importer needs it"}
# of the importer only its building tools come with this download, the same files as in the official zip. setup_suits.py uses them
TOOLS = "setup/downloads/VicePeds-Importer-1.0.6-tools.zip"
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


def models():
    """suits.json: the suits' .glb files."""
    with open(J(HERE, "suits", "suits.json"), encoding="utf-8") as f:
        for x in json.load(f)["suits"]:
            for n in x.get("files", [""]):
                path = J(HERE, "suits", x["model"], n) if n else J(HERE, "suits", x["model"])
                if path.endswith(".glb"):
                    yield path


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
        for glb in models():
            with open(glb, "rb") as f:
                magic, _, size = struct.unpack("<4sII", f.read(12))
                doc = json.loads(f.read(struct.unpack("<I4x", f.read(8))[0]))
            if magic != b"glTF" or size != os.path.getsize(glb):
                out.append(f"the model {os.path.basename(glb)} isn't whole")
            if any("uri" in x for k in ("buffers", "images") for x in doc.get(k, [])):
                out.append(f"the model {os.path.basename(glb)} points to files outside it")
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
def packed(name):
    """Where the file lies in this download, "" when it isn't there. Never used unless its checksum is right."""
    url, _, want = FILES[name]
    path = J(PACK, url.rsplit("/", 1)[1])
    return path if os.path.isfile(path) and sha(path) == want else ""


def fetch(name, folder):
    """The official file: from this download, else from the Downloads folder, else from its page. Never used unless its checksum is right."""
    url, size, want = FILES[name]
    if packed(name):
        return packed(name)
    have = J(HOME, "Downloads", url.rsplit("/", 1)[1])
    if os.path.isfile(have) and os.path.getsize(have) == size and sha(have) == want:
        say(f"{name}: already in Downloads.")
        return have
    to, got, last = J(folder, url.rsplit("/", 1)[1]), 0, -1
    if os.path.isfile(to) and sha(to) == want:  # this run has it already
        return to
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
            os.chmod(to, 0o666)  # a write-protected file would stop the setup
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


def draws(vise):
    """How VISE is told to handle its drawing beside frame generation: the value in vise.ini, "" when it isn't there."""
    try:
        with open(J(vise, "vise.ini"), "rb") as f:
            m = re.search(rb"(?im)^[ \t]*frame_gen_compat[ \t]*=[ \t]*\"?([a-z]*)", f.read())
    except OSError:
        return ""
    return m[1].decode().lower() if m else ""


def put_drawing(put):
    """The grapple line is drawn by VISE. Beside frame generation VISE leaves its drawing off, unless another mod asks for it
    or this setting says so."""
    if not os.path.isfile(J(put.top, "vise.ini")):
        with open(J(HERE, "setup", "vise.ini"), "rb") as f:
            put.file("vise.ini", f.read())
    if draws(put.top) in ("off", "safe"):  # safe: somebody chose that by hand
        return
    with open(J(put.top, "vise.ini"), "rb") as f:
        old = f.read()
    new, n = re.subn(rb"(?im)^([ \t]*frame_gen_compat[ \t]*=)[^\r\n]*", rb"\1 off", old, count=1)
    if not n:
        new, n = re.subn(rb"(?im)^((?:\xef\xbb\xbf)?[ \t]*\[vise\][^\r\n]*)(\r?\n|\Z)", rb"\1\n# keeps VISE's drawing on, for the grapple line\nframe_gen_compat = off\n", old, count=1)
    put.file("vise.ini", new if n else b"[vise]\nframe_gen_compat = off\n\n" + old)


def mod_files():
    """Every file of the mod: its place in the runner's folder, and where it lies in this download."""
    src = J(HERE, "mod")
    for folder, _, names in os.walk(src):
        for n in sorted(names):
            yield os.path.relpath(J(folder, n), src).replace(os.sep, "/"), J(folder, n)


def mod_differs(vise):
    """The files of the mod that aren't in the runner's folder as they are in this download."""
    return [rel for rel, path in mod_files() if not os.path.isfile(J(vise, *rel.split("/"))) or sha(J(vise, *rel.split("/"))) != sha(path)]


def put_mod(put):
    before = put.new
    for rel, path in mod_files():
        with open(path, "rb") as f:
            put.file(rel, f.read())
    bad = mod_differs(put.top)
    if bad:
        raise Stop(f"{len(bad)} files of the mod didn't stay in, the first one is {bad[0]}. If Windows Security removed it, see \"If Windows removes a file\" in the README.")
    n = sum(1 for _ in mod_files())
    say(f"Mod: in, {n} files, all checked." if put.new > before else f"Mod: already up to date, {n} files.")


def put_settings(put):
    """The menu settings of my main PC, only on a PC that has none yet."""
    rel = "scripts/.data/batman_menu.json"
    if not os.path.isfile(J(put.top, *rel.split("/"))):
        with open(J(HERE, "settings", "batman_menu.json"), "rb") as f:
            put.file(rel, f.read())
        say("Menu settings: the ones from my main PC. Change them in the game as you like.")


def take_out(top):
    """Takes the mod out again: every file of it goes into _vice-knight-backup, nothing is deleted. Suits, wardrobe, VISE and the mod's saved settings stay."""
    safe, n, folders = J(top, "_vice-knight-backup", time.strftime("%Y-%m-%d_%H-%M-%S") + "_taken-out"), 0, set()
    for rel, path in mod_files():
        at = J(top, *rel.split("/"))
        if os.path.isfile(at) and (not rel.endswith("/vehiclehandling.zmt") or sha(at) == sha(path)):  # other car mods have a file of that name too
            os.makedirs(os.path.dirname(J(safe, *rel.split("/"))), exist_ok=True)
            shutil.move(at, J(safe, *rel.split("/")))
            n += 1
        parts = rel.split("/")[:-1]
        shared = 2  # scripts, scripts/lib, mods/stream and mods/platform belong to everybody
        if parts[0] == "scripts" and parts[1:2] != ["lib"]:
            shared = 1
        folders.update("/".join(parts[:i]) for i in range(shared + 1, len(parts) + 1))
    for f in sorted(folders, key=len, reverse=True):  # only our own folders, and only when they are empty
        try:
            os.rmdir(J(top, *f.split("/")))
        except OSError:
            pass
    say(f"The mod is out: {n} files moved to {safe}" if n else "The mod isn't there, so there was nothing to take out.")


# ---------- the wardrobe ----------
def is_vises(path):
    """True for VISE's stand-in for ViceHook.dll."""
    try:
        with open(path, "rb") as f:
            return b"vise_compat_vicehook_init" in f.read()
    except OSError:
        return False


def same(a, b):
    return os.path.normcase(os.path.abspath(a.strip())) == os.path.normcase(os.path.abspath(b))


def wardrobe_in(vise, root):
    """True when Leonida Outfitters is installed here, and whole."""
    mods = J(root, "mods")
    try:
        with open(J(mods, "WardrobeStudio-setup-state.json"), encoding="utf-8") as f:
            d = json.load(f)
        pack = J(d["game"], "pack", "wardrobe000", "content.xml")
    except (OSError, ValueError, KeyError, TypeError):
        return False
    return not d.get("unfinished") and os.path.isfile(pack) and os.path.isfile(J(mods, "WardrobeStudioArchives.dll")) and \
        any(os.path.isfile(J(x, "WardrobeStudio.asi")) for x in (mods, J(vise, "plugins"))) and \
        any(os.path.isfile(J(x, "ViceHook.dll")) for x in (mods, vise))


def put_back(root):
    """Two files are lent to the wardrobe's installer. This takes them away again, also after a run that was cut off."""
    note = J(root, "_vice-knight-lent.json")
    try:
        with open(note, encoding="utf-8") as f:
            lent = json.load(f)
    except (OSError, ValueError):
        return
    for path, was in lent.items():
        if was is not None:
            with open(path, "w", encoding="utf-8") as f:
                f.write(was)
        elif os.path.isfile(path):
            os.remove(path)
    os.remove(note)


def lend(vise, root, game, folder):
    """The wardrobe's installer sees VISE by the ViceHook.dll beside larp.exe, and the game by game-dir.txt. LMB 0.9.1 needs neither,
    and that ViceHook.dll would get in the way of the real one in the game. So both are there only while the installer runs."""
    lent, dll, txt, now = {}, J(vise, "ViceHook.dll"), J(root, "game-dir.txt"), None
    try:
        with open(txt, encoding="utf-8-sig") as f:
            now = f.read()
    except (OSError, ValueError):
        pass
    if not os.path.isfile(dll):
        with zipfile.ZipFile(fetch("VISE 1.1.0", folder)) as z:
            data = z.read("VISE-Runner-Bundle-1.1.0-windows-x64/ViceHook.dll")
        lent[dll] = None
    if now is None or not same(now.strip().strip('"') or ".", game):
        lent[txt] = now
    with open(J(root, "_vice-knight-lent.json"), "w", encoding="utf-8") as f:
        json.dump(lent, f)
    if dll in lent:
        with open(dll, "wb") as f:
            f.write(data)
    if txt in lent:
        with open(txt, "w", encoding="utf-8") as f:
            f.write(game)


def answer(text, mods, game):
    """The answer to a question of the wardrobe's installer, "" when it is one for the player."""
    lines = [x for x in text.replace("\r", "").split("\n") if x.strip()]
    q = lines[-1].strip()
    if q.startswith(("Start?", "Build now?", "Go on with the install?", "Install for it anyway?")) or "Is the game closed?" in q:
        return "y"
    if q.startswith("Put these files in place?"):
        return "" if "ANOTHER MOD" in text else "y"
    if q.startswith("Is this right?"):
        return "y" if len(lines) > 1 and same(lines[-2], game) else ""
    if q.startswith("Type the number"):
        number = ""
        for x in lines[:-1]:
            m = re.match(r"  (\d+)\. (.*)", x)
            if m:
                number = m[1]
                if "Which version do you want?" in text and re.match(r"Wardrobe Studio( |$)", m[2]):
                    return number
            elif number and x.startswith("     ") and ("Which one do you play with?" in text or "Found:" in text) and same(x, mods):
                return number
    return ""


def run_wardrobe(home, mods, game):
    """Runs the installer of Leonida Outfitters, unchanged, and answers its questions. "" when it is done, else why it stopped."""
    asks = re.compile(r"(\[y/n\]|Type the number:|or press Enter for \d+:|Path:|full path here:|press Enter\.) $")
    code = "mbcs" if os.name == "nt" else "utf-8"
    p = subprocess.Popen([J(home, "setup", "python", "python.exe"), "-I", "-B", J(home, "setup", "easy.py"), "install", "--plain"], cwd=home,
                         env={**ENV, "LARP_MODS_DIR": mods}, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    everything, text, shown = "", "", 0
    with open(J(OURS, "wardrobe-setup.log"), "w", encoding="utf-8") as log:
        while True:
            block = os.read(p.stdout.fileno(), 65536)
            if not block:
                break
            block = block.decode(code, "replace")
            log.write(block)
            log.flush()
            everything, text = everything + block, text + block
            steps = re.findall(r"Step (\d+) of (\d+): ([^\r\n]+)[\r\n]", text)
            for n, of, title in steps[shown:]:
                say(f"      {n} of {of}: {title}")
            shown = len(steps)
            if asks.search(text):
                a = answer(text, mods, game)
                if not a:
                    say()
                    say("The wardrobe's installer asks:")
                    say("\n ".join(text.replace("\r", "").strip("\n").split("\n")[-25:]))
                    a = ask("Your answer:")
                log.write(a + "\n")
                text, shown = "", 0
                try:
                    p.stdin.write((a + os.linesep).encode(code, "replace"))
                    p.stdin.flush()
                except OSError:
                    break
    if p.wait() == 0:
        return ""
    m = re.search(r"STOPPED(?: by an error)?:? ?([^\r\n]*)", everything)
    return (m[1].strip() if m else "") or "it closed by itself"


def put_wardrobe(vise, root, game, folder):
    """Leonida Outfitters, by its own installer. "" when it is in, else why it isn't. The suit and the gadgets work without it."""
    mods, home = J(root, "mods"), J(OURS, "leonida-outfitters-2.3.3")
    say("Wardrobe: building it now, from your own game files. This takes a few minutes.")
    os.makedirs(mods, exist_ok=True)
    if not any(os.path.isfile(J(x, "ViceHook.dll")) for x in (mods, vise)):
        with zipfile.ZipFile(fetch(HOOK, folder)) as z:
            Put(root).file("mods/ViceHook.dll", z.read("bin/ViceHook.dll"))
    shutil.rmtree(home, ignore_errors=True)
    with zipfile.ZipFile(fetch(LEONIDA, folder)) as z:
        z.extractall(home)
    try:
        lend(vise, root, game, folder)
        why = run_wardrobe(home, mods, game)
    finally:
        put_back(root)
    if not why and not wardrobe_in(vise, root):
        why = "a file of it is missing. If Windows Security removed it, see \"If Windows removes a file\" in the README"
    if not why:
        say("Wardrobe: in.")
    return why


# ---------- the suits ----------
def suits(what, root, game=""):
    """Both suits, by setup_suits.py, the same one that made them on my main PC. 0 done, 1 stopped and nothing changed, 2 changed but not complete."""
    os.makedirs(OURS, exist_ok=True)
    env = {**ENV, "SUITS_LOG": ENV.get("SUITS_LOG") or J(OURS, "suits-log.txt"), "VICE_KNIGHT_GAME": game}
    return subprocess.run([sys.executable, "-X", "utf8", SUITS, what, "nopause", root], env=env).returncode


def check(given=""):
    """Only looks. Nothing is downloaded or changed."""
    bad = download_problems()
    say(f"This download, version {VERSION}")
    say("  OK       every file is there and whole" if not bad else "  PROBLEM  " + "\n            ".join(bad))
    say()
    say("This PC")
    ok = lambda good, name, no: say(f"  {'OK      ' if good else 'NOT YET '} {name}" + ("" if good else f": {no}"))
    ok("WindowsApps" not in sys.prefix + sys.executable and sys.version_info >= (3, 10), "Python", "get it from https://www.python.org/downloads/")
    ok(not pillow_missing(), "Pillow", "INSTALL.bat gets it")
    try:
        found = find_runner(given, quiet=True)
    except Stop:
        found = None
    ok(found, "LMB", "you bring this. Start the game once with LMB. Is it in another folder? Drag that folder onto CHECK.bat")
    if found:
        vise, root = found
        whole, luau = vise_needs(vise)
        ok(find_game(root, quiet=True), "Game folder", "you bring this. INSTALL.bat asks where it is")
        ok(not whole, "VISE", "INSTALL.bat gets it")
        ok(not luau, "VISE's script file (vise-luau.asi)", "INSTALL.bat gets it")
        ok(draws(vise) in ("off", "safe"), "VISE's drawing, for the grapple line", "run INSTALL.bat")
        ok(wardrobe_in(vise, root), "Wardrobe (Leonida Outfitters)", "INSTALL.bat gets it")
        differs = mod_differs(vise)
        ok(not differs, f"Vice Knight mod {VERSION}, all {sum(1 for _ in mod_files())} files", f"{len(differs)} are missing or from another version, run INSTALL.bat" + "".join(f"\n              {x}" for x in differs[:5]))
        say()
        suits("check", root)
    if bad:
        raise Stop("Download the zip again and extract all of it into a new folder.")


def pillow_missing():
    return subprocess.run([sys.executable, "-c", "import PIL.Image"], capture_output=True).returncode != 0


def main(args):
    say(f"Vice Knight {VERSION} setup, by Christfitness")
    say()
    only_suits = ("suit", "small", "back", "undo")
    words = ("mod", "wardrobe", *only_suits, "remove", "check")
    what = next((a.lower() for a in args if a.lower() in words), "")
    given = next((a for a in args if a.lower() not in words and os.path.isdir(a)), "")
    if what == "check":
        check(given)
        return
    if "WindowsApps" in sys.prefix + sys.executable:
        raise Stop("This is the Microsoft Store's Python, and Windows keeps its files away from the game.\n"
                   " Get the one from https://www.python.org/downloads/ (tick \"Add python.exe to PATH\") and run this again.")
    if sys.version_info < (3, 10):
        raise Stop("This Python is too old. Get a new one from https://www.python.org/downloads/ and run this again.")
    if game_open():
        raise Stop("The game is open. Close it and run this again. Nothing was changed.")
    # Python and the official files it can get from their pages, all of the rest has to be here and whole
    bad = [x for x in download_problems() if not x.startswith(("setup/python/", "setup/downloads/")) or x.startswith(TOOLS)]
    if bad:
        raise Stop("This download isn't whole, so nothing was changed:\n   " + "\n   ".join(bad) + "\n Download the zip again and extract all of it into a new folder.")
    vise, root = find_runner(given)
    say(f"Runner: {root}")
    if what == "remove":
        take_out(vise)
        say("The suits and the wardrobe are still in. For Jason's normal look: REMOVE-SUIT.bat")
        return
    put_back(root)
    suit, mod = what in ("", *only_suits), what in ("", "mod")
    dress = what in ("", "wardrobe") and any(os.path.isfile(J(vise, n)) for n in RUNNERS[:2])  # tested with LMB only
    game = find_game(root) if suit or dress else ""
    if game:
        say(f"Game:   {game}")
    whole, luau = vise_needs(vise)
    if what == "wardrobe" and whole:
        raise Stop("VISE isn't here yet, and the wardrobe needs it. Run INSTALL.bat for everything.")
    have = dress and wardrobe_in(vise, root)
    dress = dress and not have
    hook = {n: os.path.isfile(J(x, "ViceHook.dll")) for n, x in (("mods", J(root, "mods")), ("vise", vise))}
    need = [n for n, x in (("VISE 1.1.0", mod and whole or dress and not hook["vise"]), ("VISE 0.9.10", mod and luau),
                           (HOOK, dress and not any(hook.values())), (LEONIDA, dress),
                           ("Pillow", suit and pillow_missing())) if x and (n == "Pillow" or not packed(n))]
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
            put_drawing(put)
            put_mod(put)
            put_settings(put)
            if put.kept:
                say(f"     What it replaced is saved in {put.backup}")
        why = put_wardrobe(vise, root, game, folder) if dress else ""
        if why:
            say(f"Wardrobe: NOT in. {why[0].upper() + why[1:]}")
        elif have:
            say("Wardrobe: already there, left as it is.")
        if "Pillow" in need and subprocess.run([sys.executable, "-m", "pip", "install", "--quiet", "pillow"]).returncode:
            raise Stop("Pillow didn't install, so the suits are not in yet. Check the internet connection and run INSTALL.bat again.")
    if suit:
        say()
        code = suits({"": "suits", "suit": "suits"}.get(what, what), root, game)
        say()
        if code == 1:
            raise Stop(("the mod is in, but the suits are not. " if mod else "") + "The reason is in the lines above. The suit from before is untouched.")
        if code:
            raise Stop(("the mod is in, but the suits aren't complete. " if mod else "the suits aren't complete. ") + "The reason is in the lines above. SUIT-BACK.bat brings back the suit from before.")
        if what in ("back", "undo"):
            return
    if mod and not os.path.isfile(J(vise, "plugins", "vise-luau.asi")):
        raise Stop("Windows Security removed plugins\\vise-luau.asi, so the mod can't run. See \"If Windows removes a file\" in the README.")
    if why:
        raise Stop("everything is in except the wardrobe (Leonida Outfitters). You can play: the suits, the cars and the gadgets work without it.\n"
                   f" To try the wardrobe again, run INSTALL.bat again. What its installer said is in {J(OURS, 'wardrobe-setup.log')}")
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
