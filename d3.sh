#!/bin/bash
# Nova Nagar Cyber Cell - Day 3 case files. Builds the folder ~/nova3 (text files only, no sudo needed).
# Use:  bash d3.sh 07      (your seat number)
if [ -z "$1" ]; then echo "Type your seat number after it, like:  bash d3.sh 07"; exit 1; fi
SEAT=$((10#$1))
if [ "$SEAT" -lt 1 ] || [ "$SEAT" -gt 30 ]; then echo "Seat must be 1 to 30."; exit 1; fi
S2=$(printf '%02d' "$SEAT")
TOWN=('priya' 'imran' 'kavya' 'rohan' 'sneha' 'aditya' 'pooja' 'faizan' 'tanvi' 'kunal' 'meera' 'vikas' 'sana' 'harsh' 'divya' 'arjun')
BACKDOORS=('sysupdate' 'backup2' 'svc_print' 'helpdesk' 'tmpuser' 'maint' 'netcheck' 'updater')
OPENF=('notice.txt' 'plans.txt' 'diary.txt')
PAYMODES=('600' '640' '644' '660' '700')
ALPH='ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
pick() { local h; h=$(printf '%s' "nova3|$SEAT|$1" | sha256sum | cut -c1-8); echo $(( 16#$h % $2 )); }
code() { local out="" i; for ((i=0; i<$3; i++)); do out="$out${ALPH:$(pick "$2$i" 32):1}"; done; eval "$1=\$out"; }
cd "$HOME" || exit 1
rm -rf nova3
mkdir -p nova3/users nova3/files nova3/clinic nova3/logs nova3/records
echo "Building your Day 3 case files (seat $S2)... wait a few seconds."
code C case 3
printf 'NOVA NAGAR CYBER CELL - DAY 3 CASE FILES\nSeat: %s\nCase number: CASE3-%s-%s\n\nusers   = a copy of the town server user list\nfiles   = read the locks with ls -l\nclinic  = fix four broken locks\nlogs    = the server guard register (auth.log)\nrecords = Mission 3\n' "$S2" "$S2" "$C" > nova3/README.txt

# ---- users/passwd.txt (same layout as /etc/passwd)
ST=$(pick ust 16); BD=${BACKDOORS[$(pick bd 8)]}; BDPOS=$(pick bdpos 10)
{
  echo "root:x:0:0:root:/root:/bin/bash"
  echo "daemon:x:1:1:daemon:/usr/sbin:/usr/sbin/nologin"
  echo "bin:x:2:2:bin:/bin:/usr/sbin/nologin"
  echo "www-data:x:33:33:www-data:/var/www:/usr/sbin/nologin"
  for ((j=0; j<10; j++)); do
    [ $j -eq $BDPOS ] && echo "$BD:x:0:0::/tmp/.cache:/bin/bash"
    u=${TOWN[$(( (ST + j) % 16 ))]}
    if [ $(pick sh$j 3) -ne 0 ]; then sh=/bin/bash; else sh=/usr/sbin/nologin; fi
    echo "$u:x:$(( 1001 + j )):$(( 1001 + j )):$u,,,:/home/$u:$sh"
  done
} > nova3/users/passwd.txt

# ---- files/: five files with different locks
PAY=${PAYMODES[$(pick pay 5)]}; OPEN=${OPENF[$(pick open 3)]}
echo "Salary sheet of the Town Hall staff. Private." > nova3/files/payroll.txt
echo "Ward meeting on Monday at the Town Hall." > nova3/files/notice.txt
echo "New road plans for Station Road." > nova3/files/plans.txt
echo "Dear diary, today the Cell caught a fake file." > nova3/files/diary.txt
printf '#!/bin/bash\necho "Report printed."\n' > nova3/files/run.sh
chmod "$PAY" nova3/files/payroll.txt; chmod 644 nova3/files/notice.txt; chmod 640 nova3/files/plans.txt; chmod 600 nova3/files/diary.txt; chmod 755 nova3/files/run.sh
chmod 666 "nova3/files/$OPEN"

# ---- clinic/: four broken locks to fix
echo "My private diary." > nova3/clinic/diary.txt
echo "Notice for everyone: camp ends at 5 pm." > nova3/clinic/notice.txt
echo "Platoon list: team only." > nova3/clinic/team.txt
printf '#!/bin/bash\necho "Tool works."\n' > nova3/clinic/tool.sh
chmod 666 nova3/clinic/diary.txt; chmod 600 nova3/clinic/notice.txt; chmod 777 nova3/clinic/team.txt; chmod 644 nova3/clinic/tool.sh
cat > nova3/clinic/check3.sh <<CHK
#!/bin/bash
# Permission clinic checker. Run it from anywhere:  bash ~/nova3/clinic/check3.sh
SEAT=$SEAT; S2=$S2; ALPH='$ALPH'
pick() { local h; h=\$(printf '%s' "nova3|\$SEAT|\$1" | sha256sum | cut -c1-8); echo \$(( 16#\$h % \$2 )); }
D="\$HOME/nova3/clinic"; ok=1
chk() { local m; m=\$(stat -c %a "\$D/\$1" 2>/dev/null); if [ "\$m" = "\$2" ]; then echo "  [OK] \$1 is \$2"; else echo "  [ ] \$1 is \$m, it must be \$2   (\$3)"; ok=0; fi; }
chk diary.txt 600 "only the owner reads and writes"
chk notice.txt 644 "owner writes, everyone reads"
chk team.txt 640 "owner writes, group reads, others nothing"
chk tool.sh 755 "everyone may run it, only the owner changes it"
if [ \$ok = 1 ]; then L=""; for i in 0 1 2 3; do L="\$L\${ALPH:\$(pick cli\$i 32):1}"; done; echo; echo "CLINIC CODE: CLINIC-\$S2-\$L"; echo "Type this code in the game."; else echo; echo "Not yet. Fix the lines with [ ] using chmod, then run the check again."; fi
CHK

# ---- logs/auth.log: a normal day, then 2 am
NATT=$(( 30 + $(pick natt 20) )); NTYPO=$(( 2 + $(pick ntypo 4) ))
IP="10.$(( 1 + $(pick ip1 9) )).$(pick ip2 250).$(( 2 + $(pick ip3 250) ))"
INM=$(( 10 + $(pick inm 5) )); INS=$(pick ins 60)
INSEC=$(( 7200 + INM * 60 + INS ))
{
  t=$(( 18 * 3600 )); pid=1200
  for ((k=0; k<14; k++)); do
    u=${TOWN[$(pick lu$k 16)]}; t=$(( t + 300 + $(pick lt$k 900) )); pid=$(( pid + 7 ))
    if [ $k -lt $NTYPO ]; then   # a typing mistake, then the right password 40 seconds later
      printf 'Dec 12 %02d:%02d:%02d nova-server sshd[%d]: Failed password for %s from 192.168.1.%d port %d ssh2\n' $(( t / 3600 )) $(( t % 3600 / 60 )) $(( t % 60 )) $pid "$u" $(( 20 + $(pick lip$k 60) )) $(( 40000 + $(pick lq$k 20000) ))
      t=$(( t + 40 )); pid=$(( pid + 1 ))
    fi
    printf 'Dec 12 %02d:%02d:%02d nova-server sshd[%d]: Accepted password for %s from 192.168.1.%d port %d ssh2\n' $(( t / 3600 )) $(( t % 3600 / 60 )) $(( t % 60 )) $pid "$u" $(( 20 + $(pick lip$k 60) )) $(( 40000 + $(pick lp$k 20000) ))
  done
  step=$(( (INSEC - 7200 - 5) / NATT ))
  for ((k=0; k<NATT; k++)); do
    s=$(( 7200 + k * step + $(pick as$k 3) )); pid=$(( 2200 + k ))
    printf 'Dec 13 %02d:%02d:%02d nova-server sshd[%d]: Failed password for admin from %s port %d ssh2\n' $(( s / 3600 )) $(( s % 3600 / 60 )) $(( s % 60 )) $pid "$IP" $(( 50000 + $(pick ap$k 10000) ))
  done
  printf 'Dec 13 02:%02d:%02d nova-server sshd[%d]: Accepted password for admin from %s port %d ssh2\n' $INM $INS $(( 2200 + NATT )) "$IP" $(( 50000 + $(pick apx 10000) ))
  printf 'Dec 13 02:%02d:%02d nova-server sudo:    admin : TTY=pts/0 ; PWD=/home/admin ; USER=root ; COMMAND=/usr/bin/cat /srv/records/marks.txt\n' $(( INM + 1 )) $(( (INS + 17) % 60 ))
} > nova3/logs/auth.log

# ---- records/: Mission 3, everything wide open
echo "Roll,Name,Marks" > nova3/records/marks.txt; echo "101,Cadet A,78" >> nova3/records/marks.txt; echo "102,Cadet B,91" >> nova3/records/marks.txt
echo "Town budget 2026: roads 40%, water 25%, schools 20%, lights 15%." > nova3/records/budget.txt
echo "Records room open 10 am to 4 pm." > nova3/records/notice.txt
printf '#!/bin/bash\necho "Backup of the records room done."\n' > nova3/records/backup.sh
chmod 777 nova3/records nova3/records/marks.txt nova3/records/budget.txt nova3/records/notice.txt nova3/records/backup.sh
cat > nova3/records_check.sh <<CHK
#!/bin/bash
# Mission 3 checker. Run it:  bash ~/nova3/records_check.sh   (the flag is worked out only when every lock is right)
SEAT=$SEAT; ALPH='$ALPH'
pick() { local h; h=\$(printf '%s' "nova3|\$SEAT|\$1" | sha256sum | cut -c1-8); echo \$(( 16#\$h % \$2 )); }
R="\$HOME/nova3/records"; ok=1
chk() { local m; m=\$(stat -c %a "\$R/\$1" 2>/dev/null); if [ "\$m" = "\$2" ]; then echo "  [OK] \$1"; else echo "  [ ] \$1 is still \$m   (\$3)"; ok=0; fi; }
chk . 750 "the records folder: owner all keys, group may enter and read, others nothing"
chk marks.txt 600 "marks: only the owner"
chk budget.txt 640 "budget: owner writes, group reads, others nothing"
chk notice.txt 644 "notice: everyone reads, only the owner changes"
chk backup.sh 700 "backup script: only the owner may run or change it"
if [ \$ok = 1 ]; then F=""; for i in 0 1 2 3 4 5; do F="\$F\${ALPH:\$(pick flag\$i 32):1}"; done; echo; echo "RECORDS ROOM LOCKED."; echo "FLAG: NOVA{LOCKED-\$F}"; echo "Type this flag in the game."; else echo; echo "Not locked yet. Fix the lines with [ ], then run the check again."; fi
CHK
# a Desktop icon for the folder (cadets double-click it); the real folder stays in the home folder, so ~/nova3 paths still work
if [ -d "$HOME/Desktop" ] && [ ! -e "$HOME/Desktop/nova3" ]; then ln -s "$HOME/nova3" "$HOME/Desktop/nova3"; fi
echo "Done. Your folder nova3 is on your Desktop (double-click it) and in your home folder."
echo "Next type:  cat nova3/README.txt"
