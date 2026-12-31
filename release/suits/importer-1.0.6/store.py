"""Adds pictures of our own, under names of our own, to one of the game's picture stores (.ttpf).

A store is a table of chunks, an index (a description of 16 bytes and a name of 8 for every picture, in the order of the
names) and the chunks. A new picture's chunks go after the last one; every chunk that was there keeps its bytes and its place
within a 4 KiB page, and every picture that was there its description."""
import os
import struct
import zlib

import progress

PAGE = 4096
ZLIB = 8


class Store:
    def __init__(self, path):
        self.path = path
        with open(path, "rb") as f:
            top = f.read(16)
            if top[:4] != b"RDS5":
                raise ValueError("not a picture store")
            n = struct.unpack_from("<I", top, 4)[0]
            self.words = list(struct.unpack(f"<{n}Q", f.read(8 * n)))
            self.first = self.offset(self.words[1])
            f.seek(0)
            self.head = f.read(self.first)
        self.at = (self.words[0] & 0xFFFFFFFF) << 8
        if self.head[self.at:self.at + 4] != b"ETPF" or self.offset(self.words[-1]) != os.path.getsize(path):
            raise ValueError("the picture store is not laid out as expected")
        self.count = struct.unpack_from("<I", self.head, self.at + 8)[0]
        d = self.at + 16
        self.descs = [self.head[d + 16 * i:d + 16 * i + 16] for i in range(self.count)]
        self.names = list(struct.unpack_from(f"<{self.count}Q", self.head, d + 16 * self.count))

    @staticmethod
    def offset(word):
        return (word & 0xFFFFFF) << 8

    @staticmethod
    def page(word):
        return word >> 30 & 0x3FFFFF

    def chunks(self, name):
        """The words of a picture's chunks: from its page to the next picture's, or the end."""
        start = struct.unpack_from("<I", self.descs[self.names.index(name)], 8)[0] & 0x1FFFFF
        after = min([p for p in (struct.unpack_from("<I", d, 8)[0] & 0x1FFFFF for d in self.descs) if p > start] + [self.page(self.words[-1])])
        return [i for i in range(1, len(self.words) - 1) if start <= self.page(self.words[i]) < after]

    def data(self, name):
        """A picture's bytes as they lie in the game's memory. Only for zlib and stored chunks."""
        out = b""
        with open(self.path, "rb") as f:
            for i in self.chunks(name):
                a, b = self.words[i], self.words[i + 1]
                f.seek(self.offset(a))
                raw = f.read(self.offset(b) - self.offset(a) - (a >> 52))
                kind = a >> 26 & 15
                if kind not in (0, ZLIB):
                    raise ValueError("a chunk of another kind")
                out += zlib.decompress(raw) if kind == ZLIB else raw[:(self.page(b) - self.page(a)) * PAGE]
        return out


def describe(size, dxgi, page):
    """The description of a square picture with all its levels down to 4 x 4, in 64 KiB tiles, as the first suit's have it."""
    return struct.pack("<4I", size - 1 | size - 1 << 14 | size.bit_length() - 5 << 28, 0x00200003 | dxgi << 3, page, 0)


def add(source, target, pictures):
    """TARGET = the store SOURCE with PICTURES: (name, size, dxgi, [(bytes it unpacks to, zlib data)])."""
    st = Store(source)
    if any(p[0] in st.names for p in pictures):
        raise ValueError("a picture of that name is in the store already")
    more = sum(len(p[3]) for p in pictures)
    count = len(st.words) + more
    at = -(-(16 + 8 * count + 16) // 256) * 256  # the game reads 16 bytes past the table
    page, entries = st.page(st.words[-1]), list(zip(st.names, st.descs))
    for name, size, dxgi, chunks in pictures:
        entries.append((name, describe(size, dxgi, page)))
        if any(n % PAGE for n, _ in chunks):
            raise ValueError("a chunk that isn't whole pages")
        page += sum(n for n, _ in chunks) // PAGE
    entries.sort()
    head = bytearray(st.head[:16]).ljust(at, b"\0") + st.head[st.at:st.at + 16]
    struct.pack_into("<I", head, at + 8, len(entries))
    head += b"".join(d for _, d in entries) + struct.pack(f"<{len(entries)}Q", *(n for n, _ in entries)) + st.head[st.at + 16 + 24 * st.count:]
    grown = -(-max(0, len(head) - st.first) // PAGE) * PAGE
    head = head.ljust(st.first + grown, b"\0")
    words = [st.words[0] & ~0xFFFFFFFF | at >> 8] + [w + (grown >> 8) for w in st.words[1:-1]]
    pos, page = st.offset(st.words[-1]) + grown, st.page(st.words[-1])
    for *_, chunks in pictures:
        for size, data in chunks:
            words.append(-len(data) % 256 << 52 | page << 30 | ZLIB << 26 | pos >> 8)
            pos += len(data) + -len(data) % 256
            page += size // PAGE
    words.append(st.words[-1] & ~0x000FFFFFC0FFFFFF | page << 30 | pos >> 8)
    if pos >= 1 << 32 or page >= 1 << 21 or len(entries) > 0xFFFF:
        raise ValueError("the picture store would get too big for the game")
    struct.pack_into("<I", head, 4, len(words))
    struct.pack_into("<Q", head, 8, struct.unpack_from("<Q", head, 8)[0] & ~0xFFFFFFFFFF | page * PAGE)
    struct.pack_into(f"<{len(words)}Q", head, 16, *words)
    with open(source, "rb") as f, open(target, "wb") as out:
        out.write(head)
        f.seek(st.first)
        whole = st.offset(st.words[-1])
        while block := f.read(16 << 20):
            out.write(block)
            progress.tell(f"our pictures into the picture file: {100 * f.tell() // whole} %")
        for *_, chunks in pictures:
            for _, data in chunks:
                out.write(data + bytes(-len(data) % 256))
    check(source, target, pictures)


def check(source, target, pictures):
    """Reads TARGET back: everything of SOURCE is there as it was, and the new pictures' bytes are ours."""
    a, b = Store(source), Store(target)
    new = {p[0] for p in pictures}
    if b.names != sorted(b.names) or [(n, d) for n, d in zip(b.names, b.descs) if n not in new] != list(zip(a.names, a.descs)) or len(b.names) != len(a.names) + len(new):
        raise ValueError("the picture store's index didn't come out right")
    shift = b.first - a.first
    if shift % PAGE or [w - (shift >> 8) for w in b.words[1:len(a.words) - 1]] != a.words[1:-1]:
        raise ValueError("the picture store's table didn't come out right")
    for name, size, dxgi, chunks in pictures:
        if b.data(name) != b"".join(zlib.decompress(z) for _, z in chunks):
            raise ValueError("a new picture didn't come out right")
