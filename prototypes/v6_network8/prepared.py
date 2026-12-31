"""Loop 8: physical preparedness variants on the six surviving full rulesets.
Reserve delivery implementation adapted from iteration4/reserves.py, with
the iteration7 market explicitly invoked (not the earlier regional solver).
No previous engine changes. Policy choices remain heuristics, not rules.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_network7'))
from bundles import *
from reserves import ReserveLab,ReserveTerm

class PreparedLab(BundleLab,ReserveLab):
    def __init__(self,*a,prepared='control',**kw):
        self.prepared=prepared;self.reserve_legs=[]
        super().__init__(*a,reserve_contracts=prepared in ('depot','both'),**kw)
        if prepared in ('stock','both'):
            self.w.rules=replace(self.w.rules,reserve_order='stock-first')
    def evaluate_standing(self,e,r):
        super().evaluate_standing(e,r)
        self.network_state[-1]['stock_by_good']=[{p:sum(t.stock[p] for t in self.w.sites if t.owner==i) for p in GOODS} for i in range(self.c.actors)]
        self.network_state[-1]['by_site']=[dict(site=t.id,owner=t.owner,group=e['keys'].get(t.id),stock=dict(t.stock),gateway=t.id in self.gateway_sites) for t in self.w.sites if E.active(t)]
        # Readable bottleneck attribution: oil need and delivered vs available,
        # detailed local readiness, actual utilization, site-level stocks.
        self.network_state[-1]['fuel_groups']=[dict(key=k,need=g.army_need+g.fleet_need,oil=g.got['oil'],demand=g.demand['oil'],ready=g.readiness,power=g.power,stock=g.stockstart['oil']) for k,g in e['groups'].items() if g.army_need+g.fleet_need>EPS]
    def market(self,w,r,gs,route,order,gold,apply):
        if not self.reserve_contracts:return NetworkLab.market(self,w,r,gs,route,order,gold,apply)
        allc=self.contracts
        regular=[x for x in allc if not x.reserve];reserved=[x for x in allc if x.reserve]
        initial=list(gold);self.contracts=regular
        try:by,goods,paid,denied,partners=NetworkLab.market(self,w,r,gs,route,order,gold,apply)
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
                            self.reserve_legs.append(dict(r=r,id=x.id,src=src,dst=dst,good=p,q=q,price=price,room=room,fee=sum(bill.values())))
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

def campaign(j):
    seed,mp,m,v,prep,stress,deck=j;n=F.SCENARIOS[mp][0]
    s=build(seed,mp,[deck]*n,seed%4,'none',rounds=26,cls=PreparedLab,model=m,assurance='certified' if m=='A' else 'trial',
        roster=True,politics=True,firm=True,unified=True,compact=True,intent='baseline',
        maintenance='aggregate' if m=='A' else 'typed',foreign=False,strict=True,return_terms=False,
        operation='denial',standing='secure' if m=='B' else 'finished',contract_policy='priority',stress=stress,
        bundle_variant=v,investment_policy='fixed',prepared=prep)
    s.c=replace(s.c,end_mode='crisis');R.FinalCrisis=Collective if m=='B' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h)
    return dict(job=j,history=h,stats=dict(s.stats),scores=z['scores'],winner=winner(z['scores']),length=len(h),crisis=cr.start,state=s.network_state,
        market=s.actual_market,contracts=s.delivery_rows,reserve=s.reserve_rows,legs=s.reserve_legs,terms=[vars(t) for t in s.contracts if t.reserve],
        compacts=s.compact_trace,roles=s.c.roles,specials=[d for d in z['decisions'] if d['special']],decisions=z['decisions'],windows=z['windows'],known=z['known'],
        restrictions=s.restriction_log,links=s.link_orders,cut_target=s.cut_target,cut_exposure=s.cut_exposure,roster_error=s.roster_audit(),cap_error=z['cap_error'],stock_error=z['stock_error'])
MAPS=((801,'developed'),(802,'island_asym'),(803,'maritime'),(804,'eight'))
def jobs(batch):
    if batch=='main':
        return [(seed,mp,m,v,p,'none','A') for seed,mp in MAPS for m in 'AB' for v in 'RLMN' for p in (('control',) if v=='R' else ('control','depot','stock','both'))]
    if batch=='stress':
        return [(seed,mp,m,v,p,'targetcut','A') for seed,mp in MAPS[1:3] for m in 'AB' for v in 'LMN' for p in ('control','depot','stock','both')]
    if batch=='direct':
        return [(seed,mp,m,v,'depot','none','G') for seed,mp in MAPS[:2] for m in 'AB' for v in 'LMN']
    raise ValueError(batch)
if __name__=='__main__':
    batch=sys.argv[1];js=jobs(batch)
    with (Path(__file__).parent/(batch+'.jsonl')).open('w') as f,ProcessPoolExecutor(max_workers=7) as pool:
        for i,x in enumerate(pool.map(campaign,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(i,len(js),x['job'],len(x['legs']),len(x['specials']),flush=True)
