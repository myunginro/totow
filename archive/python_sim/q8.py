import json, sys, sim8, time
n = int(sys.argv[1]); ov = json.loads(sys.argv[2]) if len(sys.argv) > 2 else {}
params = json.load(open('v7final_0.json'))['params']; params.update(json.load(open(__import__('os').environ.get('PF','v11_params.json')))); params.update(ov)
seed = int(sys.argv[3]) if len(sys.argv) > 3 else 5000
t = time.time()
r = sim8.summarize(n, params, seed0=seed)
keys = sys.argv[4].split(',') if len(sys.argv) > 4 else ['turns_mean','turns_p10','turns_p90','close_games','midgame_leader_wins','win_by_focus','works_share','military_share_by_focus','at_war_frac','disputes','full_wars','battles','battle_outcomes','deck','regions_end','vp_sources','gp_took_player','take_conquest','take_settle','take_annex','missions']
for k in keys: print(k, r.get(k))
print('sec/game', round((time.time() - t) / n, 2))
