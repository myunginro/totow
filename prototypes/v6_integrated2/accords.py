"""Third challenger: announced transition, negotiated physical access.
Atomic bilateral pact/firm agreement, no points or paper supply.
"""
from candidates import *

@dataclass(frozen=True,order=True)
class Compact:
    seller:int;buyer:int;good:str;qty:float;price:float;duration:int=4

class Scheduled(BASE_CRISIS):
    def checkpoint(self,s,e,r,decide=None):
        if self.start:return
        for i,q in s.qualification.items():
            for k,ok in q.items():
                self.streak[i,k]=self.streak[i,k]+1 if ok else 0
                if self.streak[i,k]>=self.c.crisis_checks:self.ever.add((i,k))
        if r>=self.c.rounds-self.c.crisis_window:self.start=r;self.end=self.c.rounds

class CompactCandidate(Candidate):
    def __init__(self,*a,compact=True,**kw):
        super().__init__(*a,**kw)
        self.compact=compact;self.compact_trace=[]
    def bind_compact(self,r,e,t,consents):
        a,b=t.seller,t.buyer
        if t not in consents.get(a,set()) or t not in consents.get(b,set()):
            self.compact_trace.append((r,vars(t),'unaccepted'));return False
        if not (0<=a<self.c.actors and 0<=b<self.c.actors and a!=b and t.good in GOODS and 0<t.qty<=1.5 and .1<=t.price<=3 and 1<=t.duration<=6):
            self.compact_trace.append((r,vars(t),'invalid'));return False
        k=E.pair(a,b);old=self.pacts.get(k)
        # Test access under proposed treaty before binding any terms. Sanctions
        # are not silently removed; actual terrain/route and third-party rights
        # remain relevant. No resource transfer on signature.
        self.pacts[k]=max(old or 0,r+t.duration-1)
        f=FirmTerm(a,b,t.good,t.qty,t.price,t.duration)
        before=len(self.contracts)
        self.bind_firm(r,e,[f],{a:{f},b:{f}})
        if len(self.contracts)==before:
            if old is None:self.pacts.pop(k,None)
            else:self.pacts[k]=old
            self.compact_trace.append((r,vars(t),'refused physical/contract constraint'));return False
        self.clear_pressure(a,b);self.clear_pressure(b,a)
        self.stats['compacts']+=1;self.compact_trace.append((r,vars(t),'bound'))
        return True
    def negotiate(self,r,e):
        # Try an integrated access-for-peace offer before legacy bilateral
        # status-only settlements. Do not unilaterally end hostilities.
        if self.compact and self.firm:
            proposals=[]
            for (a,b),last in sorted(self.w.hostile.items()):
                if r-last>3 or self.pact_active(a,b,r):continue
                for buyer,seller in ((a,b),(b,a)):
                    d=e['by'][buyer];host=e['by'][seller]
                    # Existing material needs and available output; no
                    # manufactured fictional objectives or automatic bonuses.
                    good=max(GOODS,key=lambda p:d['short'][p])
                    need=d['short'][good]
                    supply=sum(g.supply[good]+g.exported[good] for k,g in e['groups'].items() if k[0]==seller)
                    qty=min(.6,need,supply)
                    if qty<.25 or self.w.nations[buyer].gold<qty*1.8:continue
                    # Separate policy decisions based on material prospects,
                    # actual attrition and objective progress, not human assent.
                    buyer_value=.7*need+.8*(1-self.will[buyer])-.35*d['ready']*int(self.has_objective(buyer,seller))
                    seller_value=.6*qty+1.1*(1-self.will[seller])-.45*host['ready']*int(self.has_objective(seller,buyer))-.05*max(0,d['score']-host['score'])
                    t=Compact(seller,buyer,good,round(qty,5),1.2)
                    consent={buyer:{t} if buyer_value>.45 else set(),seller:{t} if seller_value>.45 else set()}
                    proposals.append((min(buyer_value,seller_value),t,consent))
            # Each actor can accept at most one compact per phase; conflicts
            # between overlapping consensual proposals resolve by highest
            # mutual-value priority (choose highest), stable tie-break only.
            used=set()
            for _,t,consent in sorted(proposals,key=lambda x:(-x[0],x[1])):
                if {t.buyer,t.seller}&used:continue
                if self.bind_compact(r,e,t,consent):used.update((t.buyer,t.seller))
        super().negotiate(r,e)

def one_compact(j):
    seed,mp,ending,compact=j;n=F.SCENARIOS[mp][0]
    s=build(seed,mp,['A']*n,seed%4,'none',rounds=26,cls=CompactCandidate,
            model='C',roster=True,politics=True,firm=True,unified=True,compact=compact)
    s.c=replace(s.c,end_mode='crisis')
    R.FinalCrisis=Scheduled if ending=='scheduled' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h)
    return dict(job=j,history=h,facts=s.facts,scores=z['scores'],winner=winner(z['scores']),length=len(h),
      stats=dict(s.stats),compacts=s.compact_trace,firm_log=s.firm_log,contracts=[vars(x) for x in s.contracts],
      roster_error=s.roster_audit(),cap_error=z['cap_error'],stock_error=z['stock_error'])
if __name__=='__main__':
    js=[(seed,mp,ending,compact) for seed,mp in ((641,'developed'),(642,'island_asym'),(643,'maritime'),(644,'eight'))
        for ending in ('scheduled','declare') for compact in (False,True)]
    p=Path(__file__).parent
    with (p/'accords.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=4) as pool:
        for n,x in enumerate(pool.map(one_compact,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(n,len(js),x['job'],flush=True)
