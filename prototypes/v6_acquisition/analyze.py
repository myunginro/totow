"""Derive comparisons from raw (or gzip-archived) actor-level records."""
import csv,gzip
from pathlib import Path
from collections import defaultdict
from statistics import mean
ROOT=Path(__file__).parent
def read(name):
    path=ROOT/name
    f=open(path,newline='') if path.exists() else gzip.open(str(path)+'.gz','rt',newline='')
    with f:return list(csv.DictReader(f))
def write(name,rows):
    with open(ROOT/name,'w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def mixed(stage):
    g=defaultdict(list)
    for r in read(stage+'_actors.csv'):
        g[tuple(sorted((r['mode'],r['opponent']))),r['seed'],r['map'],r['flip']].append(r)
    p=defaultdict(list)
    for (pair,seed,m,flip),v in sorted(g.items()):
        delta=mean(float(r['score']) for r in v if r['mode']==pair[0])-mean(float(r['score']) for r in v if r['mode']==pair[1])
        p[pair,seed,m].append(delta)
    rows=[dict(a=k[0][0],b=k[0][1],seed=k[1],map=k[2],margin=mean(v),flips=len(v)) for k,v in p.items()]
    write(stage+'_paired.csv',rows)
def shock():
    g={(r['seed'],r['map'],r['mode'],r['shock']):r for r in read('stress_actors.csv') if r['actor']=='0'}
    rows=[]
    keys=['pre_score','score','mid_power','mid_readiness','installs','rd']
    for (seed,m,mode,z),r in sorted(g.items()):
        if z=='none':continue
        x=g[seed,m,mode,'none']
        if z!='poor':assert abs(float(x['pre_score'])-float(r['pre_score']))<1e-8
        rows.append(dict(seed=seed,map=m,mode=mode,shock=z,**{k:float(r[k])-float(x[k]) for k in keys}))
    write('stress_paired.csv',rows)
def bias():
    core=read('core_actors.csv')+[r for r in read('ablation_actors.csv') if r['bias']=='0.6']
    g={(r['seed'],r['map'],r['mode'],r['actor']):r for r in core}
    rows=[]
    for r in read('matched_bias_actors.csv'):
        x=g[r['seed'],r['map'],r['mode'],r['actor']]
        rows.append(dict(seed=r['seed'],map=r['map'],mode=r['mode'],actor=r['actor'],**{k:float(r[k])-float(x[k]) for k in ('score','installs','readiness','rd','idle')}))
    write('bias_paired.csv',rows)
def sea():
    g={(r['seed'],r['mode'],r['cut']):r for r in read('sea_focused.csv')}
    rows=[]
    for (seed,mode,cut),a in sorted(g.items()):
        if cut!='0':continue
        b=g[seed,mode,'1'];assert a['pre']==b['pre']
        rows.append(dict(seed=seed,mode=mode,**{k:float(b[k])-float(a[k]) for k in ('score','mid_import','mid_power','mid_readiness','late_power','installs','rd')}))
    write('sea_paired.csv',rows)
if __name__=='__main__':
    mixed('mixed');mixed('mixed_open');shock();bias();sea()
