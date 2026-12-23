cd /home/claude/kleinstaaten
until grep -q "^games" sweep/b3_v_out_cheap.txt 2>/dev/null; do sleep 20; done
sweep/run.sh b4_out_mop '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true,"terr_sizes":{"2":0.2,"3":0.5,"4":0.25,"5":0.05},"partial_enh":1,"conquest_mopup":1,"whole_out":0.25}' 300
sweep/run.sh b4_out_mop_c3 '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true,"terr_sizes":{"2":0.2,"3":0.5,"4":0.25,"5":0.05},"partial_enh":1,"conquest_mopup":1,"whole_out":0.25,"conquest_terr":3}' 300
sweep/run.sh b4_out_mop_c3_e3 '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true,"terr_sizes":{"2":0.2,"3":0.5,"4":0.25,"5":0.05},"partial_enh":1,"conquest_mopup":1,"whole_out":0.25,"conquest_terr":3,"expand_terr":3}' 300
sweep/run.sh b4_dom_mop_c3_e3 '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true,"terr_sizes":{"2":0.2,"3":0.5,"4":0.25,"5":0.05},"partial_enh":1,"conquest_mopup":1,"whole_dom":0.25,"conquest_terr":3,"expand_terr":3}' 300
echo done > sweep/batch4.done
