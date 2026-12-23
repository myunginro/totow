import json, sim3
base = json.load(open('final3.json'))['params']
base.update(dict(envy=2, amb_second=3, amb_third=1, overseas_fix=True, deck_target=30))
d = sim3.summarize3(1000, base, seed0=700000)
json.dump(dict(params=base, results=d), open('final5.json', 'w'), indent=1)
print('done')
