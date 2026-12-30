"""Experimental extension of prior integrated V6 research; no parent edits."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_nations'))
import nations as N
from nations import *
from dataclasses import dataclass
ROOT=Path(__file__).parent
MODES={'G':'G_continuous','C':'fresh3','A':'fresh3','B':'G_continuous'}
@dataclass
class Sprint(Action):
    expedited:bool=True

def semantic(a,k,rd):
    return '|'.join(map(str,(a.kind,a.item,a.target,a.unit,k,'sprint' if isinstance(a,Sprint) else 'research' if rd else 'project')))
class HybridLab(N.Nations):
    def __init__(self,c,w,ru,name,shock,modes,period=3,retain=True,uniform=False,**kw):
        super().__init__(c,w,ru,name,'physical',shock,**kw)
        self.modes=modes;self.period=period;self.retain_offer=retain;self.uniform=uniform
        self.missions=[set() for _ in modes];self.windows=[];self.decisions=[];self.audit_options=[];self.used_now=[set() for _ in modes]
        self._elig_cache={};self.ongoing_before={};self.completed_funding={}
    def variants(self,i,raw,e,r,eligible):
        v=super().variants(i,raw,e,r,eligible)
        # For inspection with a supplied catalogue, parent V also adds temp.
        access=set(eligible)|self.temp[i];ru=self.rule(i)
        def physical_rail(a,k):
            if k<0 or CAT[k].kind!='link':return True
            t=self.w.sites[a.target];sea=CAT[k].name=='Port corridor'
            return any((self.w.edges[E.pair(t.id,j)][0]=='sea')==sea for j in self.w.adj[t.id])
        v=[(a,k,rd) for a,k,rd in v if physical_rail(a,k)]
        seen={(a.kind,a.item,a.target,k) for a,k,rd in v}
        for k in sorted(access):
            cp=CAT[k]
            if cp.kind=='link':
                for a in raw:
                    if a.kind!='link' or self.w.sites[a.target].link+2>2 or not physical_rail(a,k):continue
                    if (a.kind,a.item,a.target,k) in seen:continue
                    b=replace(a,cost=a.cost*1.58,cash=a.cash*1.5,value=a.value*1.27)
                    if k in self.temp[i] and k not in eligible:b=replace(b,cost=b.cost*ru.contract_fee,cash=b.cash*ru.contract_cash)
                    v.append((b,k,False))
            if cp.kind!='industry':continue
            for t in E.owner_sites(self.w,i):
                if t.pending or not t.factories or not E.active(t) or t.id not in e['keys'] or E.condition(t)<.2:continue
                olds=[p for p,n in self.retrofit_counts(i,t).items() if n>0 and p!=cp.item]
                if not olds:continue
                # Existing resolution chooses source recipe on shortage. Keep
                # exact physical semantics, only remove current-need gate.
                old=max(olds,key=lambda p:sum(E.recipes(self.w.rules)[p][q]*e['by'][i]['short'][q] for q in GOODS))
                g=e['groups'][e['keys'][t.id]]
                diff=sum((E.recipes(self.w.rules)[old][p]-E.recipes(self.w.rules)[cp.item][p])*(min(2.5,e['by'][i]['short'][p])+.4*max(0,g.demand[p]-g.got[p])) for p in GOODS)
                if ('retrofit',cp.item,t.id,k) in seen:continue
                a=Action(1.1+1.6*diff,2.3,.65,'retrofit',t.id,cp.item)
                if k in self.temp[i] and k not in eligible:a=replace(a,cost=a.cost*ru.contract_fee,cash=a.cash*ru.contract_cash)
                v.append((a,k,False))
        return v
    def feasible_designs(self,i,raw,e,r):
        # No price/heuristic cut; includes possible preparatory investment.
        pool=self.catalog(i)-self.known[i]
        pending={j.capability for j in self.jobs[i] if j.research}
        return {k for a,k,rd in self.variants(i,raw,e,r,pool) if k in pool and k not in pending and not rd}
    def refresh(self,i,raw,e,r):
        m=self.modes[i];self.used_now[i]=set();self.temp[i]=set();self.offer_hand[i]=[];self.missions[i]=set();self.carried[i]=None;self.selection[i]=[]
        if m=='G':
            self.carry[i]=None;return
        pool=self.feasible_designs(i,raw,e,r);carry=self.carry[i]
        if self.retain_offer and carry in pool:
            self.carried[i]=carry;self.missions[i].add(carry)
        fresh=m=='C' or (r-2)%self.period==0 and r>=2
        n=3 if m=='C' else 2
        q=sorted(pool-self.missions[i]);rng=self.offer_rng[i]
        while fresh and q and len(self.missions[i])<n:
            weights=[1 if self.uniform else 1+min(8,max(0,self.offer_value(i,k,raw,e))) for k in q]
            k=rng.choices(q,weights=weights,k=1)[0];q.remove(k);self.missions[i].add(k)
        if m in ('A','C'):self.temp[i]=self.missions[i].copy()
        self.windows.append(dict(i=i,r=r,mode=m,offer=sorted(self.missions[i]),fresh=fresh,carried=self.carried[i],pool=len(pool)))
        self.access_history.append((r,i,sorted(self.missions[i]),sorted(self.known[i])))
        self.portfolio_history.append(dict(r=r,i=i,offers=sorted(self.temp[i]),deck=[],known=sorted(self.known[i]),carried=self.carried[i]))
    def candidates_for_rd(self,i,raw,e,r):
        out=super().candidates_for_rd(i,raw,e,r)
        if self.modes[i]=='B':
            for a,k in list(out):
                if k in self.missions[i]:
                    out.append((Sprint(**vars(replace(a,cash=a.cash+.5))),k))
        return out
    def duration(self,a,ru,rd=False,k=-1):
        if rd and isinstance(a,Sprint):return 1
        return super().duration(a,ru,rd,k)
    def picked(self,i,r,a,k,rd):
        super().picked(i,r,a,k,rd)
        if a.kind not in OPERATIONS:
            special=isinstance(a,Sprint) or (not rd and k in self.temp[i])
            if special:self.used_now[i].add(k)
            self.decisions.append(dict(i=i,r=r,key=semantic(a,k,rd),kind=a.kind,item=a.item,site=a.target,k=k,rd=rd,special=special,work=a.cost,cash=a.cash+a.bid))
    def _plan(self,i,e,r,raw):
        self.ongoing_before[i]=[dict(kind=j.action.kind,item=j.action.item,site=j.action.target,rd=j.research,paid=j.paid,total=j.total,ticks=j.ticks,duration=j.duration) for j in self.jobs[i]]
        result=super()._plan(i,e,r,raw)
        choices=self.missions[i]-self.used_now[i]-{self.carried[i]}-self.known[i]
        # Holding is voluntary, heuristic auto only. No new draw on carry round.
        self.carry[i]=self.choose_hold(i,e,r,raw,choices) if self.retain_offer else None
        return result
    def choose_hold(self,i,e,r,raw,choices):
        return max(choices,key=lambda k:self.offer_value(i,k,raw,e),default=None)
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        offered=self.missions[i];feasible=set();legal=set()
        for a,k,rd in v:
            if not (isinstance(a,Sprint) or (not rd and k in self.temp[i])):continue
            legal.add(k);credit,_=self.local_credit(i,a,e,reserved) if not rd else (0.,[])
            dur=self.duration(a,self.rule(i),rd,k)
            if wallet.quote('flex' if rd else 'naval' if a.kind=='shipyard' else sector(a,self),(a.cost-credit)/dur) is not None and a.cash+a.bid<=cash+EPS and r+dur-1<self.c.rounds:feasible.add(k)
        self.audit_options.append(dict(i=i,r=r,offered=len(offered),legal=len(legal),affordable=len(feasible),wallet=sum(wallet.left.values())))
def build(seed,mapname,modes,rot,shock,slots=2,rounds=16,period=3,retain=True,uniform=False,salt=0,profile='balanced',cls=HybridLab,**kw):
    n,width,topo,dev=F.SCENARIOS[mapname];assert len(modes)==n
    N.JOB=('hybrid',seed,mapname,'','',False,'physical',shock,salt,profile,rounds,False,rot,'focused','native')
    c=minimal_config(seed,n,width,topo,dev,tuple(ROLES[(seed+i)%len(ROLES)] for i in range(n)),fixed=True,rounds=rounds,slots=slots)
    ru=tuple(replace(F.MODES[MODES[m]],composition=True,rd_period=1) for m in modes)
    return cls(c,make_hex_world(c),ru,mapname,shock,modes,period,retain,uniform,salt=salt,profile=profile,**kw)
def result(s,h):
    cap=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit)
    stock=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS)
    assert max(cap,stock)<1e-6
    return dict(scores=h[-1]['scores'],power=[mean(z['powers'][i] for z in h) for i in range(s.c.actors)],readiness=[mean(z['operational'][i] for z in h) for i in range(s.c.actors)],decisions=s.decisions,windows=s.windows,options=s.audit_options,known=[sorted(x) for x in s.known],rd_trace=s.rd_trace,history=h,cap_error=cap,stock_error=stock,initial=s.initial,assets=[sum(len(s.installations[t.id]) for t in E.owner_sites(s.w,i)) for i in range(s.c.actors)])
if __name__=='__main__':
    s=build(542,'developed',['A','B','C','G'],2,'damage')
    h,s,_=run_reference(s.c,s.w,s);print({k:v for k,v in result(s,h).items() if k in ('scores','power','cap_error','stock_error')})
