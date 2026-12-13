#!/bin/bash
# Nova Nagar Cyber Cell - Day 2 case files. Builds the folder ~/nova (text files only).
# Use:  bash d2.sh 07      (your seat number)
if [ -z "$1" ]; then echo "Type your seat number after it, like:  bash d2.sh 07"; exit 1; fi
SEAT=$((10#$1))
if [ "$SEAT" -lt 1 ] || [ "$SEAT" -gt 30 ]; then echo "Seat must be 1 to 30."; exit 1; fi
S2=$(printf '%02d' "$SEAT")
NAMES=('Aarav Patil' 'Sneha Jadhav' 'Rohan Kulkarni' 'Priya Deshmukh' 'Imran Shaikh' 'Kavya Nair' 'Aditya More' 'Pooja Gaikwad' 'Sahil Khan' 'Neha Pawar' 'Yash Shinde' 'Ananya Rao' 'Omkar Salunkhe' 'Ritika Sharma' 'Faizan Ansari' 'Tanvi Joshi' 'Kunal Bhosale' 'Meera Iyer' 'Vikas Yadav' 'Sana Qureshi' 'Harsh Mehta' 'Divya Kadam' 'Arjun Pillai' 'Shruti Naik' 'Zaid Momin' 'Komal Sawant' 'Nikhil Chavan' 'Ayesha Siddiqui' 'Pranav Desai' 'Rutuja Mane' 'Siddharth Rane' 'Fatima Sayyed' 'Manish Gupta' 'Isha Kapoor' 'Tejas Lokhande')
COLOURS=('blue' 'black' 'green' 'yellow' 'white' 'grey' 'brown')
VEHICLES=('scooter' 'bike' 'auto' 'cycle' 'car')
REDV=('bike' 'auto' 'cycle' 'car')
AREAS=('market' 'station' 'college' 'bridge' 'temple road' 'bus depot')
MARKET=('sabzi_rates.txt' 'fish_rates.txt' 'cloth_rates.txt' 'mobile_shop.txt' 'fruit_rates.txt' 'chai_stall.txt')
EXTRA=('births_2024.txt' 'deaths_2024.txt' 'house_tax.txt' 'water_bills.txt' 'ration_list.txt' 'shop_licences.txt' 'voter_list.txt' 'complaints.txt' 'property_map.txt')
WORDS=('tiger' 'river' 'lamp' 'mango' 'rocket' 'pencil' 'garden' 'anchor' 'candle' 'bridge' 'falcon' 'kettle' 'ladder' 'marble' 'parrot' 'saddle' 'turnip' 'violin' 'walnut' 'zebra')
PURPOSE=('birth certificate' 'water bill' 'house tax' 'ration card' 'shop licence' 'address proof' 'voter ID')
ALPH='ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
pick() { local h; h=$(printf '%s' "nova2|$SEAT|$1" | sha256sum | cut -c1-8); echo $(( 16#$h % $2 )); }
code() { local out="" i; for ((i=0; i<$3; i++)); do out="$out${ALPH:$(pick "$2$i" 32):1}"; done; eval "$1=\$out"; }
cd "$HOME" || exit 1
rm -rf nova
mkdir -p nova/town/townhall nova/town/records/old/2019 nova/town/college nova/town/market nova/town/police/vault nova/detective nova/relay nova/walk
echo "Building your case files (seat $S2)... wait a few seconds."
code C case 3; CASE="CASE-$S2-$C"
printf 'NOVA NAGAR CYBER CELL - CASE FILES\nSeat: %s\nCase number: %s\n\nLook around with: ls\nGo into a folder with: cd foldername\nCome back up with: cd ..\n' "$S2" "$CASE" > nova/README.txt
echo "Old junk. Your task will ask you to delete this file." > nova/junk.txt
MEET=$(( 2 + $(pick meet 5) ))
printf 'NOTICE\nNova Nagar ward meeting\nTime: %s:00 pm, Town Hall\nAll Cyber Cell cadets must attend.\n' "$MEET" > nova/town/townhall/notice.txt
printf 'Roads: 40%%\nWater: 25%%\nSchools: 20%%\nStreet lights: 15%%\n' > nova/town/townhall/budget.txt
MKT=${MARKET[$(pick mkt 6)]}
{ echo "Today's rates"; for i in 1 2 3 4 5 6; do echo "Item $i: Rs $(( 10 + $(pick rate$i 80) ))"; done; } > "nova/town/market/$MKT"
printf 'CLUE 3\nOpen town/records/register.txt with grep.\nSearch the word GATE.\nThat line gives you a box number. Remember it.\n' > nova/town/market/.clue3
NREC=$(( 6 + $(pick nrec 4) )); ST=$(pick recs 9)
echo "Draft complaint, not finished yet." > nova/town/records/temp_draft.txt
for ((j=0; j<NREC-2; j++)); do f=${EXTRA[$(( (ST + j) % 9 ))]}; { echo "Record: ${f%.txt}"; for i in 1 2 3 4 5; do echo "Entry $i: OK"; done; } > "nova/town/records/$f"; done
GATE=$(( 12 + $(pick gate 19) )); BOX=$(( 21 + $(pick box 69) ))
for ((i=0; i<40; i++)); do
  NM=${NAMES[$(pick reg$i 35)]}
  if [ $i -eq $GATE ]; then printf 'Visitor: %s | Time: 13:%02d | Purpose: GATE pass, box %s\n' "$NM" "$GATE" "$BOX"
  else printf 'Visitor: %s | Time: %02d:%02d | Purpose: %s\n' "$NM" $(( 9 + i / 6 )) $(( (i * 7) % 60 )) "${PURPOSE[$(pick pur$i 7)]}"; fi
done > nova/town/records/register.txt
code K key 3; KEYF="spare_${K,,}.key"
code KN keyno 5
printf 'SPARE KEY FILE\nKey number: %s\nYou found it with find. Well done.\n' "$KN" > "nova/town/records/old/2019/$KEYF"
echo "Old records from 2019." > nova/town/records/old/2019/notes.txt
printf 'Mon to Fri: 9:00 to 4:30\nSat: 9:00 to 1:00\n' > nova/town/college/timetable.txt
printf 'CLUE 2\nGood. The next clue is HIDDEN in town/market.\nA hidden file starts with a dot. Use: ls -a\n' > nova/town/college/clue.txt
printf 'Morning: Constable Patil\nEvening: Constable Shaikh\nNight: Cyber Cell\n' > nova/town/police/duty_roster.txt
code H hid 6; printf 'You found a hidden file!\nNOVA{HIDDEN-%s}\n' "$H" > nova/town/police/.secret_flag
code T tre 6; printf 'TREASURE FOUND\nNOVA{TREASURE-%s}\nType this flag in the game to finish Mission 2.\n' "$T" > "nova/town/police/vault/box_$BOX.txt"
for k in 1 2 3 4 5; do b=$(( (BOX - 21 + 13 * k) % 69 + 21 )); [ $b -ne $BOX ] && echo "Empty box. Wrong number." > "nova/town/police/vault/box_$b.txt"; done
printf 'MISSION 2: TREASURE WALK\nCLUE 1\nGo into town/college and read clue.txt\n(From the nova folder: cd town/college   then   cat clue.txt)\n' > nova/walk/start.txt
C=$(pick culprit 35); CULPRIT=${NAMES[$C]}; NRED=$(( 3 + $(pick nred 3) )); O=$(pick oth 35); CPOS=$(pick cpos 30)
lines=(); j=0
for ((x=0; x<35 && j<29; x++)); do
  idx=$(( (O + x) % 35 )); [ $idx -eq $C ] && continue
  nm=${NAMES[$idx]}
  if [ $(( j % 7 )) -eq 0 ] && [ $(( j / 7 )) -lt $(( NRED - 1 )) ]; then
    lines+=("$nm | jacket: red | vehicle: ${REDV[$(pick rv$j 4)]} | seen near: ${AREAS[$(pick ra$j 6)]}")
  else
    lines+=("$nm | jacket: ${COLOURS[$(pick c$j 7)]} | vehicle: ${VEHICLES[$(pick v$j 5)]} | seen near: ${AREAS[$(pick a$j 6)]}")
  fi
  j=$(( j + 1 ))
done
for ((x=0; x<29; x++)); do [ $x -eq $CPOS ] && echo "$CULPRIT | jacket: red | vehicle: scooter | seen near: market"; echo "${lines[$x]}"; done > nova/detective/suspects.txt
[ $CPOS -ge 29 ] && echo "$CULPRIT | jacket: red | vehicle: scooter | seen near: market" >> nova/detective/suspects.txt
printf 'WITNESS 1: The thief wore a RED jacket.\nWITNESS 2: The thief left on a SCOOTER.\nWITNESS 3: The thief was seen near the MARKET.\nTip: grep red suspects.txt   then add   | grep scooter\n' > nova/detective/witnesses.txt
R=$(pick rw 20); W0=${WORDS[$(( R % 20 ))]}; W1=${WORDS[$(( (R + 3) % 20 ))]}; W2=${WORDS[$(( (R + 6) % 20 ))]}; W3=${WORDS[$(( (R + 9) % 20 ))]}
echo "$W0" > nova/relay/relay_1.txt
{ echo "$W1"; for i in $(seq 2 30); do echo "filler line $i"; done; } > nova/relay/relay_2.txt
{ for i in $(seq 1 29); do echo "filler line $i"; done; echo "$W2"; } > nova/relay/relay_3.txt
P4=$(( 5 + $(pick r4 30) ))
{ for i in $(seq 0 39); do if [ $i -eq $P4 ]; then echo "WORD: $W3"; else echo "noise line $i"; fi; done; } > nova/relay/relay_4.txt
RC=$(( 14 + $(pick rc 14) ))
for ((i=0; i<RC; i++)); do echo "count me"; done > nova/relay/relay_5.txt
printf 'COMMAND RELAY\nrelay_1: cat it\nrelay_2: the word is on the FIRST line (head -n 1)\nrelay_3: the word is on the LAST line (tail -n 1)\nrelay_4: find the line with WORD (grep WORD)\nrelay_5: the answer is how many lines it has (wc -l)\n' > nova/relay/HOW_TO_PLAY.txt
cat > nova/check.sh <<CHK
#!/bin/bash
# Checks the evidence-locker task. Run it:  bash ~/nova/check.sh   (the code is worked out only when all 5 jobs are done)
SEAT=$SEAT; S2=$S2; ALPH='$ALPH'
pick() { local h; h=\$(printf '%s' "nova2|\$SEAT|\$1" | sha256sum | cut -c1-8); echo \$(( 16#\$h % \$2 )); }
N="\$HOME/nova"; ok=1
say() { echo "  \$1"; }
[ -d "\$N/locker" ] && say "[OK] locker folder exists" || { say "[ ] make the folder: mkdir locker  (inside nova)"; ok=0; }
[ -f "\$N/locker/report.txt" ] && say "[OK] locker/report.txt exists" || { say "[ ] make an empty file: touch locker/report.txt"; ok=0; }
[ -f "\$N/locker/$MKT" ] && [ -f "\$N/town/market/$MKT" ] && say "[OK] market file copied (both copies there)" || { say "[ ] COPY the file from town/market into locker (cp)"; ok=0; }
[ -f "\$N/locker/draft.txt" ] && [ ! -f "\$N/town/records/temp_draft.txt" ] && say "[OK] draft moved and renamed" || { say "[ ] MOVE town/records/temp_draft.txt to locker/draft.txt (mv)"; ok=0; }
[ ! -f "\$N/junk.txt" ] && say "[OK] junk.txt deleted" || { say "[ ] delete junk.txt (rm)"; ok=0; }
if [ \$ok = 1 ]; then L=""; for i in 0 1 2 3; do L="\$L\${ALPH:\$(pick lock\$i 32):1}"; done; echo; echo "LOCKER CODE: LOCKER-\$S2-\$L"; echo "Type this code in the game."; else echo; echo "Not yet. Fix the lines with [ ] and run the check again."; fi
CHK
chmod +x nova/check.sh
# a Desktop icon for the folder (cadets double-click it); the real folder stays in the home folder, so ~/nova paths still work
if [ -d "$HOME/Desktop" ] && [ ! -e "$HOME/Desktop/nova" ]; then ln -s "$HOME/nova" "$HOME/Desktop/nova"; fi
echo "Done. Your folder nova is on your Desktop (double-click it) and in your home folder."
echo "Next type:  cat nova/README.txt"
