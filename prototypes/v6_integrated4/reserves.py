"""Paid forward reserve delivery after current consumption, no re-export.
Uses existing warehouse capacity, route and cash; no independent reserve token."""
from holdout import *

@dataclass(frozen=True,order=True)
class ReserveTerm(FirmTerm):
    reserve:bool=True

class ReserveLab(Holdout):
    def __init__(self,*a,reserve_contracts=True,**kw):
        self.reserve_contracts=reserve_contracts;self.reserve_rows=[]
        super().__init__(*a,**kw)
    def room_for_stock(self,w,g,p):
        # Conservative open storage, accounting for existing stocks and
        # residual local surplus already slated for storage. Any later
        # recipe mismatch may still create waste, logged by the economy.
        return max(0.,sum(max(0.,w.rules.reserves*t.warehouse*E.condition(t)-t.stock[p]) for t in g.sites)-g.supply[p])
    def firm_intents(self,r,e):
        terms,consents=super().firm_intents(r,e)
        if not self.reserve_contracts:return terms,consents
        # Reserve-plan paid last phase, explicit named warehouse capacity.
        # Choose at most one reserve term, in place of a normal offer only
        # when current marginal consumption can already be supplied.
        rt=E.Routing(self.w,e['groups'],e['keys'])
        reserved=Counter()
        for x in self.contracts:
            if not x.cancelled and x.end>=r:reserved[x.seller,x.good]+=x.qty
        for b in range(self.c.actors):
            if self.reserve_until[b]<r or any(x.buyer==b and x.end>=r and not x.cancelled for x in self.contracts):continue
            best=[]
            for p in GOODS:
                if e['by'][b]['short'][p]>.20:continue
                groups=[(k,g) for k,g in e['groups'].items() if k[0]==b]
                room=sum(self.room_for_stock(self.w,g,p) for k,g in groups)
                if room<.35:continue
                exposure=e['by'][b]['imports'][p]+.3*int(p=='oil')+.25*int(p=='food')
                if exposure<.3:continue
                for a in range(self.c.actors):
                    if a==b or self.enemy_trade(a,b,r):continue
                    source=[(k,g) for k,g in e['groups'].items() if k[0]==a]
                    # Preview supply after normal spot; use actual remaining
                    # surplus, NOT delivered exports or speculative geology.
                    surplus=sum(g.supply[p] for k,g in source)-reserved[a,p]
                    if surplus<.3 or not any(self.route_quotes(rt,k,d,r) for k,g in source for d,h in groups):continue
                    qty=min(.6,room,surplus)
                    if self.w.nations[b].gold<qty*2.5:continue
                    term=ReserveTerm(a,b,p,round(qty,5),1.05,2)
                    if qty*1.05-.05*max(0,e['by'][b]['score']-e['by'][a]['score'])>.10:best.append((exposure*qty,term))
            if best:
                _,t=max(best);terms={q for q in terms if q.buyer!=b};terms.add(t);consents[b].add(t);consents[t.seller].add(t)
        return terms,consents
    def bind_firm(self,r,e,terms,consents):
        # Split term types to preserve normal dataclass sorting and ordinary
        # contract policy. Existing aggregate seller cap remains enforced.
        reserve=[t for t in terms if isinstance(t,ReserveTerm)]
        ordinary=[t for t in terms if not isinstance(t,ReserveTerm)]
        super().bind_firm(r,e,ordinary,consents)
        for t in sorted(reserve):
            before=len(self.contracts)
            # Explicit consent to reserve term; inherited binder validates
            # same fields, lawful route, duplicate and seller overcommit.
            if t not in consents.get(t.seller,set()) or t not in consents.get(t.buyer,set()):continue
            f=FirmTerm(t.seller,t.buyer,t.good,t.qty,t.price,t.duration)
            # Call the inherited binding primitive directly since marginal
            # consumption policy is the wrong comparator for stored goods.
            super(TradeLab,self).bind_firm(r,e,[f],{f.seller:{f},f.buyer:{f}})
            if len(self.contracts)>before:self.contracts[-1].reserve=True;self.stats['reserve_terms']+=1
    def market(self,w,r,gs,route,order,gold,apply):
        if not self.reserve_contracts:return super().market(w,r,gs,route,order,gold,apply)
        allc=self.contracts
        regular=[x for x in allc if not x.reserve];reserved=[x for x in allc if x.reserve]
        initial=list(gold);self.contracts=regular
        try:by,goods,paid,denied,partners=super().market(w,r,gs,route,order,gold,apply)
        finally:self.contracts=allc
        if self.c.diplomacy=='closed':return by,goods,paid,denied,partners
        flow={p:sum(g.supply[p]+g.got[p] for g in gs.values()) for p in GOODS}
        incoming=Counter();service=Counter();service_partners=defaultdict(set);revenue=Counter()
        for x in sorted((x for x in reserved if not x.cancelled and x.start<=r<=x.end),key=lambda x:((x.buyer-r)%self.c.actors,x.start,x.id)):
            p=x.good;left=x.qty
            if not self.enemy_trade(x.seller,x.buyer,r):
                for dst in [k for k in order if k[0]==x.buyer]:
                    for src in [k for k in order if k[0]==x.seller]:
                        if left<=EPS:break
                        room=max(0.,self.room_for_stock(w,gs[dst],p)-incoming[dst,p])
                        if room<=EPS or gs[src].supply[p]<=EPS:continue
                        q0=self.route_quotes(route,src,dst,r)
                        if not q0:continue
                        path,_,mids=q0;bill=self.freight(route,path,x.buyer,x.seller,mids)
                        price=x.price+sum(bill.values())
                        q=route.move(path,min(left,room,gs[src].supply[p],gold[x.buyer]/max(EPS,price)))
                        if q<=EPS:continue
                        gs[src].supply[p]-=q;gs[src].exported[p]+=q
                        gs[dst].imported[p]+=q;incoming[dst,p]+=q
                        gold[x.buyer]-=price*q;gold[x.seller]+=x.price*q
                        for op,fee in bill.items():
                            gold[op]+=q*fee
                            if op not in (x.buyer,x.seller):
                                revenue[op]+=q*fee;service[op]+=q/max(1,len(mids));service_partners[op].update((x.buyer,x.seller))
                                if apply:self.carrier_by[op]+=q;self.stats['broker_fees']+=q*fee
                            if apply:self.leg_revenue[op]+=q*fee
                        by[x.buyer]+=q;by[x.seller]+=q;goods[p]+=q;paid+=q*price
                        partners[x.buyer].add(x.seller);partners[x.seller].add(x.buyer);left-=q
                        if apply:
                            self.stats['reserve_volume']+=q;self.stats['regional_shipments']+=1
                            self.market_volume[x.seller,x.buyer]+=q;self.last_delivery[x.seller,x.buyer,p]+=q
            actual=x.qty-left
            if apply:
                x.promised+=x.qty;x.delivered+=actual;self.stats['promised']+=x.qty;self.stats['delivered']+=actual
                self.reserve_rows.append(dict(r=r,id=x.id,seller=x.seller,buyer=x.buyer,good=p,nominal=x.qty,actual=actual))
        # Separate incoming pool prevents re-export in the same market pass.
        for (dst,p),qty in incoming.items():gs[dst].supply[p]+=qty
        for p in GOODS:assert abs(sum(g.supply[p]+g.got[p] for g in gs.values())-flow[p])<1e-6
        assert abs(sum(gold)-sum(initial))<1e-6
        delta=[b-a for a,b in zip(initial,gold)]
        if apply:
            self.actual_market[-1]=(r,delta)
            for i in range(self.c.actors):
                self.commercial_history[i][-1]+=revenue[i]
                a,b=self.service_history[i][-1];self.service_history[i][-1]=(a+service[i],max(b,len(service_partners[i])))
        else:self.cash_preview=delta
        return by,goods,paid,denied,partners

def one_reserve(j):
    seed,mp,m,v,stress=j;n=F.SCENARIOS[mp][0]
    s=build(seed,mp,['A']*n,seed%4,'none',rounds=26,cls=ReserveLab,model=m,assurance='certified' if m=='A' else 'trial',
        roster=True,politics=True,firm=True,unified=True,compact=True,intent='baseline',
        maintenance='aggregate' if m=='A' else 'typed',foreign=m=='C',strict=True,return_terms=m=='C',
        operation='denial',standing='secure' if m=='B' else 'finished',contract_policy='insurance',
        stress=stress,reserve_contracts=v=='reserve')
    s.c=replace(s.c,end_mode='crisis')
    R.FinalCrisis=Collective if m=='B' else Scheduled if m=='C' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h)
    return dict(job=j,history=h,stats=dict(s.stats),scores=z['scores'],winner=winner(z['scores']),length=len(h),crisis=cr.start,
        reserve=s.reserve_rows,contracts=[vars(x) for x in s.contracts],delivery=s.delivery_rows,accounting=s.accounting,market=s.actual_market,
        roster_error=s.roster_audit(),cap_error=z['cap_error'],stock_error=z['stock_error'])
if __name__=='__main__':
    js=[(seed,mp,m,v,stress) for seed,mp in ((721,'developed'),(722,'island_asym'),(723,'maritime'),(724,'eight'))
      for m in ('A','B','C') for v in ('control','reserve') for stress in ('none','cut')]
    with (Path(__file__).parent/'reserves.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
        for n,x in enumerate(pool.map(one_reserve,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(n,len(js),x['job'],flush=True)
