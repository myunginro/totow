"""Consent-based multiplayer suffix replay, same private orders through R11.
Only mutually accepted explicit terms take effect at R12. No resources are
created, no cash transfer until actual delivery by inherited trade engine.
Terms may be rejected for real constraints. Not production diplomacy."""
from live import *
from integrated import Contract
import shutil,sys
class AccordLive(Live):
    def __init__(self,*a,accords=None,legacy=False,**kw):
        super().__init__(*a,**kw);self.accords=accords or {};self.accord_log=[];self.ids={};self.legacy=legacy
    def negotiate(self,r,preview):
        if r==12:
            # All proposals declared simultaneously; deterministic, no first-
            # come priority. Mutual terms only; reject oversubscribed seller.
            agreed=[]
            for i,terms in self.accords.items():
                for term in terms:
                    p=term.split(':')
                    if len(p) not in (4,6):continue
                    a,b=map(int,p[1:3])
                    if i!=a or b==a or b not in self.accords or term not in self.accords[b]:continue
                    agreed.append((term,p,a,b))
            for term,p,a,b in agreed:
                if p[0]!='pact':continue
                end=r+int(p[3])-1
                self.pacts[E.pair(a,b)]=max(self.pacts.get(E.pair(a,b),-1),end)
                self.clear_pressure(a,b);self.clear_pressure(b,a)
                self.accord_log.append(dict(term=term,status='accepted',end=end))
            route=E.Routing(self.w,preview['groups'],preview['keys'])
            active=[x for x in self.contracts if not x.cancelled and x.end>=r]
            reserved=Counter()
            for x in active:reserved[x.seller,x.good]+=x.qty
            requests=Counter()
            for term,p,a,b in agreed:
                if p[0]=='oil':requests[a,p[0]]+=float(p[3])
            for term,p,a,b in agreed:
                if p[0]!='oil':continue
                good=p[0];qty,price=float(p[3]),float(p[4]);duration=int(p[5]);reason=None
                if self.enemy_trade(a,b,r):reason='hostile/sanctioned trade'
                elif any(x.seller==a and x.buyer==b and x.good==good for x in active):reason='existing oil contract'
                elif preview['by'][a]['prod'][good]-preview['by'][a]['demand'][good]-reserved[a,good]+EPS<requests[a,good]:reason='aggregate committed surplus insufficient'
                elif self.w.nations[b].gold+EPS<qty*price:reason='buyer cannot pay first delivery'
                elif not any((self.route_between(route,s,d,r)[0] is not None if self.legacy else self.route_quotes(route,s,d,r)) for s in preview['groups'] if s[0]==a for d in preview['groups'] if d[0]==b):reason='no accessible route'
                if reason:self.accord_log.append(dict(term=term,status='rejected',reason=reason));continue
                con=Contract(self.next_contract,a,b,good,qty,price,r,r+duration-1,False)
                self.next_contract+=1;self.contracts.append(con);active.append(con);self.ids[term]=con.id
                self.accord_log.append(dict(term=term,status='accepted',contract=con.id))
        super().negotiate(r,preview)
    def market(self,w,r,gs,route,order,gold,apply):
        # The inherited regional market supersedes legacy Contract handling.
        # Route ONLY consented firm contracts first, using the exact regional
        # route/fee logic; then residual regional spot market, same ledgers.
        live=[x for x in self.contracts if x.id in self.ids.values() and not x.cancelled and x.start<=r<=x.end]
        if not live or self.legacy:return super().market(w,r,gs,route,order,gold,apply)
        before=sum(gold);flow={p:sum(g.supply[p]+g.got[p] for g in gs.values()) for p in GOODS}
        by=Counter();goods=Counter();partners=defaultdict(set);paid=0.;delivery=Counter();revenues=Counter();services=Counter();service_partners=defaultdict(set)
        for con in sorted(live,key=lambda x:((x.buyer-r)%self.c.actors,x.id)):
            remain=con.qty;actual=0.;p=con.good
            if not self.enemy_trade(con.seller,con.buyer,r):
                for dst in [k for k in order if k[0]==con.buyer]:
                    for src in [k for k in order if k[0]==con.seller]:
                        if remain<=EPS:break
                        a,b=gs[src],gs[dst];qroute=self.route_quotes(route,src,dst,r)
                        if not qroute:continue
                        path,_,mids=qroute;bill=self.freight(route,path,con.buyer,con.seller,mids);total=con.price+sum(bill.values())
                        q=route.move(path,min(remain,a.supply[p],max(0,b.demand[p]-b.got[p]),gold[con.buyer]/max(EPS,total)))
                        if q<=EPS:continue
                        a.supply[p]-=q;a.exported[p]+=q;b.got[p]+=q;b.imported[p]+=q
                        gold[con.buyer]-=q*total;gold[con.seller]+=q*con.price
                        for op,fee in bill.items():
                            gold[op]+=q*fee
                            if op not in (con.seller,con.buyer):revenues[op]+=q*fee
                        by[con.seller]+=q;by[con.buyer]+=q;goods[p]+=q;paid+=q*total
                        partners[con.seller].add(con.buyer);partners[con.buyer].add(con.seller)
                        remain-=q;actual+=q;delivery[con.seller,con.buyer,p]+=q
                        if apply:
                            self.market_volume[con.seller,con.buyer]+=q
                            self.stats['firm_volume']+=q;self.stats['regional_shipments']+=1
                            for op,fee in bill.items():
                                self.leg_revenue[op]+=q*fee
                                if op not in (con.seller,con.buyer):
                                    self.carrier_by[op]+=q;self.stats['broker_fees']+=q*fee
                                    services[op]+=q/max(1,sum(o not in (con.seller,con.buyer) for o in bill))
                                    service_partners[op].update((con.seller,con.buyer))
            if apply:con.delivered+=actual;con.promised+=con.qty;self.stats['promised']+=con.qty;self.stats['delivered']+=actual
        assert abs(sum(gold)-before)<1e-6
        for p in GOODS:assert abs(sum(g.supply[p]+g.got[p] for g in gs.values())-flow[p])<1e-6
        by2,goods2,paid2,denied,partners2=super().market(w,r,gs,route,order,gold,apply)
        if apply:
            self.last_delivery.update(delivery)
            for i in range(self.c.actors):
                self.commercial_history[i][-1]+=revenues[i]
                vol,peers=self.service_history[i][-1];self.service_history[i][-1]=(vol+services[i],max(peers,len(service_partners[i])))
        for k,p in partners2.items():partners[k].update(p)
        return by+by2,goods+goods2,paid+paid2,denied,partners
def main():
    src=ROOT/'runs'/'multi_parallel';pact_only='--pact-only' in sys.argv;legacy='--legacy' in sys.argv;dst=Path(sys.argv[sys.argv.index('--output')+1]) if '--output' in sys.argv else ROOT/'runs'/('accord_pact_only' if pact_only else 'accord_verified' if legacy else 'accord_physical')
    original=json.loads((src/'outcome.json').read_text())
    accords={}
    for r in (1,2,5,8,11):
        for i in range(4):
            a=next(x for x in original['answers'] if x['i']==i and x['r']==r);d=dst/f'r{r}_p{i}';d.mkdir(parents=True,exist_ok=True);(d/'reply.json').write_text(json.dumps({k:v for k,v in a.items() if k not in ('i','r')}))
            if r==11:accords[i]=[x for x in a.get('accords',[]) if not pact_only or x.startswith('pact:')]
    s=build(571,'developed',list('ABAB'),0,'none',rounds=14,cls=AccordLive,controlled=tuple(range(4)),directory=dst,checkpoints=(1,2,5,8,11),accords=accords,legacy=legacy)
    h,s,_=run_reference(s.c,s.w,s);z=result(s,h)
    assert z['history'][:11]==original['history'][:11]
    for a in s.accord_log:
        if 'contract' in a:
            con=next(x for x in s.contracts if x.id==a['contract']);a.update(delivered=con.delivered,promised=con.promised,price=con.price,payment=con.price*con.delivered)
    z.update(accords=accords,accord_log=s.accord_log,original_scores=original['scores'],original_power=original['power'])
    (dst/'outcome.json').write_text(json.dumps(z,indent=1));print(json.dumps(dict(accords=accords,log=s.accord_log,scores=z['scores'],original=original['scores']),indent=1))
if __name__=='__main__':main()
