"""Complete network bundles, with controls and an equal policy intervention."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_network6'))
from network import *

def gateways(w):
    # Fixed topological gateways, not ownership/score/AI-dependent.
    links=defaultdict(list);out=set()
    for (a,b),(kind,cap) in w.edges.items():
        if kind=='sea':out.update((a,b))
        elif w.sites[a].region!=w.sites[b].region:
            links[E.pair(w.sites[a].region,w.sites[b].region)].append((a,b))
    for es in links.values():
        if len(es)==1:out.update(es[0])
    return frozenset(out)

def selective_gateways(w):
    # One immutable physical gateway per region. Prefer a real sea endpoint,
    # otherwise the site with greatest physical interregional edge capacity.
    # Does not force all traffic through it: alternate actual routes legal.
    rank=defaultdict(lambda:[0.,0.])
    for (a,b),(kind,cap) in w.edges.items():
        if w.sites[a].region==w.sites[b].region and kind!='sea':continue
        for x in (a,b):
            rank[x][int(kind!='sea')]+=cap
    out={}
    for x,(sea,land) in rank.items():
        k=w.sites[x].region;value=(sea>0,sea,land,-x)
        if k not in out or value>out[k][0]:out[k]=(value,x)
    return frozenset(x for _,x in out.values())

class BundleLab(NetworkLab):
    def __init__(self,*a,bundle_variant='R',investment_policy='fixed',**kw):
        self.bundle_variant=bundle_variant;self.investment_policy=investment_policy
        self.gateway_sites=(selective_gateways if bundle_variant in ('M','N') else gateways)(a[1]);self.restrictions={};self.restriction_log=[];self.restriction_pending=[]
        self.link_quotes=[];self.quote_cache={};self.link_orders=[];self.cut_target=None;self.cut_exposure=None
        super().__init__(*a,network='base' if bundle_variant=='R' else 'price',**kw)
    def tick(self,r):
        super().tick(r)
        if self.stress!='targetcut' or not 17<=r<=19:return
        if r==17:
            recent=self.network_state[-3:]
            exposure=[mean(sum(z['imports'][i].values()) for z in recent) for i in range(self.c.actors)]
            i=max(range(self.c.actors),key=lambda i:(exposure[i],-i))
            self.cut_exposure=exposure[i]
            self.cut_target=i if exposure[i]>.05 else None
        if self.cut_target is not None:
            i=self.cut_target
            for k in self.w.edges:
                a,b=(self.w.sites[x].owner for x in k)
                if a>=0 and b>=0 and (a==i)!=(b==i):self.w.edge_factor[k]=0.
    def key(self,w,s):
        if self.bundle_variant not in ('H','S','M','N'):return super().key(w,s)
        if s.id in self.gateway_sites:return (s.owner,s.id)
        seen={s.id};q=[s.id]
        for a in q:
            for b in w.adj[a]:
                t=w.sites[b];k=E.pair(a,b)
                if b not in seen and b not in self.gateway_sites and t.region==s.region and t.owner==s.owner and E.active(t) and E.edge_cap(w,*k,*w.edges[k])>=.25:
                    seen.add(b);q.append(b)
        return (s.owner,min(seen))
    def spot_allowed(self,a,b,p,r):
        return self.restrictions.get((a,b,p),-1)<r
    def restriction_option(self,i,e,r):
        if self.bundle_variant not in ('S','N') or any(a==i and end>=r for (a,b,p),end in self.restrictions.items()):return None
        # Actual last applied spot export, not guessed resource deposits.
        volumes=Counter()
        for rr,src,dst,p,q,ask,fee,dist in self.network_flows:
            if r-2<=rr<=r and src[0]==i and p in ('oil','ore'):
                volumes[dst[0],p]+=q/3
        opts=[]
        for (j,p),q in volumes.items():
            lead=e['by'][j]['score']-e['by'][i]['score']
            if q<.12 or lead<2 or self.pact_active(i,j,r) or self.enemy_trade(i,j,r):continue
            exposed=e['by'][j]['imports'][p]+e['by'][j]['short'][p]
            if exposed<.25:continue
            # finite public valuation, no force or score bonus.
            v=1.0+min(2.,.5*lead)*min(1.,exposed)+.8*min(.6,q)-.65*q
            opts.append(Action(v,1.2,.3,'spot-control',j,p))
        return max(opts,key=lambda a:(a.value,-a.target,a.item)) if opts else None
    def link_preview(self,i,e,r,options):
        ident=(r,i)
        if ident in self.quote_cache:return self.quote_cache[ident]
        opts=[a for a in options if a.kind=='link' and a.target>=0 and self.w.sites[a.target].owner==i and E.active(self.w.sites[a.target]) and a.cost<=e['by'][i]['capacity']+1.5 and a.cash<=self.w.nations[i].gold]
        if not opts:return None
        def rank(a):
            t=self.w.sites[a.target];src=e['keys'].get(t.id);u=0.
            for j in self.w.adj[t.id]:
                dst=e['keys'].get(j)
                if src is None or dst is None or src==dst:continue
                k=E.pair(src,dst);cap=e['edge_limit'].get(k,0.)
                if cap>EPS:u+=e['edge_used'].get(k,0.)/cap
            return u,a.value,-a.target
        a=max(opts,key=rank)
        if rank(a)[0]<=.35:return None
        b,cash,_=self.dry(r);t=self.w.sites[a.target];old=t.link
        try:t.link+=1;z,cash2,_=self.dry(r)
        finally:t.link=old
        dp=[y['power']-x['power'] for x,y in zip(b['by'],z['by'])]
        df=[y['food']-x['food'] for x,y in zip(b['by'],z['by'])]
        dr=[y['ready']-x['ready'] for x,y in zip(b['by'],z['by'])]
        dg=[y-x for x,y in zip(cash,cash2)]
        lead=max((j for j in range(self.c.actors) if j!=i),key=lambda j:e['by'][j]['score'])
        own=1.55*dp[i]+1.2*df[i]+.4*dr[i]+.35*dg[i]
        other=.45*max(0,1.55*dp[lead]+.35*dg[lead])+.15*sum(max(0,1.55*dp[j]) for j in range(self.c.actors) if j not in (lead,i))
        benefit=own-other-.08*a.cost-.07*a.cash
        delta=max(-.7,min(1.5,1.7*benefit))
        q=dict(r=r,i=i,site=a.target,cost=a.cost,cash=a.cash,dp=dp,df=df,dr=dr,dg=dg,own=own,other=other,bonus=delta,lead=lead)
        self.link_quotes.append(q);self.quote_cache[ident]=q
        return q
    def raw(self,i,e,r):
        out=super().raw(i,e,r)
        if self.investment_policy=='adaptive' and r>=6 and (r-6)%4==0 and r+2<=self.c.rounds:
            q=self.link_preview(i,e,r,out)
            if q:out=[replace(a,value=max(0.,a.value+q['bonus'])) if a.kind=='link' and a.target==q['site'] else a for a in out]
        a=self.restriction_option(i,e,r)
        if a:out.append(a)
        return out
    def _plan(self,i,e,r,raw):
        z=super()._plan(i,e,r,raw)
        for a in z[0]:
            if a.kind=='spot-control':self.restriction_pending.append((i,a))
            if a.kind=='link':self.link_orders.append((r,i,a.target,a.cost,a.cash,'direct'))
        for j in z[1]+z[2]:
            a=j.action
            if j.started==r and (a.kind=='link' or a.kind=='facility' and any(q in a.item for q in ('terminal','port'))):
                self.link_orders.append((r,i,a.target,a.cost,a.cash,a.kind))
        return z
    def resolve_orders(self,e,r):
        self.restriction_pending=[]
        old=self.stats['order_spot-control']
        super().resolve_orders(e,r)
        assert self.stats['order_spot-control']-old==len(self.restriction_pending)
        for i,a in self.restriction_pending:
            self.restrictions[i,a.target,a.item]=r+3
            self.restriction_log.append(dict(r=r,i=i,j=a.target,p=a.item,until=r+3,cost=a.cost,cash=a.cash))
        self.restriction_pending=[]
    def _network_market(self,w,r,gs,route,order,gold,apply):
        if self.bundle_variant=='R':return super()._network_market(w,r,gs,route,order,gold,apply)
        assert self.firm and self.c.commerce=='regional'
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
                if self.reserve_until.get(src[0],0)>=r:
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
                        if src[0]==dst[0] or need<=EPS or gold[dst[0]]<=EPS or not self.spot_allowed(src[0],dst[0],p,r):continue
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
                        if seller==buyer or offer(src)<=EPS or not self.spot_allowed(seller,buyer,p,r):continue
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

def game(j,cls=BundleLab):
    seed,mp,m,v,policy,stress,deck=j;n=F.SCENARIOS[mp][0]
    s=build(seed,mp,[deck]*n,seed%4,'none',rounds=26,cls=cls,model=m,assurance='certified' if m=='A' else 'trial',
        roster=True,politics=True,firm=True,unified=True,compact=True,intent='baseline',
        maintenance='aggregate' if m=='A' else 'typed',foreign=False,strict=True,return_terms=False,
        operation='denial',standing='secure' if m=='B' else 'finished',contract_policy='priority',stress=stress,
        bundle_variant=v,investment_policy=policy)
    s.c=replace(s.c,end_mode='crisis');R.FinalCrisis=Collective if m=='B' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h)
    return dict(job=j,history=h,stats=dict(s.stats),scores=z['scores'],winner=winner(z['scores']),length=len(h),crisis=cr.start,
        state=s.network_state,flows=s.network_flows,held=s.held_back,market=s.actual_market,contracts=s.delivery_rows,
        compacts=s.compact_trace,denial=s.oprows,roles=s.c.roles,specials=[d for d in z['decisions'] if d['special']],
        restrictions=s.restriction_log,quotes=s.link_quotes,links=s.link_orders,gateway_count=len(s.gateway_sites),cut_target=s.cut_target,cut_exposure=s.cut_exposure,
        roster_error=s.roster_audit(),cap_error=z['cap_error'],stock_error=z['stock_error'])
if __name__=='__main__':
    maps=((751,'developed'),(752,'island_asym'),(753,'maritime'),(754,'eight'))
    js=[(seed,mp,m,v,pol,'none','A') for seed,mp in maps for m in 'AB' for v in 'RLHS' for pol in ('fixed','adaptive')]
    js += [(seed,mp,m,v,'adaptive','cut','A') for seed,mp in maps[1:3] for m in 'AB' for v in 'RLHS']
    js += [(seed,mp,m,v,'adaptive','none','G') for seed,mp in (maps[0],maps[2]) for m in 'AB' for v in 'RLHS']
    with (Path(__file__).parent/'bundles.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
        for i,x in enumerate(pool.map(game,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(i,len(js),x['job'],len(x['restrictions']),len(x['quotes']),flush=True)
