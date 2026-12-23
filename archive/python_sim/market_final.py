import json, sim
FINAL = json.load(open('final.json'))['params']
out = {}
for name, extra in [('v0.2 baseline', {}), ('v0.3 markets + contracts', {'market': True})]:
    p = dict(FINAL); p.update(extra)
    d = sim.summarize(2000, p, seed0=110000); out[name] = dict(params=p, results=d)
    print('==', name, {k: d[k] for k in ['turns_mean','turns_p10','turns_p90','close_games','final_flip','midgame_leader_wins','civ_winrate','seat_winrate','pvp_wars','pvp_captures','capitals_lost','contracts','contract_uses','export_gold','surplus_gold','wars_on_partners','price_moves','avg_price','vp_sources','region_share','deck_size','famine_unrest']})
json.dump(out, open('market_final.json', 'w'), indent=1)
