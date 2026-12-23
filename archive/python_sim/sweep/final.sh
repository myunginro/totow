cd /home/claude/kleinstaaten
until [ -f sweep/batch4.done ]; do sleep 15; done
PYTHONHASHSEED=0 python3 -m v9.run 400 4 '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":3,"expand_terr":3,"conquest_inherit":true,"terr_sizes":{"2":0.2,"3":0.5,"4":0.25,"5":0.05},"partial_enh":1,"conquest_mopup":1,"whole_out":0.25}' 5000 > sweep/final_4.txt 2>&1
PYTHONHASHSEED=0 python3 -m v9.run 300 6 '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":3,"expand_terr":3,"conquest_inherit":true,"terr_sizes":{"2":0.2,"3":0.5,"4":0.25,"5":0.05},"partial_enh":1,"conquest_mopup":1,"whole_out":0.25}' 6000 > sweep/final_6.txt 2>&1
PYTHONHASHSEED=0 python3 -m v9.run 300 8 '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":3,"expand_terr":3,"conquest_inherit":true,"terr_sizes":{"2":0.2,"3":0.5,"4":0.25,"5":0.05},"partial_enh":1,"conquest_mopup":1,"whole_out":0.25}' 7000 > sweep/final_8.txt 2>&1
echo done > sweep/final.done
