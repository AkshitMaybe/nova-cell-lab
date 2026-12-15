#!/bin/bash
# Nova Nagar Cyber Cell - Day 4 case files. Builds the folder ~/nova4 (practice files only, no sudo needed).
# Use:  bash d4.sh 07      (your seat number)
if [ -z "$1" ]; then echo "Type your seat number after it, like:  bash d4.sh 07"; exit 1; fi
case "$1" in *[!0-9]*) echo "Type only your seat number, like:  bash d4.sh 07"; exit 1;; esac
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


# Lab 1 "The locked results" (Day 4). Files go in ~/nova4/results. Standard library only, ASCII only.
# One tool: John the Ripper (on our own practice files). One idea: a word-list password falls in seconds, a 3-word one does not.
# Kali jumbo john + zip2john + unzip accept the pure-python ZipCrypto zip below (proven on real Kali, 15 Dec 2026).
import random

# ---- word pools (plain, Indian-student style; no l/1/O/0 confusion needed, these are words) ----
L1_PETS = ["sheru", "bruno", "tiger", "rocky", "simba", "moti", "lucky", "coco", "rani", "julie", "tommy", "leo"]
L1_NAMES = ["rohan", "aryan", "sagar", "nikhil", "omkar", "pranav", "sahil", "varun", "kabir", "yash",
            "tejas", "harsh", "aniket", "ketan", "vivek", "mayur"]
L1_SURN = ["sharma", "patil", "jadhav", "pawar", "joshi", "kadam", "shinde", "gaikwad", "chavan", "more"]
L1_CRIC = ["kohli", "dhoni", "rohit", "sachin", "bumrah", "pant", "rahul", "gill", "shami", "hardik"]
L1_WORDS = ["chai", "samosa", "vadapav", "cricket", "mumbai", "bollywood", "monsoon", "diwali", "mango",
            "filmy", "desi", "masala", "kalyan", "railway", "college", "hostel", "canteen", "topper", "backbench"]
L1_COMMON = ["password", "password123", "123456", "12345678", "qwerty", "iloveyou", "admin", "welcome",
             "letmein", "abc123", "india123", "indian", "cricket123", "mummy", "papa", "secret", "login",
             "money", "ganpati", "jaihind", "shivaji", "student", "exam2024", "result", "marks", "school",
             "friends", "mylove", "sweetu", "princess", "superman", "dragon", "monkey", "football", "chelsea",
             "senorita", "nahihoga", "bahubali", "pushpa", "jawan"]
L1_YEARS = list(range(1996, 2011))                 # 15 years
L1_JERSEY = ["7", "10", "18", "45", "1", "99"]
L1_ATSUF = ["@123", "@2004", "123", "007", "@007"]
# taunt words GHOST writes in CAPITALS (fun, evergreen, never scary)
L1_TAUNTS = ["CHAIWALA", "BACKBENCHER", "TOPPER", "POWERCUT", "RASCALS", "CATCHME", "TOOLATE", "SLEEPYHEADS",
             "DABBAWALA", "GULLYBOY", "BINDAAS", "FULLTOSS", "GOOGLY", "BOUNCER", "NIGHTOWL", "SHARMAJISON"]


def lab1_wordlist():
    """The small town word list: common passwords + name/pet/surname + year + cricket + name@123 style."""
    w = list(L1_COMMON)
    for p in L1_PETS:
        for y in L1_YEARS: w.append("%s%d" % (p, y))
    for n in L1_NAMES:
        for y in L1_YEARS: w.append("%s%d" % (n, y))
    for s in L1_SURN:
        for y in L1_YEARS: w.append("%s%d" % (s, y))
    for c in L1_CRIC:
        for j in L1_JERSEY: w.append("%s%s" % (c, j))
    for n in L1_NAMES:
        for suf in L1_ATSUF: w.append("%s%s" % (n, suf))
    for x in L1_WORDS:
        for suf in ["", "123", "2024", "@123"]: w.append("%s%s" % (x, suf))
    seen = set(); out = []
    for x in w:
        if x not in seen: seen.add(x); out.append(x)
    return out


def _l1_pool(group, seed):
    rnd = random.Random(seed); g = list(group); rnd.shuffle(g); return g


def lab1_clerk_pw(seat):
    pool = _l1_pool(["%s%d" % (p, y) for p in L1_PETS for y in L1_YEARS], "nova4-lab1-clerk")
    return pool[(seat - 1) % len(pool)]


def lab1_ghost_pw(seat):
    pool = _l1_pool(["%s%s" % (n, s) for n in L1_NAMES for s in L1_ATSUF] +
                    ["%s%s" % (c, j) for c in L1_CRIC for j in L1_JERSEY], "nova4-lab1-ghost")
    return pool[(seat - 1) % len(pool)]


def lab1_warden_pw(seat):
    """A 3-word password with dashes: NOT in the word list, so John can never find it."""
    pool = _l1_pool(L1_WORDS + L1_PETS, "nova4-lab1-warden-%d" % seat)
    return "%s-%s-%s" % (pool[0], pool[1], pool[2])


def lab1_data(seat):
    clerk = lab1_clerk_pw(seat); ghost = lab1_ghost_pw(seat)
    stamp = code(seat, "stamp", 4); bill = code(seat, "bill", 4)
    taunt = L1_TAUNTS[pick(seat, "taunt", len(L1_TAUNTS))]
    surv = code(seat, "survive", 4)
    return dict(
        case="CASE4-%02d-%s" % (seat, sha("nova4case|%d" % seat)[:3].upper()),
        count=str(len(lab1_wordlist())),
        clerk=clerk, ghost=ghost, warden=lab1_warden_pw(seat),
        stamp=stamp, bill=bill, taunt=taunt,
        surv_code="SURVIVE-" + surv, surv_only=surv,
        flag="NOVA{%s-%s}" % (stamp, bill), flag_in="%s-%s" % (stamp, bill),
    )


# ---------------- pure-python ZipCrypto (traditional PKWARE) zip maker ----------------
def lab1_make_zip(files, pw, seed=0):
    """files = [(name, text)]. Stored (no compression), classic ZipCrypto. Returns the zip bytes.
    Accepted by Kali's zip2john + john jumbo and by `unzip` (which asks the password by hand)."""
    import struct as _st, zlib as _zl
    tbl = []
    for i in range(256):
        c = i
        for _ in range(8):
            c = (c >> 1) ^ 0xedb88320 if c & 1 else c >> 1
        tbl.append(c)
    rnd = random.Random(seed)

    def enc_file(data):
        k = [0x12345678, 0x23456789, 0x34567890]

        def upd(b):
            k[0] = (k[0] >> 8) ^ tbl[(k[0] ^ b) & 0xff]
            k[1] = (k[1] + (k[0] & 0xff)) & 0xffffffff
            k[1] = (k[1] * 134775813 + 1) & 0xffffffff
            k[2] = (k[2] >> 8) ^ tbl[(k[2] ^ ((k[1] >> 24) & 0xff)) & 0xff]

        def kb():
            t = (k[2] | 2) & 0xffff
            return ((t * (t ^ 1)) >> 8) & 0xff

        for ch in pw.encode():
            upd(ch)
        crc = _zl.crc32(data) & 0xffffffff
        hdr = bytearray(rnd.randrange(256) for _ in range(11)) + bytes([(crc >> 24) & 0xff])
        out = bytearray()
        for b in hdr:
            out.append(kb() ^ b); upd(b)
        for b in data:
            out.append(kb() ^ b); upd(b)
        return crc, bytes(out)

    local = bytearray(); central = bytearray(); off = 0
    for name, text in files:
        data = text.encode() if isinstance(text, str) else text
        crc, enc = enc_file(data)
        nb = name.encode(); flag = 0x0001
        lh = _st.pack("<IHHHHHIIIHH", 0x04034b50, 20, flag, 0, 0, 0, crc, len(enc), len(data), len(nb), 0) + nb
        local += lh + enc
        central += _st.pack("<IHHHHHHIIIHHHHHII", 0x02014b50, 20, 20, flag, 0, 0, 0,
                            crc, len(enc), len(data), len(nb), 0, 0, 0, 0, 0, off) + nb
        off += len(lh) + len(enc)
    eocd = _st.pack("<IHHHHIIH", 0x06054b50, 0, 0, len(files), len(files), len(central), len(local), 0)
    return bytes(local) + bytes(central) + eocd


L1_MAKE_PASS = r'''#!/bin/bash
# Make your OWN password and let John try to crack it with the same word list.
cd ~/nova4/results || { echo "Type:  cd ~/nova4/results   then run me again."; exit 1; }
echo "Make up a NEW password (not a real one of yours) and press Enter."
echo "Use 3 words joined by - (like tiger-samosa-cloud):"
read -r PW
if [ ${#PW} -lt 6 ]; then echo; echo "NOT YET. Too short. Use 3 words with - between them."; exit 0; fi
printf '%s' "$PW" | sha256sum | cut -d' ' -f1 > mypass.hash
rm -f mypass.pot
john --format=raw-sha256 --pot=mypass.pot --wordlist=wordlist.txt mypass.hash >/dev/null 2>&1
if john --format=raw-sha256 --pot=mypass.pot --show mypass.hash 2>/dev/null | grep -q ':'; then
  echo
  echo "OH NO. John FOUND your password in the word list. It is a weak one."
  echo "Try again with 3 words joined by - (like mango-train-seven)."
elif ! echo "$PW" | awk -F'[- ]+' '{ok=(NF>=3); for(i=1;i<=NF;i++){if(length($i)<3)ok=0; if(seen[tolower($i)]++)ok=0}} END{exit !ok}'; then
  echo
  echo "NOT YET. This list did not have it, but it is still weak."
  echo "Use 3 DIFFERENT words with - between them (like mango-train-seven)."
else
  echo
  echo "GREAT. John tried every word in the list and could NOT find it."
  echo "Your password SURVIVED."
  echo "Your code is:  @SURV@"
fi
'''


def lab1_build(seat, root):
    d = lab1_data(seat)
    base = "results/"
    put(root, base + "wordlist.txt", "\n".join(lab1_wordlist()) + "\n")
    put(root, base + "clerk.hash", sha(d["clerk"]) + "\n")
    note = (
        "-- found taped to the exam office door, 11:40 pm --\n"
        "(scribbled on the back of a canteen bill no. B-%s)\n\n"
        "HELLO CYBER CELL.\n"
        "I LOCKED TONIGHT'S RESULTS. NOBODY GOES HOME.\n"
        "THE CLERK? HA. ONE PASSWORD FOR EVERYTHING. TOO EASY.\n"
        "MY LOCK IS DIFFERENT. YOU WILL NEVER GUESS: %s\n"
        "GOOD NIGHT, %s.\n"
        "        - GHOST\n"
    ) % (d["bill"], d["taunt"], d["taunt"])
    put(root, base + "ghost_note.txt", note)
    results = (
        "FIRST YEAR - FINAL RESULTS (DO NOT SHARE)\n"
        "Roll 12  Meera      pass\n"
        "Roll 19  Sana       pass\n"
        "Roll 23  Faizan     pass\n"
        "Roll 31  Ganesh     pass\n"
        "Roll 44  (topper)   pass\n"
        "\n"
        "Office stamp for tonight -> RESULT STAMP: %s\n"
    ) % d["stamp"]
    put(root, base + "results.zip", lab1_make_zip([("results.txt", results)], d["ghost"], seed=seat))
    put(root, base + "warden.zip",
        lab1_make_zip([("warden.txt", "Hostel warden private file. Not for students.\n")],
                      d["warden"], seed=seat + 100))
    put(root, base + "make_pass.sh", L1_MAKE_PASS.replace("@SURV@", d["surv_code"]))




# Day 4, lab 2 "The changed marks" (folder ~/nova4/marks): fingerprints, sha256sum -c, spare copy, signed letters, audit log.
# PRACTICE KEYS, made only for this lab on 15 Dec 2026. They protect nothing. A real private key is never put in a script.
L2_PRINCIPAL_N = int(
    "c6dc226631cad22bd02013987327b126f194e9875017834a88ffca918deb409f45c80ee6b47ed3ea79fd1a943b3365fe34792293683c5d009960cf9afa632afd"
    "286b54f4a1ad053c746b631100e71b737f3b837cab25ef74fd701888359f712f6c853ad927a11726107e6286b61b29341d51f6c993c6557ebe21586adb747b20"
    "ed702eeeda7db2f55fb306cabc486e3e2f355bd2f0e2383102da7543a83389c07142ad61dacb4d845649206cf6456735e2fc9800970d7847fc4b2ef54311590e"
    "dbbfb449fc4ddd287ccf41109d9d9f59baac0cd2e5a7696f8ba8f5227492c22c44f8b8590f002b481ef0bf578119dc6f3b034ceea430f06b68440d852bbcb4d7", 16)
L2_PRINCIPAL_D = int(
    "3a06318e057eb0cf529889748a3aa2ae4254b91a0a7ca7353069b2a9c09ca1968268b0306654e61b72223031e05ef6fbb2ee9af022bcba465a7aad1903711187"
    "722bc9f637814cc329bfcbd597a08244b3c8a1c281633da3b29a400e3e81ef7cc450265906a9dd1f4b8b6a799ed95359d429a90b83059ec759f850dc47d1e265"
    "b82fd55bc322d86139e5331c44ca4370572f1750f8c6b9107afdb5ebbefa8e8ab348924e42df48a514c7f014b3c16f9fc88012ed56ae3bbf6ac414ed5c2e41a2"
    "fd3a53240cb14a3748bc95cae9f8cab5da4db0fb4f738093e077def9406e997b11151ab04aaf0a041448413d3beb4dc7280f4d31321051326399917a300aed9", 16)
L2_PUB = (
    "-----BEGIN PUBLIC KEY-----\n"
    "MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAxtwiZjHK0ivQIBOYcyex\n"
    "JvGU6YdQF4NKiP/KkY3rQJ9FyA7mtH7T6nn9GpQ7M2X+NHkik2g8XQCZYM+a+mMq\n"
    "/ShrVPShrQU8dGtjEQDnG3N/O4N8qyXvdP1wGIg1n3EvbIU62SehFyYQfmKGthsp\n"
    "NB1R9smTxlV+viFYatt0eyDtcC7u2n2y9V+zBsq8SG4+LzVb0vDiODEC2nVDqDOJ\n"
    "wHFCrWHay02EVkkgbPZFZzXi/JgAlw14R/xLLvVDEVkO27+0SfxN3Sh8z0EQnZ2f\n"
    "WbqsDNLlp2lvi6j1InSSwixE+LhZDwArSB7wv1eBGdxvOwNM7qQw8GtoRA2FK7y0\n"
    "1wIDAQAB\n"
    "-----END PUBLIC KEY-----\n")
L2_GHOST_N = int(
    "a12ea6ae182a57f42f3377b6f259e37daaac421e4cc7adbae12530af894d122467e989bec1bc83ddb00c05fc593919616455b43f26b2f67cde89820d869ea9cb"
    "83a3d9adb91c15f40001f697ca3d3fed4bb8eae530ec449d20d4590b3358ee3fd2fe2d52403e86e81dbcff386baaeedf3bf324629441df1b7c343129e6756cb7"
    "a3be113958dfd13e2745c1789e17e4dca9af9ee147ddb0b1309f9fda4afdb64d52071be78f6aed2f7c89b4eb84eaca6f2208c3c9f05afc3817177e5b85d31e52"
    "8e79fc917aaed8fc0edf80d03d6e28b5f43bbb85131e64d4bb68a70098b3a974b576a70a27c5ef86555e83173e17fa4197ce2af73f744659c90778b78b9cc93b", 16)
L2_GHOST_D = int(
    "3b5228163ade9ab04c0eed286fd9955852d0432553acc9cbd5c11242088e4cf709277282ba5adf4d5fd58cfe6af810d73f4e2ba07265bb4209c5221048536cba"
    "722083a4e453e9e07b803d796ffd4ae1d2d4a3dee63a8ea625c7015e95ef4d00406f3bcee1c621709c414acd4113100728d13bbaec45b20f338f21e901e085ba"
    "1b03bdda74c1a2073bd976a465b4afdf01233bb7c9cddd11251a668e94412a647f28de7e6750b5795967e7dfcf5b3b0b962cc624cf74439c41a197322c0c4fb0"
    "4e6ee77cea41ce4db687e2e168bb99b67936e141e19076a9562c2aa39e6dd352e3a20c68fd78f9ef57b96363a6b3596dbb5141f0f35d8afb953bfab140f3dc9", 16)

L2_CLASSES = "abcdefghjkmn"      # 12 class files, no i and no l (they look like 1)
L2_PICKS = "defghjkmn"           # the changed file is one of these 9: a, b and c always match in step 4
L2_STUDENTS = ["Rohan", "Sneha", "Aman", "Pooja", "Vikas", "Komal", "Nikhil", "Divya", "Sahil", "Ritu", "Karan", "Neelam", "Tushar", "Payal", "Gaurav"]
L2_OTHERS = ["Aarti", "Bhavesh", "Chetan", "Deepak", "Esha", "Farhan", "Gita", "Harsh", "Isha", "Jatin", "Kavita", "Lata", "Manoj", "Nisha", "Omkar",
             "Priya", "Rahul", "Sameer", "Tina", "Umesh", "Varsha", "Yash", "Zoya", "Anil", "Bharti", "Dinesh", "Faiz", "Hema", "Kiran", "Mahesh",
             "Naina", "Prakash", "Rekha", "Suraj", "Tanvi", "Vijay", "Ankita", "Ganesh", "Jyoti", "Ramesh"]
L2_SEALS = ["MANGO", "PARROT", "BRIDGE", "LANTERN", "TURBAN", "COCONUT", "PEACOCK", "RICKSHAW", "MARIGOLD", "UMBRELLA"]
L2_FAKE_SEALS = ["TIGER", "CROWN", "DIAMOND", "ROCKET", "THUNDER"]


def lab2_sheet(seat, c):
    """the right marks of one class: 8 names, only the chosen student sits in the chosen class"""
    d = lab2_base(seat)
    order = sorted(L2_OTHERS, key=lambda n: pick(seat, "n" + c + n, 1 << 30))
    n = 8 if c != d["cls"] else 7
    rows = [[name, 38 + pick(seat, "m" + c + name, 55)] for name in order[:n]]     # 38 to 92: nobody else is near 99
    if c == d["cls"]:
        for r in rows:
            if r[1] == d["real"]: r[1] += 20
        rows.insert(2 + pick(seat, "pos", 4), [d["student"], d["real"]])
    return rows


def lab2_base(seat):
    # plain counting, not chance: two cadets who sit side by side never get the same answer
    return dict(cls=L2_PICKS[(seat * 4) % 9], other=L2_PICKS[(seat * 4 + 2) % 9], student=L2_STUDENTS[(seat * 4) % 15], real=31 + (seat * 5) % 17,
                note="%d%d" % (2 + seat % 5, 1 + (seat * 2) % 9), real_letter="ab"[seat % 2], seal=L2_SEALS[(seat * 3) % 10],
                changed="02:%02d" % (16 + seat % 4), out="02:%02d" % (21 + (seat * 7) % 30), login="lab_pinku")


def lab2_text(rows, c):
    return "NOVA NAGAR COLLEGE   Class %s\n-----------------------------\n" % c.upper() + "".join("%-14s%d\n" % (a, b) for a, b in rows)


def lab2_notes(seat):
    m = lab2_base(seat)["note"]
    return "Raju has %s marks.\n" % m, "Raju has 9%s marks.\n" % m[1]


def lab2_files(seat):
    """the 12 right files: {name: text}"""
    return {"class_%s.txt" % c: lab2_text(lab2_sheet(seat, c), c) for c in L2_CLASSES}


def lab2_sign(text, n, d):
    """a normal RSA signature (PKCS 1 v1.5, SHA-256), the same one that openssl dgst -sign makes"""
    info = bytes.fromhex("3031300d060960864801650304020105000420") + hashlib.sha256(text.encode()).digest()
    block = b"\x00\x01" + b"\xff" * (256 - 3 - len(info)) + b"\x00" + info
    return pow(int.from_bytes(block, "big"), d, n).to_bytes(256, "big")


def lab2_data(seat):
    d = lab2_base(seat)
    a, b = lab2_notes(seat)
    f = {k: sha(v) for k, v in lab2_files(seat).items()}
    d.update(print1=sha(a), print2=sha(b), list_print=f["class_%s.txt" % d["other"]], eye_print=f["class_c.txt"],
             safe="SAFE-" + code(seat, "l2safe"), flag="NOVA{%s-%s-%s}" % (d["login"], d["student"].lower(), code(seat, "l2flag", 2)))
    return d


def lab2_log(seat):
    d = lab2_base(seat)
    mine = "class_%s.txt" % d["cls"]
    ev = [("18:05", "library", "LOGIN", "-"), ("18:20", "library", "READ", "books.txt"), ("19:10", "library", "LOGOUT", "-"),
          ("20:30", "office_desk", "LOGIN", "-"), ("20:41", "office_desk", "CHANGED", "timetable.txt"), ("20:55", "office_desk", "READ", "holidays.txt"),
          ("21:15", "office_desk", "LOGOUT", "-"), ("21:40", "kulkarni", "LOGIN", "-")]
    ev += [("21:%02d" % (44 + i), "kulkarni", "READ", "class_%s.txt" % c) for i, c in enumerate(L2_CLASSES)]
    ev += [("22:00", "kulkarni", "MADE", "prints.txt")]
    ev += [("22:%02d" % (2 + i // 3), "kulkarni", "COPIED", "class_%s.txt" % c) for i, c in enumerate(L2_CLASSES)]
    ev += [("22:10", "kulkarni", "LOGOUT", "-"), ("23:05", "guard", "LOGIN", "-"), ("23:07", "guard", "READ", "cricket_score.txt"), ("23:09", "guard", "LOGOUT", "-"),
           ("02:14", d["login"], "LOGIN", "-"), ("02:15", d["login"], "READ", mine), (d["changed"], d["login"], "CHANGED", mine), (d["out"], d["login"], "LOGOUT", "-"),
           ("06:30", "kulkarni", "LOGIN", "-")]
    ev += [("06:%02d" % (35 + i), "kulkarni", "PRINTED", "class_%s.txt" % c) for i, c in enumerate(L2_CLASSES)]
    ev += [("06:50", "kulkarni", "LOGOUT", "-")]
    return "TIME   LOGIN        WHAT     FILE\n" + "".join("%-7s%-13s%-9s%s\n" % e for e in ev)


L2_VERIFY = """# Did the Principal really sign this letter?
if [ ! -f "$1.sig" ]; then echo "Type:  bash verify.sh letter_a"; exit; fi
echo "Checking $1 with the Principal's public key:"
openssl dgst -sha256 -verify principal.pub -signature $1.sig $1 2>/dev/null
"""

L2_CHECK = """# Are all 12 class files right again?
cd "$(dirname "$0")" || exit 1
export LC_ALL=C
if ! echo "@LIST@  prints.txt" | sha256sum -c --status 2>/dev/null; then
  echo "The list prints.txt is not the 10 pm list any more. Bring it back. Type:"
  echo "  cp -f spare/prints.txt prints.txt"
  exit
fi
bad=$(sha256sum -c prints.txt 2>/dev/null | grep FAILED | cut -d: -f1)
if [ -n "$bad" ]; then
  echo "NOT OK yet. Still wrong:" $bad
  echo "Bring the right file back from the spare folder. Type:"
  for f in $bad; do echo "  cp -f spare/$f $f"; done
  exit
fi
echo "All 12 files are right again. Well done."
echo "Your code:  $(echo @CODE@ | base64 -d)"
"""

L2_CASE = """# Close the case. The answers are not in here, only their fingerprints.
cd "$(dirname "$0")" || exit 1
small() { echo "$1" | tr 'A-Z' 'a-z' | tr -cd 'a-z'; }
hash() { printf '%s' "$1" | sha256sum | cut -c1-64; }
read -r -p "Which login changed the marks?   " who
who=$(small "$who")
if [ "$who" = "pinku" ]; then echo "Almost. Type the full login name, the same as in audit.log."; echo "Run it again:  bash case.sh"; exit; fi
if [ "$(hash "nova2|$who")" != "@WHO@" ]; then echo "Not this login. Look at the CHANGED line from step 12."; echo "Run it again:  bash case.sh"; exit; fi
read -r -p "Whose marks did it change?       " name
name=$(small "$name")
if [ "$(hash "nova2|$name")" != "@NAME@" ]; then echo "Not this student. Look at the line with 99 marks in step 7. The name starts with @LETTER@."; echo "Run it again:  bash case.sh"; exit; fi
echo
echo "CASE CLOSED. You have proof."
echo "Your flag:  $(echo @FLAG@ | base64 -d)"
"""


def lab2_build(seat, root):
    d = lab2_data(seat)
    box = root + "/marks"
    b64 = lambda s: base64.b64encode(s.encode()).decode()
    a, b = lab2_notes(seat)
    put(box, "note.txt", a)
    put(box, "note2.txt", b)
    right = lab2_files(seat)
    prints = "".join("%s  %s\n" % (sha(t), n) for n, t in sorted(right.items()))
    put(box, "prints.txt", prints)
    mine = "class_%s.txt" % d["cls"]
    for n, t in right.items():
        put(box, "spare/" + n, t, 0o444)                                           # read only: a copy the wrong way round is refused
        put(box, n, t if n != mine else t.replace("%-14s%d\n" % (d["student"], d["real"]), "%-14s99\n" % d["student"]))
    put(box, "spare/prints.txt", prints, 0o444)
    put(box, "audit.log", lab2_log(seat))
    real = ("NOVA NAGAR COLLEGE, OFFICIAL LETTER\n\nThe marks list from 10 pm is the right list.\nPlease do not print any other list.\n\nSeal word: %s\n\nThe Principal\n" % d["seal"])
    fake = ("NOVA NAGAR COLLEGE, NEW OFFICIAL LETTER\n\nThe list with 99 marks is the right list.\nNo need to check anything. Trust me.\n\nSeal word: %s\n\nThe Principal\n" % L2_FAKE_SEALS[seat % 5])
    for x in "ab":
        text = real if x == d["real_letter"] else fake
        put(box, "letter_" + x, text)
        put(box, "letter_%s.sig" % x, lab2_sign(text, L2_PRINCIPAL_N, L2_PRINCIPAL_D) if text is real else lab2_sign(text, L2_GHOST_N, L2_GHOST_D))
    put(box, "principal.pub", L2_PUB)
    put(box, "verify.sh", L2_VERIFY)
    put(box, "check.sh", L2_CHECK.replace("@LIST@", sha(prints)).replace("@CODE@", b64(d["safe"])))
    put(box, "case.sh", L2_CASE.replace("@WHO@", sha("nova2|" + d["login"].replace("_", ""))).replace("@NAME@", sha("nova2|" + d["student"].lower()))
        .replace("@FLAG@", b64(d["flag"])).replace("@LETTER@", d["student"][0]))


# Lab 3 "The chai stall notes": base64 slip > letter shift slip > text behind a photo > gpg lock > second gpg lock with the flag.
# gpg is called once here with its own throwaway home folder. If gpg is not there, the two boxes are locked with openssl instead
# and open.sh / lock.sh get the openssl line: the cadet types the same commands and the same keys.
L3_W1 = ["tiger", "mango", "robot", "camel", "pencil", "monkey", "lemon", "window", "parrot", "cricket"]
L3_W2 = ["rain", "lamp", "kite", "moon", "drum", "milk", "bell", "tent", "door", "fish"]
L3_W3 = ["train", "spoon", "bread", "tower", "shoes", "river", "cloud", "chair", "field", "honey"]
L3_MAGIC = ["kettle", "ginger", "sugar", "samosa", "biscuit", "butter", "saucer"]
L3_WARM = ["MILK", "CAKE", "BOOK", "DESK", "GAME", "TREE", "SHIP", "GOLD"]
L3_SHIFTS = [7, 11, 5, 17, 9, 21, 6, 15, 19, 8, 22]
L3_COLOURS = {"red": (186, 62, 52), "green": (72, 132, 98), "yellow": (232, 184, 78)}
L3_JOKES = ["Nothing here. Only a round chai stain.", "Nothing here. Only half a biscuit. It fell in. RIP.", "Nothing here. Only a canteen bill: 2 chai, 1 vada pav, not paid.",
            "Nothing here. Only an ant. The ant says good morning.", "Nothing here. Only a note from Bhola Kaka: wash this glass!",
            "Nothing here. Only old exam chits. Not today's case, officer.", "Nothing here. Only sugar. A lot of sugar."]
L3_AZ = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"


def lab3_move(text, n):
    return "".join(L3_AZ[(L3_AZ.index(c) + n) % 26] if c in L3_AZ else c for c in text)


def lab3_data(seat):
    w1, w2, w3 = L3_W1[seat % 10], L3_W2[(seat * 3 + seat // 10) % 10], L3_W3[(seat * 7 + seat // 10) % 10]
    magic, table = L3_MAGIC[seat % 7], 23 + (seat * 17) % 73
    return dict(w1=w1, w2=w2, w3=w3, key=f"{w1}-{w2}-{w3}", magic=magic, table=table, key2=f"{magic}-{table}",
                glass=2 + (seat * 3) % 8, warm=L3_WARM[(seat * 3) % 8], shift=L3_SHIFTS[seat % 11],
                photo=["red", "green", "yellow"][seat % 3], wide=520 + (seat * 7) % 31 * 5,
                lock_code="LOCK-" + code(seat, "l3lock"), flag="NOVA{CHAI-" + code(seat, "l3flag") + "}")


def lab3_photo(wide, wall, glasses):
    """a flat drawing of 1 to 3 cutting chai glasses with a paper slip under the first one: PNG bytes, standard library only"""
    high = 400
    rows = [bytearray(bytes(wall) * wide) for _ in range(high)]

    def span(y, x0, x1, col, a=1.0):   # one line from x0 to x1 with soft ends
        x0, x1 = max(0.0, x0), min(float(wide), x1)
        if y < 0 or y >= high or x1 <= x0: return
        row, i0, i1 = rows[y], int(x0), int(x1)
        def dot(x, k):
            k = round(k * 4) / 4   # few shades: a small file, so strings shows less rubbish
            for c in range(3): row[3 * x + c] = int(row[3 * x + c] * (1 - k) + col[c] * k)
        if i0 == i1: return dot(i0, a * (x1 - x0))
        first = i0 if x0 == i0 else i0 + 1
        if first > i0: dot(i0, a * (first - x0))
        if a == 1.0: row[3 * first:3 * i1] = bytes(col) * (i1 - first)
        else:
            for x in range(first, i1): dot(x, a)
        if x1 > i1: dot(i1, a * (x1 - i1))

    def oval(cx, cy, rx, ry, col, a=1.0):
        for y in range(int(cy - ry), int(cy + ry) + 1):
            k = 1 - ((y + .5 - cy) / ry) ** 2
            if k > 0: span(y, cx - rx * k ** .5, cx + rx * k ** .5, col, a)

    for y in range(0, 58):   # the stall's striped roof
        for i in range(wide // 40 + 1):
            cut = 0 if y < 38 else 20 - max(0, 400 - (y - 38) ** 2) ** .5
            if cut < 20: span(y, i * 40 + cut, i * 40 + 40 - cut, (210, 38, 48) if i % 2 else (244, 243, 240))
    for y in range(286, high): span(y, 0, wide, (112, 74, 48) if y > 292 else (146, 100, 66))
    for y in (322, 358): span(y, 0, wide, (96, 62, 40))
    step = wide / (glasses + 1)
    for g in range(glasses): oval(step * (g + 1), 342, 66, 10, (84, 54, 34))
    for g in range(glasses):
        cx = step * (g + 1)
        if g == 0:
            for y in range(333, 352): span(y, cx + 8 + (y - 333) * .5, cx + 98 + (y - 333) * .9, (250, 248, 240))
            for y in (339, 344): span(y, cx + 48, cx + 88, (150, 150, 155))
        for y in range(150, 342):
            half = 52 - (y - 150) * 17 / 192
            span(y, cx - half, cx + half, (214, 226, 226))
            if 172 <= y < 330:
                span(y, cx - half + 6, cx + half - 6, (226, 178, 124) if y < 182 else (176, 108, 56))
                if y > 236:
                    for r in (-.6, -.2, .2, .6): span(y, cx + r * half - 1.5, cx + r * half + 1.5, (204, 142, 88))
            span(y, cx - half + 10, cx - half + 15, (240, 246, 246))
        oval(cx, 150, 52, 8, (236, 243, 243)); oval(cx, 150, 46, 5.5, (190, 204, 204))
        for s in (-20, 0, 20):
            for y in range(74, 136):
                t = (y - 74) / 62
                sway = 6 * (4 * ((t * 2) % 1) * (1 - (t * 2) % 1)) * (1 if int(t * 2) % 2 else -1)
                span(y, cx + s + sway - 2.5, cx + s + sway + 2.5, (255, 255, 255), .25 + .25 * round(2 * t))
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    body = zlib.compress(b"".join(b"\0" + bytes(r) for r in rows), 9)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", wide, high, 8, 2, 0, 0, 0)) + chunk(b"IDAT", body) + chunk(b"IEND", b"")


L3_SHIFT = r'''#!/bin/bash
# shift.sh moves every letter back.
#   bash shift.sh glass.txt      tries all 25 numbers, first line only
#   bash shift.sh glass.txt 4    moves the whole slip back 4 steps
A=ABCDEFGHIJKLMNOPQRSTUVWXYZ
back() { tr a-z A-Z | tr "${A:$1}${A:0:$1}" "$A"; }
f="$1"; [ -f "$f" ] || f="$1.txt"
if [ ! -f "$f" ]; then echo "I cannot find that file. Type ls and look at the names."; exit; fi
slip=$(sed '1,/^---/d' "$f" | tr -d '\0')
if [ -z "$slip" ]; then echo "No moved letters in $f. Is this the right glass?"; exit; fi
n="${2//[!0-9]/}"
if [ -z "$n" ]; then
  echo "All 25 numbers, first line only. Which line is real English?"; echo
  for n in $(seq 1 25); do printf '%3d   ' "$n"; echo "$slip" | head -n 1 | back "$n"; done
  echo; echo "Found it? Type the same line again with your number at the end."
else
  n=$((10#$n % 26)); echo "Every letter moved back $n:"; echo; echo "$slip" | back "$n"
fi
'''

L3_OPEN = '''# open.sh = open a locked file. The tool is called @TOOL@.
# It asks for the key. Wrong key = it stays locked.
@LINE@
'''
L3_LOCK = '''# lock.sh = lock a file. The tool is called @TOOL@.
# It asks for a key. You choose the key. Do not forget it.
@LINE@
'''
L3_NO_OPEN = '|| printf "\\nNOT OPENED. Look at the file name. Then try the key again: small letters, dashes.\\n"'
L3_NO_LOCK = '|| printf "\\nNOT LOCKED. Look at the file name. Then type a key. It cannot be empty.\\n"'
L3_LOCKED = '&& printf "\\nLOCKED. New file: ${1%.txt}.gpg\\n" '
L3_GPG = "gpg -q --no-symkey-cache --pinentry-mode loopback"
L3_SSL = "openssl enc -aes-256-cbc -pbkdf2 -a"

L3_CHECK = r'''#!/bin/bash
# check.sh looks at your locked file mine.gpg
f=mine.gpg
if [ ! -s mine.txt ]; then echo "No mine.txt yet. Type this first:  echo my secret is chai > mine.txt"
elif [ ! -s $f ]; then echo "No mine.gpg yet. Type this first:  bash lock.sh mine.txt"
elif ! head -n 1 $f | grep -q -e '-----'; then echo "mine.gpg is not locked. Type again:  bash lock.sh mine.txt"
else echo "Yes, mine.gpg is really locked."; echo "Your code: $(echo @CODE@ | base64 -d)"
fi
# Officer, you read my script? Good habit. You already know what that rubbish word is.
'''


def lab3_gpg(home, key, text):
    """lock text with the real gpg; returns the locked text, or None when gpg is missing or fails"""
    put(home, "in", text)
    try:
        r = subprocess.run(["gpg", "--homedir", home, "--batch", "--yes", "-q", "--no-symkey-cache", "--pinentry-mode", "loopback", "--passphrase", key,
                            "--s2k-count", "1048576", "-a", "-o", os.path.join(home, "out"), "-c", os.path.join(home, "in")],
                           stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=20)
        data = open(os.path.join(home, "out"), "rb").read()
        return data if r.returncode == 0 and data.startswith(b"-----BEGIN PGP MESSAGE") else None
    except (OSError, subprocess.SubprocessError):
        return None


def lab3_ssl(key, text):
    """plan B: the same lock idea with openssl"""
    try:
        r = subprocess.run(L3_SSL.split() + ["-pass", "pass:" + key], input=text.encode(), stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=20)
        return b"-----LOCKED FILE-----\n" + r.stdout if r.returncode == 0 and r.stdout else None
    except (OSError, subprocess.SubprocessError):
        return None


def lab3_build(seat, root):
    import shutil
    d, f = lab3_data(seat), "notes/"
    slip1 = (f"SLIP 1\nHa ha. You can read this? So base64 is not a lock.\n\nFirst word: {d['w1']}\nMy table number: {d['table']}\n"
             f"Slip 2 is under glass {d['glass']}. Type: cat glass{d['glass']}.txt\n\nGHOST\n")
    while len(slip1) % 3 == 0: slip1 += "\n"   # so that the code always ends with =
    put(root, f + "note1.txt", base64.encodebytes(slip1.encode()))
    slip2 = (f"WELL DONE OFFICER. STILL NOT A LOCK.\n\nSECOND WORD: {d['w2'].upper()}\nNO MORE PAPER. THE THIRD WORD IS INSIDE A PHOTO.\n"
             f"LOOK AT THE {d['photo'].upper()} ONE: {d['photo'].upper()}.PNG\n\nGHOST\n")
    for g in range(2, 10):
        if g == d["glass"]:
            text = f"SLIP 2\nSmall one by hand, moved 3 steps:  {lab3_move(d['warm'], 3)}\n\nThe rest is moved by another number. Find it!\n----------\n" + lab3_move(slip2, d["shift"])
        else: text = L3_JOKES[(g + seat + (g > d["glass"]) * 6) % 7] + "\n"
        put(root, f + f"glass{g}.txt", text)
    put(root, f + "wheel.txt", "Find the slip letter in the top row. The real letter is right below it.\n\nSLIP:  " + " ".join(L3_AZ) + "\nREAL:  " + " ".join(L3_AZ[-3:] + L3_AZ[:-3]) + "\n")
    put(root, f + "shift.sh", L3_SHIFT)
    for i, (name, wall) in enumerate(L3_COLOURS.items()):
        right = name == d["photo"]
        tail = (f"A hidden note is not a locked note.\nThird word: {d['w3']}\nMy next letter has a REAL lock: last.gpg\n"
                "The key is my 3 words, small letters, with a dash between them.\nLike this: first-second-third\nGHOST\n") if right else "Wrong photo, officer. Here is only chai. GHOST\n"
        put(root, f + name + ".png", lab3_photo(d["wide"] if right else 700 + 10 * i, wall, (seat + i) % 3 + 1) + b"\n\n\n" + tail.encode())
    last = (f"So you had the key. Only then it opens.\n\nMagic word: {d['magic']}\n\nMy last box is flag.gpg\nIts key: the magic word, a dash, my table number.\n"
            "The table number? You saw it in slip 1.\nGHOST\n")
    flag = (f"You win this round, officer.\n\nYour flag: {d['flag']}\n\nThe tea uncle knows nothing. I only took his bill paper.\nGHOST\n\nsent from G-LAPTOP\n")
    home = os.path.join(root, "notes", ".lockroom")
    os.makedirs(home, exist_ok=True); os.chmod(home, 0o700)
    boxes = [lab3_gpg(home, d["key"], last), lab3_gpg(home, d["key2"], flag)]
    try: subprocess.run(["gpgconf", "--homedir", home, "--kill", "all"], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=10)
    except (OSError, subprocess.SubprocessError): pass
    shutil.rmtree(home, ignore_errors=True)
    if all(boxes):
        tool = "gpg"
        line_open = f'{L3_GPG} -d "$1" 2>/dev/null {L3_NO_OPEN}'
        line_lock = f'{L3_GPG} --yes -a -o "${{1%.txt}}.gpg" -c "$1" 2>/dev/null {L3_LOCKED}{L3_NO_LOCK}'
    else:
        tool, boxes = "openssl", [lab3_ssl(d["key"], last), lab3_ssl(d["key2"], flag)]
        line_open = f'tail -n +2 "$1" | {L3_SSL} -d -out .box 2>/dev/null && cat .box {L3_NO_OPEN}'
        line_lock = f'out="${{1%.txt}}.gpg"; {L3_SSL} -in "$1" -out .box 2>/dev/null && (echo "-----LOCKED FILE-----"; cat .box) > "$out" {L3_LOCKED}{L3_NO_LOCK}'
    put(root, f + "last.gpg", boxes[0] or "gpg and openssl are both missing on this PC. Raise your hand.\n")
    put(root, f + "flag.gpg", boxes[1] or "gpg and openssl are both missing on this PC. Raise your hand.\n")
    put(root, f + "open.sh", L3_OPEN.replace("@TOOL@", tool).replace("@LINE@", line_open))
    put(root, f + "lock.sh", L3_LOCK.replace("@TOOL@", tool).replace("@LINE@", line_lock))
    put(root, f + "check.sh", L3_CHECK.replace("@CODE@", base64.b64encode(d["lock_code"].encode()).decode()))


# Day 4, lab 4 "The fest Wi-Fi": makes ~/nova4/wifi/fest.pcap, a small saved recording that Wireshark opens.
# Every packet is written here byte by byte. Nothing is recorded from a real network.
# All names end in .example or .test (reserved words), all addresses are private, the people and the password are made up.
L4_T0 = 1797341520            # 15 Dec 2026, 7:02 pm in India: the fest evening, hours before the marks were changed
L4_REAL = "novacollege.example"
L4_FAKES = ["novacollage", "novacolege", "novvacollege", "novacolleqe", "navacollege", "novaccollege", "novacollegee", "nowacollege"]
L4_BANKS = ["kite-bank", "mango-bank", "river-bank", "peacock-bank", "lotus-bank", "cloud-bank", "monsoon-bank"]
L4_WORDS = ["rocket", "mango", "samosa", "tiger", "cricket", "monsoon", "biscuit", "peacock", "jalebi", "kitchen", "window"]
L4_BOX = "10.0.0.1"           # the fest Wi-Fi box: gives addresses, answers name questions, has the join page


def lab4_facts(seat):
    """everything that is different per seat (neighbours always differ)"""
    d = dict(user="lab_pinku",
             fake=L4_FAKES[seat * 3 % 8] + ".example",
             bank=L4_BANKS[seat * 2 % 7] + ".example",
             password=L4_WORDS[seat * 4 % 11] + "".join("23456789"[pick(seat, f"l4pw{i}", 8)] for i in range(2)),
             half=code(seat, "l4half"),
             crew="CREW-%d" % (23 + seat * 7 % 73),
             guest="GUEST-%d" % (21 + seat * 5 % 70),
             real_ip="10.0.5.%d" % (20 + seat * 11 % 97),
             ghost_ip="10.0.0.%d" % (41 + seat * 7 % 50),
             pinku_ip="10.0.0.%d" % (101 + seat * 3 % 37))
    d["flag"] = "NOVA{%s-%s}" % (d["half"], d["password"])
    return d


def lab4_sum(b):
    """the checksum used by IP, UDP and TCP"""
    if len(b) % 2: b += b"\0"
    s = sum(struct.unpack("!%dH" % (len(b) // 2), b))
    while s >> 16: s = (s & 0xFFFF) + (s >> 16)
    return ~s & 0xFFFF


def lab4_ip(a):
    return bytes(int(x) for x in a.split("."))


def lab4_name(n):
    return b"".join(bytes([len(p)]) + p.encode() for p in n.split(".")) + b"\0"


class lab4_Tape:
    """collects packets as (time, bytes) and writes a classic pcap file"""

    def __init__(self, seat):
        self.seat, self.rows, self.ids, self.port, self.macs = seat, [], {}, 49200 + seat * 13, {}
        self.rnd = random.Random(7000 + seat)

    def mac(self, ip):
        # every address outside the fest network is reached through the Wi-Fi box
        if not ip.startswith("10.0.0."): ip = L4_BOX
        if ip not in self.macs: self.macs[ip] = bytes([2, 0, 0x1A, 0xE0 + self.seat % 16, 0x90, int(ip.split(".")[3])])
        return self.macs[ip]

    def eth(self, t, dst, src, kind, body):
        self.rows.append((t, dst + src + struct.pack("!H", kind) + body))

    def ip(self, t, src, dst, proto, body, smac=None, dmac=None):
        self.ids[src] = n = (self.ids.get(src, self.rnd.randrange(1000, 30000)) + 1) & 0xFFFF
        ttl = 64 if src.startswith("10.0.0.") or src == "0.0.0.0" else 57
        h = struct.pack("!BBHHHBBH4s4s", 0x45, 0, 20 + len(body), n, 0x4000, ttl, proto, 0, lab4_ip(src), lab4_ip(dst))
        h = h[:10] + struct.pack("!H", lab4_sum(h)) + h[12:]
        self.eth(t, dmac or self.mac(dst), smac or self.mac(src), 0x0800, h + body)

    def udp(self, t, src, sp, dst, dp, data, smac=None, dmac=None):
        head = struct.pack("!HHHH", sp, dp, 8 + len(data), 0)
        c = lab4_sum(lab4_ip(src) + lab4_ip(dst) + struct.pack("!BBH", 0, 17, 8 + len(data)) + head + data) or 0xFFFF
        self.ip(t, src, dst, 17, head[:6] + struct.pack("!H", c) + data, smac, dmac)

    def arp(self, t, who, asks):
        """who asks: which device has this address? and the answer"""
        a, b = self.mac(who), self.mac(asks)
        self.eth(t, b"\xff" * 6, a, 0x0806, struct.pack("!HHBBH", 1, 0x0800, 6, 4, 1) + a + lab4_ip(who) + b"\0" * 6 + lab4_ip(asks) + b"\0" * 18)
        self.eth(t + 0.002, a, b, 0x0806, struct.pack("!HHBBH", 1, 0x0800, 6, 4, 2) + b + lab4_ip(asks) + a + lab4_ip(who) + b"\0" * 18)

    def ping(self, t, src, dst, times):
        n = self.rnd.randrange(1000, 60000)
        for i in range(times):
            for kind, a, b, dt in ((8, src, dst, 0), (0, dst, src, 0.011)):
                body = struct.pack("!BBHHH", kind, 0, 0, n, i + 1) + bytes(range(0x10, 0x48))
                self.ip(t + i + dt, a, b, 1, body[:2] + struct.pack("!H", lab4_sum(body)) + body[4:])

    def clock(self, t, src):
        """a phone asks a time server for the right time (NTP)"""
        srv, p, n = "10.0.9.5", self.newport(), int(L4_T0 + t) + 2208988800
        self.udp(t, src, p, srv, 123, struct.pack("!BBbbII4sQQQII", 0x23, 0, 6, -20, 0, 0, b"\0" * 4, 0, 0, 0, n, 77))
        self.udp(t + 0.021, srv, 123, src, p, struct.pack("!BBbbII4sIIIIIIII", 0x24, 2, 6, -20, 300, 900, lab4_ip("10.0.9.9"), n - 40, 5, n, 77, n, 900000, n, 990000))

    def newport(self):
        self.port += 1 + self.port % 3
        return self.port

    def dns(self, t, src, name, addr):
        """the phone book: which address has this name?"""
        n, p = self.rnd.randrange(0x1000, 0xFFFF), self.newport()
        q = lab4_name(name) + struct.pack("!HH", 1, 1)
        self.udp(t, src, p, L4_BOX, 53, struct.pack("!HHHHHH", n, 0x0100, 1, 0, 0, 0) + q)
        self.udp(t + 0.018, L4_BOX, 53, src, p, struct.pack("!HHHHHH", n, 0x8180, 1, 1, 0, 0) + q + struct.pack("!HHHIH", 0xC00C, 1, 1, 300, 4) + lab4_ip(addr))

    def dhcp(self, t, host, addr, new):
        """a device joins and gets its address. The device says its own name (option 12)"""
        mac, xid = self.mac(addr), self.rnd.randrange(1 << 31)
        secs = bytes([0, 0, 0x0E, 0x10])

        def msg(op, yi, opts):
            b = struct.pack("!BBBBIHH4s4s4s4s", op, 1, 6, 0, xid, 0, 0, b"\0" * 4, yi, lab4_ip(L4_BOX) if op == 2 else b"\0" * 4, b"\0" * 4) + mac + b"\0" * 202 + b"\x63\x82\x53\x63"
            for k, v in opts: b += bytes([k, len(v)]) + v
            return (b + b"\xff").ljust(300, b"\0")
        name, want = (12, host.encode()), (55, bytes([1, 3, 6, 12, 15, 51]))
        box = [(54, lab4_ip(L4_BOX)), (51, secs), (1, b"\xff\xff\xff\0"), (3, lab4_ip(L4_BOX)), (6, lab4_ip(L4_BOX))]
        up = lambda t, o: self.udp(t, "0.0.0.0", 68, "255.255.255.255", 67, msg(1, b"\0" * 4, o), mac, b"\xff" * 6)
        down = lambda t, o: self.udp(t, L4_BOX, 67, addr, 68, msg(2, lab4_ip(addr), o))
        if new:
            up(t, [(53, b"\1"), name, want])
            down(t + 0.03, [(53, b"\2")] + box)
            up(t + 0.05, [(53, b"\3"), (50, lab4_ip(addr)), (54, lab4_ip(L4_BOX)), name, want])
        else:
            up(t + 0.05, [(53, b"\3"), (50, lab4_ip(addr)), name, want])
        down(t + 0.08, [(53, b"\5")] + box + [name])

    def tcp(self, t, cli, srv, port, talk, gap=0.02):
        """one whole TCP visit: hello (3 packets), the talk [(who, bytes)], goodbye. who: 0 = visitor, 1 = site"""
        ends, ports = (cli, srv), (self.newport(), port)
        seq = [self.rnd.randrange(1 << 30), self.rnd.randrange(1 << 30)]
        now = [t]

        def send(w, flags, data=b"", opts=b""):
            o = 1 - w
            ack = seq[o] if flags & 16 else 0
            head = struct.pack("!HHIIBBHHH", ports[w], ports[o], seq[w], ack, (20 + len(opts)) // 4 << 4, flags, 64240, 0, 0) + opts
            c = lab4_sum(lab4_ip(ends[w]) + lab4_ip(ends[o]) + struct.pack("!BBH", 0, 6, len(head) + len(data)) + head + data)
            self.ip(now[0], ends[w], ends[o], 6, head[:16] + struct.pack("!H", c) + head[18:] + data)
            seq[w] += len(data) + (1 if flags & 3 else 0)
            now[0] += gap * (0.4 + self.rnd.random())
        first = b"\x02\x04\x05\x78\x01\x01\x04\x02"       # biggest piece = 1400 bytes, SACK allowed
        send(0, 2, opts=first); send(1, 18, opts=first); send(0, 16)
        for w, data in talk:
            if isinstance(data, (int, float)): now[0] += data; continue      # a pause: the person is typing or reading
            for i in range(0, len(data), 1400):
                last = i + 1400 >= len(data)
                send(w, 24 if last else 16, data[i:i + 1400])
                if last or i // 1400 % 2: send(1 - w, 16)
        send(1, 17); send(0, 16); send(0, 17); send(1, 16)
        return now[0]

    def bytes(self):
        out = [struct.pack("<IHHiIII", 0xA1B2C3D4, 2, 4, 0, 0, 65535, 1)]
        for t, b in sorted(self.rows, key=lambda r: r[0]):
            us = int(round(t * 1e6)); b = b.ljust(60, b"\0")
            out.append(struct.pack("<IIII", L4_T0 + us // 1000000, us % 1000000, len(b), len(b)) + b)
        return b"".join(out)


def lab4_ask(how, host, path, body="", kind="application/x-www-form-urlencoded"):
    s = f"{how} {path} HTTP/1.1\r\nHost: {host}\r\nUser-Agent: PracticeBrowser/1.0\r\n"
    if body: s += f"Content-Type: {kind}\r\nContent-Length: {len(body)}\r\n"
    return (s + "Connection: close\r\n\r\n" + body).encode()


def lab4_reply(body, kind="text/html", status="200 OK", extra=""):
    body = body if isinstance(body, bytes) else body.encode()
    return f"HTTP/1.1 {status}\r\n{extra}Content-Type: {kind}\r\nContent-Length: {len(body)}\r\nConnection: close\r\n\r\n".encode() + body


def lab4_tls(rnd, host, sizes):
    """a visit with https (TLS 1.3): the site name can be seen, everything after the hello is locked"""
    ext = lambda n, b: struct.pack("!HH", n, len(b)) + b
    rec = lambda kind, b, ver=0x0303: struct.pack("!BHH", kind, ver, len(b)) + b
    hand = lambda kind, b: bytes([kind]) + struct.pack("!I", len(b))[1:] + b
    key = lambda: struct.pack("!HH", 29, 32) + rnd.randbytes(32)
    h, sid = host.encode(), rnd.randbytes(32)
    hello = struct.pack("!H", 0x0303) + rnd.randbytes(32) + b"\x20" + sid + struct.pack("!HHHH", 6, 0x1301, 0x1302, 0x1303) + b"\x01\x00"
    k = key()
    ex = (ext(0, struct.pack("!HBH", len(h) + 3, 0, len(h)) + h) + ext(10, struct.pack("!HHH", 4, 29, 23)) + ext(13, struct.pack("!HHHH", 6, 0x0403, 0x0804, 0x0401))
          + ext(16, b"\x00\x09\x08http/1.1") + ext(43, b"\x02\x03\x04") + ext(45, b"\x01\x01") + ext(51, struct.pack("!H", len(k)) + k))
    hello += struct.pack("!H", len(ex)) + ex
    k = key()
    ex = ext(43, b"\x03\x04") + ext(51, k)
    back = struct.pack("!H", 0x0303) + rnd.randbytes(32) + b"\x20" + sid + struct.pack("!HB", 0x1301, 0) + struct.pack("!H", len(ex)) + ex
    secret = lambda n: rec(23, rnd.randbytes(n))
    ccs = rec(20, b"\x01")
    talk = [(0, rec(22, hand(1, hello), 0x0301)), (1, rec(22, hand(2, back)) + ccs + secret(1180)), (0, ccs + secret(53)), (0, 2.5)]
    for a, b in sizes: talk += [(0, secret(a)), (1, secret(b)), (0, 3.0)]
    return talk


def lab4_tape(seat):
    """the whole evening, in order"""
    f, T = lab4_facts(seat), lab4_Tape(seat)
    ravi, meera, asha, kabir = "10.0.0.12", "10.0.0.17", "10.0.0.23", "10.0.0.31"
    pinku, ghost, n = f["pinku_ip"], f["ghost_ip"], lambda key, k: pick(seat, "l4" + key, k)
    fest, notes, bank_ip = "10.0.9.20", "10.0.9.44", "10.0.9.%d" % (60 + n("bank", 40))

    def join(t, who, card):
        T.tcp(t, who, L4_BOX, 80, [(0, lab4_ask("GET", "wifi-box.test", "/join?pass=" + card)), (1, lab4_reply("<h1>Welcome to the fest Wi-Fi</h1>"))])
    # normal phones first
    T.clock(0, kabir)
    T.dhcp(3.1, "RAVI-PHONE", ravi, False); T.arp(3.3, ravi, L4_BOX)
    join(8, ravi, f["guest"])
    T.dns(14, ravi, "fest.example", fest)
    T.tcp(14.1, ravi, fest, 80, [(0, lab4_ask("GET", "fest.example", "/")), (1, lab4_reply("<h1>College fest</h1><p>7 pm dance. 8 pm food stalls. 9 pm songs.</p>"))])
    T.arp(21, asha, L4_BOX)
    T.dns(24, asha, L4_REAL, f["real_ip"])
    T.tcp(24.1, asha, f["real_ip"], 80, [(0, lab4_ask("GET", L4_REAL, "/")), (1, lab4_reply("Please use https.", "text/plain", "301 Moved Permanently", "Location: https://" + L4_REAL + "/\r\n"))])
    T.ping(30, kabir, L4_BOX, 3 + seat % 5)
    T.clock(41, asha)
    # G-LAPTOP comes in with a crew pass
    T.dhcp(47, "G-LAPTOP", ghost, True); T.arp(47.4, ghost, L4_BOX)
    join(55, ghost, f["crew"])
    T.dns(66, kabir, "weather.example", "10.0.9.31"); T.ping(66.2, kabir, "10.0.9.31", 2 + seat * 3 % 7)
    T.dhcp(78, "MEERA-PHONE", meera, False); T.arp(78.3, meera, L4_BOX)
    join(84, meera, f["guest"])
    T.tcp(93, ravi, fest, 80, [(0, lab4_ask("GET", "fest.example", "/poster.pdf")), (1, lab4_reply(b"%PDF-1.4\n" + T.rnd.randbytes(22000 + 1400 * (seat * 5 % 13)), "application/pdf"))])
    # Pinku's phone scans the poster and lands on the look-alike page (it runs on G-LAPTOP)
    T.dhcp(112, "PINKU-PHONE", pinku, False); T.arp(112.3, pinku, L4_BOX)
    join(118, pinku, f["guest"])
    T.dns(131, pinku, f["fake"], ghost); T.arp(131.1, pinku, ghost)
    T.tcp(131.2, pinku, ghost, 80, [(0, lab4_ask("GET", f["fake"], "/login")), (1, lab4_reply("<h1>Nova College</h1><p>See your result first. Please log in.</p>"))])
    T.tcp(149, pinku, ghost, 80, [(0, lab4_ask("POST", f["fake"], "/login", f"user={f['user']}&password={f['password']}")), (1, lab4_reply("<h1>Site is busy. Try again later.</h1>"))])
    T.clock(160, ravi)
    T.dns(166, asha, "cricket-score.example", "10.0.9.52"); T.ping(166.2, asha, "10.0.9.52", 2)
    # Meera's bank: https
    T.dns(181, meera, f["bank"], bank_ip)
    T.tcp(181.1, meera, bank_ip, 443, lab4_tls(T.rnd, f["bank"], [(310, 900 + n("b1", 400)), (240, 1500 + n("b2", 900))]))
    T.arp(203, ravi, L4_BOX)
    T.ping(206, kabir, L4_BOX, 2 + seat % 3)
    # the last thing G-LAPTOP sends
    T.dns(221, ghost, "my-notes.example", notes)
    T.tcp(221.1, ghost, notes, 80, [(0, lab4_ask("POST", "my-notes.example", "/save",
          "NOTE TO MYSELF:\r\nTHE LAB LOGIN IS MINE NOW. TOO EASY.\r\nMY FLAG IS NOVA{" + f["half"] + "-????}\r\n???? = THE PASSWORD I STOLE, IN SMALL LETTERS.\r\n", "text/plain")), (1, lab4_reply("Saved.", "text/plain"))])
    T.dns(236, kabir, "vadapav-stall.example", "10.0.9.77"); T.ping(236.2, kabir, "10.0.9.77", 3)
    T.clock(247, meera)
    return T


def lab4_data(seat):
    d = lab4_facts(seat)
    d["packets"] = len(lab4_tape(seat).rows)
    return d


def lab4_build(seat, root):
    put(root, "wifi/fest.pcap", lab4_tape(seat).bytes())


BUILDERS = [lab1_build, lab2_build, lab3_build, lab4_build]

def main():
    import shutil
    seat = int(sys.argv[1]); home = os.path.expanduser("~"); root = os.path.join(home, "nova4")
    if os.path.isdir(root) and not os.path.islink(root): shutil.rmtree(root)
    os.makedirs(root)
    for f in BUILDERS: f(seat, root)
    put(root, "README.txt", "NOVA NAGAR CYBER CELL - DAY 4\nSeat: %02d\n\nresults = the locked results\nmarks   = the changed marks\nnotes   = the chai stall notes\nwifi    = the fest Wi-Fi\n" % seat)


main()
NOVA_PY_END
if [ -d "$HOME/Desktop" ] && [ ! -e "$HOME/Desktop/nova4" ]; then ln -s "$HOME/nova4" "$HOME/Desktop/nova4"; fi
echo
echo "Done. Your folder nova4 is on the Desktop."
echo "Your case number is:  CASE4-$(printf '%02d' "$SEAT")-$(printf '%s' "nova4case|$SEAT" | sha256sum | cut -c1-3 | tr 'a-f' 'A-F')"
