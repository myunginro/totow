"""Experimental V6 coupled campaign variants. Fictional game rules only.
Retains conserved economy; uses territory movement and local hex proxy, not
fully persisted global footprints. No production code changes."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_formations'))
from integrated_formations import *
from formation import profile
from dataclasses import dataclass
from collections import deque
from itertools import product
from concurrent.futures import ProcessPoolExecutor
from statistics import mean
import csv

@dataclass(frozen=True)
class LabConfig(FormationConfig):
    screen:bool=False
    reclaim:bool=False
    asset_guard:bool=False
    retreat:bool=False
    rout_threshold:float=.40
    fort_factor:float=1.
    policy_model:str='legacy'
    recruiting:str='instant' # instant legacy, regional
    muster_delay:int=2
    opening_forces:str='normal'
    opening_grace:int=0
    campaign_cost:float=.75

@dataclass
class Delivery:
    actor:int; component:str; hub:int; site:int; target:int; unit:int; remaining:int

def owned_path(w,actor,src,dst):
    if min(src,dst)<0:return []
    if any(w.sites[x].owner!=actor or not E.active(w.sites[x]) for x in (src,dst)):return []
    q=deque([src]);prev={src:None}
    while q:
        a=q.popleft()
        if a==dst:
            p=[]
            while a is not None:p.append(a);a=prev[a]
            return p[::-1]
        for b in sorted(w.adj[a]):
            k=E.pair(a,b)
            if b in prev or w.sites[b].owner!=actor or not E.active(w.sites[b]) or w.edges[k][0]!='land' or E.edge_cap(w,*k,*w.edges[k])<.25:continue
            prev[b]=a;q.append(b)
    return []

class CampaignLab(FormationSystems):
    def __init__(self,c,w):
        self.cohesion={};self.exploit=set();self.lost={};self.deliveries=[];self.used_screen=set()
        super().__init__(c,w)
        if c.opening_forces!='normal':
            for i in range(c.actors):
                us=[u for u in self.alive(i) if u.domain=='land']
                if not us:continue
                if c.opening_forces in ('capital-line','front-line'):
                    for u in us[1:]:u.size=0.
                    us[0].size=1.5
                if c.opening_forces in ('capital-line','capital-two'):
                    for u in us:u.site=w.nations[i].capital
                if c.opening_forces=='capital-two':
                    for u in us:u.kind='line';self.compositions[u.id]=normalize(RECIPES['line'],1.)
            self.sync_forces()
    def spawn(self,owner,kind,site,size,r):
        u=super().spawn(owner,kind,site,size,r);self.cohesion[u.id]=1.
        return u
    def hub(self,i,target):
        sites=[s.id for s in E.owner_sites(self.w,i) if E.active(s) and (s.id==self.w.nations[i].capital or (s.factories>0 and s.link>0))]
        paths=[owned_path(self.w,i,s,target) for s in sites]
        paths=[p for p in paths if p]
        return min(paths,key=lambda p:(len(p),p[0]))[0] if paths else None
    def options(self,i,e,r):
        out=super().options(i,e,r);policy=self.c.posture[i] if self.c.posture else 'mixed'
        if self.c.policy_model=='committed':
            # Test distinct investments, not permanent combat/stat boosts.
            # Once contact is visible, greed can react; defenders may counterattack.
            threat=sum(self.perceived_threat(i,r).values())
            contact=any(self.w.sites[j].owner not in (-1,i) for s in E.owner_sites(self.w,i) for j in self.w.adj[s.id])
            changed=[]
            for a in out:
                v=a.value
                if policy=='greed':
                    if a.kind in ('industry','extract','link','warehouse','settle','charter','survey'):v*=1.35
                    if a.kind in ('mobilize','reinforce','fort','reserve','entrench') and not threat:v*=.40
                    if a.kind in ('prepare','attack','raid') and not threat:v*=.35
                elif policy=='defender':
                    if a.kind in ('fort','reserve','entrench','mobilize','reinforce') and contact:v*=1.30
                    if a.kind in ('prepare','attack','raid') and not threat:v*=.40
                elif policy=='aggressive':
                    if a.kind in ('mobilize','reinforce','prepare','attack','deploy'):v*=1.18
                changed.append(replace(a,value=v))
            out=changed
        if self.c.asset_guard:
            # Value actual exposed high-throughput assets, not every border hex.
            def asset(t):return .9*t.factories+.4*t.link
            owned=E.owner_sites(self.w,i)
            exposed=[t for t in owned if any(self.w.sites[j].owner not in (-1,i) for j in self.w.adj[t.id])]
            best=max((asset(t) for t in exposed),default=0.)
            revised=[]
            for a in out:
                if a.kind=='fort' and a.target>=0:
                    t=self.w.sites[a.target]
                    if asset(t)<best*.65:continue
                if a.kind=='deploy' and policy=='defender':
                    u=self.next_unit_by_id(a.unit)
                    if u and a.target>=0:
                        delta=asset(self.w.sites[a.target])-asset(self.w.sites[u.site])
                        a=replace(a,value=a.value+.5*delta)
                revised.append(a)
            out=revised
        if self.c.reclaim and self.c.war:
            for u in self.alive(i):
                if u.domain!='land' or self.readiness(u,e,r)<.35:continue
                for j in self.w.adj[u.site]:
                    t=self.w.sites[j]
                    if t.owner in (-1,i) or self.lost.get((i,j),-99)<r-3 or not self.targetable(u,j) or self.pact_active(i,t.owner,r):continue
                    # Counterattack during integration. Only a prior ready reserve
                    # can skip the preparation step, still pays an actual order.
                    ready=self.reserve_ready.get(u.id,(999,-1))
                    value=2.0+.65*self.public_value(i,t,e,r)
                    if ready[0]<=r<=ready[1]:
                        out.append(Action(value+1,3.3*self.c.campaign_cost,.55,'attack',j,'counter',u.id))
                    elif u.objective==j and u.prepared_at<r:
                        out.append(Action(value+.7,3.3*self.c.campaign_cost,.55,'attack',j,'',u.id))
                    elif u.objective<0:
                        out.append(Action(value,2.2*self.c.campaign_cost,.3,'prepare',j,'capture',u.id))
        if self.c.recruiting=='regional':
            pending=[p for p in self.deliveries if p.actor==i]
            # Same national procurement costs; local hub and connection
            # requirements. Cap work in flight, not a second manpower drain.
            out=[a for a in out if a.kind not in ('mobilize','reinforce') or
                 (len(pending)<2 and self.hub(i,a.target) is not None and
                  not any(p.unit==a.unit and a.unit>=0 for p in pending))]
        if self.c.retreat:
            # Explicit optional exploitation alternative has extra capacity/cash.
            for a in list(out):
                if a.kind=='attack' and a.unit>=0:
                    u=self.next_unit_by_id(a.unit)
                    if u and u.domain=='land':
                        mobility=profile(self.comp(u))['mobility']
                        if mobility>=1 and self.readiness(u,e,r)>.55:
                            out.append(replace(a,item='exploit',value=a.value+.25+.35*(mobility-1),cost=a.cost+.35,cash=a.cash+.12))
        if r<=self.c.opening_grace:out=[a for a in out if a.kind not in ('attack','prepare','raid','blockade')]
        return out
    def choose(self,i,e,r):
        chosen,remain,cash,procure=super().choose(i,e,r)
        if self.c.recruiting=='regional':
            # Ensure pending queue has no more than two jobs per actor even if
            # planner attempts two recruitments in one turn. Refund dropped orders.
            pending=sum(p.actor==i for p in self.deliveries)
            kept=[];used=0
            for a in chosen:
                if a.kind in ('mobilize','reinforce'):
                    if pending+used>=2:continue
                    used+=1
                kept.append(a)
            if len(kept)!=len(chosen):
                # Recompute identical budget ledger for retained choices.
                remain=e['by'][i]['capacity'];cash=self.w.nations[i].gold;procure=0.
                for a in kept:
                    extra=max(0,a.cost-remain);remain=max(0,remain-a.cost);procure+=extra;cash-=a.cash+a.bid+2*extra
                chosen=kept
        return chosen,remain,cash,procure
    def tick(self,r):
        super().tick(r);self.used_screen=set()
        for u in self.alive():
            if u.last_attack<r-1 and u.ready_at<=r:
                self.cohesion[u.id]=min(1.,self.cohesion.get(u.id,1.)+.14)
        if self.c.recruiting!='regional':return
        for p in list(self.deliveries):
            w=self.w
            if w.sites[p.site].owner!=p.actor:
                self.stats['queue_lost']+=1;self.deliveries.remove(p);continue
            if p.unit>=0:
                u=self.next_unit_by_id(p.unit)
                if u is None:
                    self.stats['queue_lost']+=1;self.deliveries.remove(p);continue
                p.target=u.site
            if p.remaining>0:
                p.remaining-=1
                if p.remaining>0:continue
            path=owned_path(w,p.actor,p.site,p.target)
            if not path:
                self.stats['queue_delayed']+=1;continue
            if len(path)>1:
                p.site=path[1]
                if p.site!=p.target:continue
            if p.unit<0:self.spawn(p.actor,p.component,p.target,1.25,r)
            else:
                u=self.next_unit_by_id(p.unit)
                if u:u.size=min(2.7,u.size+.55);u.ready_at=max(u.ready_at,r+1)
            self.stats['queue_arrived']+=1;self.deliveries.remove(p)
        self.sync_forces()
    def resolve_orders(self,e,r):
        plans=[self.choose(i,e,r) for i in range(self.c.actors)]
        before={t.id:t.owner for t in self.w.sites}
        for i,(acts,*_) in enumerate(plans):
            for a in acts:
                if a.kind=='attack' and a.item=='counter':
                    u=self.next_unit_by_id(a.unit)
                    if u and u.owner==i:
                        u.objective=a.target;u.prepared_at=r-1;u.task='capture';self.stats['counter_orders']+=1
        self.exploit={a.unit for acts,*_ in plans for a in acts if a.kind=='attack' and a.item=='exploit'}
        clean=[]
        for i,(acts,idle,cash,procure) in enumerate(plans):
            kept=[]
            for a in acts:
                if self.c.recruiting=='regional' and a.kind in ('mobilize','reinforce'):
                    h=self.hub(i,a.target)
                    if h is not None:
                        self.deliveries.append(Delivery(i,a.item,h,h,a.target,a.unit if a.kind=='reinforce' else -1,
                                                       self.c.muster_delay if a.kind=='mobilize' else 1))
                        self.stats['queue_orders']+=1
                    else:self.stats['queue_lost']+=1
                else:kept.append(a)
            clean.append((kept,idle,cash,procure))
        orig=self.choose;self.choose=lambda i,e,r:clean[i]
        try:super().resolve_orders(e,r)
        finally:self.choose=orig
        for t in self.w.sites:
            if before[t.id]>=0 and before[t.id]!=t.owner:self.lost[before[t.id],t.id]=r
        return plans
    def readiness(self,u,e,r):
        return super().readiness(u,e,r)*(0.5+.5*self.cohesion.get(u.id,1.)) if self.c.retreat else super().readiness(u,e,r)
    def fallback(self,u,j,r):
        w=self.w
        opts=[k for k in w.adj[j] if w.sites[k].owner==u.owner and E.active(w.sites[k]) and w.edges[E.pair(j,k)][0]=='land' and E.edge_cap(w,*E.pair(j,k),*w.edges[E.pair(j,k)])>=.25]
        if not opts:return False
        k=max(opts,key=lambda t:(w.sites[t].link,w.sites[t].factories,-t))
        u.site=k;u.ready_at=r+2;u.objective=-1;u.task='';u.entrench_until=0;u.moving_to=-1
        self.reserve_ready.pop(u.id,None);self.stats['routes']+=1
        return True
    def local_battle(self,i,j,units,e,r,rng):
        w=self.w;t=w.sites[j];q=t.owner
        us=[u for u in units if u.objective==j and u.prepared_at<r and self.targetable(u,j) and self.readiness(u,e,r)>.20 and u.size>.2]
        if not us or q in (-1,i) or self.pact_active(i,q,r):return
        target=self.cells(j)
        # Retain footholds only while claimant actually has a neighboring army.
        for k,held in list(self.footholds.items()):
            actor,sid=k
            if sid==j and (actor==q or not any(self.targetable(u,j) for u in self.alive(actor) if u.domain=='land')):
                self.footholds.pop(k,None)
        held=self.footholds.setdefault((i,j),set())
        others=set().union(*(v for (actor,sid),v in self.footholds.items() if sid==j and actor!=i))
        sources=set().union(*(self.cells(u.site) for u in us))
        candidates=[h for h in target-held-others if any(n in sources|held for n in neighbors(h))]
        if not candidates:return
        center=min(target,key=lambda p:(sum(dist(p,x) for x in target),p))
        cell=min(candidates,key=lambda p:(dist(p,center),p))
        chooser=getattr(self,'select_attack_cell',None)
        if chooser is not None:cell=chooser(i,j,candidates,center,e,r)
        assert cell in candidates
        # Only use physically connected occupied cells. All attackers spend a
        # complete explicit attack order; further attacks need another order.
        aa=[]
        for u in us:
            source=self.cells(u.site)|held
            entry=[h for h in source if dist(h,cell)==1]
            if not entry:continue
            anchor=min(entry);shape=self.postures[u.id] if self.c.combat=='footprint' else 'compact'
            aa.append((u,self.army(u,e,r,footprint(source,anchor,shape,cell))))
        if not aa:return
        land=[v for v in self.alive(q) if v.site==j and v.domain=='land' and v.moving_to<0 and (v.id,cell) not in self.used_defense]
        dd=[]
        for v in land:
            free=target-held-others
            if not free:continue
            # Frontage orientation is a local approximation; anchor is stable
            # around the defended asset, rather than reacting to secret orders.
            anchor=min(free,key=lambda p:(dist(p,center),p))
            shape=self.postures[v.id] if self.c.combat=='footprint' else 'compact'
            fc=footprint(free,anchor,shape)
            if self.c.combat=='modular':fc={cell}
            defender=self.army(v,e,r,fc)
            # A cell's local contingent can defend once per resolution.
            # Supporting fire from the same formation is budgeted once too.
            if any(uid==v.id for uid,_ in self.used_defense):
                defender.support_available=False
            if self.c.screen and cell not in fc and v.id not in self.used_screen and any(dist(h,cell)==1 for h in fc):
                # Prior standing formation lends one local contingent once; not
                # the entire army at full power. No reactive teleport across territory.
                defender=Army({k:x/len(fc) for k,x in self.comp(v).items()},{cell},self.readiness(v,e,r),False)
                defender.support_available=False
                self.used_screen.add(v.id);self.stats['screen_responses']+=1
            dd.append((v,defender))
        result=engage([a for _,a in aa],[b for _,b in dd],cell,rng,fort=t.fort*self.c.fort_factor)
        self.stats['order_attack']+=len(aa);self.stats['battles']+=1;self.stats['success']+=int(result['win'])
        w.nations[i].counts['battles']+=1;w.nations[q].counts['defended']+=1
        for u,a in aa:
            u.size*=1-result['attacker_loss'];u.fatigue=min(1,u.fatigue+.2);u.last_attack=r
        for v,b in dd:
            if cell in b.cells:
                v.size*=1-result['defender_loss']/len(b.cells);v.fatigue=min(1,v.fatigue+.14)
                self.used_defense.add((v.id,cell))
        routed=False
        if self.c.retreat:
            for u,a in aa:
                self.cohesion[u.id]=max(0.,self.cohesion[u.id]-(.12 if result['win'] else .26))
            if result['win']:
                for v,b in dd:
                    if cell not in b.cells:continue
                    hold=profile(self.comp(v))['hold']/max(.01,profile(self.comp(v))['size'])
                    entrenched=v.entrench_from<=r<=v.entrench_until
                    hit=.22+.15*(1-self.readiness(v,e,r))-.10*entrenched-.06*(hold-1)
                    self.cohesion[v.id]=max(0.,self.cohesion[v.id]-hit)
                    if self.cohesion[v.id]<self.c.rout_threshold:
                        routed=self.fallback(v,j,r) or routed
        if result['advance']:
            held.add(cell);self.stats['hex_advances']+=1
            # Paid, predeclared exploitation: at most one extra connected hex
            # if the local formation withdrew and no remaining army holds site.
            if routed and not any(v.site==j and v.domain=='land' for v in self.alive(q)) and any(u.id in self.exploit and self.readiness(u,e,r)>.45 for u,a in aa):
                adjacent=[p for p in target-held-others if any(n in held for n in neighbors(p))]
                if adjacent:
                    held.add(min(adjacent,key=lambda p:(dist(p,center),p)));self.stats['hex_advances']+=1;self.stats['exploits']+=1
            self.pressure[i,j]=(len(held),r)
        old=t.damage
        # Asset at the central cell; peripheral fighting has smaller direct effect.
        t.damage=min(.85,t.damage+result['damage']*(1. if cell==center else .35))
        self.stats['damage']+=t.damage-old
        if center in held:t.disruption=max(t.disruption,.30)
        w.hostile[E.pair(i,q)]=r;self.trust[E.pair(i,q)]=E.clamp(self.trust[E.pair(i,q)]-.2,-1,1)
        capture=result['advance'] and center in held and connected(held) and len(held)>=math.ceil(len(target)*self.c.capture_fraction)
        if capture:
            t.owner=i;t.integration=self.c.integration;t.will=max(.4,t.will-.27)
            self.stats['captures']+=1;w.nations[i].counts['captures']+=1
            self.office[j]=max(0,self.office[j]-1)
            lead=max((u for u,a in aa if profile(a.comp)['occupation']>.05),key=lambda u:u.size)
            lead.site=j;lead.ready_at=r+1
            for u,a in aa:u.objective=-1;u.task=''
            for k in list(self.footholds):
                if k[1]==j:self.footholds.pop(k)
            for k in list(self.pressure):
                if k[1]==j:self.pressure.pop(k)
        self.event(r,'battle',actor=i,target=j,defender=q,win=result['win'],p=round(result['p'],2),capture=capture,cell=cell)

VAR={
 'reference':{},
 'capital-line':{'opening_forces':'capital-line'},
 'front-line':{'opening_forces':'front-line'},
 'capital-two':{'opening_forces':'capital-two'},
 'grace-six':{'opening_grace':6},
 'capital-line-reclaim':{'opening_forces':'capital-line','screen':True,'reclaim':True},
 'fort-balance':{'fort_factor':2.5},
 'screen':{'screen':True},
 'retreat':{'retreat':True},
 'screen-retreat':{'screen':True,'retreat':True},
 'muster':{'recruiting':'regional'},
 'commit-policy':{'policy_model':'committed'},
 'screen-commit':{'screen':True,'policy_model':'committed'},
 'coupled':{'screen':True,'retreat':True,'recruiting':'regional','policy_model':'committed'},
 'reclaim':{'reclaim':True},
 'asset-guard':{'asset_guard':True},
 'reclaim-screen-guard':{'screen':True,'reclaim':True,'asset_guard':True},
 'coupled-costly':{'screen':True,'retreat':True,'recruiting':'regional','policy_model':'committed','campaign_cost':1.1},
}
def run_case(job):
    label,match,f,seed,rev,*tail=job
    horizon=tail[0] if tail else 22
    c=LabConfig(actors=2,width=3,rounds=horizon,seed=seed,geography='hex',frontier=f,
        posture=match[::-1] if rev else match,operations='reserve',reserve_selective=True,reserve_duration=99,reserve_lock=True,
        market_model='hybrid',firm_fraction=.35,claim_mode='conditional',expansion_slots=2,
        combat='footprint',activation='each',formation_posture='line',capture_fraction=.28,routine_discount=.5,**VAR[label])
    w=make_hex_world(c);s=CampaignLab(c,w);x=run(c,w=w,s=s);i=c.posture.index(match[0])
    return dict(variant=label,match='-'.join(match),frontier=f,seed=seed,reverse=rev,horizon=horizon,counter_orders=s.stats['counter_orders'],
        win=int(x['scores'][i]>x['scores'][1-i]),margin=x['scores'][i]-x['scores'][1-i],score=x['score'],
        battles=x['battles'],captures=x['captures'],forts=x['order_fort'],industry=x['order_industry'],trade=x['trade'],
        routes=s.stats['routes'],screens=s.stats['screen_responses'],exploits=s.stats['exploits'],
        queue_orders=s.stats['queue_orders'],queue_arrived=s.stats['queue_arrived'],queue_delayed=s.stats['queue_delayed'],queue_lost=s.stats['queue_lost'])
def write(name,rows):
    with open(Path(__file__).parent/name,'w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def main():
    matches=(('defender','aggressive'),('greed','defender'),('aggressive','greed'))
    import argparse
    parser=argparse.ArgumentParser();parser.add_argument('--append',action='store_true');args=parser.parse_args()
    new=('capital-line','front-line','capital-two','grace-six','capital-line-reclaim')
    jobs=list(product(new if args.append else VAR,matches,(False,True),range(67000,67008),(False,True)))
    if not args.append:jobs+=list(product(('reference','reclaim-screen-guard'),matches,(False,True),range(67000,67008),(False,True),(14,30)))
    print('jobs',len(jobs),flush=True)
    with ProcessPoolExecutor(4) as pool:rows=list(pool.map(run_case,jobs,chunksize=4))
    if args.append:
        with open(Path(__file__).parent/'campaign_raw.csv') as f:
            old=list(csv.DictReader(f))
        for x in old:
            x['frontier']=x['frontier']=='True';x['reverse']=x['reverse']=='True';x['seed']=int(x['seed']);x['horizon']=int(x['horizon'])
            for k in set(x)-{'variant','match','frontier','reverse','seed','horizon'}:x[k]=float(x[k])
        rows=[x for x in old if x['variant'] not in new]+rows
    write('campaign_raw.csv',rows)
    out=[]
    for v,m,f,h in sorted({(x['variant'],x['match'],x['frontier'],x['horizon']) for x in rows}):
        xs=[x for x in rows if (x['variant'],x['match'],x['frontier'],x['horizon'])==(v,m,f,h)]
        out.append(dict(variant=v,match=m,frontier=f,horizon=h,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in ('win','margin','score','battles','captures','forts','industry','trade','routes','screens','exploits','queue_orders','queue_arrived','queue_delayed','queue_lost','counter_orders')}))
    write('campaign_summary.csv',out)
    print('complete',len(rows),flush=True)
if __name__=='__main__':main()
