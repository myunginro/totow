import json, sim
BASE = {"aggr":1.0,"map":"big","exhaust_dev":True,"smart_sell":True, "diet_every":3, "one_amb_per_cycle":True, "vp_target":25, "imperial":True}
V = {
 'D_5_2': {},
 'D_5_3': dict(amb_second=3),
 'D_4_3_target22': dict(amb_first=4, amb_second=3, vp_target=22),
 'D_5_3_target30': dict(amb_second=3, vp_target=30),
}
out = {}
for k, v in V.items():
    p = dict(BASE); p.update(v)
    out[k] = sim.summarize(500, p, seed0=20000)
    d = out[k]
    print('==', k, {x: d[x] for x in ['turns_mean','turns_p90','winner_vp','margin','close_games','final_flip','midgame_leader_wins','civ_winrate']})
json.dump(out, open('snowball.json', 'w'), indent=1)
