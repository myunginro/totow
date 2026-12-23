cd /home/claude/kleinstaaten
r() { PYTHONHASHSEED=0 python3 -m v10.run 300 6 "$2" 6000 > sweep10/$1.txt 2>&1; }
r rivers2 '{"subvert_share":0.17}'
r rivers2_lowexp '{"subvert_share":0.17,"terrain_expand":0.3,"expand_per_turn":4}'
echo done > sweep10/b2.done
