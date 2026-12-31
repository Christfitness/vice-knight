"""A second suit beside the first, carried the same way: by trousers. ITEM is a pair of men's trousers without a print, cut like
the ones Jason wears; it leaves the first suit's carrier for a kit of its own. No kit of his has the carrier's layout, so one
of two women's cargo trousers that nobody wears gives its place: its variants get the carrier's values one for one, only the
piece and the two pictures are the second suit's. Its own three items draw the other cargo trousers. Values only: no list
changes its length.

The T-shirt that carried it before stays as the first suit leaves all his tops: it draws nothing. Its kit names a second piece
(46E1A048, "..._cull_00"), which trousers don't have.

Runs after wardrobe.redirect and wardrobe.hide_target, so the first suit's part stays as it is."""
import array
import concurrent.futures
import hashlib
import json
import os
import re
import struct

import lists
import progress
import wardrobe

ITEM = "C6EBD502"
KITS = ("89C8B24A", "09B23223")  # pantscargo_fr1_011 and _012: one carries the suit, the other takes over its items
# models of his that no kit names, and the T-shirt's. The first one that nothing names is written over
PIECES = ("player_story000_01_pantscargo_mr1_000_regular_mw_long_full", "player_story000_01_pantsjeans_mr1_000_slim_mw_long_full",
          "player_story000_01_tshirtsports_mr1_001_regular_cc_un_short_full")
FIRST = "player_story000_01_pantswork_mr1_000_regular_mw_long_full"  # the first suit's
NAMES64 = {
    "player_story000_01_pantscargo_mr1_000_regular_mw_long_full": "cd5780a4ac1a2d67",
    "player_story000_01_pantscargo_mr1_000_regular_mw_long_full+hi": "3fbcd2065f9a2ff5",
    "player_story000_01_pantscargo_mr1_000_regular_mw_long_full+lo": "2bcf35bf23bc6375",
    "player_story000_01_pantsjeans_mr1_000_slim_mw_long_full": "137dc687380fc7c8",
    "player_story000_01_pantsjeans_mr1_000_slim_mw_long_full+hi": "34abe4d90113b80a",
    "player_story000_01_pantsjeans_mr1_000_slim_mw_long_full+lo": "46e73358f928e5ea",
    "player_story000_01_tshirtsports_mr1_001_regular_cc_un_short_full": "746e32f8a42a1c8e",
    "player_story000_01_tshirtsports_mr1_001_regular_cc_un_short_full+hi": "e2b7fdb0d82aaa1b",
    "player_story000_01_tshirtsports_mr1_001_regular_cc_un_short_full+lo": "bd332804cbe38b1a",
    "player_story000_01_pantswork_mr1_000_regular_mw_long_full": "a6b57d3c5ceb75c2",
    "player_story000_01_pantswork_mr1_000_regular_mw_long_full+hi": "789f38988f98d365",
    "player_story000_01_pantswork_mr1_000_regular_mw_long_full+lo": "f76e42c92614bf70",
}
TSHIRT = "342E9BDC"  # the kit that names the last one: his, and its items draw nothing
PLAIN, PRINT = "00000000", "D9F1087B"
CATEGORY, PALETTE = "_0xB53667BE", "_0x5ECF9331"
TAGS = ("3A57A0FC", "A9473AB4")  # men's, and which kind of trousers


def swapped(name):
    return bytes.fromhex(name)[::-1].hex()


def named(zkits, names):
    """Those of NAMES (numbers) that a character's outfit file names, in either order of the bytes: one look at every file."""
    want = {n: n for n in names} | {int.from_bytes(n.to_bytes(8, "little"), "big"): n for n in names}
    out = set()
    for i, data in enumerate(zkits):
        if i % 50 == 0:
            progress.tell(f"what the outfit files name: file {i:,}")
        for start in (0, 4):
            out |= {want[x] for x in want.keys() & set(array.array("Q", data[start:start + (len(data) - start) // 8 * 8]))}
    return out


def masks_of(text):
    """name of a mask -> the kits of the clothes list that name it."""
    out, kit = {}, None
    for line in text.split("\n"):
        if line.startswith("          " + wardrobe.ID):
            kit = line.strip()[len(wardrobe.ID):-len("</_0x65121749>")].upper()
        m = re.match(r'\s*<_0x9D1000D8 hex="1">([0-9a-f]{16})<', line)
        if m and m[1] != "0" * 16:
            out.setdefault(int(swapped(m[1]), 16), set()).add(kit)
    return out


def choose(text, seen, shared):
    """(kit, the kit that takes over its items, piece): the first of each that no character's outfit file names (SEEN)."""
    kits = [k for k in KITS if k not in shared]
    if len(kits) < 1 or ITEM in shared:
        raise ValueError("others wear the clothes that were meant for the second suit")
    free = [p for p in PIECES if swapped(NAMES64[p]) not in text or p == PIECES[-1]]
    free = [p for p in free if int(NAMES64[p], 16) not in seen]
    if not free:
        raise ValueError("others wear the pieces that were meant for the second suit")
    return kits[0], next(k for k in KITS if k != kits[0]), free[0]


def second_kit(text, colour, normal, mask, kit, other, piece):
    """The clothes list in which ITEM shows the second suit, and hides his body like the first suit does."""
    lines = text.split("\n")
    recs, looks = wardrobe.records(lines)
    if recs[wardrobe.CARRIER][1] != wardrobe.HIDER:
        raise ValueError("the second suit goes in after the first one")
    if ITEM not in recs or recs[ITEM][1] != wardrobe.CARRIER or looks[ITEM][1] != PLAIN:
        raise ValueError(f"the trousers {ITEM} are not among the first suit's")
    if any(k not in recs for k in KITS):
        raise ValueError("the kit for the second suit is missing")

    def hang(k, parent):
        i = recs[k][0]
        lines[i] = re.sub(r"0x[0-9A-Fa-f]{8}<", f"0x{parent}<", lines[i])
    for k in [k for k, (_, parent) in recs.items() if parent == kit]:
        hang(k, other)
    hang(kit, wardrobe.HIDER)
    hang(ITEM, kit)
    # the variants: line for line the first suit's, with the piece and the two pictures of the second
    (a, a_end), (b, b_end) = wardrobe.record(lines, wardrobe.CARRIER), wardrobe.record(lines, kit)
    own = {"_0x41ACF8EB": NAMES64[piece], "_0xEAD733FC": colour, "_0xD689B17F": normal, "_0x9D1000D8": mask}
    done, n = dict.fromkeys(own, 0), 2
    while not lines[a + n].startswith("          <" + CATEGORY):
        m = re.match(r'\s*<(_0x[0-9A-F]{8}) hex="1">([0-9a-f]{16})<', lines[a + n])
        if re.sub(r">[^<]+<", "><", lines[a + n]) != re.sub(r">[^<]+<", "><", lines[b + n]):
            raise ValueError(f"kit {kit} is not laid out like the first suit's")
        lines[b + n] = lines[a + n]
        if m and m[1] in own:
            lines[b + n] = lines[a + n].replace(m[2], swapped(own[m[1]]))
            done[m[1]] += 1
        n += 1
    if set(done.values()) != {2}:
        raise ValueError(f"kit {kit} is not laid out as expected: {done}")
    # the plain values after them (category, colour range, tints, look): the same as well
    while not lines[a + n].startswith("          <_0x12F85293"):
        if lines[a + n].split(">")[0] != lines[b + n].split(">")[0]:
            raise ValueError(f"kit {kit} is not laid out like the first suit's")
        lines[b + n] = lines[a + n]
        n += 1

    def tag(k):
        i, end = wardrobe.record(lines, k)
        return {t: j + 2 for j in range(i, end) for t in TAGS if lines[j] == f"              <_0x6098A50E>0x{t}</_0x6098A50E>"}
    theirs, ours = tag(wardrobe.CARRIER), tag(kit)
    for t in TAGS:
        lines[ours[t]] = lines[theirs[t]]
    for k in (ITEM, kit, wardrobe.HIDER):  # nothing on the way from the item to the body may lay a print over the suit
        i, end = wardrobe.record(lines, k)
        if any(f"0x{PRINT}<" in x for x in lines[i:end]):
            raise ValueError(f"{k} lays a print over the second suit")
    return "\n".join(lines)


FILES = ("near.glb", "middle.glb", "far.glb", "pictures.json", "colour.bin", "normal.bin")
# a mask of the game's that is dull all over and takes no light away, and the second picture of it, which is no pattern
PLAIN_MASK, NO_PATTERN = 0x35F347B69EB6AC27, 0x6BAE5CB272322C12


def pictures(folder, size):
    """The second suit's pictures as the game's store takes them: what store.add wants, without the names, and their mean
    colours: its colours, its surface and, when the folder has one, its shine. SIZE: 4096, or 2048, which is the same without
    the largest level."""
    with open(os.path.join(folder, "pictures.json"), encoding="utf-8") as f:
        info = json.load(f)
    out, have = [], [what for what in ("colour", "normal", "shine") if what in info]
    for what in have:
        chunks, left = [], info[what]["size"]
        with open(os.path.join(folder, what + ".bin"), "rb") as f:
            for largest, unpacked, packed in info[what]["chunks"]:  # the largest level a chunk belongs to
                data = f.read(packed)
                if largest <= size:
                    chunks.append((unpacked, data))
        out.append((min(size, left), info[what]["dxgi"], chunks))
    return out, [tuple(info[what]["mean"]) for what in have]


def own_names(what, taken, room):
    """A name of ours for a picture: in his store 3 (its last two bits say so), not TAKEN, and with a place in the list."""
    for i in range(4096):
        name = int.from_bytes(hashlib.sha256(f"vice knight 1970s {what} {i}".encode()).digest()[:8], "little") | 3
        if name not in taken and room(name):
            return name
    raise ValueError("the game's lists have no place for the 1970s suit's pictures")


def rows(cat, piece, mean, masks):
    """Our pictures and our piece in the game's own lists, as the first suit's stand there. CAT(path) gives a file of the game.
    A mask says how dull a place is and how much light gets there, for the layout of its own garment: the first suit's, a
    shirt's, would lie over this suit in the wrong places. So this suit names the game's plain one. With a shine picture of
    our own, one of MASKS, which nobody shows any more, gets it instead. Returns the names of the pictures (the third is None
    without such a mask), the name of the mask, the changed lists {path: bytes} and what was found, in words."""
    found, words = {}, []
    progress.tell("the game's lists of clothes pictures")

    def take(path):
        try:
            return path, cat(path)
        except RuntimeError:  # there is no list for that group
            return path, None
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        for path, data in pool.map(take, (f"{lists.FOLDER}metaped_textures_{group}.zmt" for group in lists.GROUPS)):
            if data:
                found[path] = lists.List(data)
    if not found:
        raise ValueError("the game's lists of clothes pictures are not where they should be")
    show = {lists.COLOURS: "colour", lists.SURFACES: "surface", lists.MASKS: "mask"}

    def where(name):
        return [(path, table) for path, x in found.items() for table in show if x.find(table, name) is not None]
    for what, name in (("Classic colour", wardrobe.COLOUR), ("Classic normal", wardrobe.NORMAL), ("mask of both", wardrobe.SHINE),
                       ("1970s colour before", "d8f33892eb755347"), ("1970s normal before", "e110626cb8c4f517")):
        at = where(int(name, 16))
        words.append(f"{what:20s} {name}  " + (", ".join(f"{show[k]} in {p.rsplit('_', 1)[1][:-4]}" for p, k in at) or "in no list"))
    changed, names = {}, []
    for what, table, like, m in (("colour", lists.COLOURS, wardrobe.COLOUR, mean), ("normal", lists.SURFACES, wardrobe.NORMAL, None)):
        like = int(like, 16)
        here = next((p for p, k in where(like) if k == table), None)
        if here is None:  # the first suit's is in no list and it is drawn right: then ours needs no row either
            names.append(own_names(what, names, lambda n: not where(n)))
            continue
        name = own_names(what, names, lambda n: found[here].room(table, n) and not where(n))
        found[here].copy(table, like, name, m)
        changed[here] = found[here]
        names.append(name)
        words.append(f"1970s {what} now{'':8s} {name:016x}  {what if what == 'colour' else 'surface'} in {here.rsplit('_', 1)[1][:-4]}, a copy of Classic's row")
    shine, mask = own_names("shine", names, lambda n: not where(n)) if masks else None, None
    for name in sorted(masks):
        here = next((p for p, k in where(name) if k == lists.MASKS), None)
        if here and len(where(name)) == 1 and found[here].take_mask(name, shine, NO_PATTERN):
            changed[here], mask = found[here], name
            names.append(shine)
            words.append(f"1970s mask now{'':6s} {name:016x}  mask in {here.rsplit('_', 1)[1][:-4]}, with our shine picture {shine:016x}")
            break
    else:
        names.append(None)
        mask = PLAIN_MASK if where(PLAIN_MASK) else int(wardrobe.SHINE, 16)
        words.append(f"1970s mask now{'':6s} {mask:016x}  " + ("a plain one of the game's" if mask == PLAIN_MASK else "Classic's") + (f", none of {len(masks)} unused ones fits" if masks else ""))
    for what, name in (("Classic's mask", int(wardrobe.SHINE, 16)), ("the plain mask", PLAIN_MASK), ("the 1970s mask", mask)):
        for path, x in found.items():
            row = x.find(lists.MASKS, name)
            at = x.mask(row) if row is not None else None
            if row is not None:
                words.append(f"{what} {name:016x} shows " + (" and ".join("%016x" % n for n in struct.unpack_from("<4Q", x.d, at)[1::2]) if at is not None else "pictures of another kind"))
    path = lists.FOLDER + "metapeds_player.zmt"
    pieces, like, ours = lists.List(cat(path)), int(NAMES64[FIRST], 16), int(NAMES64[piece], 16)
    if pieces.find(lists.PIECES, ours) is None:
        pieces.copy(lists.PIECES, like, ours, more=[(int(NAMES64[FIRST + s], 16), int(NAMES64[piece + s], 16)) for s in ("+hi", "+lo")])
        changed[path] = pieces
        words.append(f"the piece {piece} was in no list: a row like Classic's is in now")
    else:
        words.append(f"the piece {piece} is in the game's list")
    return names, mask, {p: x.done() for p, x in changed.items()}, words


def facts(text, kit, piece, folder):
    """Both suits side by side as the game will read them, in words: for the log, to judge the light by."""
    from zdd import Geometry, Res
    lines, out = text.split("\n"), []
    recs = wardrobe.records(lines)[0]
    for who, k in (("Classic", wardrobe.CARRIER), ("1970s", kit)):
        a, b = wardrobe.record(lines, k)
        rec = "\n".join(lines[a:b])
        field = lambda f: sorted({swapped(x) for x in re.findall(rf'<_0x{f} hex="1">([0-9a-f]{{16}})<', rec)})
        out.append(f"{who} kit {k} under {recs[k][1]}: {rec.count('_0x41ACF8EB hex')} variants, piece {' '.join(field('41ACF8EB'))}, colour {' '.join(field('EAD733FC'))}, "
                   f"surface {' '.join(field('D689B17F'))}, mask {' '.join(field('9D1000D8'))}, more slots {' '.join(field('7DEBA6F8')) or 'none'}, a second piece: {'YES' if '46E1A048' in rec else 'no'}")
    for who, name in (("Classic", FIRST), ("1970s", piece)):
        for level in ("+hi", "", "+lo"):
            with open(os.path.join(folder, name + level + ".zdd"), "rb") as f:
                d = f.read()
            r = Res(d[16:], struct.unpack_from("<I", d, 8)[0])
            for dr, _ in r.drawables():
                tell = []
                for lo in (0x50, 0x58, 0x60, 0x68):
                    at = r.v(dr + lo)
                    for m in (r.models(at) if at is not None else None) or []:
                        g = Geometry(r, r.v(r.v(m + 8)))
                        tell.append(f"{g.nverts} points {g.ntris} triangles, flags {bytes(r.d[m + 0x30:m + 0x38]).hex()}")
                out.append(f"{who} model {level or 'base'}: {'; '.join(tell)}; changes at {', '.join('%.1f' % r.f32(dr + 0x70 + 4 * i) for i in range(3))} m, passes {r.u32(dr + 0x80):x}, "
                           f"box {' '.join('%.2f' % r.f32(dr + 0x30 + 4 * i) for i in (0, 1, 2, 4, 5, 6))}")
    return out


def store(path):
    """name -> (width, height, how it is stored) of every picture in a texture store. Stored: the first word's top four bits and
    the second word, which holds the format in bits 3 to 9."""
    with open(path, "rb") as f:
        head = f.read(8 << 20)
    at = head.find(b"ETPF")
    n = struct.unpack_from("<I", head, at + 8)[0]
    out = {}
    for i in range(n):
        a, b, c, d = struct.unpack_from("<4I", head, at + 16 + 16 * i)
        out["%016x" % struct.unpack_from("<Q", head, at + 16 + 16 * n + 8 * i)[0]] = ((a & 0x3FFF) + 1, (a >> 14 & 0x3FFF) + 1, (a >> 28, b))
    return out


FORMATS = {71: "BC1", 72: "BC1 sRGB", 77: "BC3", 78: "BC3 sRGB", 80: "BC4", 83: "BC5", 95: "BC6H", 98: "BC7", 99: "BC7 sRGB"}


COLOURS, SURFACES = (72, 99), (71, 98)  # sRGB for the colours, linear for the surfaces; BC1 like Classic's before BC7


def kind(p):
    """The format's number, and whether it is one plain square picture with all its levels."""
    size, high, (more, b) = p
    return b >> 3 & 127, size == high >= 512 and b >> 10 & 0x7FF == 0 and b >> 21 & 3 == 1 and b >> 24 & 15 < 4 and more + (b & 7) >= size.bit_length() - 2


def stored(path, pair):
    """How the pictures of both suits are stored, in four lines, and whether each lies in a place of its kind: colours in sRGB,
    surfaces in a linear one. BC1 or BC7 is the same to the game, the archive tool writes the format of the place."""
    have = store(path)
    keys, right = (wardrobe.COLOUR, wardrobe.NORMAL, *pair), True
    out = []
    for what, k, good in zip(("Classic colour", "Classic normal", "1970s colour", "1970s normal"), keys, (COLOURS, SURFACES) * 2):
        fine = k in have and kind(have[k])[0] in good and kind(have[k])[1]
        right = right and fine
        out.append(f"{what:14s} {k}  " + (f"{have[k][0]} x {have[k][1]}  {FORMATS.get(kind(have[k])[0], '?')} ({kind(have[k])[0]})  levels {have[k][2][0] + (have[k][2][1] & 7)}  "
                   f"word {have[k][2][1]:08x}  {'right' if fine else 'WRONG'}" if k in have else "is not there"))
    return out, right


def mean_of(dds):
    """The mean colour of a picture taken out of a finished store as DDS: of its 64 x 64 level, decoded by Pillow."""
    import io
    from PIL import Image, ImageStat
    with open(dds, "rb") as f:
        d = f.read()
    wide, count, fmt = struct.unpack_from("<I", d, 16)[0], struct.unpack_from("<I", d, 28)[0], struct.unpack_from("<I", d, 128)[0]
    at = 148
    for i in range(count):
        w = max(1, wide >> i)
        size = (-(-w // 4)) ** 2 * (8 if fmt in (71, 72) else 16)
        if w == 64:
            head = bytearray(d[:148])
            struct.pack_into("<3I", head, 12, w, w, size)
            struct.pack_into("<I", head, 28, 1)
            struct.pack_into("<I", head, 128, {72: 71, 99: 98}.get(fmt, fmt))
            return ImageStat.Stat(Image.open(io.BytesIO(bytes(head) + d[at:at + size])).convert("RGB")).mean
        at += size
    raise ValueError("a picture without its smaller levels")
