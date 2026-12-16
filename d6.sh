#!/bin/bash
# Nova Nagar Cyber Cell - Day 6 case files. Builds the folder ~/nova6 (practice files only, no sudo needed).
# Use:  bash d6.sh 07      (your seat number)
if [ -z "$1" ]; then echo "Type your seat number after it, like:  bash d6.sh 07"; exit 1; fi
case "$1" in *[!0-9]*) echo "Type only your seat number, like:  bash d6.sh 07"; exit 1;; esac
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




# Day 6, lab 8 "The free match ticket" (folder ~/nova6/ticket): look at what an app really is and what it asks for, before you install it.
# HARMLESS: the two .apk files are only zip boxes with small text files inside. No program, no signature: no phone can install them, nothing can run.
# All names, numbers and the bank are made up. Addresses end in .example (a reserved word).
L8_LINE = "BE EARLY. THE LATE ONE ONLY GETS THE EMPTY PLATE."       # the same words in the SMS and in the training book
L8_BOOK = [                                                          # same book and same voice as in lab 9
    "FREE THINGS CAN BE VERY EXPENSIVE.",
    "YOUR OTP IS LIKE YOUR PASSPORT. IT STAYS WITH YOU.",
    "READ THE NAME OF THE SITE SLOWLY, LETTER BY LETTER.",
    "LOCK THE SCREEN BEFORE YOU GO FOR CHAI.",
    "REPORT A FRAUD IN THE FIRST HOUR. " + L8_LINE,
    "A LOGIN IS NOT A FACE.",
    "A GOOD OFFICER READS EVERYTHING TWICE.",
    "WITH PERMISSION IT IS A JOB. WITHOUT PERMISSION IT IS A CRIME."]
L8_CORE = [("INTERNET", "use the internet"), ("READ_SMS", "read all your messages"), ("READ_CONTACTS", "read all names and numbers in your phone"), ("CAMERA", "take photos and videos")]
L8_MORE = [("RECORD_AUDIO", "listen with the microphone"), ("CALL_PHONE", "make phone calls"), ("READ_CALL_LOG", "see who called you"), ("ACCESS_FINE_LOCATION", "see where you are")]
L8_REAL = [("INTERNET", "use the internet"), ("POST_NOTIFICATIONS", "show you a message when a wicket falls"), ("VIBRATE", "shake the phone a little"), ("ACCESS_NETWORK_STATE", "see if you are online"), ("WAKE_LOCK", "keep the screen on")]


def lab8_zip(files):
    """a zip box written byte by byte, so that its fingerprint is the same on every computer (zip tools differ a little)"""
    body, index = b"", b""
    when = struct.pack("<HH", (7 << 11) | (30 << 5), ((2026 - 1980) << 9) | (12 << 5) | 18)           # 18 Dec 2026, 7:30
    for name, text in files:
        n, b = name.encode(), text.encode()
        info = struct.pack("<HH", 0, 0) + when + struct.pack("<III", binascii.crc32(b), len(b), len(b)) + struct.pack("<HH", len(n), 0)
        index += struct.pack("<IHH", 0x02014b50, 20, 20) + info + struct.pack("<HHHII", 0, 0, 0, 0, len(body)) + n
        body += struct.pack("<IH", 0x04034b50, 20) + info + n + b
    return body + index + struct.pack("<IHHHHIIH", 0x06054b50, 0, 0, len(files), len(files), len(index), len(body), 0)


def lab8_base(seat):
    # plain counting, not chance: two cadets who sit side by side never get the same answer
    sent = 12 + (seat * 5) % 13
    return dict(pdf="1.%d" % (3 + seat % 5), pics=3 + (seat * 3) % 7, asks=5 + seat % 4, real=2 + seat % 3, drop="drop-%d.example" % (21 + (seat * 11) % 70),
                sender="PASS-%d" % (23 + (seat * 13) % 70), paid="08:%02d" % sent, gone="08:%02d" % (sent + 6 + seat % 4), amount=1150 + ((seat * 7) % 30) * 150,
                page=11 + (seat * 7) % 30)


def lab8_fake(seat):
    d = lab8_base(seat)
    asks = L8_CORE + L8_MORE[:d["asks"] - len(L8_CORE)]
    return lab8_zip([("AndroidManifest.xml", "Practice file. This is not a real app. Nothing in this box can run.\n"),
                     ("permissions.txt", lab8_list(asks)),
                     ("setup.txt", "show_picture = happy_cricket_ball\nticket_is_real = no\nsend_sms_to = %s\nhide_me_after = 5 minutes\n" % d["drop"])]
                    + [("pictures/ball_%d.txt" % (i + 1), "Here would be a picture of a cricket ball. Seat %d.\n" % seat) for i in range(d["pics"])])


def lab8_true(seat):
    return lab8_zip([("AndroidManifest.xml", "Practice file. This is not a real app. Nothing in this box can run.\n"),
                     ("permissions.txt", lab8_list(L8_REAL[:lab8_base(seat)["real"]])),
                     ("setup.txt", "show_picture = score_board\ncounter = %d\n" % seat), ("pictures/bat.txt", "Here would be a picture of a bat.\n")])


def lab8_list(rows):
    return "".join("%-22s%s\n" % r for r in rows)


def lab8_rs(n):
    return "Rs %s" % format(n, ",")


def lab8_data(seat):
    d = lab8_base(seat)
    d.update(files=d["pics"] + 3, fake=sha(lab8_fake(seat)), true=sha(lab8_true(seat)), flag="NOVA{stop-look-call-%s}" % code(seat, "l8flag", 3, day=6))
    return d


def lab8_pdf(version):
    """a tiny real PDF: the match poster"""
    lines = [("24", "NOVA NAGAR CRICKET FINAL"), ("14", "Tonight, 6 pm, college ground"), ("14", "Entry is free for everyone. No ticket needed!"), ("10", "Chai by Bhola Kaka. Umbrella by you.")]
    text = "BT 40 230 Td " + " ".join("/F1 %s Tf (%s) Tj 0 -38 Td" % x for x in lines) + " ET"
    objs = ["<</Type/Catalog/Pages 2 0 R>>", "<</Type/Pages/Kids[3 0 R]/Count 1>>", "<</Type/Page/Parent 2 0 R/MediaBox[0 0 460 300]/Contents 4 0 R/Resources<</Font<</F1 5 0 R>>>>>>",
            "<</Length %d>>\nstream\n%s\nendstream" % (len(text), text), "<</Type/Font/Subtype/Type1/BaseFont/Helvetica-Bold>>"]
    out, at = "%PDF-" + version + "\n", []
    for i, o in enumerate(objs):
        at.append(len(out)); out += "%d 0 obj\n%s\nendobj\n" % (i + 1, o)
    return out + "xref\n0 6\n0000000000 65535 f \n" + "".join("%010d 00000 n \n" % a for a in at) + "trailer\n<</Size 6/Root 1 0 R>>\nstartxref\n%d\n%%%%EOF\n" % len(out)


L8_COMPLAINT = """# PRACTICE complaint. It stays on this PC. A real one: call 1930 or go to cybercrime.gov.in
cd "$(dirname "$0")" || exit 1
hash() { printf '%s' "nova6|$1" | sha256sum | cut -c1-64; }
digits() { echo "$1" | tr -cd '0-9' | sed 's/^0*//'; }
ask() {   # question, right answer (only its fingerprint), where to look
  for try in 1 2 3; do
    read -r -p "$1  " a || { echo; exit; }
    if [ "$(hash "$(digits "$a")")" = "$2" ]; then echo "   Noted."; echo; return; fi
    echo "   Not right. $3"
  done
  echo; echo "No problem. Look at the file again, then type:  bash complaint.sh"; exit
}
echo "PRACTICE COMPLAINT FORM (nothing is sent)"
echo
ask "1. At what time did the money go? (like 07:45)" @PAID@ "Look in bank.txt: the payment AFTER the app was installed."
ask "2. How much money? (like 900)" @AMOUNT@ "Look in bank.txt, in the same line as the time."
ask "3. Who sent the SMS? (like PASS-99)" @SENDER@ "Look in sms.txt, in the line From."
echo "4. What happened?"
echo "   1 = The phone was lost"
echo "   2 = A fake app read the bank's code"
echo "   3 = The bank made a mistake"
ask "   Type 1, 2 or 3:" @WHAT@ "Think of READ_SMS in the list of the app."
echo "------------------------------------------------"
echo "COMPLAINT READY. All 4 facts are right."
echo "Law: IT Act 43, 66, 66C, 66D. And BNS 318, 319 (cheating)."
echo "Your flag:  $(echo @FLAG@ | base64 -d)"
"""


def lab8_build(seat, root):
    d = lab8_data(seat)
    box = root + "/ticket"
    fp = lambda s: sha("nova6|" + str(s).lstrip("0"))
    put(box, "sms.txt", "From:  %s\nTo:    200 students of Nova Nagar\nTime:  08:02\n\nFREE PASS for the cricket final tonight!\nInstall the ticket app:  ticket_pass.pdf.apk\nVerify you're account to get your seat.\n%s\n" % (d["sender"], L8_LINE))
    put(box, "poster.pdf", lab8_pdf(d["pdf"]))
    put(box, "ticket_pass.pdf.apk", lab8_fake(seat))
    put(box, "nova_cricket.apk", lab8_true(seat))
    put(box, "official.txt", "NOVA NAGAR CRICKET CLUB, saved copy of the official page\n\nWe have only one app:  nova_cricket.apk\nGet it from the app store. We never send an app by SMS.\n\nFingerprint (sha256) of our app:\n%s\n" % d["true"])
    put(box, "phone.txt", "THE PHONE OF TEJAS, 18 December\n\n07:40  Alarm. Snooze.\n07:50  Alarm. Snooze again.\n08:02  SMS from %s: FREE PASS\n08:06  Installed ticket_pass.pdf.apk\n08:07  The app asked for SMS, contacts, camera. Tejas pressed Allow, Allow, Allow.\n%s  SMS from Nova Bank: your secret code is ******. Already read by the ticket app.\n%s  No service\n" % (d["sender"], d["paid"], d["gone"]))
    put(box, "bank.txt", "NOVA BANK, account of Tejas, 18 December\n\n07:15  Rs 20      Bhola Canteen, chai\n07:32  Rs 1,100   College bus pass\n07:58  Rs 30      Bhola Canteen, chai and biscuit\n%s  %-10s QUICK WALLET, paid with a secret code\n" % (d["paid"], lab8_rs(d["amount"])))
    put(box, "book.txt", "NOVA NAGAR CYBER CELL, TRAINING BOOK, a few pages (only for people who train here)\n\n" + "".join("Page %d: %s\n" % (d["page"] + i - 4, t) for i, t in enumerate(L8_BOOK)))
    put(box, "complaint.sh", L8_COMPLAINT.replace("@PAID@", fp(d["paid"].replace(":", ""))).replace("@AMOUNT@", fp(d["amount"])).replace("@SENDER@", fp(d["sender"][5:]))
        .replace("@WHAT@", fp(2)).replace("@FLAG@", base64.b64encode(d["flag"].encode()).decode()))




# Day 6, lab 9 "The night the town stopped" (folder ~/nova6/hospital): stay calm, then spot, stop, clean and bring back, learn.
# The .locked files are only made-up rubbish text. Nothing in this kit locks, encrypts or deletes a file.
L9_PCS = ["RECEPTION", "PHARMACY", "CANTEEN", "LIBRARY", "LAUNDRY", "OFFICE"]
L9_FILES = ["beds", "blood", "doctors", "duty", "food", "keys", "lift", "medicine", "reports", "rooms", "tokens", "visitors"]
L9_BAIT = ["big_bonus", "free_movie", "cricket_pass", "lucky_draw", "holiday_list", "wedding_card", "gold_offer"]
L9_PASS = ["toothbrush", "umbrella", "helmet", "padlock", "postcard", "ladder", "seatbelt", "watchman", "raincoat", "tiffin", "mosquito",
           "passport", "chappal", "torch", "notebook"]          # every one is a word in the training book below
L9_QUOTE = "PANIC IS THE THIEF'S BEST FRIEND."
L9_BOOK = [
    "A PASSWORD IS LIKE A TOOTHBRUSH. NEVER SHARE IT.",
    "TAKE YOUR UMBRELLA BEFORE THE RAIN. TAKE A BACKUP BEFORE THE TROUBLE.",
    "WEAR A HELMET ON THE BIKE. USE A PIN ON THE PHONE.",
    "ONE PADLOCK IS GOOD. TWO ARE BETTER. SWITCH ON 2FA.",
    "HTTP IS A POSTCARD. HTTPS IS A CLOSED LETTER.",
    "DO NOT LEAVE A LADDER AT YOUR OWN WINDOW. CLOSE OPEN PORTS.",
    "UPDATES ARE LIKE A SEATBELT. BORING, UNTIL THE DAY YOU NEED THEM.",
    "A LOG IS A WATCHMAN WHO WRITES EVERYTHING DOWN.",
    "A RAINCOAT WITH ONE HOLE MEANS A WET SHIRT. FIX SMALL HOLES EARLY.",
    "OPEN A STRANGE FILE LIKE AN OLD TIFFIN. CAREFULLY, OR NOT AT ALL.",
    "ONE SMALL BUG IS LIKE ONE MOSQUITO. IT CAN SPOIL THE WHOLE NIGHT.",
    "YOUR OTP IS LIKE YOUR PASSPORT. IT STAYS WITH YOU.",
    "LEAVE YOUR CHAPPAL OUTSIDE. LEAVE UNKNOWN PEN DRIVES OUTSIDE TOO.",
    "IN THE DARK YOU NEED A TORCH. IN A CASE YOU NEED A LOG.",
    "WRITE IT IN YOUR NOTEBOOK FIRST. YOUR MEMORY ALSO SLEEPS.",
    "WITH PERMISSION IT IS A JOB. WITHOUT PERMISSION IT IS A CRIME.",
    "READ THE NAME OF THE SITE SLOWLY, LETTER BY LETTER.",
    "THE BANK NEVER ASKS FOR YOUR PIN. NOT EVEN ON YOUR BIRTHDAY.",
    "SPOT IT. STOP IT. CLEAN IT. LEARN FROM IT.",
    "REPORT A FRAUD IN THE FIRST HOUR. BE EARLY. THE LATE ONE ONLY GETS THE EMPTY PLATE.",
    "THREE COPIES, TWO KINDS OF PLACES, ONE FAR AWAY.",
    "A LOGIN IS NOT A FACE.",
    "FREE THINGS CAN BE VERY EXPENSIVE.",
    "LOCK THE SCREEN BEFORE YOU GO FOR CHAI.",
    "NEVER RUN A SCRIPT THAT YOU DID NOT READ.",
    "SAME FILE, SAME FINGERPRINT. ALWAYS.",
    "TEST YOUR BACKUP ON A QUIET DAY.",
    "A GOOD OFFICER READS EVERYTHING TWICE.",
    "SMALL GOOD HABITS, EVERY DAY. THAT IS CYBER HYGIENE."]


def lab9_base(seat):
    # plain counting, not chance: two cadets who sit side by side never get the same answer
    good = "abc"[seat % 3]
    rest = [c for c in "abc" if c != good]
    if (seat // 3) % 2: rest.reverse()
    total = 10012 + (seat * 37) % 380
    n = 3 + (seat * 5) % 6
    first = 41 + (seat * 4) % 15                                  # minute of the first LOCKED line: 04:41 to 04:55
    return dict(pc=L9_PCS[(seat * 5) % 6], samosas=23 + (seat * 11) % 56, nlock=4 + (seat * 5) % 6, first="04:%02d" % first, opened="04:%02d" % (first - 2),
                bait=L9_BAIT[(seat * 3) % 7] + ".pdf.exe", missed=13 + (seat * 7) % 30, good=good, lock=rest[0], old=rest[1],
                new_n=212 + (seat * 17) % 180, old_n=23 + (seat * 5) % 60, quiet=31 + (seat * 7) % 29, total=total,
                counters=n, each=(total // n // 50 + 1) * 50, rush="11:%02d" % (52 + (seat * 3) % 7), page=4 + (seat * 7) % 25, pw=L9_PASS[(seat * 4) % 15])


def lab9_files(seat):
    """the 12 right files of last night: {name: text}"""
    d = lab9_base(seat)
    out = {}
    for f in L9_FILES:
        rows = ["%-14s%d" % (r, 12 + pick(seat, "l9" + f + r, 80, 6)) for r in ("Ground floor", "First floor", "Second floor")]
        if f == "medicine":
            rows = ["%-14s%d" % ("Cotton rolls", 41 + pick(seat, "l9cot", 50, 6)), "%-14s%d" % ("Bandages", d["new_n"]),
                    "%-14s%d" % ("Thermometers", 22 + pick(seat, "l9the", 60, 6))]
        out[f + ".txt"] = "NOVA NAGAR HOSPITAL   %s list\n----------------------------------\n%s\n" % (f.capitalize(), "\n".join(rows))
    return out


def lab9_old(seat):
    d = lab9_base(seat)
    f = lab9_files(seat)
    f["medicine.txt"] = f["medicine.txt"].replace("%-14s%d" % ("Bandages", d["new_n"]), "%-14s%d" % ("Bandages", d["old_n"]))
    return f


def lab9_rubbish(seat, name):
    """looks locked, is only random letters"""
    r = random.Random("l9%d%s" % (seat, name))
    sign = "#%&*+=?@$" + ALPH.lower() + ALPH
    return "LOCKED BY GHOST\n" + "".join("".join(sign[int(r.random() * len(sign))] for _ in range(44)) + "\n" for _ in range(4))


def lab9_data(seat):
    d = lab9_base(seat)
    d.update(right=sha(lab9_files(seat)["medicine.txt"]), oldprint=sha(lab9_old(seat)["medicine.txt"]),
             stop="STOP-" + code(seat, "l9stop", 4, 6), back="BACK-" + code(seat, "l9back", 4, 6), open="OPEN-" + code(seat, "l9open", 4, 6),
             flag="NOVA{%s-%s-%s}" % (d["pc"].lower(), d["pw"], code(seat, "l9flag", 2, 6)))
    return d


def lab9_locked_names(seat):
    d = lab9_base(seat)
    rest = sorted([f for f in L9_FILES if f != "medicine"], key=lambda f: pick(seat, "l9o" + f, 1 << 30, 6))
    return sorted(["medicine"] + rest[:d["nlock"] - 1])


def lab9_log(seat):
    d = lab9_base(seat)
    calm = [p for p in L9_PCS if p != d["pc"]]
    m = int(d["first"][3:])
    ev = [("01:00", calm[0], "COPIED", "all files to the next town"), ("01:30", calm[0], "UPDATED", "all good"), ("01:31", calm[1], "UPDATED", "all good"),
          ("01:32", d["pc"], "MISSED", "update, %d times now" % d["missed"]), ("01:33", calm[2], "UPDATED", "all good"), ("01:34", calm[3], "UPDATED", "all good"),
          ("01:35", calm[4], "UPDATED", "all good"), ("02:20", calm[1], "SAVED", "duty.txt"), ("03:05", calm[2], "PRINTED", "food.txt"),
          ("03:40", calm[3], "OPENED", "cricket_score.txt"), ("04:10", d["pc"], "SAVED", "tokens.txt"), ("04:20", calm[4], "PRINTED", "visitors.txt"),
          (d["opened"], d["pc"], "OPENED", d["bait"]), ("04:%02d" % (m - 1), d["pc"], "MADE", "new login: helper"), ("04:%02d" % (m - 1), calm[0], "OPENED", "rooms.txt")]
    t = m
    for i, f in enumerate(lab9_locked_names(seat)):
        ev.append(("%02d:%02d" % (4 + t // 60, t % 60), d["pc"], "LOCKED", f + ".txt"))
        if i == 1: ev.append(("%02d:%02d" % (4 + t // 60, t % 60), calm[3], "SAVED", "keys_note.txt"))
        t += 1 + (i % 2) * 2
    ev += [("05:30", calm[1], "OPENED", "ghost_note.txt"), ("05:32", calm[4], "OPENED", "ghost_note.txt"), ("05:50", calm[2], "PRINTED", "empty_form.txt")]
    return "TIME   COMPUTER    WHAT      FILE\n" + "".join("%-7s%-12s%-10s%s\n" % e for e in ev)


def lab9_visits(seat):
    """the website log: a few quiet minutes, then one minute with the real people AND thousands of fake visitors, every one from another address"""
    d = lab9_base(seat)
    pages = ["/tokens", "/doctors", "/timings", "/reports"]
    row = lambda mi, ip, page: "%s  %-15s  %s" % (mi, ip, page)
    real = lambda mi, k: row(mi, "10.20.%d.%d" % (1 + k % 9, 12 + (k * 23) % 220), pages[(k * 3 + seat) % 4])
    out = ["TIME   ADDRESS          PAGE"]
    end = int(d["rush"][3:])
    for m in range(45, end):
        n = d["quiet"] if m == 45 else d["quiet"] - 6 + (m * 5 + seat) % 13
        out += [real("11:%02d" % m, k + m) for k in range(n)]
    gap = d["total"] // d["quiet"]
    for k in range(d["total"]):
        if k % gap == 5 and k // gap < d["quiet"]: out.append(real(d["rush"], k // gap))
        else: out.append(row(d["rush"], "10.%d.%d.%d" % (60 + k % 150, (k // 150 * 7 + seat) % 250, 2 + (k * 31) % 250), "/"))
    return "\n".join(out) + "\n"


def lab9_plan(seat):
    """GHOST's reminder to himself, in base64 (lab 3: a code is not a lock)"""
    t = ("MY LIST FOR TODAY\n1. LOCK THE HOSPITAL FILES. DONE.\n2. AT %s SEND MY FAKE VISITORS TO THE HOSPITAL WEBSITE.\n3. EAT SAMOSAS.\n"
         "PASSWORD OF MY LOGIN helper: ONE WORD FROM THE OLD BOOK.\n" % lab9_base(seat)["rush"])
    b = base64.b64encode(t.encode()).decode()
    return "\n".join(b[i:i + 60] for i in range(0, len(b), 60)) + "\n"


def lab9_book(seat):
    p = lab9_base(seat)["page"]
    rules = sorted(L9_BOOK, key=lambda r: pick(seat, "l9b" + r, 1 << 30, 6))
    rules.insert(p - 1, L9_QUOTE)
    return ("NOVA NAGAR CYBER CELL - TRAINING BOOK, SPECIAL PRINT\nMade only one time, for one class of the Cell. One rule on every page. The page numbers are not the same as in the normal book.\n\n" +
            "".join("page %-4d %s\n" % (i + 1, r) for i, r in enumerate(rules)))


def lab9_words():
    """every word of the training book, small letters, one per line"""
    t = "".join(c if c.isalpha() else " " for c in " ".join(L9_BOOK + [L9_QUOTE]).replace("'", "").lower())
    return "\n".join(sorted({w for w in t.split() if len(w) > 3})) + "\n"


L9_CABLE = """# Pull the network cable of ONE computer (a toy, it only writes a line in hospital.log)
cd "$(dirname "$0")" || exit 1
hash() { printf '%s' "$1" | sha256sum | cut -c1-64; }
pc=$(echo "$*" | tr 'a-z' 'A-Z' | tr -cd 'A-Z')
if [ -z "$pc" ]; then echo "Which computer? Type its name after cable.sh, like:  bash cable.sh GARDEN"; exit; fi
if [ "$(hash "nova6|$pc")" = "@PC@" ]; then
  grep -q "CABLE OUT" hospital.log || echo "11:20  $pc  CABLE OUT" >> hospital.log
  echo
  echo "   [ $pc ]----x    x----[ all other computers ]"
  echo
  echo "Cable out. This computer cannot lock one more file."
  echo "Your code:  $(echo @CODE@ | base64 -d)"
  exit
fi
case " @ALL@ " in
  *" $pc "*) echo "$pc is clean: it has no LOCKED line in the log. Cable back in, nothing lost."
             echo "Look at step 3 again: which computer locked the files?";;
  *) echo "There is no computer named $pc. Copy the name from the log, step 3.";;
esac
"""

L9_CHECK = """# Are all 12 files back on the clean computer, and are they the right ones?
cd "$(dirname "$0")" || exit 1
export LC_ALL=C
n=$(echo "@LIST@" | base64 -d | sha256sum -c 2>/dev/null | grep -c ': OK')
if [ "$n" = 12 ]; then
  echo "All 12 files are back and right. The doctors can put the pens away."
  echo "Your code:  $(echo @CODE@ | base64 -d)"
  exit
fi
echo "NOT OK yet: $n of 12 files are right."
if [ "$n" = 0 ]; then echo "Maybe this was the locked copy, or nothing is copied yet."; else echo "Maybe this was the old copy."; fi
echo "Use the letter of the GOOD copy from step 7. Type (with your letter):"
echo "  cp copy_?/* clean/"
echo "Then again:  bash check.sh"
"""

L9_COUNTERS = """# The hospital website is like a ration shop. How many counters do we open?
n=$(echo "$1" | tr -cd '0-9' | cut -c1-3)
all=@TOTAL@; each=@EACH@
if [ -z "$n" ]; then echo "How many counters? Type a number after it, like:  bash counters.sh 2"; exit; fi
n=$((10#$n))
if [ "$n" -lt 1 ] || [ "$n" -gt 20 ]; then echo "The shop has place for 1 to 20 counters."; exit; fi
can=$((n * each))
echo "Visitors this minute:     $all"
echo "One counter can serve:    $each"
echo "Counters open:            $n   (together $can)"
if [ "$can" -lt "$all" ]; then echo "Still waiting in line:    $((all - can))"; echo; echo "Too few. The line is still on the road. Open more."; exit; fi
echo "Still waiting in line:    0"
echo
if [ $(((n - 1) * each)) -ge "$all" ]; then echo "It works, but some counters are empty. Can you do it with fewer?"; exit; fi
echo "Perfect. The website is fast again, and nobody sits idle."
echo "Your code:  $(echo @CODE@ | base64 -d)"
"""

L9_REPORT = """# Write the report. The answers are not in here, only their fingerprints.
cd "$(dirname "$0")" || exit 1
hash() { printf '%s' "$1" | sha256sum | cut -c1-64; }
again() { echo "Nothing is lost. Run it again:  bash report.sh"; exit; }
read -r -p "1. On which computer did it start?    " pc
pc=$(echo "$pc" | tr 'a-z' 'A-Z' | tr -cd 'A-Z')
if [ "$(hash "nova6|$pc")" != "@PC@" ]; then echo "Not this one. Look at the LOCKED lines in step 3."; again; fi
read -r -p "2. Which copy was good, a, b or c?    " c
c=$(echo "$c" | tr 'A-Z' 'a-z' | tr -cd 'a-z' | sed 's/copy//')
if [ "$(hash "nova6|@SALT@|$c")" != "@GOOD@" ]; then echo "Not this copy. Look at step 7: same fingerprint as on the paper."; again; fi
read -r -p "3. Which password did John find?      " pw
pw=$(echo "$pw" | tr 'A-Z' 'a-z' | tr -cd 'a-z')
if [ "$(hash "nova6|$pw")" != "@PW@" ]; then echo "Not this word. Look at step 14, the word after ?:"; again; fi
tee report.txt <<END

NOVA NAGAR CYBER CELL - REPORT
@OPENED@  SPOT   $pc opened @BAIT@
@FIRST@  SPOT   the first file was locked
11:20  STOP   cable of $pc out
11:45  CLEAN  12 files back from copy_$c, all checked
12:02  CLEAN  more counters open, website fast again
12:10  LEARN  the password of helper was $pw, a word from our own training book
END
echo
echo "REPORT DONE. The town works again."
echo "Your flag:  $(echo @FLAG@ | base64 -d)"
"""


def lab9_build(seat, root):
    d = lab9_data(seat)
    box = root + "/hospital"
    b64 = lambda s: base64.b64encode(s.encode()).decode()
    put(box, "ghost_note.txt", "YOUR FILES ARE LOCKED.\n\nGOOD MORNING, HOSPITAL. I AM GHOST.\nI WANT %d SAMOSAS. THEN MAYBE I OPEN THEM. MAYBE.\nTONIGHT I LOCK THE REST.\n\nDO NOT RUN AROUND. REMEMBER:\n%s\n\n        - GHOST\n" % (d["samosas"], L9_QUOTE))
    right, old, locked = lab9_files(seat), lab9_old(seat), lab9_locked_names(seat)
    for n, t in right.items():
        bad = lab9_rubbish(seat, n)
        if n[:-4] in locked: put(box, "files/" + n + ".locked", bad)
        else: put(box, "files/" + n, t)
        put(box, "copy_%s/%s" % (d["good"], n), t)
        put(box, "copy_%s/%s" % (d["old"], n), old[n])
        put(box, "copy_%s/%s.locked" % (d["lock"], n), bad)
    os.makedirs(box + "/clean", exist_ok=True)
    prints = "".join("%s  clean/%s\n" % (sha(t), n) for n, t in sorted(right.items()))
    put(box, "prints.txt", prints)
    put(box, "paper.txt", "Written by hand last night, 1 am, by the night nurse.\nPaper has no cable. Nobody can hack it.\n\nFingerprint of medicine.txt starts with:  %s\n" % d["right"][:4])
    put(box, "hospital.log", lab9_log(seat))
    put(box, "visits.log", lab9_visits(seat))
    put(box, "ghost_plan.txt", lab9_plan(seat))
    put(box, "training_book.txt", lab9_book(seat))
    put(box, "book_words.txt", lab9_words())
    put(box, "helper.hash", sha(d["pw"]) + "\n")
    pc = sha("nova6|" + d["pc"])
    put(box, "cable.sh", L9_CABLE.replace("@PC@", pc).replace("@ALL@", " ".join(L9_PCS)).replace("@CODE@", b64(d["stop"])))
    put(box, "check.sh", L9_CHECK.replace("@LIST@", b64(prints)).replace("@CODE@", b64(d["back"])))
    put(box, "counters.sh", L9_COUNTERS.replace("@TOTAL@", str(d["total"])).replace("@EACH@", str(d["each"])).replace("@CODE@", b64(d["open"])))
    salt = code(seat, "l9salt", 6, 6)
    put(box, "report.sh", L9_REPORT.replace("@PC@", pc).replace("@SALT@", salt).replace("@GOOD@", sha("nova6|%s|%s" % (salt, d["good"]))).replace("@PW@", sha("nova6|" + d["pw"]))
        .replace("@OPENED@", d["opened"]).replace("@FIRST@", d["first"]).replace("@BAIT@", d["bait"]).replace("@FLAG@", b64(d["flag"])))


BUILDERS = [lab8_build, lab9_build]

def main():
    import shutil
    seat = int(sys.argv[1]); home = os.path.expanduser("~"); root = os.path.join(home, "nova6")
    if os.path.isdir(root) and not os.path.islink(root): shutil.rmtree(root)
    os.makedirs(root)
    for f in BUILDERS: f(seat, root)
    put(root, "README.txt", "NOVA NAGAR CYBER CELL - DAY 6\nSeat: %02d\n\nticket   = the free match ticket\nhospital = the night the town stopped\n" % seat)


main()
NOVA_PY_END
if [ -d "$HOME/Desktop" ] && [ ! -e "$HOME/Desktop/nova6" ]; then ln -s "$HOME/nova6" "$HOME/Desktop/nova6"; fi
echo
echo "Done. Your folder nova6 is on the Desktop."
echo "Your case number is:  CASE6-$(printf '%02d' "$SEAT")-$(printf '%s' "nova6case|$SEAT" | sha256sum | cut -c1-3 | tr 'a-f' 'A-F')"
