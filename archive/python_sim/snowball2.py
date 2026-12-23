import json, sim
BASE = {"aggr":1.0,"map":"big","exhaust_dev":True,"smart_sell":True, "diet_every":3, "one_amb_per_cycle":True, "vp_target":25, "imperial":True}
V = {
 'D_baseline': {},
 'D_bots_target_leader': dict(target_leader=True),
 'D_target_leader_plus_coalition_rule': dict(target_leader=True, coalition=True),
}
out = {}
for k, v in V.items():
    p = dict(BASE); p.update(v)
    out[k] = sim.summarize(500, p, seed0=30000)
    d = out[k]
    print('==', k, {x: d[x] for x in ['turns_mean','turns_p90','winner_vp','margin','close_games','final_flip','midgame_leader_wins','pvp_wars','pvp_captures','civ_winrate']})
json.dump(out, open('snowball2.json', 'w'), indent=1)
