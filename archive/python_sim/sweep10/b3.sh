cd /home/claude/kleinstaaten
r() { PYTHONHASHSEED=0 python3 -m v10.run $3 $4 "$2" $5 > sweep10/$1.txt 2>&1; }
r c0_4 '{"subvert_share":0.17}' 400 4 5000
r c0_8 '{"subvert_share":0.17}' 300 8 7000
r c1_4 '{"subvert_share":0.17,"mtn_by_seats":true,"held_by_seats":true}' 400 4 5000
r c1_8 '{"subvert_share":0.17,"mtn_by_seats":true,"held_by_seats":true}' 300 8 7000
echo done > sweep10/b3.done
