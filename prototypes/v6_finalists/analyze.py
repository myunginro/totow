"""Pair analysis for the cross-system experiments; compressed or plain raw."""
from pathlib import Path
from itertools import combinations
from statistics import mean
from collections import defaultdict
import csv,json,gzip
ROOT=Path(__file__).parent
def read(name):
    p=ROOT/name
    with (open(p,newline='') if p.exists() else gzip.open(str(p)+'.gz','rt',newline='')) as f:return list(csv.DictReader(f))
def write(name,rows):
    with open(ROOT/name,'w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def tv(a,b):
    a=json.loads(a);b=json.loads(b);sa=sum(a.values());sb=sum(b.values())
    if not sa or not sb:return int(bool(sa)!=bool(sb))
    return .5*sum(abs(a.get(k,0)/sa-b.get(k,0)/sb) for k in a.keys()|b.keys())
def jac(a,b):
    a=set(json.loads(a));b=set(json.loads(b))
    return 1-len(a&b)/len(a|b) if a or b else 0.
def dif(a,b):
    return dict(score=abs(float(a['score'])-float(b['score'])),orders=tv(a['orders_json'],b['orders_json']),recipes=tv(a['recipes_json'],b['recipes_json']),assets=tv(a['assets_json'],b['assets_json']),territories=jac(a['ownership'],b['ownership']),knowledge=jac(a['knowledge'],b['knowledge']),readiness=abs(float(a['readiness'])-float(b['readiness'])),oil_short=abs(float(a['short_oil'])-float(b['short_oil'])))
def replay(stage):
    g=defaultdict(dict)
    for x in read(stage+'_actors.csv'):
        g[x['mode'],x['seed'],x['map']].setdefault((x['salt'],x['profile']),{})[x['actor']]=x
    rows=[]
    for (mode,seed,m),states in sorted(g.items()):
        for (s1,p1),(s2,p2) in combinations(sorted(states),2):
            cause='salt' if p1==p2 and s1!=s2 else 'priority' if s1==s2 and p1!=p2 else None
            if not cause:continue
            a,b=states[s1,p1],states[s2,p2];f=dif(a['0'],b['0']);others=[dif(a[i],b[i]) for i in a if i!='0']
            rows.append(dict(mode=mode,seed=seed,map=m,kind=cause,salt1=s1,salt2=s2,profile1=p1,profile2=p2,**f,**{'opponent_'+k:mean(v[k] for v in others) for k in f}))
    write(stage+'_paired.csv',rows)
    grp=defaultdict(list)
    for r in rows:grp[r['mode'],r['kind']].append(r)
    keys=[k for k in rows[0] if k not in ('mode','seed','map','kind','salt1','salt2','profile1','profile2')]
    write(stage+'_divergence.csv',[dict(mode=m,kind=k,n=len(v),**{q:mean(r[q] for r in v) for q in keys}) for (m,k),v in sorted(grp.items())])
def mixed():
    g=defaultdict(list)
    for x in read('mixed_actors.csv'):g[tuple(sorted((x['mode'],x['opp']))),x['seed'],x['map'],x['flip']].append(x)
    h=defaultdict(list)
    for (pair,seed,m,f),v in g.items():
        h[pair,seed,m].append(mean(float(x['score']) for x in v if x['mode']==pair[0])-mean(float(x['score']) for x in v if x['mode']==pair[1]))
    write('mixed_paired.csv',[dict(a=k[0][0],b=k[0][1],seed=k[1],map=k[2],margin=mean(v),flips=len(v)) for k,v in sorted(h.items())])
def shocks(stage):
    g={(x['seed'],x['map'],x['mode'],x['shock']):x for x in read(stage+'_actors.csv') if x['actor']=='0'}
    keys=('score','pre','mid_power','mid_ready','mid_oil','mid_import','will','installs')
    rows=[]
    for (seed,m,mode,z),r in sorted(g.items()):
        if z=='none':continue
        a=g[seed,m,mode,'none']
        assert abs(float(r['pre'])-float(a['pre']))<1e-8
        rows.append(dict(seed=seed,map=m,mode=mode,shock=z,**{k:float(r[k])-float(a[k]) for k in keys}))
    write(stage+'_paired.csv',rows)
if __name__=='__main__':
    replay('replay');mixed();shocks('stress');shocks('binding_shock')
    if (ROOT/'focal_replay_actors.csv').exists() or (ROOT/'focal_replay_actors.csv.gz').exists():replay('focal_replay')
