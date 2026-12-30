"""Phased territorial return after physical delivery. Research-only."""
from next_models import *
@dataclass(frozen=True)
class ReturnTerm:
    site:int;holder:int;former:int;good:str;qty:float;price:float;duration:int=4
    def compact(self):return Compact(self.former,self.holder,self.good,self.qty,self.price,self.duration)

class SettlementLab(Revised):
    def __init__(self,*a,return_terms=True,**kw):
        self.return_terms=return_terms
        super().__init__(*a,**kw)
    def retreat_sites(self,term):
        t=self.w.sites[term.site]
        if t.owner!=term.holder:return None
        if term.site in (self.w.nations[term.holder].capital,self.w.nations[term.former].capital):return None
        if self.held(t.id):return None # third-party contention cannot be signed away
        if any(u.domain=='sea' and u.site==t.id for u in self.alive(term.holder)):return None
        opts=[j for j in self.w.adj[t.id] if self.w.sites[j].owner==term.holder and E.active(self.w.sites[j])
              and self.w.edges[E.pair(t.id,j)][0]=='land' and E.edge_cap(self.w,*E.pair(t.id,j),*self.w.edges[E.pair(t.id,j)])>=.25]
        if any(u.site==t.id for u in self.alive(term.holder)) and not opts:return None
        return opts
    def bind_return(self,r,e,t,consent):
        # This is a separate exact term from the underlying commodity pact.
        if t not in consent.get(t.holder,set()) or t not in consent.get(t.former,set()):return False
        if not (0<=t.site<len(self.w.sites) and 0<=t.holder<self.c.actors and 0<=t.former<self.c.actors and t.holder!=t.former):return False
        if self.captured_from.get(t.site,(-1,-1,-1))[:2]!=(t.holder,t.former):return False
        if t.site in self.return_pending or self.retreat_sites(t) is None or t.duration<3:return False
        p=t.compact()
        if self.assurance!='trial':return False
        before=len(self.contracts)
        if not self.bind_compact(r,e,p,{t.holder:{p},t.former:{p}}):return False
        x=self.contracts[before]
        self.return_pending[t.site]=(t,x.id,r+2)
        self.handbacks.append(dict(r=r,term=vars(t),contract=x.id,status='bound'))
        return True
    def execute_returns(self,r):
        # Before economy, after inherited tick: ready-to-return title is
        # revalidated independently of last checkpoint's promise.
        for sid,(t,cid,when) in list(self.return_pending.items()):
            if r<when:continue
            x=next(x for x in self.contracts if x.id==cid)
            fallback=self.retreat_sites(t)
            status='returned'
            if fallback is None:status='site changed or no safe withdrawal'
            elif x.cancelled or x.delivered+EPS<.75*t.qty:status='delivery threshold missed'
            elif self.captured_from.get(sid,(-1,-1,-1))[:2]!=(t.holder,t.former):status='title history changed'
            if status=='returned':
                target=self.w.sites[sid]
                for u in self.alive(t.holder):
                    if u.site==sid:
                        u.site=fallback[0];u.ready_at=max(u.ready_at,r+1);u.objective=-1;u.task='';u.entrench_until=0
                    if u.moving_to==sid:u.moving_to=-1
                target.owner=t.former;target.integration=max(1,self.c.integration)
                self.clear_pressure(t.holder,t.former);self.clear_pressure(t.former,t.holder)
                self.footholds={k:v for k,v in self.footholds.items() if k[1]!=sid}
                self.pressure={k:v for k,v in self.pressure.items() if k[1]!=sid}
                self.captured_from.pop(sid,None);self.sync_forces()
                self.stats['phased_returns']+=1
            self.handbacks.append(dict(r=r,term=vars(t),contract=cid,status=status,actual=x.delivered))
            self.return_pending.pop(sid)
    def tick(self,r):
        super().tick(r)
        self.execute_returns(r)
    def resolve_orders(self,e,r):
        before=[t.owner for t in self.w.sites]
        out=super().resolve_orders(e,r)
        for t,old in zip(self.w.sites,before):
            if t.owner!=old and old>=0 and t.owner>=0:self.captured_from[t.id]=(t.owner,old,r)
        return out
    def negotiate(self,r,e):
        if self.return_terms:
            for sid,(holder,former,when) in sorted(self.captured_from.items()):
                if r-when>5 or self.w.sites[sid].owner!=holder or sid in self.return_pending:continue
                if not self.enemy_trade(holder,former,r) or self.pact_active(holder,former,r):continue
                t=self.w.sites[sid];hd=e['by'][holder];fd=e['by'][former]
                good=max(GOODS,key=lambda p:hd['short'][p]);need=hd['short'][good]
                surplus=sum(g.supply[good]+g.exported[good] for k,g in e['groups'].items() if k[0]==former)
                qty=min(.6,need,surplus)
                if qty<.25:continue
                term=ReturnTerm(sid,holder,former,good,round(qty,5),1.2)
                if self.retreat_sites(term) is None:continue
                # Transparent crude dual decision: holder values shortage
                # relief, avoidance of occupation burden, lost useful site;
                # former values restored territory, price receipts and peace.
                potential=t.geology[good]*t.extraction[good]*E.condition(t)
                holder_value=qty*(.7+need)+.8*(1-self.will[holder])+.4*t.damage+.15*t.integration-.35*potential-.2*t.factories
                former_value=.3+.25*t.factories+.1*t.population+.5*(1-self.will[former])-.10*max(0,hd['score']-fd['score'])
                self.handbacks.append(dict(r=r,term=vars(term),status='offered',values=[holder_value,former_value]))
                if self.bind_return(r,e,term,{holder:{term} if holder_value>.45 else set(),former:{term} if former_value>.45 else set()}):break
        super().negotiate(r,e)

def game(j):
    seed,mp,m,variant=j;n=F.SCENARIOS[mp][0]
    s=build(seed,mp,['A']*n,seed%4,'none',rounds=26,cls=SettlementLab,model=m,assurance='trial',
            roster=True,politics=True,firm=True,unified=True,compact=True,intent='pressure' if variant=='pressure' else 'baseline',
            maintenance='typed',foreign=True,strict=True,return_terms=variant!='no-return')
    s.c=replace(s.c,end_mode='crisis')
    R.FinalCrisis=Collective if m=='B' else Scheduled if m=='C' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h)
    return dict(job=j,history=h,stats=dict(s.stats),scores=z['scores'],winner=winner(z['scores']),length=len(h),
       return_log=s.handbacks,target=s.target,target_rows=s.target_rows,contracts=[vars(x) for x in s.contracts],
       compacts=s.compact_trace,roster_error=s.roster_audit(),cap_error=z['cap_error'],stock_error=z['stock_error'])
if __name__=='__main__':
    js=[(seed,mp,m,v) for seed,mp in ((681,'developed'),(682,'island_asym'),(683,'maritime'),(684,'eight')) for m in ('A','B','C') for v in ('no-return','return','pressure')]
    with (Path(__file__).parent/'settlements.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=4) as pool:
        for n,x in enumerate(pool.map(game,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(n,len(js),x['job'],flush=True)
