import json, sim, sys
FINAL = json.load(open('final.json'))['params']
n = int(sys.argv[1]) if len(sys.argv) > 1 else 500
out = {}
for name, extra in [('v0.2 baseline', {}), ('markets + contracts', {'market': True})] + ([(a, json.loads(b))] if len(sys.argv) > 3 else []) if False else [('v0.2 baseline', {}), ('markets + contracts', {'market': True})]:
    p = dict(FINAL); p.update(extra)
    d = sim.summarize(n, p, seed0=90000); out[name] = d
    print('==', name, {k: d[k] for k in ['turns_mean','turns_p90','close_games','midgame_leader_wins','civ_winrate','pvp_wars','pvp_captures','contracts','contract_uses','export_gold','surplus_gold','wars_on_partners','bread_riots','price_moves','avg_price','vp_sources','region_share','famine_unrest']})
json.dump(out, open('market.json', 'w'), indent=1)
