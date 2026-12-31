"""Vice Knight, the two suits: puts Batman Classic and the 1970s suit on this PC. Needs no internet. Started by setup.py.

    setup_suits.py            both suits at once, changed in the menu while playing
    setup_suits.py small      the same, with the 1970s suit's pictures half as large (2048 instead of 4096)
    setup_suits.py classic    only Classic
    setup_suits.py back       the suit that was in before
    setup_suits.py undo       Jason's normal look
    setup_suits.py check      only looks
A folder given with it is used as the runner's folder.

What it says is also written to the file that SUITS_LOG names: setup.py makes that suits-log.txt in %LOCALAPPDATA%\\Vice Knight.

Exit code: 0 done, 1 stopped and nothing changed, 2 something changed but it isn't complete (SUIT-BACK.bat goes back).
"""
import glob, hashlib, json, os, re, shutil, struct, subprocess, sys, tempfile, threading, time, zipfile

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))  # the release folder: every path starts from here
J, ENV = os.path.join, os.environ
LOCAL, ROAMING, HOME = ENV.get("LOCALAPPDATA", ""), ENV.get("APPDATA", ""), os.path.expanduser("~")
RUNNERS = ("larp.exe", "larp-znver5.exe", "vodka.exe")
LIST = J(HERE, "setup", "checksums.txt")
LOADER = "vice_knight_files.dll"
CHANGED = J(HERE, "suits", "importer-1.0.6")            # eight importer files: the cape, the cowl, the second suit
TOOL = J(LOCAL, "VicePeds", "vice-knight-importer-1.0.6-suits")  # where this setup keeps the importer's building tools
WORK = J(LOCAL, "VicePeds", "installer")                # the importer's own notes, shared with its app
PACK = J(HERE, "setup", "downloads")
# of the importer only its building tools come with this, the same files as in the official zip
TOOLS = ("VicePeds-Importer-1.0.6-tools.zip", "1076727966198a534b694d77489a8db47eede2f4bec95ab4eda5ab68a66fb455")
T0 = time.time()


class Stop(Exception):
    """A reason to stop, in plain words. Nothing was changed."""


class Half(Exception):
    """Something was changed, and it isn't complete."""


def say(text=""):
    print(" " + text if text else "", flush=True)
    note(text)


def note(text):
    """A line for suits-log.txt only."""
    if ENV.get("SUITS_LOG"):
        try:
            with open(ENV["SUITS_LOG"], "a", encoding="utf-8") as f:
                f.write(text + "\n")
        except OSError:
            pass


def pictures(root, when):
    """How the pictures of both suits lie in the file that is in the game now: four lines. False when one lies in a place of the
    wrong kind, None when it can't be told."""
    sys.dont_write_bytecode = True
    if CHANGED not in sys.path:
        sys.path.insert(0, CHANGED)
    import second
    try:
        pair = PAIR_1
        if worn() != BOTH_1:
            with open(J(WORK, PAIRS), encoding="utf-8") as f:
                pair = json.load(f)[worn()]
        rows, right = second.stored(J(root, "mods", "rpf", *FILES_IN[1].split("/")), pair)
    except (OSError, KeyError, IndexError, ValueError, struct.error) as e:
        note(f"The suits' pictures {when}: not known ({type(e).__name__})")
        return None
    say(f"The suits' pictures {when}: " + ("each lies in a place of its kind" if right else "one lies in a place of the WRONG kind"))
    for row in rows:
        note("   " + row)
    return right


def clock():
    n = int(time.time() - T0)
    return f"{n // 60}:{n % 60:02d}"


def step(text):
    say(f"[{clock()}] {text}")


ASK = "nopause" not in [a.lower() for a in sys.argv[1:]]  # started by another installer: never wait for an answer


def ask(text):
    if not ASK:
        return ""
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


def suits():
    """suits.json: every suit with its model. A model that isn't whole stops everything before it starts."""
    with open(J(HERE, "suits", "suits.json"), encoding="utf-8") as f:
        d = json.load(f)
    out = {}
    for x in d["suits"]:
        path = J(HERE, "suits", x["model"])
        for n, want in (x["files"].items() if "files" in x else [("", x["sha256"])]):  # a finished suit is a folder
            if not os.path.isfile(J(path, n) if n else path) or sha(J(path, n) if n else path) != want:
                raise Stop(f"suits/{x['model']}{'/' + n if n else ''} is missing or damaged, so nothing was changed.")
        out[x["id"]] = {**x, "path": path}
    return out


def mark_suits(vise, which):
    """Tells the script which suits are really in: scripts/lib/batman_suits_installed.luau."""
    put = Put(vise)
    if os.path.isfile(J(vise, "scripts", "batman_grapple_glide.luau")):  # not when the mod was taken out
        with open(J(HERE, "suits", "lib", "batman_suits.luau"), "rb") as f:
            put.file("scripts/lib/batman_suits.luau", f.read())
    both = len(which) > 1  # alone, a suit sits on every pair of trousers
    rows = "".join(f"    {i} = {{ rig = {x['rig']}" + (f", on = \"{x['on']}\"" if both and x.get("on") else "") + " },\n" for i, x in which.items())
    put.file("scripts/lib/batman_suits_installed.luau", f"-- written by the suit setup: the suits that are in the game's files now\nreturn {{\n{rows}}}\n".encode())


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
        say("Not installed yet? Close this window, start the game once with LMB, then run this again.")
        found = look(ask("Installed somewhere else? Drag the folder with larp.exe onto this window and press Enter:"))
    if not found:
        raise Stop("No larp.exe there. Start the game once with LMB on this PC, then run this again.")
    exe, top = found
    return exe, os.path.dirname(top) if os.path.basename(os.path.normpath(top)).lower() == "bin" else top


def find_game(root, quiet=False):
    """The game folder (packs.rpf is in it). The runner and the importer wrote down where it is."""
    spots = [ENV.get("VICE_KNIGHT_GAME", "")]  # setup.py has found it already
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
def tools_zip():
    path = J(PACK, TOOLS[0])
    return path if os.path.isfile(path) and sha(path) == TOOLS[1] else ""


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


# ---------- the suit ----------
def tool_ready():
    return all(os.path.isfile(J(TOOL, *n.split("/"))) for n in ("complete.txt", "external/vicerpf/target/release/vicerpf.exe",
               "build/modloader/Release/vicerpf_mods.dll", "tools/data/names.txt", "tools/data/kits.json", "tools/zdd/install.py"))


def put_tool():
    """The importer's building tools, without its app, and with our changed files."""
    if not tool_ready():
        with zipfile.ZipFile(tools_zip()) as z:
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
    for n in ("build.py", "install.py", "lists.py", "progress.py", "second.py", "store.py", "wardrobe.py", "writer.py"):
        shutil.copyfile(J(CHANGED, n), J(TOOL, "tools", "zdd", n))


def importer(root, game, *args, second=None):
    """Runs the importer's install.py. True when it did what was asked."""
    env = {**ENV, "CHARACTERSWAP_WORK": WORK, "CHARACTERSWAP_GAME": game, "CHARACTERSWAP_VODKA": root,
           "PATH": J(HERE, "setup", "python") + os.pathsep + ENV.get("PATH", "")}  # its programs need vcruntime140.dll, it lies there
    env.pop("CHARACTERSWAP_SECOND", None)
    if second:
        env["CHARACTERSWAP_SECOND"] = second
    os.makedirs(WORK, exist_ok=True)
    os.makedirs(J(root, "mods"), exist_ok=True)
    how_far = env["CHARACTERSWAP_PROGRESS"] = J(WORK, "progress.txt")
    if os.path.isfile(how_far):
        os.remove(how_far)
    env["TEMP"] = env["TMP"] = J(WORK, "temp")  # what is only needed while building, in one place that can be cleared
    clean()
    os.makedirs(env["TEMP"], exist_ok=True)
    p = subprocess.Popen([sys.executable, "-X", "utf8", J(TOOL, "tools", "zdd", "install.py"), *args], env=env,
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT, encoding="utf-8", errors="replace")
    done, why, rest, last, alive = False, "", [], [time.time()], [True]

    def still():  # a line now and then on how far it is, so that nobody thinks it hangs
        while alive[0]:
            time.sleep(1)
            if alive[0] and time.time() - last[0] > 6:
                last[0] = time.time()
                try:
                    with open(how_far, encoding="utf-8") as f:
                        text = f.read()
                except (OSError, ValueError):
                    text = ""
                step("      " + (text or "still working, leave this window open"))
    threading.Thread(target=still, daemon=True).start()
    try:
        for line in p.stdout:
            try:
                d = json.loads(line)
            except ValueError:
                d = None
            if not isinstance(d, dict):
                rest.append(line.rstrip())
                continue
            if d.get("text"):
                last[0] = time.time()
                if d.get("step") == "pictures":  # what only helps when something looks wrong
                    note("   " + d["text"])
                else:
                    step("  " + (STEPS.get(d.get("step")) or d["text"]))
            done, why = done or bool(d.get("done")), d.get("error") or why
    finally:
        alive[0] = False
    p.wait()
    clean()
    if not done:
        raise Stop("The importer didn't finish: " + (str(why) or "\n ".join(rest[-6:]) or "no reason was given."))


def clean():
    """What a window closed in the middle left behind of our temporary files. Before tonight they lay in Windows' own folder for
    such files, in one with a name like tmp12345678: only one that holds the game's outfit files is ours."""
    shutil.rmtree(J(WORK, "temp"), ignore_errors=True)
    for d in glob.glob(J(glob.escape(WORK), "tmp????????")):
        shutil.rmtree(d, ignore_errors=True)
    for d in glob.glob(J(glob.escape(tempfile.gettempdir()), "tmp????????")):
        if os.path.isdir(d) and any("player_story000_01.zkit" in files for _, _, files in os.walk(d)):
            shutil.rmtree(d, ignore_errors=True)


STEPS = {"textures": "step 1 of 5: the pictures", "model": "step 2 of 5: the models and the clothes list", "pack": "step 3 of 5: packing the game's files (the longest step)",
         "recover": None, "check": "step 4 of 5: reading everything back", "install": "step 5 of 5: putting it in place"}


def present(root):
    """The files of the suit that is in now, by size and time: to see afterwards that a stop left them alone."""
    out = {}
    for rel in FILES_IN:
        try:
            x = os.stat(J(root, "mods", "rpf", *rel.split("/")))
            out[rel] = (x.st_size, x.st_mtime_ns)
        except OSError:
            pass
    return out


FILES_IN = ("packs.rpf", "data/ttdb/peds/ttdb_peds_3_3.ttpf")


def room(game, root):
    """Building needs room for one more copy of the two game files, one more of the picture file, plus 1 GB."""
    need = sum(os.path.getsize(J(game, *r.split("/"))) for r in (*FILES_IN, FILES_IN[1]) if os.path.isfile(J(game, *r.split("/")))) + (1 << 30)
    for folder in {LOCAL, root}:
        free = shutil.disk_usage(folder).free
        if free < need:
            raise Stop(f"Drive {os.path.splitdrive(os.path.abspath(folder))[0] or folder} has {free / 2**30:.1f} GB free, and this needs {need / 2**30:.1f} GB for a few minutes. Make room and run it again.")
    return need


def new_cape(vise):
    """The new suits need the script that moves their cape."""
    try:
        with open(J(vise, "scripts", "batman_grapple_glide.luau"), "rb") as f:
            return b"batman_cape" in f.read() and os.path.isfile(J(vise, "scripts", "lib", "batman_cape.luau"))
    except OSError:
        return False


def worn():
    try:
        with open(J(WORK, "installed.json"), encoding="utf-8") as f:
            return json.load(f)["installed"]["slots"]["jason"]["name"]
    except (OSError, ValueError, KeyError, TypeError):
        return ""


def check(given=""):
    """Only looks. Nothing is changed."""
    have = suits()
    say("  OK        the models of " + " and ".join(x["name"] for x in have.values()))
    ok = lambda good, name, no: say(f"  {'OK      ' if good else 'NOT YET '}  {name}" + ("" if good else f": {no}"))
    vise, root = find_runner(given, quiet=True)
    ok(find_game(root, quiet=True), "game folder", "the setup asks where it is")
    ok(new_cape(vise), "the new cape script", "run INSTALL.bat")
    ok(worn() in NAMES_, f"suit on Jason ({worn() or 'none'})", "run INSTALL.bat")
    ok(os.path.isfile(J(root, "mods", "rpf", "packs.rpf")), "its files in mods\\rpf", "run INSTALL.bat")
    ok(not loaders(root), "the loader for the suit", "run INSTALL.bat")
    ok(os.path.isfile(J(vise, "scripts", "lib", "batman_suits_installed.luau")), "the script knows the suits", "run INSTALL.bat")
    if worn() in (BOTH, BOTH_1, BOTH_2):
        pictures(root, "now")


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


PAIR_1 = ("d8f33892eb755347", "e110626cb8c4f517")  # where BOTH_1 has the 1970s suit's pictures on his PC
PAIRS = "vice-knight-pictures.json"  # where the later ones have theirs
# names of their own, so that "back" can bring back what was in before: BOTH_1 has the 1970s suit on his T-shirt, BOTH_2 on
# trousers with small pictures
BOTH, BOTH_2, BOTH_1 = "Batman Classic and 1970s (3)", "Batman Classic and 1970s (2)", "Batman Classic and 1970s"
NAMES_ = (BOTH, "Batman Classic v12", "Batman 1970s", BOTH_1, BOTH_2)


def marks(name, have):
    """What the script has to know when the suit NAME is in the game's files."""
    shirt = {i: {k: v for k, v in x.items() if k != "on"} for i, x in have.items()}
    return {BOTH: have, BOTH_2: have, BOTH_1: shirt, NAMES_[1]: {"classic": have["classic"]}, NAMES_[2]: {"seventies": have["seventies"]}}.get(name)


def main(args):
    say("Vice Knight by Christfitness: the two suits, Classic and 1970s")
    say()
    words = ("suits", "small", "classic", "seventies", "back", "undo", "check")
    what = next((a.lower() for a in args if a.lower() in words), "suits")
    if what == "small":
        os.environ["CHARACTERSWAP_SECOND_SIZE"] = "2048"
    if what in ("small", "seventies"):  # the 1970s suit alone on every pair of trousers: no longer needed
        what = "suits"
    given = next((a for a in args if a.lower() not in words and os.path.isdir(a)), "")
    if what == "check":
        check(given)
        return
    if game_open():
        raise Stop("The game is open. Close it and run this again.")
    step("looking at the files of this download")
    have = suits()
    if pillow_missing():
        raise Stop("The Python that comes with this is damaged (Pillow is missing).")
    if not tool_ready() and not tools_zip():
        raise Stop("setup\\downloads\\" + TOOLS[0] + " is missing or damaged.")
    vise, root = find_runner(given)
    game = find_game(root)
    say(f"       Game:   {game}")
    say(f"       Runner: {root}")
    if what in ("suits", "classic") and not new_cape(vise):
        raise Stop("The new cape script isn't on this PC yet (scripts\\lib\\batman_cape.luau). With the old script the new capes tear apart in the glide.\n Run INSTALL.bat for everything.")
    before, files = worn(), present(root)
    say(f"       On Jason now: {before or 'nothing from here'}")
    if before in (BOTH, BOTH_1, BOTH_2) and what == "suits":
        pictures(root, "before")
    if marks(before, have) and os.path.isfile(J(vise, "scripts", "lib", "batman_suits_installed.luau")):
        mark_suits(vise, marks(before, have))  # as it should be, also when the window was closed in the middle last time
    try:
        if what not in ("back", "undo"):
            room(game, root)
        step("getting the building tools ready")
        put_tool()
        if what == "undo":
            importer(root, game, "normal", "--slot", "jason")
            mark_suits(vise, {})
        elif what == "back":
            importer(root, game, "swap")
            mark_suits(vise, marks(worn(), have) or {"classic": {"rig": 1}})
        else:
            step("building " + ("both suits" if what == "suits" else have[what]["name"]) + ". This takes two to four minutes. Leave this window open. If you close it, the suits you have now stay.")
            if what == "suits":
                importer(root, game, "install", have["classic"]["path"], "--name", BOTH, "--slot", "jason", second=have["seventies"]["path"])
                mark_suits(vise, have)
                with open(J(WORK, "last_build.txt"), encoding="utf-8", errors="replace") as f:
                    found = re.findall(r"item .*pictures ([0-9a-f]{16}) and ([0-9a-f]{16})", f.read())
                if found:
                    with open(J(WORK, PAIRS), "w", encoding="utf-8") as f:
                        json.dump({BOTH: found[-1]}, f)
            else:
                importer(root, game, "install", have[what]["path"], "--name", NAMES_[1] if what == "classic" else NAMES_[2], "--slot", "jason")
                mark_suits(vise, {what: have[what]})
            put_loader(root)
    except (Stop, OSError, KeyboardInterrupt) as e:
        why = str(e) if isinstance(e, Stop) else "you closed it" if isinstance(e, KeyboardInterrupt) else f"Windows didn't allow a step: {e}"
        if present(root) == files:
            raise Stop(why + "\n The suit that was in before is untouched: " + (before or "none"))
        raise Half(why + "\n The game's files did change. To get the suit from before back: SUIT-BACK.bat")
    if what == "suits" and pictures(root, "after") is False:
        raise Half("The suits are in, but the 1970s suit's pictures lie in the wrong place. To get the suit from before back: SUIT-BACK.bat")
    gone = loaders(root) if what != "undo" else []
    if gone:
        raise Half(f"The suits are in, but mods\\{gone[0]} is missing, so they can't show. Windows Security may have removed it.")
    say()
    say(f"DONE after {clock()}. On Jason now: {worn() or 'his normal look'}." + (f" Before: {before}, kept. To bring it back: SUIT-BACK.bat" if before and before != worn() and what != "undo" else ""))


if __name__ == "__main__":
    code = 0
    note("")
    note("===== " + time.strftime("%Y-%m-%d %H:%M:%S") + "  " + " ".join(sys.argv[1:]))
    try:
        main(sys.argv[1:])
    except Half as e:
        say()
        say(f"NOT FINISHED: {e}")
        code = 2
    except Stop as e:
        say()
        say(f"STOPPED, nothing was changed: {e}")
        code = 1
    except KeyboardInterrupt:
        say()
        say("STOPPED, nothing was changed.")
        code = 1
    except OSError as e:
        say()
        say(f"STOPPED, nothing was changed: Windows didn't allow a step: {e}")
        code = 1
    sys.exit(code)
