"""Controlled civil-economy mechanisms using the conserved V6 economy.
Fixtures isolate voluntary transit, paid administration and estate support.
No arbitrary score grants, no production game changes."""
from campaign_lab import *

@dataclass(frozen=True)
class CivilConfig(StrategyConfig):
    service_fee:float=.18
    service_capacity:float=1.5
    fee_ceiling:float=1.5
    civil_project:str='industry'
    estate_rule:str='none'

class Merchant(Strategy):
    def market(self,w,r,gs,route,order,gold,apply):
        remaining={i:self.c.service_capacity*(1+self.office_count(i)) for i in range(self.c.actors)}
        by=Counter();goods=Counter();paid=0.;denied=0.;partners=defaultdict(set)
        # Fixed contracts used as a controlled demand; no purchase above buyer's
        # reservation price, no goods reexport or fake gross turnover.
        for con in sorted(self.contracts,key=lambda x:x.id):
            if con.cancelled or not con.start<=r<=con.end or self.enemy_trade(con.seller,con.buyer,r):continue
            left=con.qty;delivered=0.
            for dst in [k for k in order if k[0]==con.buyer]:
                g=gs[dst];need=max(0,g.demand[con.good]-g.got[con.good])
                for src in [k for k in order if k[0]==con.seller]:
                    if left<=EPS or need<=EPS:break
                    s=gs[src];path,mid=self.route_between(route,src,dst,r)
                    if path is None:continue
                    price=con.price;fee=self.c.service_fee*price if mid is not None else 0.
                    if price+fee>self.c.fee_ceiling:continue
                    cap=remaining[mid] if mid is not None else float('inf')
                    q=route.move(path,min(left,need,s.supply[con.good],gold[con.buyer]/(price+fee),cap))
                    if q<=EPS:continue
                    s.supply[con.good]-=q;s.exported[con.good]+=q;g.got[con.good]+=q;g.imported[con.good]+=q
                    gold[con.seller]+=q*price;gold[con.buyer]-=q*(price+fee)
                    if mid is not None:
                        remaining[mid]-=q;gold[mid]+=q*fee
                        if apply:
                            self.stats['service_fee']+=q*fee;self.stats['service_volume']+=q
                    by[con.buyer]+=q;by[con.seller]+=q;goods[con.good]+=q;paid+=q*(price+fee)
                    partners[con.buyer].add(con.seller);partners[con.seller].add(con.buyer)
                    left-=q;need-=q;delivered+=q
            if apply:
                con.promised+=con.qty;con.delivered+=delivered;self.stats['promised']+=con.qty;self.stats['delivered']+=delivered
        return by,goods,paid,denied,partners

def merchant_case(seed,project,fee,cap,bypass):
    c=CivilConfig(actors=3,width=3,frontier=True,topology='continental',seed=seed,rounds=12,market_model='contract',pact=False,war=False,
        service_fee=fee,service_capacity=cap,civil_project=project)
    w=E.make_world(erules(c));s=Merchant(c,w);s.units=[];s.sync_forces()
    for t in w.sites:
        t.factories=0;t.recipes={};t.link=1;t.warehouse=0;t.stock=E.vec();t.extraction={p:1. for p in GOODS}
        t.geology['food']=2.2;t.geology['ore']=2.2;t.geology['oil']=4. if t.owner==2 else .02
    buyer=w.sites[w.nations[0].capital];buyer.factories=3;buyer.recipes={'standard':3}
    for n in w.nations:n.gold+=6
    s.transit[0,1]=12;s.transit[1,2]=12
    s.office[w.nations[1].capital]=0
    for ni in (0,2):w.sites[w.nations[ni].capital].coast=True
    if bypass:
        k=E.pair(w.nations[0].capital,w.nations[2].capital);w.edges[k]=('sea',3.)
        w.adj[k[0]].append(k[1]);w.adj[k[1]].append(k[0])
    s.contracts=[Contract(0,2,0,'oil',2.5,1.,1,12)];s.next_contract=1
    # Broker chooses equal priced rival capital projects, then can reinvest via
    # existing economic candidates. Other actors held fixed to isolate service.
    def script(sys,i,e,r):
        if i!=1:return []
        loc=w.nations[1].capital
        if r==1:return [Action(20,2.6,.9,'office' if project=='service' else 'industry',loc)]
        return [Action(v,cost,cash,k,t,p) for v,cost,cash,t,k,p in E.candidates(w,w.nations[i],e,r) if k in ('industry','extract','link','warehouse')]
    s.script=script
    # Keep exogenous set of contracts/transit permissions, isolate the fee choice.
    s.negotiate=lambda *args:None
    x=run(c,w=w,s=s,trace=True)
    return dict(seed=seed,project=project,fee=fee,cap=cap,bypass=bypass,service_volume=s.stats['service_volume'],fees=s.stats['service_fee'],
        delivery=x['delivery_rate'],broker_standing=x['scores'][1],broker_gold=w.nations[1].gold,buyer_standing=x['scores'][0],
        buyer_output=sum(h['powers'][0] for h in x['history']),seller_gold=w.nations[2].gold,broker_industry=w.nations[1].counts['industry'])

class Institutions(Strategy):
    def __init__(self,c,w):
        self.institution={};self.supported=set();super().__init__(c,w)
    def resolve_orders(self,e,r):
        plans=[self.choose(i,e,r) for i in range(self.c.actors)];clean=[]
        for i,(acts,idle,cash,procure) in enumerate(plans):
            kept=[]
            for a in acts:
                if a.kind=='institution':
                    if w_owned(self.w,i,a.target) and i not in self.institution:
                        self.institution[i]=(a.target,r+2);self.stats['institutions']+=1
                else:kept.append(a)
            clean.append((kept,idle,cash,procure))
        orig=self.choose;self.choose=lambda i,e,r:clean[i]
        try:return super().resolve_orders(e,r)
        finally:self.choose=orig
    def tick(self,r):
        super().tick(r)
        # One administered site per active institution. Cooperation is a
        # voluntary paid service, not free gold or diplomatic influence points.
        for i,(site,ready) in self.institution.items():
            if r<ready or not w_owned(self.w,i,site) or not E.active(self.w.sites[site]):continue
            own=[t for t in self.w.sites if t.owner==i and t.integration>0 and self.connected(i,t.id,r,True)]
            if own:
                t=max(own,key=lambda t:(t.integration,t.factories,-t.id));t.integration=max(0,t.integration-1);self.stats['domestic_support']+=1
            elif self.c.civil_project=='shared':
                # In the fixture partner has offered a paid one-use-per-turn
                # service. It accepts only while it has actual integration need.
                partner=(i+1)%self.c.actors;n=self.w.nations[partner]
                targets=[t for t in self.w.sites if t.owner==partner and t.integration>0 and self.connected(partner,t.id,r,True)]
                if targets and n.gold>=.6 and self.pact_active(i,partner,r):
                    t=max(targets,key=lambda t:(t.integration,t.factories,-t.id))
                    total=sum(n.gold for n in self.w.nations)
                    n.gold-=.6;self.w.nations[i].gold+=.6
                    assert abs(sum(n.gold for n in self.w.nations)-total)<1e-7
                    t.integration=max(0,t.integration-1);self.stats['foreign_support']+=1
            # Estate endorsement depends on a real asset choice. The alternative
            # grants no blanket penalty; it forgoes one distinct service.
            if self.c.estate_rule=='conditional' and i not in self.supported:
                t=self.w.sites[site]
                if t.link>=2:
                    self.supported.add(i);self.stats['estate_support']+=1
                    # A constituency endorses administration at one eligible
                    # region, not a resource transfer or generic +VP.
                    targets=[u for u in self.w.sites if u.owner==i and u.integration>0 and self.connected(i,u.id,r,True)]
                    if targets:max(targets,key=lambda u:u.integration).integration-=1

def w_owned(w,i,site):return site>=0 and w.sites[site].owner==i
def institution_case(seed,project,estate,contact):
    c=CivilConfig(actors=3,width=3,frontier=True,topology='continental',seed=seed,rounds=12,market_model='hybrid',pact=False,war=False,
        civil_project=project,estate_rule=estate)
    w=E.make_world(erules(c));s=Institutions(c,w);s.units=[];s.sync_forces()
    # Pair regional assets and a political need; delay longer than default to
    # diagnose useful administrative timing. All alternatives same endowments.
    for i in (0,1):
        choices=[t for t in w.sites if t.owner==i and t.id!=w.nations[i].capital]
        for t in choices[:2]:
            t.integration=7 if i==1 else 5;t.will=.75;t.factories=1;t.recipes={'standard':1};t.link=1
    if contact:s.pacts[0,1]=12
    def script(sys,i,e,r):
        if i!=0:return []
        loc=w.nations[0].capital
        if r==1:return [Action(20,2.6,.9,'institution' if project in ('domestic','shared') else 'industry',loc)]
        if r==2 and estate=='conditional':
            return [Action(20,2.6,.9,'link',loc),Action(3,2.6,.9,'industry',loc)] if project in ('domestic','shared') else [Action(20,2.6,.9,'industry',loc)]
        return []
    s.script=script;s.negotiate=lambda *a:None
    x=run(c,w=w,s=s,trace=True)
    return dict(seed=seed,project=project,estate=estate,contact=contact,domestic=s.stats['domestic_support'],foreign=s.stats['foreign_support'],
        endorsement=s.stats['estate_support'],own_score=x['scores'][0],partner_score=x['scores'][1],
        own_output=sum(h['powers'][0] for h in x['history']),partner_output=sum(h['powers'][1] for h in x['history']),
        provider_gold=w.nations[0].gold,partner_gold=w.nations[1].gold)
def main():
    rows=[merchant_case(*x) for x in product(range(68000,68012),('service','industry'),(.10,.35,.65),(.5,1.5),(False,True))]
    write('merchant_raw.csv',rows)
    summary=[]
    for p,f,cap,b in product(('service','industry'),(.10,.35,.65),(.5,1.5),(False,True)):
        xs=[x for x in rows if (x['project'],x['fee'],x['cap'],x['bypass'])==(p,f,cap,b)]
        summary.append(dict(project=p,fee=f,cap=cap,bypass=b,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in ('service_volume','fees','delivery','broker_standing','broker_gold','buyer_standing','buyer_output','seller_gold','broker_industry')}))
    write('merchant_summary.csv',summary)
    ins=[institution_case(*x) for x in product(range(69000,69016),('industry','domestic','shared'),('none','conditional'),(False,True))]
    write('institutions_raw.csv',ins)
    summ=[]
    for p,e,c in product(('industry','domestic','shared'),('none','conditional'),(False,True)):
        xs=[x for x in ins if (x['project'],x['estate'],x['contact'])==(p,e,c)]
        summ.append(dict(project=p,estate=e,contact=c,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in ('domestic','foreign','endorsement','own_score','partner_score','own_output','partner_output','provider_gold','partner_gold')}))
    write('institutions_summary.csv',summ)
    print('merchant',len(rows),'institutions',len(ins))
if __name__=='__main__':main()
