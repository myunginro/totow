import json, sim
FINAL = {"aggr":1.0,"map":"big","exhaust_dev":True,"smart_sell":True, "diet_every":3, "one_amb_per_cycle":True,
         "vp_target":25, "imperial":True, "target_leader":True, "coalition":True}
out={}
for gar in (0, 3):
    p = dict(FINAL); p['capital_garrison'] = gar
    d = sim.summarize(1000, p, seed0=50000); out[gar]=d
    print(gar, {x: d[x] for x in ['turns_mean','turns_p10','turns_p90','winner_vp','margin','close_games','final_flip','midgame_leader_wins','pvp_wars','pvp_captures','capitals_lost','civ_winrate','seat_winrate','region_share','regions_end_mean','famine_unrest','vp_sources','battle_buckets']})
json.dump(out, open('final.json','w'), indent=1)
