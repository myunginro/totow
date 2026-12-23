import json, sim3
base = json.load(open('final.json'))['params']
base.update(dict(market=True, gen_vp_target=50, emperor_vp=2, eisen_buff=True, salt_import_w=1, vorland_bonus=0))
d = sim3.summarize3(1000, base, seed0=500000)
json.dump(dict(params=base, results=d), open('final3.json', 'w'), indent=1)
print(json.dumps(d, indent=1))
