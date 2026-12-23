import json,glob,collections,sys
rows=[]
for f in glob.glob(sys.argv[1]+'/cov_*_*.json'):
    seats=int(f.split('_')[-2]); r=json.load(open(f))
    for i in range(0,len(r),seats): rows.append(r[i:i+seats])
import os; T=os.environ.get('TR','Dominion,Progress,Wealth,Prestige,Accord,Discovery').split(',')
lead_counts=collections.Counter(); winner_leads=[]; distinct=[]
for g in rows:
    leaders=collections.Counter(); lead_of={}
    for t in T:
        m=max(p[t] for p in g)
        ls=[i for i,p in enumerate(g) if p[t]==m]
        for i in ls: leaders[i]+=1
        lead_of[t]=ls[0] if len(ls)==1 else None
    lead_counts[max(leaders.values())]+=1
    w=[i for i,p in enumerate(g) if p['win']][0]; winner_leads.append(leaders[w])
    distinct.append(len({v for v in lead_of.values() if v is not None}))
n=len(rows)
print(sys.argv[1],'games',n,'one player leads 3+ tracks:',round(sum(v for k,v in lead_counts.items() if k>=3)/n,2),' winner leads',round(sum(winner_leads)/n,2),' distinct sole leaders',round(sum(distinct)/n,2))
