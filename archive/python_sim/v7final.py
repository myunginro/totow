import json, sys, sim7
part = int(sys.argv[1])
params = {"settle_cost": [3, 1], "trade_focus_mult": 2.5, "gold_cap": 25, "vp_target": 50, "agreements": False, "mil_share": {"war": 0.6, "trade": 0.3, "build": 0.3, "explore": 0.3}, "war_need_cut": 0.15, "dispute_aggr": {"war": 1.1, "trade": 1.3, "build": 1.3, "explore": 1.3}, "full_war_chance": 0.25}
d = sim7.summarize(200, params, seed0=60000 + part * 1000)
json.dump(dict(params=params, results=d), open(f'v7final_{part}.json', 'w'), indent=1)
print('done')
