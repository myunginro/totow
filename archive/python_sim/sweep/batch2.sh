cd /home/claude/kleinstaaten
sweep/run.sh b2_inherit '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true}' 400
sweep/run.sh b2_farwhole '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true,"expand_far_whole":true}' 400
sweep/run.sh b2_farwhole_grow3 '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true,"expand_far_whole":true,"terr_grow":3}' 400
sweep/run.sh b2_regions '{"subvert_share":0.17,"army_moves":2}' 400
echo done > sweep/batch2.done
