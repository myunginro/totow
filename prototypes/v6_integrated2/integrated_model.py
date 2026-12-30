"""Shared mechanics for endgame-first candidates. Experimental branch;
avoid modifying the original inherited engines until parity is established.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_endgame2'))
from pilot import *
from integrated import Contract

@dataclass(frozen=True,order=True)
class FirmTerm:
    seller:int;buyer:int;good:str;qty:float;price:float;duration:int=3

class IntegratedModel(EndgameLab):
    def __init__(self,*a,unified=True,firm=True,**kw):
        super().__init__(*a,**kw)
        self.unified=unified;self.firm=firm
        self.sprints=[set() for _ in self.modes];self.subtypes=[];self.firm_log=[]
    def refresh(self,i,raw,e,r):
        # Build uses A's temporary-design base, without additional hand slots.
        old_sprint=self.sprints[i].copy()
        super().refresh(i,raw,e,r)
        self.sprints[i]=set()
        if not self.unified or self.modes[i]!='A':return
        if self.carried[i] in old_sprint:self.sprints[i].add(self.carried[i])
        fresh=(r-2)%self.period==0 and r>=2
        if fresh and ((r-2)//self.period+1)%3==0:
            pool=sorted(self.missions[i]-{self.carried[i]})
            if pool:self.sprints[i].add(self.offer_rng[i].choice(pool))
        self.temp[i].difference_update(self.sprints[i])
        self.subtypes.append(dict(i=i,r=r,contract=sorted(self.temp[i]),sprint=sorted(self.sprints[i]),hold=self.carried[i]))
        assert self.temp[i].isdisjoint(self.sprints[i]) and self.temp[i]|self.sprints[i]==self.missions[i]
    def candidates_for_rd(self,i,raw,e,r):
        out=super().candidates_for_rd(i,raw,e,r)
        if self.unified and self.modes[i]=='A':
            out += [(Sprint(**vars(replace(a,cash=a.cash+.5))),k) for a,k in list(out) if k in self.sprints[i]]
        return out
    def negotiate(self,r,preview):
        super().negotiate(r,preview)
        if not self.firm:return
        terms,consents=self.firm_intents(r,preview)
        self.bind_firm(r,preview,terms,consents)
    def firm_intents(self,r,e):
        # Comparative policy only: buyer proposes short forward coverage for
        # a real shortage or existing import dependency; seller separately
        # accepts on estimated revenue vs strategic cost. Not human consent.
        terms=set();consents=defaultdict(set)
        active=[x for x in self.contracts if not x.cancelled and x.end>=r]
        reserved=Counter()
        for x in active:reserved[x.seller,x.good]+=x.qty
        route=E.Routing(self.w,e['groups'],e['keys'])
        for b in range(self.c.actors):
            if any(x.buyer==b for x in active):continue
            bd=e['by'][b]
            candidates=[]
            for p in GOODS:
                need=bd['short'][p]+bd['imports'][p]
                if need<.25:continue
                for a in range(self.c.actors):
                    if a==b or self.enemy_trade(a,b,r):continue
                    groups=[g for k,g in e['groups'].items() if k[0]==a]
                    available=sum(g.supply[p]+g.exported[p] for g in groups)-reserved[a,p]
                    if available<.20:continue
                    reachable=any(self.route_quotes(route,src,dst,r) for src in e['groups'] if src[0]==a for dst in e['groups'] if dst[0]==b)
                    if not reachable:continue
                    qty=min(need,.6,available);price=1.20
                    if self.w.nations[b].gold<qty*(price+.5):continue
                    candidates.append((qty*(1.+.25*(p=='oil')),FirmTerm(a,b,p,round(qty,5),price)))
            if not candidates:continue
            _,term=max(candidates);terms.add(term);consents[b].add(term)
            seller=term.seller
            # Opponent-leading concern can outweigh trade revenue.
            score=e['by'][b]['score']-e['by'][seller]['score']
            payoff=term.qty*term.price-.05*max(0,score)
            if payoff>.10:consents[seller].add(term)
        return terms,consents
    def bind_firm(self,r,e,terms,consents):
        """Bind only identical bilateral terms, with no seller overcommit,
        no duplicate contracts, validated reachability. Prices exclude carrier
        charges. Physical nondelivery is recorded, not punished as breach;
        discretionary cancellation terms are future work."""
        active=[x for x in self.contracts if not x.cancelled and x.end>=r]
        reserve=Counter();requested=Counter();pairs=Counter();valid=[]
        for x in active:reserve[x.seller,x.good]+=x.qty;pairs[x.seller,x.buyer,x.good]+=1
        route=E.Routing(self.w,e['groups'],e['keys'])
        for t in sorted(set(terms)):
            a,b,p=t.seller,t.buyer,t.good
            reason=None
            if not 0<=a<self.c.actors or not 0<=b<self.c.actors or a==b or p not in GOODS or not 0<t.qty<=3 or not .1<=t.price<=3 or not 1<=t.duration<=6:reason='invalid terms'
            elif t not in consents.get(a,set()) or t not in consents.get(b,set()):reason='no mutual consent'
            elif self.enemy_trade(a,b,r):reason='hostile or sanctioned'
            elif pairs[a,b,p]:reason='duplicate active contract'
            elif not any(self.route_quotes(route,src,dst,r) for src in e['groups'] if src[0]==a for dst in e['groups'] if dst[0]==b):reason='no lawful route'
            if reason:self.firm_log.append(dict(r=r,term=vars(t),status=reason));continue
            requested[a,p]+=t.qty;valid.append(t)
        pair_counts=Counter((t.seller,t.buyer,t.good) for t in valid)
        for t in valid:
            a,b,p=t.seller,t.buyer,t.good
            available=sum(g.supply[p]+g.exported[p] for k,g in e['groups'].items() if k[0]==a)
            if requested[a,p]+reserve[a,p]>available+1e-5:status='seller overcommit'
            elif pair_counts[a,b,p]>1:status='conflicting simultaneous terms'
            else:
                con=Contract(self.next_contract,a,b,p,t.qty,t.price,r,r+t.duration-1)
                self.next_contract+=1;self.contracts.append(con);status='bound';self.stats['firm_accepted']+=1
            self.firm_log.append(dict(r=r,term=vars(t),status=status))
    def market(self,w,r,gs,route,order,gold,apply):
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
            left=x.qty
            if not self.enemy_trade(x.seller,x.buyer,r):
                for dst in [k for k in order if k[0]==x.buyer]:
                    for src in [k for k in order if k[0]==x.seller]:
                        if left<=EPS:break
                        routeq=self.route_quotes(route,src,dst,r)
                        if not routeq:continue
                        path,_,mids=routeq;bill=self.freight(route,path,x.buyer,x.seller,mids)
                        left-=ship(src,dst,x.good,left,x.price,bill,path,firm=True)
            if apply:
                actual=x.qty-left;x.promised+=x.qty;x.delivered+=actual
                self.stats['promised']+=x.qty;self.stats['delivered']+=actual
        for p in GOODS:
            while True:
                choices=[]
                for dst in order:
                    buyer=dst[0];need=max(0.,gs[dst].demand[p]-gs[dst].got[p])
                    if need<EPS or gold[buyer]<EPS:continue
                    for src in order:
                        seller=src[0];a=gs[src]
                        if seller==buyer or a.supply[p]<=EPS:continue
                        routeq=self.route_quotes(route,src,dst,r)
                        if not routeq:continue
                        path,_,mids=routeq;bill=self.freight(route,path,buyer,seller,mids)
                        ask=.85+.20/(.5+a.supply[p]);total=ask+sum(bill.values())
                        if total>(1.85 if p=='food' else 1.65):continue
                        q=min(need,a.supply[p],gold[buyer]/total,*(route.res[k] for k in path))
                        if q>EPS:choices.append((total,(buyer-r)%self.c.actors,src,dst,q,ask,path,bill))
                if not choices:break
                _,_,src,dst,q,ask,path,bill=min(choices,key=lambda x:x[:6])
                assert ship(src,dst,p,q,ask,bill,path)>EPS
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
