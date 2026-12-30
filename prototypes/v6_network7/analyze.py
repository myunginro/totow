"""Paired, common-horizon descriptive analysis; no winning-case filtering."""
import json
from statistics import mean
from collections import defaultdict,Counter
from pathlib import Path
rows=[json.loads(l) for p in ('bundles.jsonl','selective.jsonl','stress.jsonl') if Path(p).exists() for l in Path(p).read_text().splitlines()]
D={tuple(x['job']):x for x in rows}
def metric(x,n):
 h=x['history'][:n];s=x['state'][:n];f=[z for z in x['flows'] if z[0]<=n];v=sum(z[4] for z in f)
 partners=defaultdict(Counter)
 for _,src,dst,p,q,*rest in f:partners[dst[0]][src[0]]+=q
 return dict(power=mean(mean(z['powers']) for z in h),food=mean(z['food'] for z in h),trade=mean(z['trade'] for z in h),spot=v/n,
    ready=mean(mean(z['ready']) for z in s),will=mean(mean(z['will']) for z in h),stocks=mean(mean(z['stock']) for z in s),
    groups=mean(z['groups'] for z in s),short=mean(mean(sum(q.values()) for q in z['short']) for z in s),
    waste=mean(sum(z['waste'].values()) for z in s),hops=sum(z[4]*z[7] for z in f)/max(v,1e-9),
    concentration=mean(max(q.values())/sum(q.values()) for q in partners.values()) if partners else 0.,
    mean_margin=mean(max(z['scores'])-mean(z['scores']) for z in h),link_orders=sum(z[0]<n for z in x['links']))
keys=list(metric(rows[0],rows[0]['length']))
def compare(pairs):
 if not pairs:return
 ds=[]
 for a,b in pairs:
    n=min(a['length'],b['length']);u,v=metric(a,n),metric(b,n);ds.append({k:u[k]-v[k] for k in keys})
 return dict(n=len(pairs),flip=sum(a['winner']!=b['winner'] for a,b in pairs),clock=sum(a['length']!=b['length'] for a,b in pairs),
    captures=sum(a['stats'].get('captures',0) for a,b in pairs),compacts=sum(len(a['compacts']) for a,b in pairs),specials=sum(len(a['specials']) for a,b in pairs),
    restrict=sum(len(a['restrictions']) for a,b in pairs),**{k:round(mean(d[k] for d in ds),4) for k in keys})
print('Total',len(rows),'max audit',max(max(x['cap_error'],x['stock_error'],x['roster_error']) for x in rows))
for m in 'AB':
 for p in ('fixed','adaptive'):
    print('\nNORMAL',m,p)
    for v in 'RLHSMN':
        pairs=[(x,D[tuple(x['job'][:3])+('R',p,'none','A')]) for x in rows if x['job'][2:]==[m,v,p,'none','A'] and tuple(x['job'][:3])+('R',p,'none','A') in D]
        print(v,compare(pairs))
 print('\nADAPTIVE v FIXED',m)
 for v in 'RLHSMN':
    pairs=[(x,D[tuple(x['job'][:4])+('fixed','none','A')]) for x in rows if x['job'][2:]==[m,v,'adaptive','none','A'] and tuple(x['job'][:4])+('fixed','none','A') in D]
    print(v,compare(pairs))
print('\nISOLATED PAIRS normal adaptive')
for v,b in [('L','R'),('H','L'),('M','L'),('S','H'),('N','M'),('M','H')]:
 for m in 'AB':
    q=[(x,D[tuple(x['job'][:3])+(b,'adaptive','none','A')]) for x in rows if x['job'][2:]==[m,v,'adaptive','none','A'] and tuple(x['job'][:3])+(b,'adaptive','none','A') in D]
    print(v,b,m,compare(q))
print('\nCUT actor0 mean R17-19 power/import changes relative own no cut; pairs A/B pooled')
for v in 'RLHSMN':
 q=[(x,D[tuple(x['job'][:5])+('none','A')]) for x in rows if x['job'][3:]==[v,'adaptive','cut','A'] and tuple(x['job'][:5])+('none','A') in D]
 if q:
    print(v,len(q),round(mean(mean(a['history'][r-1]['powers'][0]-b['history'][r-1]['powers'][0] for r in range(17,20)) for a,b in q),4),round(mean(mean(a['history'][r-1]['imports'][0]-b['history'][r-1]['imports'][0] for r in range(17,20)) for a,b in q),4),sum(a['winner']!=b['winner'] for a,b in q))
print('\nG control adaptive same bundle A/B pooled')
for v in 'RLHSMN':
 q=[(x,D[tuple(x['job'][:6])+('A',)]) for x in rows if x['job'][3:]==[v,'adaptive','none','G'] and tuple(x['job'][:6])+('A',) in D]
 print(v,compare(q))
print('\nForecasts in normal adaptive hybrid (paid link same site/current checkpoint as proxy)')
for v in 'RLHSMN':
 q=[x for x in rows if x['job'][3:]==[v,'adaptive','none','A']]
 if q:
    print(v,'quotes',sum(len(x['quotes']) for x in q),'positive',sum(z['bonus']>0 for x in q for z in x['quotes']),'changed physical output or trade cash',sum(any(abs(k)>1e-6 for k in z['dp']+z['dg']) for x in q for z in x['quotes']),'same-site paid',sum(any(tuple(o[:3])==(z['r'],z['i'],z['site']) for o in x['links']) for x in q for z in x['quotes']),'orders',sum(len(x['links']) for x in q))
print('\nRestrict episodes and actual previous 3 vs next 3 affected spot quantity, not a causal counterfactual')
for v in 'SN':
 q=[x for x in rows if x['job'][3:]==[v,'adaptive','none','A']]
 for x in q:
    for z in x['restrictions']:
        i,j,p,r=(z[k] for k in ('i','j','p','r'))
        prev=sum(f[4] for f in x['flows'] if r-2<=f[0]<=r and (f[1][0],f[2][0],f[3])==(i,j,p))
        aft=sum(f[4] for f in x['flows'] if r<f[0]<=r+3 and (f[1][0],f[2][0],f[3])==(i,j,p))
        firm=sum(f['actual'] for f in x['contracts'] if r<f['r']<=r+3 and (f['seller'],f['buyer'],f['good'])==(i,j,p))
        print(x['job'][:4],z['r'],i,x['roles'][i],j,x['roles'][j],p,round(prev,3),round(aft,3),round(firm,3))
print('\nRole-linked common-end standing delta vs same R, normal adaptive hybrid (not independent)')
for v in 'LHSMN':
 scores=defaultdict(list)
 for x in rows:
    k=tuple(x['job'][:3])+('R','adaptive','none','A')
    if x['job'][3:]!=[v,'adaptive','none','A'] or k not in D:continue
    b=D[k];n=min(x['length'],b['length']);s=x['history'][n-1]['scores'];t=b['history'][n-1]['scores']
    for i,role in enumerate(x['roles']):scores[role].append((s[i]-mean(s))-(t[i]-mean(t)))
 print(v, {k:(len(a),round(mean(a),3)) for k,a in scores.items()})

print('\nEXPOSURE-TARGETED CUT, matched own no cut (actor selected using R14-16 exposure only)')
for v in 'RLHSMN':
 q=[(x,D[tuple(x['job'][:5])+('none','A')]) for x in rows if x['job'][3:]==[v,'adaptive','targetcut','A']]
 live=[(x,b) for x,b in q if x['cut_target'] is not None]
 if live:
    dif=[]
    for x,b in live:
        i=x['cut_target'];r=range(17,20);n=min(x['length'],b['length']);a=x['history'][n-1]['scores'];z=b['history'][n-1]['scores']
        dif.append((x['cut_exposure'],mean(x['history'][j-1]['powers'][i]-b['history'][j-1]['powers'][i] for j in r),mean(x['history'][j-1]['imports'][i]-b['history'][j-1]['imports'][i] for j in r),(a[i]-max(t for k,t in enumerate(a) if k!=i))-(z[i]-max(t for k,t in enumerate(z) if k!=i))))
    print(v,len(live),'of',len(q),'prior exposure, power, imports, margin deltas',*[round(mean(d[i] for d in dif),4) for i in range(4)],'flip',sum(x['winner']!=b['winner'] for x,b in live))
print('\nFIRST PAID RESTRICTION vs matched no-option sibling (matched opening, ensuing policy trajectories)')
for x in rows:
    if x['job'][3:] not in (['N','adaptive','none','A'],['S','adaptive','none','A']) or not x['restrictions']:continue
    v='M' if x['job'][3]=='N' else 'H';b=D[tuple(x['job'][:3])+(v,'adaptive','none','A')]
    z=x['restrictions'][0];r=z['r'];i=z['i'];j=z['j'];p=z['p'];n=min(x['length'],b['length'])
    def diff(k):
        q=range(r,min(r+3,n))
        return [round(mean(x['history'][t][k][u]-b['history'][t][k][u] for t in q),3) for u in (i,j)] if q else []
    a=x['history'][n-1]['scores'];c=b['history'][n-1]['scores']
    print(x['job'][:4],r,i,j,p,'prefix',x['history'][:r]==b['history'][:r],'power',diff('powers'),'imports',diff('imports'),'gold',diff('gold'),'seller margin delta',round((a[i]-max(y for k,y in enumerate(a) if k!=i))-(c[i]-max(y for k,y in enumerate(c) if k!=i)),2),'winner',b['winner'],'->',x['winner'])
