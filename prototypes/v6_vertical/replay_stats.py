"""Paired independent offer-RNG comparison, same seeds and roles."""
import csv,gzip,json,statistics,collections,itertools
from pathlib import Path
root=Path(__file__).parent
rows=list(csv.DictReader(gzip.open(root/'replay_raw.csv.gz','rt')))
out=[]
for mode in sorted({r['mode'] for r in rows}):
    groups=collections.defaultdict(list)
    for r in rows:
        if r['mode']==mode:groups[r['map'],r['seed']].append(r)
    vals=[]
    for group in groups.values():
        for a,b in itertools.combinations(group,2):
            x,y=map(lambda r:json.loads(r['actor0mix']),[a,b]);sx=sum(x.values());sy=sum(y.values())
            mix=.5*sum(abs(x.get(k,0)/sx-y.get(k,0)/sy) for k in x.keys()|y.keys()) if sx*sy else 0
            x,y=map(lambda r:set(json.loads(r['actor0known'])),[a,b]);know=len(x^y)/max(1,len(x|y))
            x,y=map(lambda r:json.loads(r['actor0assets']),[a,b]);asset=sum(abs(x.get(k,0)-y.get(k,0)) for k in x.keys()|y.keys())
            vals.append([abs(float(a['actor0'])-float(b['actor0'])),mix,know,asset])
    out.append([mode,len(vals)]+[round(statistics.mean(v),6) for v in zip(*vals)])
with open(root/'replay_pairs.csv','w',newline='') as f:
    w=csv.writer(f);w.writerow(['mode','pairs','abs_score_delta','recipe_tv','knowledge_jaccard_distance','installation_count_l1']);w.writerows(out)
