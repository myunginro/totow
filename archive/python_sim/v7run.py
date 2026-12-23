import json, sys, sim7
tag, n, params = sys.argv[1], int(sys.argv[2]), json.loads(sys.argv[3])
d = sim7.summarize(n, params, seed0=30000)
json.dump(dict(params=params, results=d), open(f'v7_{tag}.json', 'w'), indent=1)
keys = ['turns_mean','turns_p10','turns_p90','close_games','midgame_leader_wins','win_by_focus','win_by_civ','win_by_seat','vp_sources','works_share','military_share_by_focus','at_war_frac','deck','regions_end','disputes','full_wars','pvp_battles','desertions','battle_outcomes']
print(tag, {k: d[k] for k in keys})
