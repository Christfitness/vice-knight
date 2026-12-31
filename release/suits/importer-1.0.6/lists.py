"""The game's lists of clothing pieces and of their pictures (packs/base/models/metapeds_*.zmt and metaped_textures_*.zmt).

Such a list has four tables: pieces, colour pictures, surface pictures, masks. A table is made of groups of 16 places; the name
says which group, and a byte in front of the group holds the name's low seven bits, or 0x80 when the place is empty. A row
of ours is a copy of a row the game made, with our name in it, in an empty place of its group: no list changes its length."""
import struct

FOLDER = "packs.rpf/packs/base/models/"
GROUPS = ("a", "animals", "b", "c", "cutscene_a_f", "cutscene_g_l", "cutscene_m_r", "cutscene_s_z", "d", "e", "f", "g", "h", "hair",
          "hand", "head", "head_fb", "head_fo", "head_fr", "head_mb", "head_mo", "head_mr", "j", "l", "m", "n", "p", "player", "r", "s", "t", "u", "v", "w")
PIECES, COLOURS, SURFACES, MASKS = range(4)
ROW = (0x40, 0x60, 0x60, 0x60)
ROOT = 0x1EDEE47E
SHINE, PATTERN = 0x179EB44A, 0x4CF41EF4  # what a mask has its two pictures for: metal and roughness, and a small pattern
MEAN = 0x58  # in a colour picture's row: its mean colour, red green blue 255


def checksum(data):
    h = 0x3FAC7125
    for c in memoryview(bytes(data[:-12]) + bytes(8) + bytes(data[-4:])).cast("b"):
        h = (h + c) * 1025 & 0xFFFFFFFF
        h ^= h >> 6
    h = h * 9 & 0xFFFFFFFF
    return ((h ^ h >> 11) * 32769 & 0xFFFFFFFF).to_bytes(4, "big")


class List:
    def __init__(self, data):
        d = self.d = bytearray(data)
        if d[:4] != b"PSIN" or d[-20:-16] != b"CHKS" or int.from_bytes(d[-12:-8], "big") != len(d) or d[-8:-4] != checksum(d):
            raise ValueError("a list of the game's clothes is not laid out as expected")
        end, blocks = int.from_bytes(d[4:8], "big"), []
        while d[16 + 16 * len(blocks):24 + 16 * len(blocks)] == b"\xAA" * 8:
            blocks.append(struct.unpack_from("<2I", d, 8 + 16 * len(blocks)))
        at, self.blocks = -(-(8 + 16 * len(blocks)) // 16) * 16, []
        for kind, size in blocks:
            self.blocks.append((kind, at, size))
            at = -(-(at + size) // 16) * 16
        root = [b for b in self.blocks if b[0] == ROOT]
        if len(root) != 1 or self.blocks[-1][1] + self.blocks[-1][2] > end:
            raise ValueError("a list of the game's clothes is not laid out as expected")
        self.tables = []
        for i, size in enumerate(ROW):
            here = root[0][1] + 16 * i
            groups, _, ref = struct.unpack_from("<2IQ", d, here)
            if groups & groups - 1:
                raise ValueError("a list of the game's clothes is not laid out as expected")
            place = 0
            if groups:
                block = self.blocks[(ref & 0xFFFFF) - 1]
                place = block[1] + (ref >> 20)
                if place + groups * (16 + 16 * size) > block[1] + block[2]:
                    raise ValueError("a list of the game's clothes is not laid out as expected")
            self.tables.append((here, place, groups, size))

    def places(self, table, name=None):
        """(where the byte is, where the row is) of every place, or of those in NAME's group."""
        _, at, groups, size = self.tables[table]
        for g in range(groups) if name is None else ([(name >> 7) % groups] if groups else []):
            g = at + g * (16 + 16 * size)
            for i in range(16):
                yield g + i, g + 16 + i * size

    def find(self, table, name):
        key = struct.pack("<Q", name)
        return next((row for tag, row in self.places(table) if self.d[tag] < 0x80 and self.d[row:row + 8] == key), None)

    def names(self, table):
        return [struct.unpack_from("<Q", self.d, row)[0] for tag, row in self.places(table) if self.d[tag] < 0x80]

    def room(self, table, name):
        return next((p for p in self.places(table, name) if self.d[p[0]] >= 0x80), None)

    def copy(self, table, old, new, mean=None, more=()):
        """A row for NEW, made from the one of OLD. MORE: other names in the row that change, as pairs."""
        size, row = ROW[table], self.find(table, old)
        place = self.room(table, new)
        if row is None or place is None or self.find(table, new) is not None:
            raise ValueError("a list of the game's clothes has no place for a row of ours")
        text = bytes(self.d[row:row + size])
        if text.count(struct.pack("<Q", old)) != 2:
            raise ValueError("a row of the game's clothes lists is not laid out as expected")
        for a, b in ((old, new), *more):
            text = text.replace(struct.pack("<Q", a), struct.pack("<Q", b))
        self.d[place[1]:place[1] + size] = text
        if mean:
            self.d[place[1] + MEAN:place[1] + MEAN + 4] = bytes((*mean, 255))
        self.d[place[0]] = new & 0x7F
        here = self.tables[table][0]
        struct.pack_into("<I", self.d, here + 4, struct.unpack_from("<I", self.d, here + 4)[0] + 1)

    def mask(self, row):
        """Where a mask's two pictures are named, when it has these two and nothing else names the same place."""
        if self.d[row + 0x50:row + 0x54] != b"\2\0\2\0":
            return None
        ref = struct.unpack_from("<Q", self.d, row + 0x48)[0]
        n, at = (ref & 0xFFFFF) - 1, ref >> 20
        if not 0 <= n < len(self.blocks) or at + 32 > self.blocks[n][2]:
            return None
        at += self.blocks[n][1]
        a, _, b, _ = struct.unpack_from("<4Q", self.d, at)
        return at if (a, b) == (SHINE, PATTERN) else None

    def take_mask(self, name, shine, pattern):
        """The mask NAME, which nothing uses, gets these two pictures. False when it isn't fit for that."""
        row = self.find(MASKS, name)
        at = self.mask(row) if row is not None else None
        others = [self.mask(r) for tag, r in self.places(MASKS) if self.d[tag] < 0x80 and r != row]
        if at is None or any(o is not None and abs(o - at) < 32 for o in others):
            return False
        struct.pack_into("<4Q", self.d, at, SHINE, shine, PATTERN, pattern)
        return True

    def done(self):
        self.d[-8:-4] = checksum(self.d)
        return bytes(self.d)
