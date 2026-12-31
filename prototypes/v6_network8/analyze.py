"""Paired common-horizon descriptive statistics with no selected winners."""
from pathlib import Path
from collections import Counter,defaultdict
from statistics import mean
import json
root=Path(__file__).parent
def read(n):return {tuple(x['job']):x for x in map(json.loads,(root/(n+'.jsonl')).read_text().splitlines())}
D=read('main');S=read('stress');P=read('policy')
def metric(x,n):
    h=x['history'][:n];s=x['state'][:n]
    return dict(power=mean(mean(z['powers']) for z in h),ready=mean(mean(z['ready']) for z in s),
       food=mean(z['food'] for z in h),trade=mean(z['trade'] for z in h),
       stock=mean(mean(z['stock']) for z in s),oil=mean(mean(q['oil'] for q in z['stock_by_good']) for z in s),
       cash=mean(mean(z['gold']) for z in h),short=mean(mean(sum(q.values()) for q in z['short']) for z in s))
def compare(pairs):
    if not pairs:return {}
    ds=[]
    for a,b in pairs:
        n=min(a['length'],b['length']);u,v=metric(a,n),metric(b,n);ds.append({k:u[k]-v[k] for k in u})
    return dict(n=len(ds),flips=sum(a['winner']!=b['winner'] for a,b in pairs),**{k:round(mean(d[k] for d in ds),4) for k in ds[0]})
def totals(xs):
    xs=list(xs)
    return dict(campaigns=len(xs),terms=sum(len(x['terms']) for x in xs),
      reserve_qty=round(sum(z['actual'] for x in xs for z in x['reserve']),3),
      reserve_due=round(sum(z['nominal'] for x in xs for z in x['reserve']),3),
      plans=sum(x['stats'].get('reserve_plans',0) for x in xs),
      cap=sum(x['stats'].get('captures',0) for x in xs),compact=sum(x['stats'].get('compacts',0) for x in xs),
      special=sum(len(x['specials']) for x in xs),link=sum(len(x['links']) for x in xs),
      restriction=sum(len(x['restrictions']) for x in xs))
def shock_pair(x,b):
    i=x['cut_target']
    if i is None:return None
    assert x['history'][:16]==b['history'][:16]
    n=min(x['length'],b['length'])
    return dict(target=i,exposure=x['cut_exposure'],power=mean(x['history'][r-1]['powers'][i]-b['history'][r-1]['powers'][i] for r in range(17,20)),
          ready=mean(x['state'][r-1]['ready'][i]-b['state'][r-1]['ready'][i] for r in range(17,20)),
          oil=mean(x['state'][r-1]['stock_by_good'][i]['oil']-b['state'][r-1]['stock_by_good'][i]['oil'] for r in range(17,20)),
          margin=(x['history'][n-1]['scores'][i]-max(q for j,q in enumerate(x['history'][n-1]['scores']) if j!=i))-(b['history'][n-1]['scores'][i]-max(q for j,q in enumerate(b['history'][n-1]['scores']) if j!=i)))
def shockstats(rows,base):
    l=[y for j,x in rows for y in [shock_pair(x,base[j[:5]+('none',)+j[6:]])] if y is not None]
    return dict(n=len(l),**{k:round(mean(z[k] for z in l),4) for k in ('exposure','power','ready','oil','margin')}) if l else {'n':0}
print('campaigns',len(D),len(S),len(P),'max audit',max(max(x['cap_error'],x['stock_error'],x['roster_error']) for b in (D,S,P) for x in b.values()))
for v in 'LMN':
    for m in 'AB':
        a=[x for j,x in D.items() if j[2:5]==(m,v,'control')]
        print('architecture',m,v,compare([(x,D[tuple(x['job'][:3])+('R','control','none','A')]) for x in a]))
    for p in ('control','depot','stock','both'):
        q=[(x,D[j[:4]+('control',)+j[5:]]) for j,x in D.items() if j[3:5]==(v,p)]
        print('prepared',v,p,compare(q),totals(x for x,b in q))
        print('shock',v,p,shockstats([(j,x) for j,x in S.items() if j[3:5]==(v,p)],D))
    pairs=[(x,D[j]) for j,x in P.items() if j[3]==v and j[5]=='none']
    print('policy',v,compare(pairs),totals(x for x,b in pairs),'reference',totals(b for x,b in pairs))
    print('policy shock',v,shockstats([(j,x) for j,x in P.items() if j[3]==v and j[5]=='targetcut'],P))
    print('matching targets',v,[(j[0],j[2],j[4],x['cut_target'],S[j[:4]+('control',)+j[5:]]['cut_target']) for j,x in S.items() if j[3]==v])
# Local oil-starved formations where another domestic store has oil:
# indicative not causal, stored elsewhere includes inaccessible surplus.
for v in 'RLMN':
    xs=[x for j,x in D.items() if j[3:5]==(v,'control')]
    tot=bad=other=0
    for x in xs:
        for z in x['state']:
            for g in z['fuel_groups']:
                tot+=1
                if g['ready']<.99:
                    bad+=1;i=g['key'][0]
                    elsewhere=sum(t['stock']['oil'] for t in z['by_site'] if t['owner']==i and t['group']!=g['key'])
                    other+=elsewhere>.1
    print('fuel groups',v,tot,bad,other)
# Catalogue availability and decisions, normal matched control across 6 candidates.
for v in 'LMN':
    xs=[x for j,x in D.items() if j[3:5]==(v,'control')]
    print('cards',v,'shown',dict(sorted(Counter(k for x in xs for w in x['windows'] for k in w['offer']).items())),
      'special',dict(sorted(Counter(d['k'] for x in xs for d in x['specials']).items())),
      'direct research',dict(sorted(Counter(d['k'] for x in xs for d in x['decisions'] if d['rd'] and not d['special']).items())),
      'ordinary actions',dict(Counter(d['kind'] for x in xs for d in x['decisions'] if d['k']<0 and not d['rd'])))
print('reserve cases: total at least one actual leg per campaign and zero paid')
for b in (D,S,P):
    pp=[x for x in b.values() if x['job'][4] in ('depot','both')]
    print(len(pp),sum(bool(x['terms']) for x in pp),sum(bool(x['legs']) for x in pp),totals(pp))
for name in ('core','public'):
    C=read(name)
    for v in 'LMN':
        pairs=[(x,D[j]) for j,x in C.items() if j[3]==v]
        print('catalogue',name,v,compare(pairs),totals(a for a,b in pairs),'prior',totals(b for a,b in pairs),
          'facilities',dict(Counter(d['item'] for x,b in pairs for d in x['decisions'] if d['kind']=='facility')))
    print('catalogue aggregate',name,totals(C.values()),'offers',sum(len(w['offer']) for x in C.values() for w in x['windows']),
       'usage',sum(len(x['specials']) for x in C.values()))
base=[D[j] for j in read('core')]
print('catalogue matched prior',totals(base),'offers',sum(len(w['offer']) for x in base for w in x['windows']))
print('Shock attenuation difference versus control, same target only')
for v in 'LMN':
    for p in ('depot','stock','both'):
        ds=[]
        for j,a in S.items():
            if j[3:5]!=(v,p):continue
            k=j[:4]+('control',)+j[5:];b=S[k]
            if a['cut_target'] is None or a['cut_target']!=b['cut_target']:continue
            aa=shock_pair(a,D[j[:5]+('none',)+j[6:]])
            bb=shock_pair(b,D[k[:5]+('none',)+k[6:]])
            ds.append(aa['power']-bb['power'])
        print(v,p,len(ds),round(mean(ds),4) if ds else None)
