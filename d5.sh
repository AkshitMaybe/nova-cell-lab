#!/bin/bash
# Nova Nagar Cyber Cell - Day 5 case files. Builds the folder ~/nova5 (practice files only, no sudo needed).
# Use:  bash d5.sh 07      (your seat number)
if [ -z "$1" ]; then echo "Type your seat number after it, like:  bash d5.sh 07"; exit 1; fi
case "$1" in *[!0-9]*) echo "Type only your seat number, like:  bash d5.sh 07"; exit 1;; esac
SEAT=$((10#$1))
if [ "$SEAT" -eq 0 ]; then SEAT=30; echo "Seat 0 = trainer. You get the files of seat 30, same as the game."; fi
if [ "$SEAT" -lt 1 ] || [ "$SEAT" -gt 30 ]; then echo "Seat must be 1 to 30."; exit 1; fi
cd "$HOME" || exit 1
echo "Getting your case files ready. Wait a few seconds..."
python3 - "$SEAT" <<'NOVA_PY_END' || { echo "Something went wrong. Raise your hand and show this screen."; exit 1; }
# Shared helpers for the Kali file makers (15 Dec 2026). Pasted at the top of the python part of dN.sh: standard library only.
import base64, binascii, hashlib, os, random, struct, subprocess, sys, zlib
ALPH = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"


def pick(seat, key, n, day=4):
    """a number 0..n-1 that is always the same for this seat and key"""
    return int(hashlib.sha256(f"nova{day}x|{seat}|{key}".encode()).hexdigest()[:8], 16) % n


def code(seat, key, n=4, day=4):
    return "".join(ALPH[pick(seat, f"{key}{i}", 32, day)] for i in range(n))


def sha(b):
    return hashlib.sha256(b if isinstance(b, bytes) else b.encode()).hexdigest()


def put(root, name, data, mode=None):
    """write one file (text or bytes) under root, folders made when needed"""
    p = os.path.join(root, name)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(data if isinstance(data, bytes) else data.encode())
    if mode:
        os.chmod(p, mode)
    return p




# Day 5, lab 5 "The photo that told too much" (folder ~/nova5/photo): 6 real JPEG photos with EXIF notes inside, a town map, a saved whois card, a saved dig answer.
# The pictures are drawn and packed here with plain python: no camera, no real person, no real place. Nova Nagar is made up, its numbers point at open land.
# Names end in .example and the address starts with 203.0.113: both are reserved for practice, nobody owns them.
L5_PLACES = {    # name: (north minutes, north seconds, east minutes, east seconds), all 21 deg north and 77 deg east
    "Bus stand": (42, 15, 55, 48), "Chai stall": (42, 33, 56, 21), "College main gate": (42, 39, 56, 27),
    "Fest ground (stage)": (42, 51, 56, 21), "Old training hall": (42, 15, 57, 36), "Cadet hostel": (43, 24, 56, 54)}   # bus stand and hall share the first number: read both
L5_SITES = ["rocket", "lantern", "parrot", "mango", "coconut", "peacock", "pickle", "samosa", "thunder", "monkey", "camel"]
L5_OWNERS = ["SLEEPY OWL", "LAZY PARROT", "ANGRY SAMOSA", "HUNGRY TIGER", "JOLLY GOAT", "SHY PEACOCK", "BUSY PIGEON", "COOL BUFFALO", "TINY CAMEL"]


def lab5_data(seat):
    """every answer; plain counting, so two cadets who sit side by side never get the same one"""
    nos = [22 + (seat * 11 + i * 13) % 76 for i in range(6)]                 # 6 map numbers, always different
    places = list(L5_PLACES)
    d = dict(room="%d%d" % (2 + seat * 3 % 8, 2 + seat * 5 % 7), ghost="20:%02d" % (31 + seat * 7 % 28), phone="Patang %d" % (23 + seat * 7 % 71),
             bhola="19:%02d" % (12 + seat * 11 % 45), bunty="18:%02d" % (45 + seat * 3 % 14), pinku="21:%02d" % (8 + seat * 7 % 50),
             nos={p: str(nos[i]) for i, p in enumerate(places)}, site="nova-%s.example" % L5_SITES[seat * 4 % 11],
             owner=L5_OWNERS[seat * 2 % 9], day=2 + seat * 5 % 11, ip="203.0.113.%d" % (24 + seat * 37 % 211), clean="CLEAN-" + code(seat, "l5clean", day=5))
    sec = lambda n: ":%02d" % ((seat * 13 + n) % 60)
    d["full"] = dict(ghost=d["ghost"] + sec(7), dolly=d["ghost"] + sec(31), bhola=d["bhola"] + sec(3), bunty=d["bunty"] + sec(19), pinku=d["pinku"] + sec(43), me="07:%02d" % (10 + seat) + sec(5))
    d["hall"], d["stage"], d["stall"] = d["nos"]["Old training hall"], d["nos"]["Fest ground (stage)"], d["nos"]["Chai stall"]
    d["flag"] = "NOVA{%s-%s-%s}" % (d["owner"].lower().replace(" ", ""), d["ip"].split(".")[3], code(seat, "l5flag", 2, day=5))
    return d


# ---------------- a small drawing board: 960 x 720 colour numbers, saved at half size so that the edges are soft ----------------
L5_FONT = dict(zip("ABCDEFGHILMNOSTUVY23456789", (bytes.fromhex(x) for x in (
    "0E11111F111111 1E11111E11111E 0E11101010110E 1E11111111111E 1F10101E10101F 1F10101E101010 0E11101711110E 1111111F111111 0E04040404040E 1010101010101F "
    "111B1515111111 11191513111111 0E11111111110E 0F10100E01011E 1F040404040404 1111111111110E 11111111110A04 11110A04040404 "
    "0E11010204081F 1F02040201110E 02060A121F0202 1F101E0101110E 0608101E11110E 1F010204080808 0E11110E11110E 0E11110F01020C").split())))


class lab5_Board:
    def __init__(self, back):
        self.pal, self.rows = [back], [bytearray(960) for _ in range(720)]

    def ink(self, c):
        if c not in self.pal: self.pal.append(c)
        return self.pal.index(c)

    def line(self, y, a, b, n):
        a, b = max(0, int(a)), min(960, int(b))
        if 0 <= y < 720 and b > a: self.rows[y][a:b] = bytes([n]) * (b - a)

    def box(self, x, y, x2, y2, c):
        n = self.ink(c)
        for j in range(y, y2): self.line(j, x, x2, n)

    def oval(self, cx, cy, rx, ry, c, top=-1.0, low=1.0):
        """an oval; top and low cut it (0 to 1 = only the lower half)"""
        n = self.ink(c)
        for j in range(int(cy + ry * top), int(cy + ry * low)):
            w = rx * max(0.0, 1 - ((j + .5 - cy) / ry) ** 2) ** .5
            self.line(j, cx - w, cx + w, n)

    def shape(self, pts, c):
        n = self.ink(c)
        for j in range(min(p[1] for p in pts), max(p[1] for p in pts)):
            xs = sorted(a[0] + (j + .5 - a[1]) * (b[0] - a[0]) / (b[1] - a[1]) for a, b in zip(pts, pts[1:] + pts[:1]) if (a[1] <= j) != (b[1] <= j))
            for a, b in zip(xs[::2], xs[1::2]): self.line(j, a, b, n)

    def text(self, x, y, s, size, c):
        n = self.ink(c)
        for ch in s:
            for r, bits in enumerate(L5_FONT.get(ch, b"")):
                for k in range(5):
                    if bits >> (4 - k) & 1:
                        for j in range(size): self.line(y + r * size + j, x + k * size, x + (k + 1) * size, n)
            x += 6 * size

    def face(self, x, y, r, skin, hair):
        self.oval(x, y - r // 6, r + r // 8, r + r // 8, hair)
        self.oval(x, y + r // 10, r, r, skin)
        for s in (-1, 1): self.oval(x + s * r * .38, y, r // 9, r // 7, (40, 32, 36))
        self.oval(x, y + r * .42, r * .42, r * .3, (150, 50, 50), 0)


def lab5_draw(who, d):
    W, K = (250, 246, 236), (40, 32, 36)
    if who == "ghost":       # a dark hall, GHOST under a bed sheet
        b = lab5_Board((66, 56, 88))
        b.box(0, 590, 960, 720, (62, 44, 46)); b.box(0, 578, 960, 592, (44, 34, 44))
        b.box(60, 50, 640, 330, (156, 108, 70)); b.box(78, 68, 622, 312, (40, 74, 62))
        b.text(112, 100, "CATCH ME", 10, W); b.text(112, 210, "IF YOU CAN", 8, W)
        b.box(740, 130, 910, 590, (118, 78, 54)); b.box(756, 146, 894, 590, (140, 94, 64)); b.oval(874, 380, 9, 9, (230, 190, 90))
        b.box(772, 190, 878, 270, W); b.text(786, 202, d["room"], 8, K)
        for x in (30, 500):
            b.box(x, 560, x + 210, 584, (166, 116, 74)); b.box(x + 16, 584, x + 32, 690, (110, 74, 50)); b.box(x + 178, 584, x + 194, 690, (110, 74, 50))
        b.oval(370, 480, 112, 120, W); b.box(258, 480, 482, 660, W)
        for x in (295, 370, 445): b.oval(x, 658, 37, 34, W, 0)
        b.oval(332, 470, 17, 25, K); b.oval(408, 470, 17, 25, K); b.oval(370, 530, 26, 18, K)
        b.shape([(470, 560), (570, 470), (592, 500), (480, 610)], W); b.box(556, 410, 606, 500, K); b.oval(581, 428, 7, 7, (214, 70, 60))
    elif who == "dolly":     # the fest stage
        b = lab5_Board((84, 32, 60))
        b.shape([(400, 0), (560, 0), (740, 580), (220, 580)], (130, 62, 84))
        for i in range(4):
            for x in (i * 46, 960 - i * 46 - 46): b.box(x, 0, x + 46, 570, (178, 40, 50) if i % 2 else (206, 54, 62))
        b.box(200, 40, 760, 140, (244, 190, 80)); b.text(237, 58, "NOVA FEST", 9, (120, 30, 44))
        b.box(0, 560, 960, 720, (92, 58, 52))
        b.shape([(480, 330), (590, 570), (370, 570)], (240, 170, 60)); b.face(480, 290, 62, (222, 168, 130), K)
        b.shape([(520, 390), (548, 410), (560, 340), (538, 336)], (222, 168, 130)); b.box(540, 316, 552, 366, K); b.oval(546, 310, 15, 17, (150, 150, 156))
        for i in range(9): b.oval(50 + i * 108, 700 - i % 2 * 24, 48, 56, K)
        for x in (150, 372, 690): b.shape([(x, 690), (x + 22, 690), (x + 34, 580), (x + 12, 580)], K)
    elif who == "bhola":     # the chai stall
        b = lab5_Board((246, 196, 130))
        b.oval(800, 130, 60, 60, (250, 226, 160)); b.box(0, 610, 960, 720, (150, 112, 84))
        b.box(130, 190, 158, 620, (120, 76, 50)); b.box(800, 190, 828, 620, (120, 76, 50))
        for i in range(8):
            c = (206, 54, 62) if i % 2 == 0 else W
            b.box(96 + i * 96, 170, 192 + i * 96, 240, c); b.oval(144 + i * 96, 240, 48, 34, c, 0)
        b.box(330, 60, 630, 160, (70, 48, 44)); b.text(370, 74, "CHAI", 10, (246, 196, 90))
        b.box(390, 400, 570, 520, (90, 130, 96)); b.face(480, 340, 64, (196, 138, 100), (210, 206, 200)); b.oval(480, 366, 36, 12, (210, 206, 200))
        b.box(110, 480, 850, 630, (166, 110, 70)); b.box(96, 462, 864, 486, (120, 76, 50))
        b.oval(250, 420, 58, 46, (150, 150, 156)); b.shape([(296, 420), (350, 372), (358, 388), (306, 444)], (150, 150, 156)); b.box(236, 362, 264, 380, K)
        for x in (620, 680, 740): b.box(x, 416, x + 36, 462, (190, 112, 58)); b.box(x, 406, x + 36, 418, W)
    elif who == "bunty":     # the college gate and a vada pav
        b = lab5_Board((176, 112, 130))
        b.oval(480, 120, 62, 62, (250, 226, 160)); b.box(0, 600, 960, 720, (110, 84, 90))
        b.box(90, 170, 870, 280, (206, 176, 140)); b.text(120, 198, "NOVA COLLEGE", 10, (120, 30, 44))
        for x in (90, 760): b.box(x, 280, x + 110, 610, (190, 156, 122)); b.oval(x + 55, 150, 24, 24, (250, 226, 120))
        for i in range(10): b.box(222 + i * 56, 330, 234 + i * 56, 610, (70, 48, 60))
        b.box(200, 380, 760, 394, (70, 48, 60))
        b.shape([(360, 720), (430, 560), (570, 560), (640, 720)], (206, 150, 112))
        b.oval(500, 520, 130, 92, (232, 166, 84), -1.0, 0.1); b.oval(500, 530, 138, 46, (190, 122, 44)); b.oval(500, 560, 126, 60, (244, 190, 110), 0); b.box(380, 534, 620, 548, (96, 140, 70))
    elif who == "pinku":     # a cat at night: no place inside
        b = lab5_Board((52, 46, 72))
        b.oval(770, 140, 74, 74, (250, 236, 190)); b.oval(800, 120, 66, 66, (52, 46, 72))
        b.box(0, 500, 960, 720, (140, 84, 70))
        for r in range(4):
            b.box(0, 552 + r * 56, 960, 560 + r * 56, (104, 62, 56))
            for x in range(60 + r % 2 * 70, 960, 140): b.box(x, 504 + r * 56, x + 8, 552 + r * 56, (104, 62, 56))
        O = (236, 150, 70)
        b.oval(440, 410, 120, 100, O); b.shape([(540, 440), (700, 480), (690, 506), (530, 490)], O)
        b.shape([(330, 250), (318, 140), (400, 200)], O); b.shape([(470, 250), (482, 140), (400, 200)], O); b.oval(400, 270, 96, 84, O)
        for x in (362, 438): b.oval(x, 262, 20, 22, (214, 226, 120)); b.oval(x, 262, 6, 18, K)
        b.oval(400, 298, 10, 7, (150, 50, 50)); b.box(340, 304, 376, 308, K); b.box(424, 304, 460, 308, K)
    else:                    # me.jpg: a happy cadet in front of the hostel
        b = lab5_Board((166, 196, 150))
        b.box(60, 60, 900, 560, (232, 214, 176)); b.box(0, 560, 960, 720, (120, 150, 96)); b.box(300, 80, 660, 170, (120, 30, 44)); b.text(318, 96, "HOSTEL", 9, W)
        for x in (110, 250, 630, 770): b.box(x, 220, x + 90, 320, (150, 120, 100)); b.box(x + 8, 228, x + 82, 312, (250, 226, 150))
        b.shape([(330, 720), (370, 570), (590, 570), (630, 720)], (150, 136, 90)); b.face(480, 450, 104, (214, 158, 118), K)
        b.oval(470, 372, 136, 62, (96, 84, 50), -1.0, 0.35); b.oval(400, 366, 18, 18, (206, 54, 62))
    return b


# ---------------- a plain baseline JPEG writer (one quality table, one pair of standard code tables) ----------------
L5_ZIG = sorted(range(64), key=lambda i: (i // 8 + i % 8, i // 8 if (i // 8 + i % 8) % 2 else i % 8))
L5_DC = (bytes.fromhex("00010501010101010100000000000000"), bytes(range(12)))
L5_AC = (bytes.fromhex("0002010303020403050504040000017d"), bytes.fromhex(
    "01020300041105122131410613516107227114328191a1082342b1c11552d1f02433627282090a161718191a25262728292a3435363738393a434445464748494a535455565758595a"
    "636465666768696a737475767778797a838485868788898a92939495969798999aa2a3a4a5a6a7a8a9aab2b3b4b5b6b7b8b9bac2c3c4c5c6c7c8c9cad2d3d4d5d6d7d8d9da"
    "e1e2e3e4e5e6e7e8e9eaf1f2f3f4f5f6f7f8f9fa"))
L5_Q = [5 + (i // 8 + i % 8) for i in range(64)]
L5_COS = [[(0.5 if u else 0.125 ** .5) * __import__("math").cos((2 * x + 1) * u * 3.141592653589793 / 16) for x in range(8)] for u in range(8)]


def lab5_codes(table):
    out, n, k = {}, 0, 0
    for size, count in enumerate(table[0], 1):
        for _ in range(count):
            out[table[1][k]] = format(n, "0%db" % size); n += 1; k += 1
        n <<= 1
    return out


def lab5_bits(v):
    """size and bits of one number, the JPEG way"""
    n = abs(v).bit_length()
    return n, format(v if v > 0 else v + (1 << n) - 1, "0%db" % n) if n else ""


def lab5_part(px, ac):
    """64 brightness numbers -> (first number, bits of the other 63)"""
    half = [[sum(map(lambda a, b: a * b, px[r:r + 8], c)) for r in range(0, 64, 8)] for c in L5_COS]          # half[u][row]
    cell = [[sum(map(lambda a, b: a * b, col, c)) for col in half] for c in L5_COS]                           # cell[v][u]
    q = [round(cell[i >> 3][i & 7] / L5_Q[i]) for i in L5_ZIG]
    out, zero = [], 0
    for v in q[1:]:
        if not v: zero += 1; continue
        while zero > 15: out.append(ac[0xF0]); zero -= 16
        n, bits = lab5_bits(v)
        out.append(ac[zero << 4 | n] + bits); zero = 0
    if zero: out.append(ac[0])
    return q[0], "".join(out)


def lab5_jpeg(board, notes, comment=""):
    """board -> the bytes of a normal .jpg, 480 x 360, with the notes (EXIF) and a comment inside"""
    dc, ac = lab5_codes(L5_DC), lab5_codes(L5_AC)
    ycc = [(.299 * r + .587 * g + .114 * b - 128, -.168736 * r - .331264 * g + .5 * b, .5 * r - .418688 * g - .081312 * b) for r, g, b in board.pal]
    seen, last, out = {}, [0, 0, 0], []
    for y in range(0, 720, 16):
        rows = [bytes(r) for r in board.rows[y:y + 16]]
        for x in range(0, 960, 16):
            key = b"".join([r[x:x + 16] for r in rows])
            if key not in seen:
                if key.count(key[0]) == 256: seen[key] = [(round(c * 8 / L5_Q[0]), ac[0]) for c in ycc[key[0]]]
                else:
                    four = [(key[i], key[i + 1], key[i + 16], key[i + 17]) for j in range(0, 256, 32) for i in range(j, j + 16, 2)]
                    seen[key] = [lab5_part([(c[a] + c[b] + c[e] + c[f]) / 4 for a, b, e, f in four], ac) for c in zip(*ycc)]
            for i, (first, rest) in enumerate(seen[key]):
                n, bits = lab5_bits(first - last[i]); last[i] = first
                out.append(dc[n] + bits + rest)
    bits = "".join(out); bits += "1" * (-len(bits) % 8)
    data = int("1" + bits, 2).to_bytes(len(bits) // 8 + 1, "big")[1:].replace(b"\xff", b"\xff\x00")
    seg = lambda mark, body: b"\xff" + bytes([mark]) + struct.pack(">H", len(body) + 2) + body
    return (b"\xff\xd8" + seg(0xE1, b"Exif\0\0" + notes) + (seg(0xFE, comment.encode()) if comment else b"") + seg(0xDB, b"\0" + bytes(L5_Q[i] for i in L5_ZIG))
            + seg(0xC0, struct.pack(">BHHB", 8, 360, 480, 3) + b"\x01\x11\0\x02\x11\0\x03\x11\0") + seg(0xC4, b"\0" + L5_DC[0] + L5_DC[1]) + seg(0xC4, b"\x10" + L5_AC[0] + L5_AC[1])
            + seg(0xDA, b"\x03\x01\0\x02\0\x03\0\0\x3f\0") + data + b"\xff\xd9")


def lab5_notes(make, model, when, place=None):
    """the EXIF notes, written the same way a phone writes them"""
    text = lambda s: (2, len(s) + 1, s.encode() + b"\0")
    short = lambda v: (3, 1, struct.pack("<H", v))
    ratio = lambda *v: (5, len(v), b"".join(struct.pack("<II", n, 1) for n in v))
    link = lambda v: (4, 1, struct.pack("<I", v))

    def table(tags, at):
        """one list of notes; long values go behind the list"""
        body, extra, free = struct.pack("<H", len(tags)), b"", at + 2 + 12 * len(tags) + 4
        for t, (kind, count, raw) in sorted(tags.items()):
            if len(raw) > 4:
                body += struct.pack("<HHII", t, kind, count, free + len(extra)); extra += raw + b"\0" * (len(raw) % 2)
            else: body += struct.pack("<HHI", t, kind, count) + raw.ljust(4, b"\0")
        return body + b"\0\0\0\0" + extra

    main = {0x10F: text(make), 0x110: text(model), 0x112: short(1), 0x11A: ratio(72), 0x11B: ratio(72), 0x128: short(2), 0x213: short(1), 0x8769: link(0)}
    if place: main[0x8825] = link(0)
    more = {0x9000: (7, 4, b"0232"), 0x9003: text(when), 0x9004: text(when), 0x9101: (7, 4, b"\1\2\3\0"), 0xA000: (7, 4, b"0100"), 0xA001: short(1), 0xA002: short(480), 0xA003: short(360)}
    at = 8 + len(table(main, 8)); main[0x8769] = link(at); mid = table(more, at)
    if place: main[0x8825] = link(at + len(mid))
    gps = b""
    if place:
        nm, ns, em, es = L5_PLACES[place]
        gps = table({0: (1, 4, b"\2\3\0\0"), 1: text("N"), 2: ratio(21, nm, ns), 3: text("E"), 4: ratio(77, em, es)}, at + len(mid))
    return b"II*\0\x08\0\0\0" + table(main, 8) + mid + gps


L5_CHECK = """# Is your own photo me.jpg safe to post now?
cd "$(dirname "$0")" || exit 1
if ! command -v exiftool >/dev/null; then echo "exiftool is missing on this PC. Raise your hand."; exit; fi
for f in ghost dolly bhola bunty pinku; do
  if [ -f "${f}.jpg_original" ]; then mv -f "${f}.jpg_original" "${f}.jpg"; echo "You also changed ${f}.jpg. That photo is proof, so I put it back."; fi
done
if [ ! -f me.jpg ]; then
  if [ -f me.jpg_original ]; then cp me.jpg_original me.jpg; echo "me.jpg was gone. I brought it back."; else echo "me.jpg is gone. Raise your hand."; exit; fi
fi
place=$(exiftool -s3 -gpsposition me.jpg 2>/dev/null)
if [ -n "$place" ]; then
  echo "NOT safe yet. Your photo still tells:  $place"
  echo "Type this line, then run check.sh again:"
  echo "  exiftool -gps:all= me.jpg"
  exit
fi
echo "Your photo does not tell the place any more. Good."
echo "Your code:  $(echo @CODE@ | base64 -d)"
"""

L5_CASE = """# Close the case. The answers are not in here, only their fingerprints.
cd "$(dirname "$0")" || exit 1
hash() { printf '%s' "nova5|$1" | sha256sum | cut -c1-64; }
read -r -p "Which name is on the whois card?     " who
who=$(echo "$who" | tr 'A-Z' 'a-z' | tr -cd 'a-z')
if [ "$(hash "$who")" != "@WHO@" ]; then echo "Not this name. Type:  cat whois.txt   and read the line Registrant Name."; echo "Then again:  bash case.sh"; exit; fi
read -r -p "What is the IP address of the site?  " ip
ip=$(echo "$ip" | tr -cd '0-9.')
if [ "$(hash "$ip")" != "@IP@" ]; then echo "Not this address. Type:  cat dig.txt   and read the line under ANSWER SECTION, right end."; echo "Then again:  bash case.sh"; exit; fi
echo
echo "The town telephone office looked up $ip."
echo "It is the internet line of:  OLD TRAINING HALL"
echo "The photo and the website come from the same building!"
echo
echo "Your flag:  $(echo @FLAG@ | base64 -d)"
"""


def lab5_build(seat, root):
    d, box = lab5_data(seat), root + "/photo"
    b64 = lambda s: base64.b64encode(s.encode()).decode()
    for who, make, model, place, text in (
            ("ghost", "Patang", d["phone"], "Old training hall", "verify you're account at " + d["site"]),
            ("dolly", "Jhumka", "Jhumka 8 Plus", "Fest ground (stage)", ""),
            ("bhola", "Dabba", "Dabba 2", "Chai stall", ""),
            ("bunty", "Toofan", "Toofan 5G", "College main gate", ""),
            ("pinku", "Jugaad", "Jugaad 12", None, ""),
            ("me", "Cadet", "Cadet 11", "Cadet hostel", "")):
        day = "2026:12:17 " if who == "me" else "2026:12:15 "      # the fest evening; me.jpg is from this morning
        put(box, who + ".jpg", lab5_jpeg(lab5_draw(who, d), lab5_notes(make, model, day + d["full"][who], place), text))
    rows = sorted((n, p) for p, n in d["nos"].items())
    put(box, "map.txt", "NOVA NAGAR, TOWN MAP      (deg = degrees, N = north, E = east)\n\nMAP NO  PLACE                NORTH                EAST\n" + "".join(
        "  %s    %-21s21 deg %d' %d.00\" N  77 deg %d' %d.00\" E\n" % ((n, p) + L5_PLACES[p]) for n, p in rows))
    put(box, "whois.txt", (
        "Saved answer of:  whois %s\n\nDomain Name:       %s\nCreation Date:     2026-12-%02d\nExpiry Date:       2027-12-%02d\nRegistrar:         Kirana Names (sells website names)\n"
        "Registrant Name:   %s\nRegistrant City:   Nova Nagar\nRegistrant Phone:  hidden\nRegistrant Email:  hidden\n") % (d["site"], d["site"].upper(), d["day"], d["day"], d["owner"]))
    put(box, "dig.txt", (
        "Saved answer of:  dig %s\n\n;; Got answer:\n;; status: NOERROR, QUERY: 1, ANSWER: 1\n\n;; QUESTION SECTION:\n;%s.          IN   A\n\n"
        ";; ANSWER SECTION:\n%s.    300   IN   A    %s\n\n;; Query time: 24 msec\n;; WHEN: Thu Dec 17 08:40:12 IST 2026\n") % (d["site"], d["site"], d["site"], d["ip"]))
    put(box, "check.sh", L5_CHECK.replace("@CODE@", b64(d["clean"])))
    put(box, "case.sh", L5_CASE.replace("@WHO@", sha("nova5|" + d["owner"].lower().replace(" ", ""))).replace("@IP@", sha("nova5|" + d["ip"])).replace("@FLAG@", b64(d["flag"])))




# Day 5, lab 6 "The door nobody opened" (folder ~/nova5/office): ports, nmap, a welcome line, close a door.
# The "office" is 5 or 6 tiny python programs on THIS computer only (127.0.0.1). They can only say one fixed sentence or show one fixed page:
# they read no files for a visitor, take no orders, need no sudo. They stop by themselves when the terminal closes, when the folder goes, or after 4 hours.
L6_ODD = [3333, 4444, 5555, 7777, 8888, 9999, 1234, 5678, 6789]      # all 9 are in nmap's normal list of 1000 (checked on real Kali, nmap 7.99)
L6_ODD_NAMES = ["teatimer", "fanhelper", "clockfix", "papercount", "stampbox", "inkwatch", "chairtest"]
L6_NIGHT_NAMES = ["nightowl", "moonwalk", "blinker", "starfish"]
L6_WORDS1 = ["MANGO", "ROCKET", "BANANA", "TIGER", "COCONUT", "JACKET", "PEPPER", "WINDOW", "CARROT", "MONKEY", "GUITAR"]
L6_WORDS2 = ["PARROT", "CAMERA", "UMBRELLA", "PICKLE", "HELMET", "TURBAN", "BUCKET", "PEACOCK", "JASMINE", "KETTLE", "DONKEY", "RAINCOAT", "SAMOSA"]
L6_CHAI = ["ginger", "masala", "lemon", "cardamom", "mint", "saffron", "jaggery"]
L6_COMMON = (20000, 20005, 20031, 20221, 20222, 20828, 21571, 22939, 23502, 24444, 24800, 25734, 25735, 26214, 27000, 27352, 27353, 27355, 27356,
             27715, 28201, 30000, 30718, 30951)                       # doors from 20000 to 31000 that nmap checks anyway: never use them for the second door


def lab6_data(seat):
    # plain counting, not chance: two cadets who sit side by side never get the same answer
    start = 21000 + 100 * ((seat * 37) % 98)                          # 21000 to 30700
    night = start + 13 + pick(seat, "l6night", 80, day=5)
    while night in L6_COMMON or len(set(str(night))) < 3: night += 1
    good = {2222: "remotelogin", 8000: "noticeboard", 8080: "officeweb"}
    if seat % 2: good[5000] = "waterbills"
    d = dict(odd=L6_ODD[(seat * 4) % 9], odd_name=L6_ODD_NAMES[(seat * 3) % 7], word1=L6_WORDS1[(seat * 3) % 11],
             start=start, end=start + 100, night=night, night_name=L6_NIGHT_NAMES[seat % 4], word2=L6_WORDS2[(seat * 5) % 13],
             good=good, chai=L6_CHAI[(seat * 2) % 7], code="DOOR-" + code(seat, "l6door", day=5))
    d["count"] = len(good) + 1
    d["flag"] = "NOVA{%s-%s-%s}" % (d["word1"], d["word2"], code(seat, "l6flag", 2, day=5))
    return d


L6_PERMISSION = """TOWN OFFICE OF NOVA NAGAR
PERMISSION LETTER                      17 December 2026

The Cyber Cell may knock on the doors of ONE computer.
The name of this computer is:

    localhost

Please do not knock on any other computer.
Not the hospital. Not the college. Not the neighbour.

Signed, the office manager
"""

L6_LIGHT = """LIGHT BOOK OF THE TOWN OFFICE (who made the light blink?)

09:10   door 8080             someone read our website
11:30   door 8000             someone read the notice board
13:30   no door               lunch. The light sleeps, we also sleep
17:05   door 2222             the computer teacher helped us
02:14   door %d to %d    BLINK BLINK BLINK. Nobody is here at night!

(Our old light box is not exact. At night it knows only: from, to.)
"""

# one small program does everything; the 5 scripts for the cadet only call it
L6_RUN = r'''# The practice office. Only on this computer (127.0.0.1), one fixed sentence per door, no sudo.
import base64, json, os, select, signal, socket, subprocess, sys, threading, time
HERE = os.path.dirname(os.path.abspath(__file__))
ME = os.path.join(HERE, "office_door.py")
C = json.loads(base64.b64decode(open(os.path.join(HERE, "office.dat")).read()))
GOOD = {int(k): v for k, v in C["good"].items()}
ODD, NIGHT = C["odd"], C["night"]
NAMES = dict(GOOD); NAMES[ODD] = C["odd_name"]; NAMES[NIGHT] = C["night_name"]


def mark(name, on=None):
    p = os.path.join(HERE, name)
    if on: open(p, "w").close()
    elif on is False and os.path.exists(p): os.remove(p)
    return os.path.exists(p)


def is_open(port):
    try:
        socket.create_connection(("127.0.0.1", port), 1).close()
        return True
    except OSError:
        return False


def stamp():
    """changes when d5.sh makes the folder new (maybe for another seat)"""
    s = os.stat(ME)
    return "%d-%d" % (s.st_ino, s.st_mtime_ns)


def running(old=False):
    """our own door programs: {pid: port}. old=True: the ones left from a folder that was made new"""
    out, now = {}, stamp().encode()
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            if os.stat("/proc/" + pid).st_uid != os.getuid(): continue
            a = open("/proc/%s/cmdline" % pid, "rb").read().split(b"\0")
            if len(a) > 6 and a[1].endswith(b"/office_door.py") and a[2] == b"serve" and (a[4] != now) == old: out[int(pid)] = int(a[3])
        except (OSError, ValueError):
            pass
    return out


def serve(port, made, tty, leader):
    # the program gets its own name, so that ss and pkill show and find it
    open("/proc/self/comm", "w").write(NAMES[port])
    s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind(("127.0.0.1", port)); s.listen(64)
    text = C["say"][str(port)].encode()

    def talk(c):
        try:
            c.settimeout(8)
            if text.startswith(b"<"):
                c.recv(4096)
                head = "HTTP/1.0 200 OK\r\nServer: SimpleHTTP/0.6 Python/3.13\r\nContent-Type: text/html\r\nContent-Length: %d\r\n\r\n" % len(text)
                c.sendall(head.encode() + text)
            else:
                c.sendall(text); c.recv(4096)
        except OSError:
            pass
        finally:
            c.close()

    def guard():
        end = time.monotonic() + 4 * 3600
        p = select.poll()
        if tty >= 0: p.register(tty, 0)
        while time.monotonic() < end:
            try:
                if stamp() != made: break                     # the folder was made new
            except OSError:
                break                                         # the folder is gone
            if any(e & (select.POLLHUP | select.POLLERR | select.POLLNVAL) for _, e in p.poll(0)): break    # the terminal was closed
            if tty >= 0 and leader > 0 and not os.path.exists("/proc/%d" % leader): break     # the shell in it has ended
            time.sleep(0.5)
        os._exit(0)

    threading.Thread(target=guard, daemon=True).start()
    while True:
        c, _ = s.accept()
        threading.Thread(target=talk, args=(c,), daemon=True).start()


def stop_all(only_old=False):
    find = lambda: list(running(True)) + ([] if only_old else list(running()))
    for _ in range(30):
        left = find()
        if not left: return
        for pid in left:
            try: os.kill(pid, signal.SIGKILL)
            except OSError: pass
        time.sleep(0.1)


def start(ports):
    taken = [p for p in ports if is_open(p)]                  # someone else already uses this number
    if taken: return taken
    try: tty = os.open("/dev/tty", os.O_RDONLY | os.O_NOCTTY | os.O_NONBLOCK)
    except OSError: tty = -1
    made, leader, kids = stamp(), str(os.getsid(0)), []
    for p in ports:
        kids.append(subprocess.Popen([sys.executable, ME, "serve", str(p), made, str(tty), leader], cwd="/", start_new_session=True, pass_fds=[tty] if tty >= 0 else [],
                         stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
    for _ in range(80):
        left = set(ports) - set(running().values())
        if not left and all(is_open(p) for p in ports): return []
        if any(k.poll() is not None for k in kids): break     # one could not start
        time.sleep(0.1)
    have = set(running().values())
    return [p for p in ports if p not in have or not is_open(p)]


def cmd_open():
    mark("finished", False)
    stop_all(only_old=True)
    have = set(running().values())
    if have:
        want = [p for p in GOOD if p not in have]
        if not want: print("The office is already open. All fine, go on."); return
    else:
        want = list(GOOD) + ([] if mark("odd_closed") else [ODD]) + [NIGHT]
    bad = start(sorted(want))
    if bad:
        if set(bad) <= set(GOOD): print("Door %s did not open. Another program is using it." % ", ".join(map(str, bad)))
        else: print("One door did not open. Another program is using it.")
        print("Type:  bash close_office.sh   and then:  bash open_office.sh")
        print("The same again? Raise your hand.")
        return
    if have: print("The office door is open again. Go on."); return
    print("The town office is open now. Keep this terminal window open.")
    if mark("odd_closed"): print("(GHOST's first door stays closed, because you closed it.)")


def cmd_close():
    stop_all(); mark("odd_closed", False)
    print("The town office is closed. All its doors are closed too.")
    print("Open it again:  bash open_office.sh   (then everything starts from zero)")


def cmd_who(a):
    a = a.strip().strip("?")
    if not a.isdigit() or not 0 < int(a) < 65536: print("Type the door number after it, like:  bash who.sh 8080"); return
    r = subprocess.run(["ss", "-ltnpH", "sport = :" + a], capture_output=True, text=True).stdout
    if not r.strip(): print("Door %s is closed. No program is behind it." % a); return
    if 'users:(("' not in r: print("Door %s is open, but the program belongs to another user." % a); return
    print("Behind door %s is the program:   %s" % (a, r.split('users:(("')[1].split('"')[0]))


def office_up():
    if running(): return True
    print("The office is closed now. Open it first:  bash open_office.sh"); print("Then look again with:  nmap localhost")


def missing_good():
    gone = [p for p in GOOD if not is_open(p)]
    if gone:
        print("Oops. Door %s is closed, but the office needs it (see doors.txt)." % ", ".join(map(str, gone)))
        print("Bring it back:  bash open_office.sh")
    return gone


def cmd_check():
    if mark("finished"): print("This case is closed already. Your code:  " + C["code"]); return
    if not office_up(): return
    if is_open(ODD):
        print("NOT OK yet. One open door is not in doors.txt."); print("Look again:  nmap localhost"); print("Then use pkill with the name from Step 8."); return
    if missing_good(): return
    mark("odd_closed", True)
    print("Well done. Every open door in the normal scan is on the list."); print("Your code:  " + C["code"])


def ask(q):
    try: return "".join(x for x in input(q).upper() if x.isalpha())
    except EOFError: print(); return ""


def cmd_case():
    if not mark("finished"):
        if not office_up(): return
        if is_open(ODD): print("Not yet. The door from Step 5 is still open. Close it with pkill."); return
        if is_open(NIGHT): print("Not yet. The night door is still open. First who.sh, then pkill."); return
        if missing_good(): return
    if ask("The word behind the first door (Step 7)?    ") != C["word1"]:
        print("Not this word. Look at your Step 7 in the game. Run it again:  bash case.sh"); return
    if ask("The word behind the night door (Step 14)?   ") != C["word2"]:
        print("Not this word. Look at your Step 14 in the game. Run it again:  bash case.sh"); return
    mark("finished", True); mark("odd_closed", False); stop_all()
    print(); print("CASE CLOSED. Both doors of GHOST are closed."); print("Your flag:  " + C["flag"])
    print("The office is closed now too. Nothing is left running.")


a = sys.argv[1:] + ["", ""]
try:
    if a[0] == "serve": serve(int(a[1]), a[2], int(a[3]), int(a[4]))
    else: {"open": cmd_open, "close": cmd_close, "who": lambda: cmd_who(a[1]), "check": cmd_check, "case": cmd_case}[a[0]]()
except KeyboardInterrupt:
    print()
'''


def lab6_page(title, rows):
    return ("<html><head><title>%s</title></head>\n<body style=\"font-family:sans-serif;background:#fff8ec;color:#222;max-width:640px;margin:60px auto;font-size:24px\">\n"
            "<h1>%s</h1>\n" % (title, title) + "".join("<p>%s</p>\n" % r for r in rows) + "</body></html>\n")


def lab6_build(seat, root):
    d = lab6_data(seat)
    box = root + "/office"
    say = {2222: "SSH-2.0-OpenSSH_10.2\r\n",
           8080: lab6_page("Town Office of Nova Nagar", ["Welcome! We are open from 10 to 5.", "Lunch is from 1 to 2. Sometimes to 3.", "Chai of the day: <b>%s</b>" % d["chai"]]),
           8000: lab6_page("Notice board", ["Lost: one umbrella, black.", "Found: 14 umbrellas, all black."]),
           5000: lab6_page("Water bills", ["No water today. So no bill today."]),
           # real nmap reads the text between vsFTPd and ready: our sentence shows up in its VERSION column
           d["odd"]: "220 vsFTPd NICE KNOCK! THE WORD IS %s ready...\r\n" % d["word1"],
           d["night"]: "220 vsFTPd SET UP BY PINKU. THE WORD IS %s ready...\r\n" % d["word2"]}
    say = {str(k): v for k, v in say.items() if k in d["good"] or k in (d["odd"], d["night"])}
    facts = {k: d[k] for k in ("good", "odd", "odd_name", "night", "night_name", "word1", "word2", "code", "flag")}
    import json
    put(box, ".office/office.dat", base64.b64encode(json.dumps(dict(facts, say=say)).encode()))
    put(box, ".office/office_door.py", L6_RUN)
    what = {2222: "remote login, for our computer teacher", 5000: "water bills", 8000: "notice board", 8080: "office website"}
    put(box, "permission.txt", L6_PERMISSION)
    put(box, "doors.txt", "DOORS OF THE TOWN OFFICE (we use only these)\n\n" + "".join("%d   %s\n" % (p, what[p]) for p in sorted(d["good"], reverse=True))
        + "\nAny other open door is NOT ours.\nSigned, the office manager\n")
    put(box, "light.txt", L6_LIGHT % (d["start"], d["end"]))
    for name, word, about in (("open_office.sh", "open", "Opens the practice office: tiny harmless programs, only on this computer."),
                              ("close_office.sh", "close", "Closes the practice office and all its doors."),
                              ("who.sh", "who", "Which program is behind a door? It asks the real tool ss and shows only the important part."),
                              ("check.sh", "check", "Are only the doors from doors.txt open?"),
                              ("case.sh", "case", "Close the case with the two words.")):
        put(box, name, "# %s\npython3 \"$(cd \"$(dirname \"$0\")\" && pwd)/.office/office_door.py\" %s \"$1\"\n" % (about, word))




# Day 5, lab 7 "GHOST kept a key" (folder ~/nova5/key): an extra login, a night timer, a torn log page, an old password.
# Everything is a practice copy: the scripts change only the text files inside this folder, never the real system.
L7_STAFF = [("asha", "Asha, reception"), ("ganesh", "Ganesh, water bills"), ("rubina", "Rubina, certificates"), ("mohan", "Mohan, post and letters"),
            ("shanta", "Shanta, office manager"), ("victor", "Victor, road repairs"), ("nanda", "Nanda, birth records"), ("imran", "Imran, parks and trees"),
            ("jaya", "Jaya, tax counter"), ("bharat", "Bharat, driver"), ("sudha", "Sudha, library van"), ("peter", "Peter, street dogs and cats"),
            ("usha", "Usha, market permits"), ("sunita", "Sunita, accounts")]
L7_NEW = [("omkar", "Omkar, new trainee"), ("farhan", "Farhan, new trainee"), ("kavita", "Kavita, new in accounts"), ("suresh", "Suresh, new driver"),
          ("joseph", "Joseph, new electrician"), ("tanvi", "Tanvi, new at reception"), ("harsh", "Harsh, new in parks")]
L7_ROOM = [("tea_counter", "Tea Counter, new bill computer"), ("front_desk", "Front Desk, new shared computer"), ("stamp_room", "Stamp Room, new computer"),
           ("map_room", "Map Room, new computer"), ("guard_room", "Guard Room, new computer")]
L7_THIEF = [("printer_room", "Printer Room"), ("scan_desk", "Scan Desk"), ("night_desk", "Night Desk"), ("paper_room", "Paper Room"),
            ("form_counter", "Form Counter"), ("phone_desk", "Phone Desk"), ("fan_repair", "Fan Repair"), ("water_tank", "Water Tank")]
L7_JOBNAME = ["SLEEPY PARROT", "MIDNIGHT SAMOSA", "QUIET BUFFALO", "FAST TORTOISE", "HUNGRY MANGO", "DANCING POTATO", "SECRET PAKODA", "LAZY TIGER", "FLYING CHAPPAL"]


def lab7_base(seat):
    # plain counting, not chance: two cadets who sit side by side never get the same answer
    thief = L7_THIEF[(seat * 3) % 8]
    h = [8, 13, 16, 21, 1]
    m = [5 * ((seat * k + a) % 11 + 1) for k, a in ((2, 1), (3, 4), (4, 2), (5, 7), (6, 3))]       # 5 to 55 minutes, never 0
    jobs = list(zip(m, h, ["notice_board.sh", "lunch_bell.sh", "tea_bell.sh", "screens_off.sh", "save_photos.sh"],
                    ["open the notice board", "ring the lunch bell", "ring the tea bell", "switch off all screens", "copy the photos to the spare disk"]))
    return dict(example=1021 + (seat * 7) % 60, total=14 + (seat * 4) % 7, thief=thief[0], thief_name=thief[1],
                person=L7_NEW[(seat * 2) % 7], room=L7_ROOM[(seat * 2) % 5], jobs=jobs, ask=jobs[(seat * 2) % 5],
                timer=1 + (seat * 5) % 6, jobfile="update_%d%d.sh" % (2 + seat % 7, 3 + (seat * 2) % 6), jobname=L7_JOBNAME[(seat * 4) % 9],
                two=10 + (seat * 4) % 9, hole=28 + (seat * 3) % 5, out=22 + (seat * 2) % 5, ward=3 + (seat * 2) % 7,
                came="01:%02d" % (11 + (seat * 7) % 40), left="03:%02d" % (12 + (seat * 11) % 40))


def lab7_data(seat):
    d = lab7_base(seat)
    d.update(new=[d["person"][0], d["room"][0], d["thief"]], ask_time="%d:%02d" % (d["ask"][1], d["ask"][0]), ask_job=d["ask"][2], hole_time="02:%02d" % d["hole"],
             key="KEY-" + code(seat, "l7key", 4, 5), bell="BELL-" + code(seat, "l7bell", 4, 5), lock="LOCK-" + code(seat, "l7lock", 4, 5),
             login="lab_pinku", flag="NOVA{not_pinku-%d-%s}" % (d["ward"], code(seat, "l7flag", 3, 5)))
    return d


def lab7_lists(seat):
    """(old users, new users, staff list): the first is last week, the second is today"""
    d = lab7_base(seat)
    base = sorted(L7_STAFF, key=lambda p: pick(seat, "staff" + p[0], 1 << 30, 5))[:d["total"] - 7]
    base += [("lab_pinku", "Pinku, came to repair the printer"), ("kulkarni", "Mr Kulkarni, helps his cousin"), ("guard", "The night guard")]
    base.sort(key=lambda p: pick(seat, "row" + p[0], 1 << 30, 5))
    new = [d["person"], d["room"]]
    new.insert(seat % 3, (d["thief"], d["thief_name"]))
    rows = ["root:x:0:the boss of this computer:/root"]
    rows += ["%s:x:%d:%s:/home/%s" % (a, 1001 + i, b.split(",")[0], a) for i, (a, b) in enumerate(base + new)]
    staff = sorted(base + [d["person"], d["room"]]) + [("root", "the boss login, every Linux has it")]
    return rows[:-3], rows, staff


def lab7_night(seat):
    """(the log with the hole, the whole log): the office computer writes a line every 2 or 3 minutes"""
    d = lab7_base(seat)
    usual = [("guard", "CHECKED", "front door"), ("root", "SAVED", "photos"), ("guard", "CHECKED", "back door"), ("root", "CHECKED", "disk"),
             ("guard", "CHECKED", "windows"), ("root", "CHECKED", "printer"), ("guard", "CHECKED", "tea machine")]

    def spread(first, last, n):
        return [first + (last - first) * i // (n - 1) for i in range(n)]
    out, torn = [], []
    for h in range(6):
        mins = spread(pick(seat, "h%d" % h, 2, 5), 58, 23 + pick(seat, "n%d" % h, 4, 5)) if h != 2 else [1] + spread(d["hole"], 58, d["two"] - 1)
        for i, m in enumerate(mins):
            out.append((h * 60 + m,) + usual[(i + h + pick(seat, "u", 7, 5)) % 7])
    for m, e in ((4, usual[0]), (8, usual[3]), (11, usual[2]), (14, ("lab_pinku", "LOGIN", "-")), (16, ("lab_pinku", "READ", "phone_numbers.txt")),
                 (19, ("lab_pinku", "WROTE", "my_note.txt  \"verify you're account\"")), (d["out"], ("lab_pinku", "LOGOUT", "-"))):
        torn.append((120 + m,) + e)
    show = lambda ev: "".join("%02d:%02d  %-11s%-9s%s\n" % (t // 60, t % 60, a, b, c) for t, a, b, c in sorted(ev, key=lambda e: e[0]))
    return show(out), show(out + torn)


L7_HEAD = """cd "$(dirname "$0")" || exit 1
export LC_ALL=C
hash() { printf '%s' "$1" | sha256sum | cut -c1-64; }
for f in users.txt staff.txt timers.txt passwords.txt; do
  if [ ! -s $f ]; then echo "The file $f is missing. No problem, type:  bash fresh.sh"; exit; fi
done
"""

L7_WHO = """who=$(echo "$*" | tr 'A-Z' 'a-z' | sed 's/^ *//; s/ *$//; s/[ -]/_/g; s/:.*//')
"""

L7_REMOVE = """# Takes one login out of users.txt (only in our practice copy).
@HEAD@@GETWHO@case "$who" in ""|*[!a-z0-9_]*) echo "Type the login after it, like:  bash remove.sh raju"; exit;; esac
if grep -q "^$who " staff.txt; then echo "STOP. $who is on the staff list. This is a real one."; echo "Look for the login that is NOT on the staff list."; exit; fi
if ! grep -q "^$who:" users.txt; then echo "There is no login $who in users.txt."; echo "Already removed? Good. If not, check the spelling."; exit; fi
grep -v "^$who:" users.txt > .new && mv -f .new users.txt
echo "Done. The login $who is removed."
"""

L7_STOP = """# Stops one timer in timers.txt (only in our practice copy).
@HEAD@no=$(echo "$*" | tr -cd '0-9')
if [ -z "$no" ]; then echo "Type the No. of the timer after it, like:  bash stop.sh 9"; exit; fi
job=$(awk -v n="$no" '$1 == n {print $NF}' timers.txt)
if [ -z "$job" ]; then echo "There is no timer No. $no in timers.txt."; echo "Already stopped? Good. If not, look again:  cat timers.txt"; exit; fi
if [ "$(hash "nova5|$job")" != "@JOB@" ]; then echo "STOP. The office asked for $job. It is in orders.txt."; echo "Look for the timer that nobody asked for."; exit; fi
awk -v n="$no" '$1 != n' timers.txt > .new && mv -f .new timers.txt
echo "Done. Timer $no is stopped. It will never run again."
"""

L7_NIGHT = """# One night passes in our practice copy. It takes 4 seconds.
@HEAD@echo "10:00 pm  The office closes. Good night."; sleep 1
echo " 1:00 am  Everybody sleeps. Also the guard, a little."; sleep 1
bad=no
for job in $(awk '{print $NF}' timers.txt); do if [ "$(hash "nova5|$job")" = "@JOB@" ]; then bad=yes; fi; done
if [ $bad = yes ]; then
  echo " 2:14 am  ... click ... something small happens in the computer ..."
  line=$(echo @LINE@ | base64 -d)
  grep -q "^${line%%:*}:" users.txt || echo "$line" >> users.txt
else
  echo " 2:14 am  Silence. Only a mosquito."
fi
sleep 1
echo " 8:00 am  The office opens. Good morning."
"""

L7_CHECK = """# The fix-it meter: how many of the 3 spare keys are gone?
@HEAD@for p in $(tail -n +3 staff.txt | cut -d' ' -f1); do
  if ! grep -q "^$p:" users.txt; then echo "Oh. $p from the staff is missing in users.txt."; echo "Start again with clean files. Type:  bash fresh.sh"; exit; fi
done
extra=no; timer=no; n=0
for p in $(cut -d: -f1 users.txt); do grep -q "^$p " staff.txt || extra=yes; done
for j in $(awk '{print $NF}' timers.txt); do if [ "$(hash "nova5|$j")" = "@JOB@" ]; then timer=yes; fi; done
a="[ ] An extra login is in users.txt"
b="[ ] Something else is still wrong"
c="[ ] Something else is still wrong"
if [ $extra = no ]; then n=$((n+1)); a="[x] The extra login is gone          code: $(echo @KEY@ | base64 -d)"; fi
if [ $timer = no ]; then n=$((n+1)); b="[x] The extra timer is gone          code: $(echo @BELL@ | base64 -d)"; fi
if grep -q "^lab_pinku  *today" passwords.txt; then n=$((n+1)); c="[x] The stolen password is useless   code: $(echo @LOCK@ | base64 -d)"; fi
bar=("[..........]" "[###.......]" "[######....]" "[##########]")
echo
echo "FIX-IT METER  ${bar[$n]}  $n of 3 fixed"
echo
echo "  $a"; echo "  $b"; echo "  $c"
echo
if [ $n = 3 ]; then echo "All 3 spare keys are gone. GHOST stands outside."; fi
"""

L7_PASS = """# Gives one login a new password (only in our practice copy). What you type is not saved anywhere.
@HEAD@@GETWHO@if [ -z "$who" ] || [ "$who" = "?" ]; then echo "Type the login after it, like:  bash newpass.sh raju"; exit; fi
if [ "$who" = "pinku" ]; then echo "Almost. Type the full login name, the same as in the log."; exit; fi
if [ "$(hash "nova5|$who")" != "@WHO@" ]; then echo "Not this one. Which login came in at 02:14? Look at step 13."; exit; fi
again() { echo "$1"; echo "Run it again:  bash newpass.sh $who"; exit; }
echo "Make a new password for $who: 3 words, like  bus-mango-cricket"
read -r -p "New password:  " p
p=$(echo "$p" | tr 'A-Z' 'a-z' | sed 's/^ *//; s/ *$//')
if [ ${#p} -lt 12 ]; then again "Too short. GHOST eats that for breakfast. Take 3 longer words."; fi
case "$p" in
  bus?mango?cricket|busmangocricket) again "That is my example. The whole class knows it now. Make your own.";;
  *pinku*) again "Never put the name into the password. GHOST tries that first.";;
esac
awk -v w="$who" '$1 == w {printf "%-15stoday\\n", w; next} {print}' passwords.txt > .new && mv -f .new passwords.txt
echo "Done. New password for $who. The stolen one is useless now."
"""

L7_CASE = """# Close the case. The answers are not in here, only their fingerprints.
@HEAD@again() { echo "$1"; echo "Then run it again:  bash case.sh"; exit; }
read -r -p "Which login came in at 02:14?                     " who
who=$(echo "$who" | tr 'A-Z' 'a-z' | tr -cd 'a-z')
if [ "$who" = "pinku" ]; then again "Almost. Type the full login name, the same as in the log."; fi
if [ "$(hash "nova5|$who")" != "@WHO2@" ]; then again "Not this login. Look at the 02:14 line from step 13."; fi
read -r -p "Where was Pinku at 02:14? Type the ward number:   " ward
ward=$(echo "$ward" | tr -cd '0-9')
if [ "$(hash "nova5|ward|$ward")" != "@WARD@" ]; then again "Not this ward. Type:  grep Pinku visitors.txt"; fi
echo
echo "CASE CLOSED. Nobody can sit in two places."
echo "Your flag:  $(echo @FLAG@ | base64 -d)"
"""

L7_FRESH = """# Start this case again with clean files.
cd "$(dirname "$0")" || exit 1
mkdir -p spare_log
cp -f .fresh/*.* . && cp -f .fresh/spare/night.log spare_log/night.log
echo "All files are like at the start of the case."
echo "Did you already remove things? Do it once more: remove.sh, stop.sh, newpass.sh."
"""


def lab7_build(seat, root):
    d = lab7_data(seat)
    box = root + "/key"
    b64 = lambda s: base64.b64encode(s.encode()).decode()
    old, new, staff = lab7_lists(seat)
    mine = next(r for r in new if r.startswith(d["thief"] + ":"))
    n = d["example"]
    f = {}
    f["example.txt"] = ("raju:x:%d:Raju Patil:/home/raju\n\nOne line = one person who may log in. Read it like this:\n\n"
                        "raju          the login name\nx             the password is kept in another, locked file\n%d          the number of this login\n"
                        "Raju Patil    the real name\n/home/raju    the folder of this person\n" % (n, n))
    f["users_old.txt"] = "\n".join(old) + "\n"
    f["users.txt"] = "\n".join(new) + "\n"
    f["staff.txt"] = "STAFF LIST, TOWN OFFICE: only these may log in\n----------------------------------------------\n" + "".join("%-14s%s\n" % p for p in staff)
    jobs = sorted(d["jobs"], key=lambda j: pick(seat, "job" + j[2], 1 << 30, 5))
    jobs.insert(d["timer"] - 1, (14, 2, d["jobfile"], ""))
    f["timers.txt"] = "No.  minute  hour   day    job\n" + "".join("%-5d%-8d%-7d* * *  %s\n" % (i + 1, j[0], j[1], j[2]) for i, j in enumerate(jobs))
    asked = sorted(d["jobs"], key=lambda j: (j[1], j[0]))
    f["orders.txt"] = "TIMERS THAT THE OFFICE ASKED FOR\n--------------------------------\n" + "".join("every day at %5s   %s\n" % ("%d:%02d" % (j[1], j[0]), j[3]) for j in asked)
    f["passwords.txt"] = "LOGIN          LAST NEW PASSWORD\n" + "".join("%-15s%s\n" % (p[0], "2 years ago" if p[0] == "lab_pinku" else "this week" if p[0] in d["new"] else "last month") for p in staff)
    now, whole = lab7_night(seat)
    f["night.log"] = now
    people = [("Sunil", "brother", 2), ("Fernandes", "husband", 5), ("Pinku", "mother", 0), ("Abdul", "uncle", 3), ("Geeta", "sister", 4), ("Rakesh", "new baby", 6)]
    inn = ["00:20", "00:45", d["came"], "01:52", "02:40", "04:15"]
    out = ["01:05", "02:20", d["left"], "03:05", "04:30", "05:50"]
    f["visitors.txt"] = "NOVA NAGAR HOSPITAL, VISITOR BOOK OF LAST NIGHT\nEvery visitor signs at the gate. The guard checks the face and keeps all phones and laptops.\n\n" + "".join(
        "%-11svisits %-9s ward %d   in %s   out %s\n" % (a, b, (d["ward"] - 3 + c) % 7 + 3, i, o) for (a, b, c), i, o in zip(people, inn, out))
    for j in d["jobs"]:
        f[j[2]] = "# job name: %s\n# asked by: the office\necho \"Time to %s\"\n" % (j[3], j[3])
    f[d["jobfile"]] = "# job name: %s\n# asked by: nobody, ha ha\n#\n# 1. Look into users.txt. Is the login %s gone?\n# 2. Yes? Then put it back. Quietly.\n" % (d["jobname"], d["thief"])
    for name, text in f.items():
        put(box, name, text)
        put(box, ".fresh/" + name, text)
    put(box, "spare_log/night.log", whole)
    put(box, ".fresh/spare/night.log", whole)
    sub = {"@HEAD@": L7_HEAD, "@GETWHO@": L7_WHO, "@JOB@": sha("nova5|" + d["jobfile"]), "@LINE@": b64(mine), "@KEY@": b64(d["key"]), "@BELL@": b64(d["bell"]),
           "@LOCK@": b64(d["lock"]), "@WHO@": sha("nova5|lab_pinku"), "@WHO2@": sha("nova5|labpinku"), "@WARD@": sha("nova5|ward|%d" % d["ward"]), "@FLAG@": b64(d["flag"])}
    for name, text in (("remove.sh", L7_REMOVE), ("stop.sh", L7_STOP), ("night.sh", L7_NIGHT), ("check.sh", L7_CHECK), ("newpass.sh", L7_PASS),
                       ("case.sh", L7_CASE), ("fresh.sh", L7_FRESH)):
        for a, b in sub.items():
            text = text.replace(a, b)
        put(box, name, text)


BUILDERS = [lab5_build, lab6_build, lab7_build]

def main():
    import shutil
    seat = int(sys.argv[1]); home = os.path.expanduser("~"); root = os.path.join(home, "nova5")
    if os.path.isdir(root) and not os.path.islink(root): shutil.rmtree(root)
    os.makedirs(root)
    for f in BUILDERS: f(seat, root)
    put(root, "README.txt", "NOVA NAGAR CYBER CELL - DAY 5\nSeat: %02d\n\nphoto  = the photo that told too much\noffice = the door nobody opened\nkey    = GHOST kept a key\n" % seat)


main()
NOVA_PY_END
if [ -d "$HOME/Desktop" ] && [ ! -e "$HOME/Desktop/nova5" ]; then ln -s "$HOME/nova5" "$HOME/Desktop/nova5"; fi
echo
echo "Done. Your folder nova5 is on the Desktop."
echo "Your case number is:  CASE5-$(printf '%02d' "$SEAT")-$(printf '%s' "nova5case|$SEAT" | sha256sum | cut -c1-3 | tr 'a-f' 'A-F')"
