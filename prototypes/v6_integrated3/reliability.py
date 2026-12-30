"""Evidence-based firm terms and performance-linked access-for-peace.
Research only: no new money, stock, support point or arbitrary peace bonus.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_integrated2'))
from accords import *

class Reliability(CompactCandidate):
    def __init__(self,*a,assurance='priority',**kw):
        super().__init__(*a,**kw)
        self.assurance=assurance # priority, certified, trial
        self.delivery_rows=[];self.assurance_rows=[];self.compact_ids={}
        self.probe_id=None;self.probe_result=None;self.provisional={}
    def probe_term(self,r,t):
        """Exact physical dry run of the proposed current checkpoint,
        including all existing contracts and domestic allocations.
        Roll back contracts/pact and do not apply the economy."""
        a,b=t.seller,t.buyer;k=E.pair(a,b);old=self.pacts.get(k)
        temp=Contract(self.next_contract,a,b,t.good,t.qty,t.price,r,r+t.duration-1)
        self.pacts[k]=max(old or 0,r+t.duration-1)
        self.contracts.append(temp);self.probe_id=temp.id;self.probe_result=None
        try:
            with self.economic_access():E.economic(self.w,r,False,self)
            return self.probe_result
        finally:
            self.contracts.pop();self.probe_id=None
            if old is None:self.pacts.pop(k,None)
            else:self.pacts[k]=old
    def bind_compact(self,r,e,t,consents):
        if self.assurance=='priority':
            old=len(self.contracts);ok=super().bind_compact(r,e,t,consents)
            if ok:self.compact_ids[self.contracts[old].id]=vars(t)
            return ok
        a,b=t.seller,t.buyer
        if t not in consents.get(a,set()) or t not in consents.get(b,set()):
            return super().bind_compact(r,e,t,consents)
        # Guard all inputs before dry run (same domain as inherited rules).
        if not (0<=a<self.c.actors and 0<=b<self.c.actors and a!=b and t.good in GOODS and 0<t.qty<=1.5 and .1<=t.price<=3 and 1<=t.duration<=6):
            return super().bind_compact(r,e,t,consents)
        q=self.probe_term(r,t)
        if not q or q['actual']<.5*t.qty-EPS:
            self.assurance_rows.append(dict(r=r,term=vars(t),status='not certified',forecast=q))
            self.compact_trace.append((r,vars(t),'not certified'));return False
        old=len(self.contracts);k=E.pair(a,b);prior=self.pacts.get(k,-1)
        ok=super().bind_compact(r,e,t,consents)
        if ok:
            x=self.contracts[old];self.compact_ids[x.id]=vars(t)
            if self.assurance=='trial' and t.duration>2:
                # Parties agreed to a two-checkpoint probation, not an
                # unpredictable breach. Existing longer treaties unaffected.
                trial_end=r+1;self.pacts[k]=max(prior,trial_end)
                self.provisional[x.id]=dict(pair=k,trial=trial_end,end=x.end,qty=t.qty,state='trial')
            self.assurance_rows.append(dict(r=r,term=vars(t),status='certified',forecast=q,id=x.id))
        return ok
    def negotiate(self,r,e):
        # The prior checkpoint's real deliveries determine extension.
        # If trial fails, the term's pre-agreed sunset applies; no surprise
        # cancellation or double treaty removal. Another separate pact may
        # still be active. All parties saw the probation conditions.
        for cid,p in sorted(self.provisional.items()):
            if p['state']!='trial' or r>p['trial']+1:continue
            x=next(z for z in self.contracts if z.id==cid)
            if x.delivered>=.75*p['qty']-EPS:
                self.pacts[p['pair']]=max(self.pacts.get(p['pair'],-1),p['end'])
                p['state']='extended';self.assurance_rows.append(dict(r=r,id=cid,status='extended',actual=x.delivered))
            elif r==p['trial']+1:
                p['state']='expired';x.cancelled=True
                self.assurance_rows.append(dict(r=r,id=cid,status='trial lapsed',actual=x.delivered))
        super().negotiate(r,e)
    def goal_progress(self,g):
        base=super().goal_progress(g)
        if g.kind!='access':return base
        # ONLY paid delivered oil from the named rival under a currently
        # live access compact, no ordinary imports or paper signature.
        # Goal did not request provenance from a single site for this type;
        # exact capture still checked by base.
        actual=sum(x.delivered for x in self.contracts if x.id in self.compact_ids and not x.cancelled
                   and x.buyer==g.actor and x.seller==g.opponent and x.good=='oil'
                   and x.start>=g.start and x.start<=self.current_round<=x.end)
        return max(base,min(1.,(g.delivered+actual)/2.))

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
