import json, sim
FINAL = {"aggr":1.0,"map":"big","exhaust_dev":True,"smart_sell":True, "diet_every":3, "one_amb_per_cycle":True,
         "vp_target":25, "imperial":True, "target_leader":True, "coalition":True, "capital_garrison":3, "vorland_bonus":1}
d = sim.summarize(2000, FINAL, seed0=70000)
json.dump(dict(params=FINAL, results=d), open('final.json','w'), indent=1)
print(json.dumps(d, indent=1))
