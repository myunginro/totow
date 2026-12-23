cd /home/claude/kleinstaaten
sweep/run.sh inherit '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true}' &
sweep/run.sh inherit_cost75 '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":true,"expand_terr_mult":0.75}' &
wait
sweep/run.sh inherit_imps_c3 '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"conquest_inherit":"imps","conquest_terr":3}' &
sweep/run.sh cost75 '{"subvert_share":0.17,"territories":true,"army_moves":2,"expand_per_turn":3,"terr_grow":2,"conquest_terr":2,"expand_terr_mult":0.75}' &
wait
echo done > sweep/batch1.done
