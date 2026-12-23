import json, sys, sim7
tag, part, n = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
params = json.load(open('v7final_0.json'))['params']
params.update(json.loads(sys.argv[4]) if len(sys.argv) > 4 else {})
d = sim7.summarize(n, params, seed0=80000 + part * 1000)
json.dump(dict(params=params, results=d), open(f'v12_{tag}_{part}.json', 'w'), indent=1)
print('done')
