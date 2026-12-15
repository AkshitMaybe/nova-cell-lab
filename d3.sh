#!/bin/bash
# Nova Nagar Cyber Cell - Day 3 case files. Builds the folder ~/nova3 (text files only, no sudo needed).
# Use:  bash d3.sh 07      (your seat number)
if [ -z "$1" ]; then echo "Type your seat number after it, like:  bash d3.sh 07"; exit 1; fi
case "$1" in *[!0-9]*) echo "Type only your seat number, like:  bash d3.sh 07"; exit 1;; esac
SEAT=$((10#$1))
if [ "$SEAT" -eq 0 ]; then SEAT=30; echo "Seat 0 = trainer. You get the files of seat 30, same as the game."; fi
if [ "$SEAT" -lt 1 ] || [ "$SEAT" -gt 30 ]; then echo "Seat must be 1 to 30."; exit 1; fi
S2=$(printf '%02d' "$SEAT")
FILES=('diary.txt' 'salary.txt' 'notice.txt' 'menu.txt')
USERS=('priya' 'imran' 'kavya' 'rohan' 'sneha' 'aditya' 'pooja' 'faizan' 'tanvi' 'kunal')
TARGETS=('principal' 'office' 'manager' 'cashier' 'library' 'reception')
WORDS=('MANGO' 'TIGER' 'KITE' 'CRICKET' 'MONSOON' 'PEACOCK' 'COCONUT' 'RICKSHAW' 'PARROT' 'LOTUS')
ALPH='ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
pick() { local h; h=$(printf '%s' "nova3|$SEAT|$1" | sha256sum | cut -c1-8); echo $(( 16#$h % $2 )); }
code() { local out="" i; for ((i=0; i<$3; i++)); do out="$out${ALPH:$(pick "$2$i" 32):1}"; done; eval "$1=\$out"; }
cd "$HOME" || exit 1
rm -rf nova3
mkdir -p nova3/locks nova3/night nova3/hunt
code C case 3
printf 'NOVA NAGAR CYBER CELL - DAY 3\nSeat: %s\nCase number: CASE3-%s-%s\n\nlocks   = see the locks, then fix them\nnight   = who came at night?\nhunt    = Mission 3, the treasure\n' "$S2" "$S2" "$C" > nova3/README.txt

# ---- locks/: four files. One is open to everyone (danger), one is private. Cadets read the locks, then fix all four.
O=$(pick open 4); P=$(( (O + 1 + $(pick priv 3)) % 4 ))
echo "My private diary." > nova3/locks/diary.txt
echo "Salary list of the Town Hall staff." > nova3/locks/salary.txt
echo "Notice for everyone: town meeting on Monday, 10 am." > nova3/locks/notice.txt
echo "Canteen menu: samosa, vada pav, chai." > nova3/locks/menu.txt
chmod 644 nova3/locks/*.txt
chmod 666 "nova3/locks/${FILES[$O]}"; chmod 600 "nova3/locks/${FILES[$P]}"
cat > nova3/locks/check.sh <<CHK
#!/bin/bash
SEAT=$SEAT; S2=$S2; ALPH='$ALPH'
pick() { local h; h=\$(printf '%s' "nova3|\$SEAT|\$1" | sha256sum | cut -c1-8); echo \$(( 16#\$h % \$2 )); }
D="\$HOME/nova3/locks"; ok=1
chk() { local m; m=\$(stat -c %a "\$D/\$1" 2>/dev/null); if [ "\$m" = "\$2" ]; then echo "  [OK]     \$1"; else echo "  [NOT OK] \$1   type:  chmod \$2 \$1"; ok=0; fi; }
chk diary.txt 600
chk salary.txt 600
chk notice.txt 644
chk menu.txt 644
echo
if [ \$ok = 1 ]; then L=""; for i in 0 1 2 3; do L="\$L\${ALPH:\$(pick cli\$i 32):1}"; done; echo "WELL DONE. Your code:  LOCK-\$S2-\$L"; else echo "Fix the NOT OK files, then type again:  bash check.sh"; fi
CHK

# ---- night/register.txt: a clean copy of the login register
T=${TARGETS[$(pick tgt 6)]}; NN=$(( 5 + $(pick nn 5) )); INM=$(( 1 + NN + $(pick inm 20) + 5 )); ST=$(pick ust 10)
row() { printf '%-9s %-11s %s\n' "$1" "$2" "$3"; }
{
  row TIME USER LOGIN
  row "9:02 am" "${USERS[$(( ST % 10 ))]}" OK
  row "9:15 am" "${USERS[$(( (ST + 1) % 10 ))]}" FAILED
  row "9:16 am" "${USERS[$(( (ST + 1) % 10 ))]}" OK
  row "11:30 am" "$T" OK
  row "4:45 pm" "${USERS[$(( (ST + 2) % 10 ))]}" OK
  for ((k=0; k<NN; k++)); do row "2:0$(( k ))"" am" "$T" FAILED; done
  row "2:$(printf '%02d' $INM) am" "$T" OK
} > nova3/night/register.txt

# ---- hunt/: Mission 3, the locked treasure. Five clues; every clue says exactly what to type next.
W=$(pick word 10); W1=${WORDS[$W]}; W2=${WORDS[$(( (W + 3) % 10 ))]}; W3=${WORDS[$(( (W + 6) % 10 ))]}; R=$(( 1 + $(pick room 8) ))
code F flag 4
cat > nova3/hunt/clue1.txt <<CLU
*** CLUE 1 ***
Your word:  $W1

GHOST hid a treasure here and put locks on it.
There is a file named box.txt. It is LOCKED.

NEXT: go back to the game and do Step 2.
CLU
cat > nova3/hunt/box.txt <<CLU
*** CLUE 2: THE BOX IS OPEN! ***
Your word:  $W2

The treasure is in one of 8 rooms.
The room number is inside letters.txt, in the line with the word KEY.

NEXT: go back to the game and do Step 3.
CLU
LN=(Ravi Meena Salim Anita John Farah Gopal Nisha); LT=("sent a letter about the road" "asked for a new street light" "lost a school bag" "paid the water bill" "wants a bigger park" "found a puppy")
{ for ((i=0; i<30; i++)); do if [ $i = $(( 8 + W )) ]; then echo "KEY: the treasure is in room $R"; fi; echo "${LN[$(( i % 8 ))]} ${LT[$(( i % 6 ))]}"; done; } > nova3/hunt/letters.txt
for r in 1 2 3 4 5 6 7 8; do
  mkdir nova3/hunt/room_$r
  if [ $r != $R ]; then echo "Wrong room! Type:  cd ..   and read the KEY line again." > nova3/hunt/room_$r/wrong_room.txt; fi
done
cat > nova3/hunt/room_$R/.secret <<CLU
*** CLUE 4: YOU FOUND THE HIDDEN FILE! ***
Your word:  $W3

The treasure is in this room, in treasure.txt. It is LOCKED too.

NEXT: go back to the game and do Step 5.
CLU
cat > nova3/hunt/room_$R/treasure.txt <<CLU
*******************************
   TREASURE FOUND. WELL DONE!
   Your flag:  NOVA{UNLOCKED-$F}
*******************************
Type the flag in the game.
CLU
chmod 000 nova3/hunt/box.txt nova3/hunt/room_$R/treasure.txt
# a Desktop icon for the folder (cadets double-click it); the real folder stays in the home folder, so ~/nova3 paths still work
if [ -d "$HOME/Desktop" ] && [ ! -e "$HOME/Desktop/nova3" ]; then ln -s "$HOME/nova3" "$HOME/Desktop/nova3"; fi
echo
echo "Done. Your folder nova3 is on the Desktop."
echo "Your case number is:  CASE3-$S2-$C"
