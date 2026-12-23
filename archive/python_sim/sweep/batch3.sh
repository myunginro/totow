cd /home/claude/kleinstaaten
sweep/run.sh b3_regions '{"subvert_share":0.17,"army_moves":2}' 300
sweep/run.sh b3_v_out '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true,"terr_sizes":{"2":0.2,"3":0.5,"4":0.25,"5":0.05},"partial_enh":1,"whole_out":0.25}' 300
sweep/run.sh b3_v_out_e3 '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true,"terr_sizes":{"2":0.2,"3":0.5,"4":0.25,"5":0.05},"partial_enh":1,"whole_out":0.25,"expand_terr":3}' 300
sweep/run.sh b3_v_out_cheap '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true,"terr_sizes":{"2":0.2,"3":0.5,"4":0.25,"5":0.05},"partial_enh":1,"whole_out":0.25,"expand_terr_mult":0.4,"terr_grow":3}' 300
sweep/run.sh b3_v_dom_e3 '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true,"terr_sizes":{"2":0.2,"3":0.5,"4":0.25,"5":0.05},"partial_enh":1,"whole_dom":0.25,"expand_terr":3}' 300
sweep/run.sh b3_v_out_e3_far '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true,"terr_sizes":{"2":0.2,"3":0.5,"4":0.25,"5":0.05},"partial_enh":1,"whole_out":0.25,"expand_terr":3,"expand_far_whole":true}' 300
echo done > sweep/batch3.done
sweep/run.sh b3_v_out_cheap '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true,"terr_sizes":{"2":0.2,"3":0.5,"4":0.25,"5":0.05},"partial_enh":1,"whole_out":0.25,"expand_terr_mult":0.4,"terr_grow":3}' 300
