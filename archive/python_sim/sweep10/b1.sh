cd /home/claude/kleinstaaten
r() { PYTHONHASHSEED=0 python3 -m v10.run 300 6 "$2" 6000 > sweep10/$1.txt 2>&1; }
r mp4 '{"subvert_share":0.17,"mp_base":4}'
r afh '{"subvert_share":0.17,"attack_from_holding":true}'
r afh_mp4_exp '{"subvert_share":0.17,"attack_from_holding":true,"mp_base":4,"terrain_expand":0.25}'
r afh_mp4_exp_riv2 '{"subvert_share":0.17,"attack_from_holding":true,"mp_base":4,"terrain_expand":0.25,"river_density":2}'
echo done > sweep10/b1.done
