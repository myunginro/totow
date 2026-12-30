"""Regional market alternatives on the verified V6 A/B integrated engine.

The ledger body is inherited Reliability.market copied verbatim except the
residual spot matching block, with explicit baseline parity regression.
Research only: no previous engine edits.
"""
from pathlib import Path
import sys,json
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_integrated4'))
from holdout import *

class NetworkLab(Holdout):
    def __init__(self,*a,network='base',**kw):
        self.network_variant=network;self.network_flows=[];self.held_back=0.;self.stock_sold=0.
        super().__init__(*a,**kw)
    def key(self,w,s):
        return (s.owner,s.id) if self.network_variant=='nodes' else super().key(w,s)
    def evaluate_standing(self,e,r):
        super().evaluate_standing(e,r)
        if not hasattr(self,'network_state'):self.network_state=[]
        self.network_state.append(dict(r=r,short=[d['short'] for d in e['by']],food=[d['food'] for d in e['by']],power=[d['power'] for d in e['by']],ready=[d['ready'] for d in e['by']],imports=[d['imports'] for d in e['by']],exports=[d['exports'] for d in e['by']],stock=[sum(sum(t.stock.values()) for t in self.w.sites if t.owner==i) for i in range(self.c.actors)],stockdraw=[d['stockdraw'] for d in e['by']],congestion=e['congestion'],groups=len(e['groups']),waste=e['waste']))
        return e
    def market(self,w,r,gs,route,order,gold,apply):
        before=list(gold)
        z=self._network_market(w,r,gs,route,order,gold,apply)
        delta=[b-a for a,b in zip(before,gold)]
        if apply:self.actual_market.append((r,delta))
        else:self.cash_preview=delta
        return z
    def _network_market(self,w,r,gs,route,order,gold,apply):
        if not self.firm or self.c.commerce!='regional':return super().market(w,r,gs,route,order,gold,apply)
        by=Counter();goods=Counter();partners=defaultdict(set);paid=0.
        if self.c.diplomacy=='closed':return by,goods,paid,0.,partners
        before=sum(gold);flow={p:sum(g.supply[p]+g.got[p] for g in gs.values()) for p in GOODS}
        deliveries=Counter();revenues=Counter();services=Counter();service_partners=defaultdict(set)
        # Actual regional surplus after domestic allocation. Offtake rights
        # receive priority on available output, never protected local demand.
        def ship(src,dst,p,q,price,bill,path,license=None,firm=False):
            nonlocal paid
            seller,buyer=src[0],dst[0];a,b=gs[src],gs[dst]
            total=price+sum(bill.values());q=route.move(path,min(q,a.supply[p],max(0,b.demand[p]-b.got[p]),gold[buyer]/max(EPS,total)))
            if q<=EPS:return 0.
            a.supply[p]-=q;a.exported[p]+=q;b.got[p]+=q;b.imported[p]+=q
            gold[buyer]-=q*total;gold[seller]+=q*price
            for op,fee in bill.items():
                gold[op]+=q*fee
                if op not in (seller,buyer):revenues[op]+=q*fee
            by[seller]+=q;by[buyer]+=q;goods[p]+=q;paid+=q*total
            partners[seller].add(buyer);partners[buyer].add(seller)
            deliveries[seller,buyer,p]+=q
            if apply:
                self.stats['firm_volume' if firm else 'spot_volume']+=q;self.stats['regional_shipments']+=1
                self.market_volume[seller,buyer]+=q
                for op,fee in bill.items():
                    self.leg_revenue[op]+=q*fee
                    if op not in (seller,buyer):
                        self.carrier_by[op]+=q;self.stats['broker_fees']+=q*fee
                        services[op]+=q/max(1,sum(o not in (seller,buyer) for o in bill))
                        service_partners[op].update((seller,buyer))
                if any(op not in (seller,buyer) for op in bill):self.stats['firm_transit' if firm else 'spot_transit']+=q
                if license is not None:
                    license.delivered+=q;self.stats['right_delivered']+=q
            return q
        for x in sorted(self.licenses,key=lambda x:(x.ready,x.investor,x.site)):
            t=w.sites[x.site]
            if not x.ready<=r<=x.end or x.kind=='royalty':continue
            if apply:self.stats['right_entitled']+=x.quantity
            if not x.built or t.owner!=x.host or not E.active(t):continue
            if self.enemy_trade(x.investor,x.host,r):continue
            # Source is exact group containing the financed site; no title to
            # output belonging to unrelated regions.
            src=next((k for k,g in gs.items() if k[0]==x.host and any(s.id==x.site for s in g.sites)),None)
            if src is None:continue
            actual=t.geology[x.good]*t.extraction[x.good]*E.condition(t)*t.will
            cap=min(x.quantity,actual,gs[src].supply[x.good])
            for dst in [k for k in order if k[0]==x.investor]:
                if cap<=EPS:break
                routeq=self.route_quotes(route,src,dst,r)
                if not routeq:continue
                path,_,mids=routeq;bill=self.freight(route,path,dst[0],src[0],mids)
                cap-=ship(src,dst,x.good,cap,self.c.offtake_price,bill,path,x)
        # One shared solver pass. Domestic need allocated by upstream economy;
        # specific concession rights, signed firm orders, then residual spot.
        # Buyer rotation prevents fixed actor-ID priority; within buyer
        # older agreements first. No credit for contractual paper volume.
        live=[x for x in self.contracts if not x.cancelled and x.start<=r<=x.end]
        for x in sorted(live,key=lambda x:((x.buyer-r)%self.c.actors,x.start,x.id)):
            p=x.good
            dsts=[k for k in order if k[0]==x.buyer];srcs=[k for k in order if k[0]==x.seller]
            need=sum(max(0.,gs[k].demand[p]-gs[k].got[p]) for k in dsts)
            source=sum(gs[k].supply[p] for k in srcs)
            due=min(x.qty,need);left=due;lawful=False;affordable=False
            hostile=self.enemy_trade(x.seller,x.buyer,r)
            if not hostile:
                for dst in dsts:
                    for src in srcs:
                        if left<=EPS:break
                        routeq=self.route_quotes(route,src,dst,r)
                        if not routeq:continue
                        lawful=True;path,_,mids=routeq;bill=self.freight(route,path,x.buyer,x.seller,mids)
                        if gold[x.buyer]>EPS:affordable=True
                        left-=ship(src,dst,p,left,x.price,bill,path,firm=True)
            actual=due-left
            if due<=EPS:why='no marginal demand'
            elif left<=EPS:why='fulfilled'
            elif hostile:why='hostile or sanctioned'
            elif source+EPS<due:why='insufficient surplus'
            elif not lawful:why='no residual lawful route'
            elif not affordable or gold[x.buyer]<=EPS:why='insufficient funds'
            else:why='combined freight/local allocation limit'
            row=dict(r=r,id=x.id,seller=x.seller,buyer=x.buyer,good=p,nominal=x.qty,due=due,
                     actual=actual,need=need,source=source,reason=why)
            if not apply and x.id==self.probe_id:self.probe_result=row
            if apply:
                self.delivery_rows.append(row)
                x.promised+=x.qty;x.delivered+=actual
                self.stats['promised']+=x.qty;self.stats['delivered']+=actual
        for p in GOODS:
            # Snapshot the lawful residual market once per commodity; quotes
            # do not change solely because the rotating buyer resolves first.
            floor={}
            for src,a in gs.items():
                if self.network_variant in ('reserve','blend') or (self.network_variant=='plan' and self.reserve_until.get(src[0],0)>=r):
                    room=sum(max(0.,w.rules.reserves*z.warehouse*E.condition(z)-z.stock[p]) for z in a.sites)
                    floor[src]=min(a.supply[p],.5*room)
                else:floor[src]=0.
            def extra(src):
                if self.network_variant!='stockmarket':return 0.
                g=gs[src]
                protection=.5*sum(w.rules.reserves*z.warehouse*E.condition(z) for z in g.sites)
                return min(g.reserve[p],max(0.,g.stockstart[p]-g.stock_draw[p]-protection))
            def offer(src):return max(0.,gs[src].supply[p]-floor[src])+extra(src)
            quoted={}
            if self.network_variant in ('price','blend'):
                links=defaultdict(set)
                for src in order:
                    if offer(src)<=EPS:continue
                    for dst in order:
                        need=gs[dst].demand[p]-gs[dst].got[p]
                        if src[0]==dst[0] or need<=EPS or gold[dst[0]]<=EPS:continue
                        if self.route_quotes(route,src,dst,r):links[src].add(dst)
                for src,dests in links.items():
                    demand=sum(max(0.,gs[d].demand[p]-gs[d].got[p]) for d in dests)
                    competition=sum(offer(s) for s,ds in links.items() if ds & dests)
                    # Reachable market only; price reflects pressure, not
                    # future RNG or the unconnected world total.
                    ratio=demand/max(EPS,demand+competition)
                    quoted[src]=.70+.65*ratio
            while True:
                choices=[]
                for dst in order:
                    buyer=dst[0];need=max(0.,gs[dst].demand[p]-gs[dst].got[p])
                    if need<EPS or gold[buyer]<EPS:continue
                    for src in order:
                        seller=src[0];a=gs[src]
                        if seller==buyer or offer(src)<=EPS:continue
                        routeq=self.route_quotes(route,src,dst,r)
                        if not routeq:continue
                        path,_,mids=routeq;bill=self.freight(route,path,buyer,seller,mids)
                        ask=quoted.get(src,.85+.20/(.5+a.supply[p]));total=ask+sum(bill.values())
                        if total>(1.85 if p=='food' else 1.65):continue
                        q=min(need,offer(src),gold[buyer]/total,*(route.res[k] for k in path))
                        if q>EPS:
                            rank=(len(path),total) if self.network_variant=='near' else (total,)
                            choices.append((rank,(buyer-r)%self.c.actors,src,dst,q,ask,path,bill))
                if not choices:break
                _,_,src,dst,q,ask,path,bill=min(choices,key=lambda x:x[:6])
                # Sell only real inventory required by this transaction.
                # Domestic stock-first allocation has already run. Keep
                # remaining strategic inventory and the handling-rate limit.
                g=gs[src];release=max(0.,q-g.supply[p])
                if release>EPS:
                    assert release<=extra(src)+EPS
                    g.reserve[p]-=release;g.stock_draw[p]+=release;g.supply[p]+=release
                    flow[p]+=release
                    if apply:self.stock_sold+=release
                actual=ship(src,dst,p,q,ask,bill,path)
                assert actual>EPS
                if apply:self.network_flows.append((r,src,dst,p,actual,ask,sum(bill.values()),len(path)))
            if apply:
                self.held_back+=sum(min(floor[k],g.supply[p]) for k,g in gs.items())
        # Royalties transfer only on realized oil sold from the specific
        # concession's group, bounded by output and treasury; not new revenue.
        for x in self.licenses:
            t=w.sites[x.site]
            if x.kind!='royalty' or not x.built or not x.ready<=r<=x.end or t.owner!=x.host or not E.active(t) or self.enemy_trade(x.investor,x.host,r):continue
            g=next((g for k,g in gs.items() if k[0]==x.host and any(s.id==x.site for s in g.sites)),None)
            if g is None:continue
            actual=t.geology[x.good]*t.extraction[x.good]*E.condition(t)*t.will
            fraction=min(1.,actual/max(EPS,g.production[x.good]))
            amount=min(gold[x.host],.25*g.exported[x.good]*fraction)
            gold[x.host]-=amount;gold[x.investor]+=amount
            if apply:x.royalty+=amount;self.stats['royalty_paid']+=amount
        if apply:
            self.last_delivery=deliveries
            for i in range(self.c.actors):
                self.commercial_history[i].append(revenues[i]);self.service_history[i].append((services[i],len(service_partners[i])))
        assert abs(sum(gold)-before)<1e-6
        for p in GOODS:assert abs(sum(g.supply[p]+g.got[p] for g in gs.values())-flow[p])<1e-6
        return by,goods,paid,0.,partners

def game(j):
    seed,mp,m,v,stress=j;n=F.SCENARIOS[mp][0]
    s=build(seed,mp,['A']*n,seed%4,'none',rounds=26,cls=NetworkLab,model=m,assurance='certified' if m=='A' else 'trial',
        roster=True,politics=True,firm=True,unified=True,compact=True,intent='baseline',
        maintenance='aggregate' if m=='A' else 'typed',foreign=False,strict=True,return_terms=False,
        operation='denial',standing='secure' if m=='B' else 'finished',contract_policy='priority',stress=stress,network=v)
    if v in ('stockfirst','stockmarket'):s.w.rules=replace(s.w.rules,reserve_order='stock-first')
    s.c=replace(s.c,end_mode='crisis')
    R.FinalCrisis=Collective if m=='B' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h)
    return dict(job=j,history=h,stats=dict(s.stats),scores=z['scores'],winner=winner(z['scores']),length=len(h),crisis=cr.start,
        state=s.network_state,flows=s.network_flows,held=s.held_back,stock_sold=s.stock_sold,market=s.actual_market,contracts=s.delivery_rows,
        compacts=s.compact_trace,denial=s.oprows,roles=s.c.roles,specials=[d for d in z['decisions'] if d['special']],
        roster_error=s.roster_audit(),cap_error=z['cap_error'],stock_error=z['stock_error'])

if __name__=='__main__':
    maps=((741,'developed'),(742,'island_asym'),(743,'maritime'),(744,'eight'),(745,'fuel'))
    js=[(seed,mp,m,v,'none') for seed,mp in maps for m in 'AB' for v in ('base','near','price','nodes','reserve','blend')]
    js += [(seed,mp,m,v,'cut') for seed,mp in maps[1:3] for m in 'AB' for v in ('base','near','price','nodes','reserve','blend')]
    with (Path(__file__).parent/'validated.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
        for i,x in enumerate(pool.map(game,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(i,len(js),x['job'],flush=True)
