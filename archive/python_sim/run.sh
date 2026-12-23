#!/bin/bash
# usage: run.sh N 'json'
timeout 900 python3 sim.py $1 "$2" | python3 -c "import json,sys; d=json.load(sys.stdin); print({k:d[k] for k in ['turns_mean','turns_p10','turns_p90','winner_vp','margin','close_games','final_flip','scorings','famine_unrest','civ_winrate','seat_winrate','midgame_leader_wins','region_share','regions_end_mean','pvp_wars','pvp_captures','games_without_pvp_war','first_war_turn_median','vp_sources','withdrawals']}); print(d['battle_buckets'], d['weaker_side_win_rate'])"
