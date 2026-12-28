"""First statecraft comparison using the existing conserved economic/campaign engine.
All mechanics are fictional abstractions; no production game changes."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_next'))
from campaign_lab import *
import heapq
from collections import defaultdict

@dataclass(frozen=True)
class StateConfig(LabConfig):
    commerce:str='regional' # contracts / hybrid / regional
    expertise:str='none' # none / flat / aligned / specialized
    will_model:str='none' # none / snapshot / accumulated / contextual
    will_strength:float=1.
    will_effect:str='policy' # policy / muster / recovery
    access:str='open' # default direct trade between non-hostile neighbors
    investment:str='adaptive' # adaptive / none
    fee:float=.12

def clip(x):return max(0.,min(1.,x))

class Statecraft(CampaignLab):
    def __init__(self,c,w):
        super().__init__(c,w)
        self.will=[.78]*c.actors;self.strain=[0.]*c.actors
        self.history=defaultdict(list);self.institutions={};self.evidence=Counter()
        self.last_loss=[0.]*c.actors;self.last_gain=[0.]*c.actors
        self.last_war=[0.]*c.actors;self.last_commit=[0.]*c.actors
        self.used_service=Counter();self.war_pairs={};self.rights=set()
        self.market_volume=Counter()
    def route_quotes(self,route,src,dst,r):
        # Weighted paths prefer usable, developed freight links over short but
        # poor links. Transit can span more than one consenting region/nation.
        # Each edge consumes the same shared residual pool used domestically.
        a,b=src[0],dst[0]
        if a==b or self.enemy_trade(a,b,r):return None
        if self.c.access=='rights' and E.pair(a,b) not in self.rights:return None
        owners={a,b}|{m for m in range(self.c.actors) if m not in (a,b)
            and self.transit_active(a,m,r) and self.transit_active(b,m,r)
            and not self.enemy_trade(a,m,r) and not self.enemy_trade(b,m,r)}
        pq=[(0.,src,())];best={}
        while pq:
            cost,x,path=heapq.heappop(pq)
            if x in best:continue
            best[x]=cost
            if x==dst:
                mids=tuple(sorted({k[0] for edge in path for k in edge}-{a,b}))
                return list(path),cost,mids
            for y in route.adj[x]:
                k=E.pair(x,y)
                if y in best or y[0] not in owners or route.res[k]<=EPS:continue
                if x[0]!=y[0] and self.enemy_trade(x[0],y[0],r):continue
                if y[0]==a and x[0]!=a or x[0]==b and y[0]!=b:continue
                if x[0]!=y[0] and x[0] not in (a,b) and y[0] not in (a,b) and not self.transit_active(x[0],y[0],r):continue
                freight=.10+.20/max(.25,route.original[k])
                heapq.heappush(pq,(cost+freight,y,path+(k,)))
        return None
    def market(self,w,r,gs,route,order,gold,apply):
        if self.c.commerce!='regional':return super().market(w,r,gs,route,order,gold,apply)
        by=Counter();goods=Counter();partners=defaultdict(set);paid=0.
        if self.c.diplomacy=='closed':return by,goods,paid,0.,partners
        before=sum(gold);flow0={p:sum(g.supply[p]+g.got[p] for g in gs.values()) for p in GOODS}
        # Recompute routes after saturation; lowest delivered price globally,
        # with rotating buyer tie-breaker. No reserve imports in this first model.
        for p in GOODS:
            while True:
                quotes=[]
                for dst in order:
                    buyer=dst[0];g=gs[dst];need=max(0.,g.demand[p]-g.got[p])
                    if need<EPS or gold[buyer]<EPS:continue
                    for src in order:
                        s=gs[src];seller=src[0]
                        if seller==buyer or s.supply[p]<EPS:continue
                        q=self.route_quotes(route,src,dst,r)
                        if not q:continue
                        path,cost,mids=q
                        ask=.85+.20/(.5+s.supply[p]);fee=self.c.fee*len(mids)
                        total=ask+cost+fee
                        ceiling=1.85 if p=='food' else 1.65
                        if total>ceiling:continue
                        qty=min(need,s.supply[p],gold[buyer]/total,*(route.res[k] for k in path))
                        if qty>EPS:quotes.append((total,(buyer-r)%self.c.actors,src,dst,qty,path,ask,cost,mids))
                if not quotes:break
                total,_,src,dst,qty,path,ask,cost,mids=min(quotes)
                s,g=gs[src],gs[dst];q=route.move(path,qty);assert q>EPS
                s.supply[p]-=q;s.exported[p]+=q;g.got[p]+=q;g.imported[p]+=q
                # Delivered freight charge retained by source/transport operator.
                # Transit fee is explicit transfer, not created money.
                gold[dst[0]]-=q*total;gold[src[0]]+=q*(ask+cost)
                for m in mids:gold[m]+=q*self.c.fee
                by[src[0]]+=q;by[dst[0]]+=q;goods[p]+=q;paid+=q*total
                partners[src[0]].add(dst[0]);partners[dst[0]].add(src[0])
                if apply:
                    self.stats['spot_volume']+=q;self.stats['broker_fees']+=q*self.c.fee*len(mids)
                    self.stats['regional_shipments']+=1;self.market_volume[src[0],dst[0]]+=q
                    if mids:self.stats['spot_transit']+=q
        assert abs(sum(gold)-before)<1e-6
        for p in GOODS:assert abs(sum(g.supply[p]+g.got[p] for g in gs.values())-flow0[p])<1e-6
        return by,goods,paid,0.,partners
    def negotiate(self,r,preview):
        # Same basic contact/peace logic for regional regime, without generating
        # individual contracts. Transit rights are durable agreements, not deals per shipment.
        if self.c.commerce!='regional':super().negotiate(r,preview)
        else:
            pairs={E.pair(self.w.sites[a].owner,self.w.sites[b].owner) for a,b in self.w.edges
              if E.active(self.w.sites[a]) and E.active(self.w.sites[b]) and self.w.sites[a].owner!=self.w.sites[b].owner}
            bs=preview['by']
            for a,b in sorted(pairs):
                k=E.pair(a,b);last=self.w.hostile.get(k,-99)
                if self.c.pact and not self.pact_active(a,b,r) and r-last<=3:
                    if (self.failed[a,b]+self.failed[b,a]>=2 or min(bs[a]['ready'],bs[b]['ready'])<.75) and all(self.failed[x,y]>0 or bs[x]['ready']<.8 or not self.has_objective(x,y) for x,y in ((a,b),(b,a))):
                        self.pacts[k]=r+2;self.stats['ceasefires']+=1;self.clear_pressure(a,b);self.clear_pressure(b,a)
                if self.enemy_trade(a,b,r):continue
                if self.c.access=='rights' and k not in self.rights:
                    # Consent proxy: actual complementary scarcity or a route-service opportunity.
                    mutual=sum(min(bs[a]['short'][p],bs[b]['surplus'][p])+min(bs[b]['short'][p],bs[a]['surplus'][p]) for p in GOODS)
                    if mutual>.15 or self.office_count(a)+self.office_count(b)>1:
                        self.rights.add(k);self.stats['access_agreements']+=1
                if self.c.transit and not self.transit_active(a,b,r) and self.office_count(a)+self.office_count(b)>0:
                    self.transit[k]=r+5;self.stats['transit_agreements']+=1
        if self.c.will_model=='none' or not self.c.pact:return
        for (a,b),last in sorted(self.w.hostile.items()):
            if self.pact_active(a,b,r) or r-last>3:continue
            # Low-will party can offer, but opponent must also accept:
            # current gains, actual hardship, or no active objective.
            wants=[self.will[x]<.48 and self.last_war[x]>=.2 for x in (a,b)]
            if not any(wants):continue
            self.stats['will_offers']+=1
            consent=[wants[k] or self.will[x]<.65 or (not self.has_objective(x,y) and self.last_gain[x]>=0) for k,(x,y) in enumerate(((a,b),(b,a)))]
            if all(consent):
                self.pacts[a,b]=r+3;self.clear_pressure(a,b);self.clear_pressure(b,a)
                self.stats['will_peaces']+=1;self.event(r,'will_peace',a=a,b=b)
            else:self.stats['will_refused']+=1
    def alignment(self,i,e):
        owned=E.owner_sites(self.w,i);regs=self.site_estate[i]
        wanted=[t for t in self.w.sites if t.region in regs]
        land=sum(t.owner==i and E.active(t) for t in wanted)/max(1,len(wanted))
        d=e['by'][i]
        industrial=clip(.55*d['food']+.45*d['power']/max(1.,d['installed']))
        return land,industrial
    def efficiency(self,i,domain,e,r):
        inst=self.institutions.get((i,domain))
        if inst is None or r<inst[1] or self.w.sites[inst[0]].owner!=i or not E.active(self.w.sites[inst[0]]):return 0.
        if self.c.expertise=='flat':return .20
        a,b=self.alignment(i,e)
        # Specific estate channels; no whole-economy modifier. A weakly aligned
        # institution still has expertise and provides some benefit.
        support=a if domain=='military' else b
        competence=min(1.,.5+.10*self.evidence[i,domain])
        return (.08+.20*support)*competence
    def options(self,i,e,r):
        out=super().options(i,e,r);changed=[]
        domains={'mobilize':'military','reinforce':'military','prepare':'military','administer':'civil','stabilize':'civil','repair':'civil','link':'civil'}
        for a in out:
            domain=domains.get(a.kind)
            discount=self.efficiency(i,domain,e,r) if domain else 0.
            # expertise saves planning/coordination cost, not resources used by roster;
            # inherited engine cost is generic command/procurement capacity.
            if discount and self.c.expertise!='specialized':a=replace(a,cost=a.cost*(1-discount))
            if self.c.will_model!='none' and a.kind in ('attack','raid','prepare','blockade'):
                a=replace(a,value=a.value*(1.-.55*max(0.,.78-self.will[i])))
            changed.append(a)
        if self.c.expertise!='none' and self.c.investment!='none':
            for d in ('military','civil'):
                if (i,d) not in self.institutions:
                    # Paid project with initial accessibility, experiential
                    # relevance alters AI value, not a free level bonus.
                    value=2.0+min(3.,.65*self.evidence[i,d])
                    changed.append(Action(value,2.6,.9,'academy',self.w.nations[i].capital,d))
        return changed
    def tick(self,r):
        before={u.id:u.fatigue for u in self.alive()}
        super().tick(r)
        if self.c.will_effect=='recovery' and self.c.will_model!='none':
            for u in self.alive():
                actual=max(0.,before.get(u.id,u.fatigue)-u.fatigue)
                slow=.4*clip((.65-self.will[u.owner])/.4)
                u.fatigue=min(1.,u.fatigue+actual*slow)
                self.stats['recovery_delayed']+=actual*slow
    def resolve_orders(self,e,r):
        plans=[self.choose(i,e,r) for i in range(self.c.actors)]
        clean=[];sizes={u.id:(u.owner,u.size) for u in self.alive()}
        before={t.id:t.owner for t in self.w.sites}
        prior_jobs={id(p) for p in self.deliveries}
        for i,(acts,idle,cash,procure) in enumerate(plans):
            kept=[]
            for a in acts:
                if a.kind=='academy':
                    self.institutions[i,a.item]=(a.target,r+2);self.stats['academy_projects']+=1
                else:
                    kept.append(a)
                    if a.kind in ('mobilize','reinforce','prepare'):self.evidence[i,'military']+=1
                    if a.kind in ('administer','repair','link'):self.evidence[i,'civil']+=1
                    if a.kind in ('mobilize','reinforce','prepare','administer','repair','link','stabilize') and self.efficiency(i,'military' if a.kind in ('mobilize','reinforce','prepare') else 'civil',e,r)>0:
                        self.stats['expert_orders']+=1
            self.last_commit[i]=sum(a.cost for a in acts if a.kind in ('mobilize','reinforce','prepare','attack','raid','blockade'))
            clean.append((kept,idle,cash,procure))
        orig=self.choose;self.choose=lambda i,e,r:clean[i]
        try:ret=super().resolve_orders(e,r)
        finally:self.choose=orig
        if self.c.expertise=='specialized':
            # Real service: earlier completion of already-paid preparation,
            # no extra formation strength, still physically traverses its route.
            for p in self.deliveries:
                if id(p) not in prior_jobs and p.remaining>1 and self.efficiency(p.actor,'military',e,r)>=.13:
                    p.remaining-=1;self.stats['training_days_saved']+=1
            for i,(acts,*_) in enumerate(plans):
                for a in acts:
                    if a.kind=='administer' and self.efficiency(i,'civil',e,r)>=.13:
                        t=self.w.sites[a.target]
                        if t.owner==i and t.integration>1 and self.connected(i,t.id,r,True):
                            t.integration-=1;self.stats['admin_days_saved']+=1
        if self.c.will_effect=='muster' and self.c.will_model!='none':
            for p in self.deliveries:
                if id(p) not in prior_jobs and p.unit<0 and self.will[p.actor]<.55:
                    p.remaining+=1;self.stats['will_muster_delays']+=1
        after={u.id:u.size for u in self.alive()}
        for i in range(self.c.actors):
            self.last_loss[i]=sum(max(0,size-after.get(uid,0)) for uid,(owner,size) in sizes.items() if owner==i)
            gain=sum(before[t.id] not in (-1,i) and t.owner==i for t in self.w.sites)
            loss=sum(before[t.id]==i and t.owner not in (-1,i) for t in self.w.sites)
            self.last_gain[i]=gain-loss
            self.last_war[i]=sum(x['event']=='battle' and i in (x.get('actor'),x.get('defender')) for x in self.turn_events)
        return ret
    def apply_politics(self,e,r):
        super().apply_politics(e,r)
        for i,d in enumerate(e['by']):
            a,b=self.alignment(i,e);own=E.owner_sites(self.w,i)
            regional=mean(t.will for t in own) if own else .4
            welfare=.58*d['food']+.22*clip(d['power']/max(1,d['installed']))+.20*regional
            # Prior checkpoint losses & real commitments relative to economic capacity.
            burden=.14*min(1.,self.last_loss[i])+.06*min(1.,self.last_commit[i]/max(1,d['capacity']))+.06*min(1.,self.last_war[i])
            progress=.10*clip(self.last_gain[i])-.09*clip(-self.last_gain[i])
            # Recover during peace; losses don't get laundered by declaring new wars.
            pressure=max(0.,burden+.13*(1-welfare)-progress)
            recovery=.075 if self.last_war[i]==0 and self.last_commit[i]<.5 else .020
            if self.c.will_model=='contextual':
                # Persistent civilian scarcity also matters in peace; recovery
                # requires actual welfare, not simply cessation of fighting.
                support=mean(self.efficiency(i,domain,e,r) for domain in ('civil','military'))
                pressure=max(0.,burden*(1-.7*support)+.22*(1-d['food'])+.08*(1-welfare)-progress)
                recovery*=clip((welfare-.65)/.25)
            self.strain[i]=clip(self.strain[i]+self.c.will_strength*pressure-recovery)
            target=clip(.35+.50*welfare+.12*a+.08*b+progress-self.c.will_strength*burden)
            if self.c.will_model=='snapshot':self.will[i]=target
            elif self.c.will_model in ('accumulated','contextual'):self.will[i]=clip(.42+.45*welfare+.10*a+.07*b+progress-.60*self.strain[i])
            self.history[i].append((self.will[i],self.strain[i],welfare,self.last_loss[i],self.last_war[i],self.last_gain[i]))

def campaign(job):
    commerce,expert,will,actors,front,seed,strength,posture,*extra=job
    effect=extra[0] if extra else 'policy'
    c=StateConfig(actors=actors,width=3,rounds=24,seed=seed,geography='hex',frontier=front,
       posture=posture,operations='reserve',reserve_selective=True,reserve_duration=99,reserve_lock=True,
       market_model='contract' if commerce=='contracts' else 'hybrid',firm_fraction=.35,claim_mode='conditional',expansion_slots=2,
       combat='footprint',activation='each',formation_posture='line',capture_fraction=.28,routine_discount=.5,
       screen=True,reclaim=True,asset_guard=True,retreat=True,recruiting='regional',
       commerce=commerce,expertise=expert,will_model=will,will_strength=strength,will_effect=effect)
    w=make_hex_world(c);s=Statecraft(c,w);x=run(c,w=w,s=s,trace=True)
    wars=[sum(h[4] for h in s.history[i]) for i in range(actors)]
    return dict(commerce=commerce,expertise=expert,will=will,actors=actors,frontier=front,seed=seed,strength=strength,
      posture='-'.join(posture),score=x['score'],food=x['food'],output=x['output'],trade=x['trade'],battles=x['battles'],captures=x['captures'],
      ceasefires=x['ceasefires'],will_peaces=s.stats['will_peaces'],will_offers=s.stats['will_offers'],will_refused=s.stats['will_refused'],
      will_mean=mean(h[0] for hist in s.history.values() for h in hist),will_min=min(h[0] for hist in s.history.values() for h in hist),
      low_will=sum(h[0]<.48 for hist in s.history.values() for h in hist)/(actors*c.rounds),
      final_strain=mean(s.strain),wars=sum(wars),projects=s.stats['academy_projects'],expert_orders=s.stats['expert_orders'],offers=x['offers'],
      fees=s.stats['broker_fees'],shipments=s.stats['regional_shipments'],arrivals=s.stats['queue_arrived'],access=s.stats['access_agreements'],
      damage=x['peak_damage'],settled=x['settled'],gold=x['wealth'],training_saved=s.stats['training_days_saved'],admin_saved=s.stats['admin_days_saved'],will_effect=effect,will_muster_delays=s.stats['will_muster_delays'],recovery_delayed=s.stats['recovery_delayed'])
def write(name,rows):
    with open(Path(__file__).parent/name,'w',newline='') as f:
        writer=csv.DictWriter(f,fieldnames=list(rows[0]));writer.writeheader();writer.writerows(rows)

def summary(rows,keys,filename):
    groups=defaultdict(list)
    for x in rows:groups[tuple(x[k] for k in keys)].append(x)
    out=[]
    for key,xs in sorted(groups.items()):
        out.append(dict(zip(keys,key))|{'runs':len(xs)}|{k:round(mean(x[k] for x in xs),4) for k,v in xs[0].items() if k not in keys and k!='seed' and isinstance(v,(int,float))})
    write(filename,out)

def main():
    # 3 market x 3 expertise x 4 will x 2 worlds x 4 seed = 288.
    jobs=[]
    for commerce,expert,will,(actors,front),seed in product(('contracts','hybrid','regional'),('none','flat','aligned'),('none','snapshot','accumulated','contextual'),((2,True),(4,False)),range(8100,8104)):
        posture=('aggressive','defender') if actors==2 else ('aggressive','defender','greed','mixed')
        jobs.append((commerce,expert,will,actors,front,seed,1.,posture))
    # Matched sensitivity to accumulated will strength, and more aggressive four-player setting.
    for strength,seed,front,will in product((.5,1.,1.5),range(8120,8128),(False,True),('accumulated','contextual')):
        jobs.append(('regional','aligned',will,4,front,seed,strength,('aggressive','aggressive','defender','greed')))
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(campaign,jobs,chunksize=2))
    write('focused_raw.csv',rows);summary(rows,['commerce','expertise','will','actors','frontier','strength','posture'],'focused_summary.csv')
    print(len(rows),'campaign runs')
if __name__=='__main__':main()
