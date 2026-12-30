"""Paired descriptive common-horizon comparison (not policy optimality)."""
import json
from pathlib import Path
from statistics import mean
from collections import Counter,defaultdict
def read(p):return [json.loads(l) for l in Path(p).read_text().splitlines()]
rows=read('validated.jsonl')
if Path('followup.jsonl').exists():rows+=read('followup.jsonl')
d={tuple(x['job']):x for x in rows}
def calc(x,n):
    hs=x['history'][:n];st=x['state'][:n];flows=[f for f in x['flows'] if f[0]<=n];vol=sum(f[4] for f in flows)
    buyers=defaultdict(Counter)
    for r,src,dst,p,q,ask,fee,dist in flows:buyers[dst[0]][src[0]]+=q
    return dict(power=mean(sum(h['powers'])/len(h['powers']) for h in hs),food=mean(h['food'] for h in hs),trade=mean(h['trade'] for h in hs),spot=vol/n,
        price=sum(f[4]*f[5] for f in flows)/max(vol,1e-9),freight=sum(f[4]*f[6] for f in flows)/max(vol,1e-9),distance=sum(f[4]*f[7] for f in flows)/max(vol,1e-9),
        concentration=mean(max(c.values())/sum(c.values()) for c in buyers.values()) if buyers else 0.,
        stock=mean(sum(s['stock'])/len(s['stock']) for s in st),short=mean(sum(sum(a.values()) for a in s['short'])/len(s['short']) for s in st),
        draw=mean(sum(s['stockdraw'])/len(s['stockdraw']) for s in st),congestion=mean(s['congestion'] for s in st),groups=mean(s['groups'] for s in st),waste=mean(sum(s['waste'].values()) for s in st),will=mean(mean(h['will']) for h in hs))
keys=['power','food','trade','spot','price','freight','distance','concentration','stock','short','draw','congestion','groups','waste','will']
for stress in ('none','cut'):
 for model in 'AB':
  print('\n',stress,model)
  for v in ('base','near','price','nodes','reserve','blend','stockfirst','stockmarket','plan'):
    vs=[x for x in rows if x['job'][2:]==[model,v,stress] and tuple(x['job'][:3])+('base',stress) in d]
    if not vs:continue
    pairs=[(a,d[tuple(a['job'][:3])+('base',stress)]) for a in vs]
    delta=[]
    for a,b in pairs:
        n=min(a['length'],b['length']);u,w=calc(a,n),calc(b,n)
        delta.append({k:u[k]-w[k] for k in keys})
    print(v,len(vs),'winner changed',sum(a['winner']!=b['winner'] for a,b in pairs),'clock changed',sum(a['length']!=b['length'] for a,b in pairs),'mean deltas',','.join(f'{k}={mean(z[k] for z in delta):+.3f}' for k in keys),'full captures',sum(a['stats'].get('captures',0) for a,b in pairs),'specials',sum(len(a['specials']) for a,b in pairs),'stock sold',round(sum(a.get('stock_sold',0) for a,b in pairs),2))
print('\nStock market vs stock-first control')
for v in ('stockmarket',):
 for stress in ('none','cut'):
  for model in 'AB':
    pairs=[(a,d[tuple(a['job'][:3])+('stockfirst',stress)]) for a in rows if a['job'][2:]==[model,v,stress] and tuple(a['job'][:3])+('stockfirst',stress) in d]
    if not pairs:continue
    ds=[]
    for a,b in pairs:
        n=min(a['length'],b['length']);u,w=calc(a,n),calc(b,n);ds.append({k:u[k]-w[k] for k in keys})
    print(stress,model,len(pairs),'sold',round(sum(a['stock_sold'] for a,b in pairs),2),'winner changed',sum(a['winner']!=b['winner'] for a,b in pairs),','.join(f'{k}={mean(z[k] for z in ds):+.3f}' for k in keys))
print('\nRoute cut (R17-19): actor0 powered output and total actual imports relative no cut variant')
for v in ('base','near','price','nodes','reserve','blend','stockfirst','stockmarket','plan'):
    q=[(a,d[tuple(a['job'][:-1])+('none',)]) for a in rows if a['job'][-2:]==[v,'cut'] and tuple(a['job'][:-1])+('none',) in d]
    if q:
        dif=[(mean(x['history'][r-1]['powers'][0]-y['history'][r-1]['powers'][0] for r in range(17,20)),mean(x['history'][r-1]['imports'][0]-y['history'][r-1]['imports'][0] for r in range(17,20))) for x,y in q]
        print(v,len(q),round(mean(a for a,b in dif),3),round(mean(b for a,b in dif),3))
print('\nTotal completed',len(rows),'max audited residual',max(max(x['roster_error'],x['cap_error'],x['stock_error']) for x in rows))
