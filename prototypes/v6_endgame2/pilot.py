"""Backward-design pilot. Preserve physical action/economic rules; vary only
the public success measure and ending authority. Experimental, not balance.
"""
from pathlib import Path
import sys,json
from itertools import product
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_hybrid'))
from hybrid_lab import *
import reference as R
ROOT=Path(__file__).parent

class EndgameLab(HybridLab):
    def __init__(self,*args,metric='current',**kwargs):
        super().__init__(*args,**kwargs)
        self.metric=metric;self.facts=[];self.score_history=[]
    def evaluate_standing(self,e,r):
        super().evaluate_standing(e,r)
        vals=[]
        for i,d in enumerate(e['by']):
            parts=self.standing_parts[-self.c.actors+i]
            groups=[g for g in e['groups'].values() if g.key[0]==i]
            # Local-origin export proxy: cannot prove exact inventory provenance.
            # Commodity contribution excludes locally used intermediate raw to
            # contrast with co-scoring raw throughput and downstream output.
            exp=sum(min(g.production[p],g.exported[p]) for g in groups for p in GOODS)
            service=self.service_history[i][-1][0] if self.service_history[i] else 0.
            own=len([t for t in self.w.sites if t.owner==i and E.active(t)])
            finished=.35*own+1.55*d['power']+.40*exp+.40*service+.70*parts['whole']+parts['active']+parts['durable']
            vals.append(dict(i=i,current=d['score'],finished=finished,export_proxy=exp,service=service,
                             food=d['food'],power=d['power'],sites=own,whole=parts['whole'],
                             raw=parts['useful'],exports=sum(d['exports'].values()),will=self.will[i],
                             readiness=sum(u.size*self.readiness(u,e,r) for u in self.alive(i)),
                             qualify=self.qualification[i]))
        self.score_history.append(vals)
        for i,d in enumerate(e['by']):
            q=vals[i]
            trailing=[row[i]['current'] for row in self.score_history[-3:]]
            q['sustained']=min(q['current'],mean(trailing))
            q['trailing']=mean(trailing)
            if self.metric!='current':
                d['score']=q[self.metric];self.w.nations[i].scores[-1]=d['score']
        self.facts.append(dict(r=r,actors=vals))
        return e

class Collective(R.FinalCrisis):
    """Structural alternative: two nations sustain at least one qualification;
    one irreversible common window; all eligible nations must qualify independently."""
    def checkpoint(self,s,e,r,decide=None):
        if self.start:return
        candidates=[]
        for i,q in s.qualification.items():
            for k,ok in q.items():
                self.streak[i,k]=self.streak[i,k]+1 if ok else 0
                if self.streak[i,k]>=self.c.crisis_checks:self.ever.add((i,k))
            eligible=tuple(k for k in ROUTES if self.streak[i,k]>=self.c.crisis_checks)
            if eligible:candidates.append((i,eligible,'maturity'))
        if r>=self.c.earliest_crisis and len(candidates)>=2:
            self.start=r;self.end=min(self.c.rounds,r+self.c.crisis_window);self.declarations=candidates
        elif r>=self.c.rounds-self.c.crisis_window:
            self.start=r;self.end=self.c.rounds

BASE_CRISIS=R.FinalCrisis
def winner(x):return max(range(len(x)),key=lambda i:x[i])
def one(j):
    seed,mp,architecture,metric,ending=j
    n=F.SCENARIOS[mp][0]
    modes=['G']*n if architecture=='G' else [('A','B')[(i+seed)%2] for i in range(n)]
    s=build(seed,mp,modes,seed%4,'none',rounds=26,cls=EndgameLab,metric=metric)
    s.c=replace(s.c,end_mode='fixed' if ending=='fixed' else 'crisis')
    R.FinalCrisis=Collective if ending=='collective' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h)
    f=s.facts[-1]['actors'];start=s.facts[(cr.start or 14)-1]['actors']
    sensitivity={m:winner([q[m] for q in f]) for m in ('current','finished','sustained','trailing')}
    return dict(job=j,modes=modes,roles=list(s.c.roles),types=list(s.types),victor=winner(z['scores']),scores=z['scores'],
      final_round=len(h),crisis=cr.start,declarations=cr.declarations,qualifications=sorted(cr.ever),
      leader_at_start=winner([q[metric] for q in start]),counterfactual_winners=sensitivity,
      specials=sum(d['special'] for d in z['decisions']),stats=dict(s.stats),
      cap_error=z['cap_error'],stock_error=z['stock_error'],facts=s.facts,history=h)
def jobs():
    # Paired seeds/maps: 4 alternatives, 2 architectures. 2 map environments.
    # Initial pilot only; no tuning on these seeds.
    return [(seed,mp,arch,metric,end) for seed,mp in ((601,'developed'),(602,'island_asym'),(603,'frontier')) for arch in ('G','AB') for metric,end in (('current','fixed'),('current','declare'),('current','collective'),('finished','declare'),('sustained','declare'))]
if __name__=='__main__':
    js=jobs()
    with (ROOT/'pilot.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as p:
        for n,row in enumerate(p.map(one,js),1):
            f.write(json.dumps(row)+'\n');f.flush();print(n,len(js),row['job'],row['final_round'],flush=True)
