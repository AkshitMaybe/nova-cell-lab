#!/bin/bash
# Nova Nagar Cyber Cell - Day 4 case files. Builds the folder ~/nova4 (text files only, no sudo needed).
# Use:  bash d4.sh 07      (your seat number)
if [ -z "$1" ]; then echo "Type your seat number after it, like:  bash d4.sh 07"; exit 1; fi
case "$1" in *[!0-9]*) echo "Type only your seat number, like:  bash d4.sh 07"; exit 1;; esac
SEAT=$((10#$1))
if [ "$SEAT" -eq 0 ]; then SEAT=30; echo "Seat 0 = trainer. You get the files of seat 30, same as the game."; fi
if [ "$SEAT" -lt 1 ] || [ "$SEAT" -gt 30 ]; then echo "Seat must be 1 to 30."; exit 1; fi
S2=$(printf '%02d' "$SEAT")
PEOPLE=('Rohan' 'Sneha' 'Imran' 'Pooja' 'Kunal' 'Tanvi' 'Aditya' 'Farah')
DOGS=('bruno' 'tiger' 'rocky' 'simba' 'sheru' 'coco' 'moti' 'lucky')
WORDS=('MANGO' 'KITE' 'CRICKET' 'MONSOON' 'PEACOCK' 'COCONUT' 'RICKSHAW' 'PARROT' 'LOTUS' 'LASSI')
CA=('Asha' 'Bilal' 'Chirag' 'Divya' 'Esha')
CB=('Faiz' 'Gauri' 'Harsh' 'Isha' 'Jatin')
CC=('Karan' 'Leena' 'Manoj' 'Nidhi' 'Omkar')
ALPH='ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
pick() { local h; h=$(printf '%s' "nova4|$SEAT|$1" | sha256sum | cut -c1-8); echo $(( 16#$h % $2 )); }
code() { local out="" i; for ((i=0; i<$3; i++)); do out="$out${ALPH:$(pick "$2$i" 32):1}"; done; eval "$1=\$out"; }
print_of() { sha256sum "$1" | cut -d' ' -f1; }
cd "$HOME" || exit 1
rm -rf nova4
mkdir -p nova4/door nova4/print nova4/project nova4/hunt/spare
code C case 3
printf 'NOVA NAGAR CYBER CELL - DAY 4\nSeat: %s\nCase number: CASE4-%s-%s\n\ndoor    = guess a weak password, make a strong one\nprint   = the fingerprint of a file\nproject = the spare copy\nhunt    = Mission 4, the changed marks\n' "$S2" "$S2" "$C" > nova4/README.txt
W=$(pick word 10); W0=${WORDS[$W]}; W1=${WORDS[$(( (W + 3) % 10 ))]}; W2=${WORDS[$(( (W + 6) % 10 ))]}

# ---- door/: a toy door with a weak password, and a checker for a strong one
WHO=${PEOPLE[$(pick who 8)]}; DOG=${DOGS[$(pick dog 8)]}; YEAR=$(( 1999 + $(pick year 8) )); code WK weak 4; code SG strong 4
printf 'INSTAGRAM PROFILE (anyone can see it)\n\nName:      %s\nBorn in:   %s\nMy dog:    %s\nI love:    cricket, chai, sleeping\n' "$WHO" "$YEAR" "${DOG^}" > nova4/door/profile.txt
cat > nova4/door/door.sh <<DOOR
#!/bin/bash
# a toy door for the lesson: it opens only in this folder
echo "This is the door of $WHO's account. Guess the password."
n=0
while true; do
  read -r -p "Password: " g || exit 1
  g=\$(echo "\$g" | tr 'A-Z' 'a-z' | tr -d ' ')
  if [ "\$g" = "$DOG$YEAR" ]; then break; fi
  n=\$((n + 1))
  if [ \$n -lt 2 ]; then echo "No. Look at the profile: the dog and the birth year."; else echo "No. Type the dog's name, then the year, with no space. Like this: tommy1990"; fi
done
echo
echo "DOOR OPEN! The password was on the Instagram page."
echo "Your code:  WEAK-$S2-$WK"
DOOR
cat > nova4/door/strong.sh <<STR
#!/bin/bash
# checks a PRACTICE password: 3 or more words with a dash between them, 12 or more letters
echo "Make a strong password: 3 words with a dash between them."
echo "Type a PRACTICE one. Never your real password."
while true; do
  read -r -p "New password: " p || exit 1
  q=\$(echo "\$p" | tr 'A-Z' 'a-z' | tr ' ' '-')
  words=\$(echo "\$q" | tr '-' '\n' | grep -c '[a-z0-9][a-z0-9][a-z0-9]')
  same=\$(echo "\$q" | tr '-' '\n' | grep . | sort | uniq -d | wc -l)
  if [ "\$q" = "mango-train-seven" ]; then echo "  [NOT OK] That is the example. Choose your own 3 words."
  elif [ "\$words" -lt 3 ]; then echo "  [NOT OK] Use 3 words with a dash between them, like mango-train-seven"
  elif [ "\$same" -gt 0 ]; then echo "  [NOT OK] The words must be different."
  elif [ \${#q} -lt 12 ]; then echo "  [NOT OK] Too short. Use longer words: 12 letters or more."
  else break; fi
done
echo
echo "STRONG! \${#q} letters long, and not on any Instagram page."
echo "Your code:  STRONG-$S2-$SG"
STR

# ---- print/: fingerprints
echo "Nova Nagar is safe. Seat $S2" > nova4/print/hello.txt
echo "Nova Nagar is safe! Seat $S2" > nova4/print/hello2.txt
FA=$(( 1 + $(pick app 3) ))
for i in 1 2 3; do echo "Nova Chat app, version 2.0, seat $S2" > nova4/print/app_$i; done
P=$(print_of nova4/print/app_1)
echo "GHOST was here" >> nova4/print/app_$FA
printf 'NOVA APP SHOP\n\nThe fingerprint of the REAL app starts with:  %s\n' "${P:0:4}" > nova4/print/shop.txt

# ---- project/: the spare copy
code SF safe 4
printf 'MY COLLEGE PROJECT (seat %s)\nTopic: Keep your phone safe\nPages: 24\nLast date: Friday\n' "$S2" > nova4/project/project.txt
PP=$(print_of nova4/project/project.txt)
cat > nova4/project/ghost.sh <<GH
#!/bin/bash
# a toy GHOST for the lesson: deletes ONLY project.txt in this folder, and only when a spare copy exists
D="\$HOME/nova4/project"
if [ ! -f "\$D/project.txt" ]; then echo "project.txt is already gone. Bring it back from your spare folder."; exit 0; fi
if [ ! -f "\$D/spare/project.txt" ]; then echo "STOP! You have no spare copy yet. First type:  mkdir spare   and then:  cp project.txt spare"; exit 1; fi
rm -f "\$D/project.txt"; touch "\$D/.ghost_was_here"
echo "GHOST: Ha ha! I deleted your project.txt."
echo "GHOST left this word:  $W0"
GH
cat > nova4/project/check.sh <<CHK
#!/bin/bash
D="\$HOME/nova4/project"
if [ ! -f "\$D/.ghost_was_here" ]; then echo "  [NOT OK] GHOST has not come yet. First type:  bash ghost.sh"; exit 0; fi
if [ ! -f "\$D/project.txt" ]; then echo "  [NOT OK] project.txt is missing. Type:  cp spare/project.txt project.txt"; exit 0; fi
if [ "\$(sha256sum "\$D/project.txt" | cut -d' ' -f1)" != "$PP" ]; then echo "  [NOT OK] project.txt is different from the first one. Type:  cp spare/project.txt project.txt"; exit 0; fi
echo "  [OK]     project.txt is back, and its fingerprint is the same."
echo
echo "WELL DONE. Your code:  SAFE-$S2-$SF"
CHK

# ---- hunt/: Mission 4, the changed marks. Five steps; the game shows every line.
marks() { local i=0 n; echo "CLASS $1 MARKS"; shift; local c=$1; shift; for n in "$@"; do printf '%-8s %s\n' "$n" "$(( 40 + $(pick "mk$c$i" 45) ))"; i=$((i + 1)); done; }
marks A A "${CA[@]}" > nova4/hunt/marks_A.txt
marks B B "${CB[@]}" > nova4/hunt/marks_B.txt
marks C C "${CC[@]}" > nova4/hunt/marks_C.txt
cp nova4/hunt/marks_A.txt nova4/hunt/marks_B.txt nova4/hunt/marks_C.txt nova4/hunt/spare/
PA=$(print_of nova4/hunt/marks_A.txt); PB=$(print_of nova4/hunt/marks_B.txt); PC=$(print_of nova4/hunt/marks_C.txt)
printf 'THE RIGHT FINGERPRINTS (from yesterday)\n\n%s  marks_A.txt\n%s  marks_B.txt\n%s  marks_C.txt\n' "${PA:0:4}" "${PB:0:4}" "${PC:0:4}" > nova4/hunt/prints.txt
LET=(A B C); L=${LET[$(pick cls 3)]}; J=$(pick stu 5)
case $L in A) N=${CA[$J]};; B) N=${CB[$J]};; C) N=${CC[$J]};; esac
sed -i "s/^\($N *\)[0-9]*\$/\199/" nova4/hunt/marks_$L.txt
code F flag 4
cat > nova4/hunt/clue1.txt <<CLU
*** CLUE 1 ***
Your word:  $W1

GHOST changed the marks of ONE student last night.
There are 3 marks files. Two are right. One is changed.

NEXT: go back to the game and do Step 2.
CLU
cat > nova4/hunt/check.sh <<CHK
#!/bin/bash
D="\$HOME/nova4/hunt"; ok=1
chk() { if [ "\$(sha256sum "\$D/\$1" 2>/dev/null | cut -d' ' -f1)" = "\$2" ]; then echo "  [OK]     \$1"; else echo "  [NOT OK] \$1   its fingerprint is wrong"; ok=0; fi; }
chk marks_A.txt $PA
chk marks_B.txt $PB
chk marks_C.txt $PC
echo
if [ \$ok = 1 ]; then echo "ALL 3 FILES ARE RIGHT AGAIN."; echo "Your key word:  $W2"; else echo "Copy the NOT OK file again from the spare folder (Step 4)."; fi
CHK
cat > nova4/hunt/vault.sh <<VLT
#!/bin/bash
echo "THE BANK VAULT. Type your key word from Step 4."
while true; do
  read -r -p "Key word: " g || exit 1
  g=\$(echo "\$g" | tr 'a-z' 'A-Z' | tr -d ' ')
  if [ "\$g" = "$W2" ]; then break; fi
  echo "Wrong key word. It is on the last line that check.sh showed (Step 4)."
done
echo
echo "*******************************"
echo "   VAULT OPEN. WELL DONE!"
echo "   Your flag:  NOVA{RESTORED-$F}"
echo "*******************************"
VLT
# a Desktop icon for the folder (cadets double-click it); the real folder stays in the home folder, so ~/nova4 paths still work
if [ -d "$HOME/Desktop" ] && [ ! -e "$HOME/Desktop/nova4" ]; then ln -s "$HOME/nova4" "$HOME/Desktop/nova4"; fi
echo
echo "Done. Your folder nova4 is on the Desktop."
echo "Your case number is:  CASE4-$S2-$C"
