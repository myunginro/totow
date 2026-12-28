"""Experimental adapter: actual synthetic hex cells, existing conserved economy.
Macro ownership changes only on sufficient connected local control. No automatic attacks."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_strategy'))
from strategy import *
from formation import Army, RECIPES, TYPES, WIDTH, normalize, profile, footprint, engage, dist, connected, neighbors
from dataclasses import dataclass,replace
import math,random

@dataclass(frozen=True)
class FormationConfig(StrategyConfig):
    activation:str='shared' # shared, separate, each
    combat:str='legacy' # legacy, modular, footprint
    formation_posture:str='line'
    capture_fraction:float=.43
    fuel_model:str='composition' # composition, legacy
    cost_model:str='paid' # normalized budget recipe, not fixed headcount
    repertoire:str='mixed' # legacy three templates, or expanded
    routine_discount:float=1.

OPERATIONS={'deploy','prepare','attack','raid','blockade','scout','reserve','entrench','reshape'}
class FormationSystems(Strategy):
    def __init__(self,c,w):
        self.compositions={};self.postures={};self.footholds={};self.used_defense=set()
        super().__init__(c,w)
    def spawn(self,owner,kind,site,size,r):
        requested=kind
        kind={'armor':'mobile','balanced':'line','rifles':'line','guns':'siege','cavalry':'mobile'}.get(kind,kind)
        u=super().spawn(owner,kind,site,size,r)
        if kind!='fleet':
            recipe=RECIPES[requested]
            self.compositions[u.id]=normalize(recipe,1.,self.c.cost_model=='paid')
            self.postures[u.id]=self.c.formation_posture
        return u
    def comp(self,u):
        return {k:v*u.size for k,v in self.compositions[u.id].items()}
    def stations(self,w,r):
        for u in self.alive():
            if w.sites[u.site].owner==u.owner and E.active(w.sites[u.site]):
                rate=u.size*DOCTRINE[u.kind]['fuel']
                if self.c.combat!='legacy' and u.domain=='land' and self.c.fuel_model=='composition':
                    rate=profile(self.comp(u))['fuel']
                yield u.site,u.domain,rate
    def cells(self,sid):return set(self.w.territory_cells[sid])
    def army(self,u,e,r,cells):
        return Army(self.comp(u),cells,self.readiness(u,e,r),u.entrench_from<=r<=u.entrench_until,0.)
    def tick(self,r):
        super().tick(r)
        for (i,j),held in list(self.footholds.items()):
            if self.w.sites[j].owner==i or not any(u.objective==j and u.moving_to<0 and self.targetable(u,j) for u in self.alive(i) if u.domain=='land'):
                self.footholds.pop((i,j));self.pressure.pop((i,j),None)
            elif held:
                target=self.cells(j)
                center=min(target,key=lambda p:(sum(dist(p,x) for x in target),p))
                if center in held:self.w.sites[j].disruption=max(self.w.sites[j].disruption,.30)
    def options(self,i,e,r):
        out=super().options(i,e,r)
        if self.c.combat!='legacy' and self.c.repertoire=='expanded':
            # Equal procurement budget, different absolute mass and supply. The
            # policy is intentionally crude; player can choose any of these.
            policy=self.c.posture[i] if self.c.posture else 'mixed'
            for a in list(out):
                if a.kind=='mobilize' and a.item=='line':
                    for kind in ('balanced','rifles','armor','cavalry','guns'):
                        bias={'balanced':.12,'rifles':.08 if policy=='defender' else -.05,
                              'armor':.20 if policy=='aggressive' else -.12,
                              'cavalry':.13 if policy=='greed' else -.08,'guns':-.18}[kind]
                        out.append(replace(a,item=kind,value=a.value+bias))
        if self.c.routine_discount!=1.:
            out=[replace(a,cost=a.cost*self.c.routine_discount,cash=a.cash*self.c.routine_discount) if a.kind in ('deploy','scout') else a for a in out]
        if self.c.combat=='footprint':
            # Manual posture change is an alternative to another formation action.
            for u in self.alive(i):
                if u.domain!='land' or u.moving_to>=0 or u.ready_at>r:continue
                threat=self.perceived_threat(i,r)[u.site]
                desired='compact' if u.objective>=0 else 'line' if threat else self.c.formation_posture
                if self.postures[u.id]!=desired:
                    out.append(Action(2.+.40*threat+1.2*(u.objective>=0),.55,.1,'reshape',u.site,desired,u.id))
        return out
    def choose(self,i,e,r):
        if self.c.activation=='shared':return super().choose(i,e,r)
        if self.c.activation=='separate':return super().choose(i,e,r)
        # Baseline national development actions + at most one explicit order per
        # existing formation. No auto orders. Same cash, capacity and procurement.
        n=self.w.nations[i];remain=e['by'][i]['capacity'];cash=n.gold;procure=0.;chosen=[]
        acts=self.options(i,e,r)
        for _ in range(self.c.slots+len(self.alive(i))):
            valid=[]
            for a in acts:
                if a.kind in OPERATIONS and a.unit<0:continue
                if a.kind not in OPERATIONS and sum(x.kind not in OPERATIONS for x in chosen)>=self.c.slots:continue
                if a.unit>=0 and any(x.unit==a.unit for x in chosen):continue
                if any(x.kind==a.kind and x.target==a.target and x.item==a.item and x.unit==a.unit for x in chosen):continue
                if a.kind in ('settle','charter','survey') and sum(x.kind in ('settle','charter','survey') for x in chosen)>=self.c.expansion_slots:continue
                extra=max(0,a.cost-remain)
                if extra>1.5-procure+EPS or cash+EPS<a.cash+a.bid+2*extra:continue
                val=a.value-.16*a.cost-.23*(a.cash+a.bid)-.4*extra
                valid.append((val,a,extra))
            if not valid:break
            val,a,extra=max(valid,key=lambda x:(x[0],-x[1].target,x[1].kind,x[1].item,-x[1].unit))
            if val<.4:break
            chosen.append(a);remain=max(0,remain-a.cost);procure+=extra;cash-=a.cash+a.bid+2*extra
        return chosen,remain,cash,procure
    def resolve_orders(self,e,r):
        if self.c.combat=='legacy':
            plans=super().resolve_orders(e,r)
            self.stats['formation_commands']+=sum(a.kind in OPERATIONS for acts,*_ in plans for a in acts)
            return plans
        plans=[self.choose(i,e,r) for i in range(self.c.actors)]
        self.stats['formation_commands']+=sum(a.kind in OPERATIONS for acts,*_ in plans for a in acts)
        self.respond(plans,e,r)
        clean=[];attacks=defaultdict(list)
        for i,(acts,idle,cash,procure) in enumerate(plans):
            kept=[]
            for a in acts:
                u=self.next_unit_by_id(a.unit)
                if a.kind=='attack' and u and u.domain=='land':
                    attacks[i,a.target].append(u);self.reserve_ready.pop(u.id,None)
                elif a.kind=='reshape' and u:
                    self.postures[u.id]=a.item;u.fatigue=min(1,u.fatigue+.12);u.entrench_until=0
                    self.stats['reshapes']+=1
                else:kept.append(a)
            clean.append((kept,idle,cash,procure))
        orig=self.choose;response=self.respond
        self.choose=lambda i,e,r:clean[i];self.respond=lambda *a:None
        try:super().resolve_orders(e,r)
        finally:self.choose=orig;self.respond=response
        self.used_defense=set()
        rng=random.Random(self.c.seed*109003+r*7919)
        keys=sorted(attacks);rng.shuffle(keys)
        for i,j in keys:self.local_battle(i,j,attacks[i,j],e,r,rng)
        self.sync_forces()
        return plans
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
            dd.append((v,defender))
        result=engage([a for _,a in aa],[b for _,b in dd],cell,rng,fort=t.fort)
        self.stats['order_attack']+=len(aa);self.stats['battles']+=1;self.stats['success']+=int(result['win'])
        w.nations[i].counts['battles']+=1;w.nations[q].counts['defended']+=1
        for u,a in aa:
            u.size*=1-result['attacker_loss'];u.fatigue=min(1,u.fatigue+.2);u.last_attack=r
        for v,b in dd:
            if cell in b.cells:
                v.size*=1-result['defender_loss']/len(b.cells);v.fatigue=min(1,v.fatigue+.14)
                self.used_defense.add((v.id,cell))
        if result['advance']:
            held.add(cell);self.stats['hex_advances']+=1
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
def run_formations(c):
    w=make_hex_world(c);s=FormationSystems(c,w)
    x=run(c,w=w,s=s)
    x.update(hex_advances=s.stats['hex_advances'],reshapes=s.stats['reshapes'],
             remaining_footholds=sum(map(len,s.footholds.values())),
             force_mass=sum(u.size for u in s.alive()),
             military_orders=s.stats['formation_commands'])
    for cap in ('industry','territory','commerce','energy','agrarian'):
        x['mature_'+cap]=sum(n.streak[cap]>=2 for n in w.nations)/c.actors
        x['milestone_'+cap]=sum(cap in n.milestones for n in w.nations)/c.actors
    return x
