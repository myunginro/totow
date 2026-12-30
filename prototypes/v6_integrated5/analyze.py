"""Matched descriptive results; no selection on terminal performance."""
from collections import defaultdict,Counter
from statistics import mean
import json
from pathlib import Path
rows=[json.loads(l) for l in (Path(__file__).parent/'adaptive.jsonl').read_text().splitlines()]
groups=defaultdict(dict)
for x in rows:groups[tuple(x['job'][:3])][x['job'][3]]=x
policies=('develop','bargain','capture','pressure','adaptive','expected')
def margin(x,r):return next(q['margin'] for q in x['target_rows'] if q['r']==r)
print('campaigns',len(rows),'opportunity groups',sum(bool(g['baseline']['target']) for g in groups.values()),'of',len(groups))
for m in 'ABC':
    gs=[g for k,g in groups.items() if k[2]==m and g['baseline']['target']]
    print(m,'n',len(gs))
    for p in policies:
        ds=[margin(g[p],min(g[p]['length'],g['baseline']['length']))-margin(g['baseline'],min(g[p]['length'],g['baseline']['length'])) for g in gs]
        term=[g[p]['target_rows'][-1]['margin']-g['baseline']['target_rows'][-1]['margin'] for g in gs]
        print(p,'common',round(mean(ds),3),'terminal',round(mean(term),3),'better/tie/worse',sum(d>1e-6 for d in ds),sum(abs(d)<=1e-6 for d in ds),sum(d< -1e-6 for d in ds),'focus wins',sum(g[p]['winner']==g[p]['target']['i'] for g in gs),'baseline wins',sum(g['baseline']['winner']==g['baseline']['target']['i'] for g in gs))
    for p in ('adaptive','expected'):
        fs=[f for g in gs for f in g[p]['forecast']]
        print(p,'choices',dict(Counter(f['picked'] for f in fs)),'available',dict(Counter(q['name'] for f in fs for q in f['plans'])),'switches',sum(sum(a['picked']!=b['picked'] for a,b in zip(g[p]['forecast'],g[p]['forecast'][1:])) for g in gs))
for k,g in groups.items():
    if not g['baseline']['target']:continue
    b=g['baseline'];a=g['adaptive'];e=g['expected']
    print(k,b['target']['p'],'focus',b['target']['i'],'base margin',round(b['target_rows'][-1]['margin'],2),'adaptive delta',round(a['target_rows'][-1]['margin']-b['target_rows'][-1]['margin'],2),'expected delta',round(e['target_rows'][-1]['margin']-b['target_rows'][-1]['margin'],2),'adaptive plan',','.join(f['picked'] for f in a['forecast']))
