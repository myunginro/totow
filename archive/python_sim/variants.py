import json, sim
BASE = {"aggr":1.0,"map":"big","exhaust_dev":True,"smart_sell":True}
V = {
 'A_player_triggered': dict(amb_trigger=4, vp_target=25),
 'B_diet3_final_all': dict(diet_every=3, one_amb_per_cycle=True, vp_target=25),
 'C_diet3_no_final': dict(diet_every=3, one_amb_per_cycle=True, vp_target=30, final_all=False, extra_turns=0),
 'D_diet3_emperor': dict(diet_every=3, one_amb_per_cycle=True, vp_target=25, imperial=True),
 'E_diet3_emperor_no_final': dict(diet_every=3, one_amb_per_cycle=True, vp_target=30, imperial=True, final_all=False, extra_turns=0),
}
out = {}
for k, v in V.items():
    p = dict(BASE); p.update(v)
    out[k] = sim.summarize(500, p, seed0=10000)
json.dump(out, open('variants.json', 'w'), indent=1)
keys = ['turns_mean','turns_p10','turns_p90','winner_vp','margin','close_games','final_flip','midgame_leader_wins','civ_winrate','pvp_wars','vp_sources']
for k, d in out.items():
    print('==', k); print({x: d[x] for x in keys})
