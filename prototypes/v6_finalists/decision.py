"""Same-opening scripted player decision interventions; subsequent automatic
game, not human or agent evaluations. Snapshot excludes heuristic valuation.
"""
from finalists import *
from play import label
class OpeningCase(Finalist):
    def __init__(self,c,w,mode,name,choice=None,stop=False):
        super().__init__(c,w,replace(MODES[mode],composition=True),name,'physical')
        self.choice=choice;self.stop=stop;self.snapshot=None;self.realized=[]
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        if i!=0 or r!=1:return
        opts={};d=e['by'][i];ru=self.rule(i)
        for a,k,rd in v:
            if a.kind in OPERATIONS:continue
            credit,_=self.local_credit(i,a,e,reserved) if not rd else (0.,[])
            dur=self.duration(a,ru,rd,k);sec='flex' if rd else 'naval' if a.kind=='shipyard' else sector(a,self)
            first=(a.cost-credit)/dur;q=wallet.quote(sec,first)
            if q is None or cash+EPS<a.cash+a.bid:continue
            ident=(a.kind,a.item,a.target,k,rd)
            opts[ident]=(a,k,rd,dict(kind=a.kind,item=a.item,site=a.target,design=label(a,k,rd),cost=round(a.cost-credit,3),cash=round(a.cash+a.bid,3),turns=dur,sector=sec,first=round(first,3),temporary=not rd and k in self.temp[i]))
        self.snapshot=dict(wallet=dict(wallet.left),cash=cash,short=d['short'],imports=d['imports'],power=d['power'],sites=[dict(id=t.id,region=t.region,factories=t.factories,geology=t.geology,extract=t.extraction,coast=t.coast,warehouse=t.warehouse,link=t.link) for t in E.owner_sites(self.w,i)],visible=[CAT[k].name for k in sorted(self.temp[i])],options=[z for *_,z in opts.values()])
        if self.stop:raise StopIteration
        if self.choice is None:return
        matches=[(a,k,rd) for a,k,rd,info in opts.values() if all(info.get(key)==val for key,val in self.choice.items())]
        assert len(matches)==1,(self.choice,len(matches))
        a,k,rd=matches[0];self.manual[i,r]=[dict(kind=a.kind,item=a.item,target=a.target,card=label(a,k,rd))]
        # All other national projects excluded this checkpoint, military remains.
        v[:]=[(a,k,rd) for a,k,rd in v if a.kind in OPERATIONS]+matches
    def picked(self,i,r,a,k,rd):
        super().picked(i,r,a,k,rd)
        if i==0 and r==1 and a.kind not in OPERATIONS:
            self.realized.append(dict(kind=a.kind,item=a.item,site=a.target,design=label(a,k,rd),cost=a.cost,cash=a.cash+a.bid))
def execute(seed,name,mode,choice=None,stop=False):
    n,width,topo,developed=SCENARIOS[name]
    c=minimal_config(seed,n,width,topo,developed,('industrial','fortress','maneuver','commercial'),fixed=True,rounds=22,slots=1)
    s=OpeningCase(c,make_hex_world(c),mode,name,choice,stop)
    try:h,s,_=run_reference(c,s.w,s)
    except StopIteration:return s.snapshot
    cap=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit)
    stock=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS)
    assert cap<1e-6 and stock<1e-6
    return dict(seed=seed,map=name,mode=mode,choice=choice,realized=s.realized,cap_error=cap,stock_error=stock,score=h[-1]['scores'][0],rank=1+sum(x>h[-1]['scores'][0] for x in h[-1]['scores']),power_1_6=mean(x['powers'][0] for x in h[:6]),power_7_14=mean(x['powers'][0] for x in h[6:14]),readiness=mean(x['operational'][0] for x in h),sites=h[-1]['sites'][0],will=h[-1]['will'][0],assets=[x for x in s.facility_trace if x[1]==0],known=[CAT[k].name for k in sorted(s.known[0])],history=[dict(r=x['round'],power=x['powers'][0],score=x['scores'][0],ready=x['operational'][0],sites=x['sites'][0]) for x in h])
if __name__=='__main__':
    action=sys.argv[1]
    if action=='inspect':
        seed,name=int(sys.argv[2]),sys.argv[3]
        z={m:execute(seed,name,m,stop=True) for m in FOUR}
        print(json.dumps(z,indent=1))
    elif action=='run':
        choices=json.loads(Path(sys.argv[2]).read_text())
        rows=[execute(x['seed'],x['map'],x['mode'],x['choice']) for x in choices]
        (ROOT/'decision_outcomes.json').write_text(json.dumps(rows,indent=1))
