"""Integrated V6 reference candidate. Existing simulation kernels, explicit
configuration, fewer player-facing actions. Fictional game rules only."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_development'))
from development import *
from collections import Counter,defaultdict

ROLES=('industrial','fortress','maneuver','expansion','commercial','siege')
POSTURE={'industrial':'greed','fortress':'defender','maneuver':'aggressive',
         'expansion':'mixed','commercial':'mixed','siege':'aggressive','mixed':'mixed'}
DEVELOP={'industry','extract','link','warehouse','repair','rebuild','administer','office','academy','research-tech','license-tech','foreign-right','reserve-plan'}
CLAIMS={'settle','survey','charter'}
WAR={'prepare','attack','raid','blockade'}
MIL={'mobilize','reinforce','fort','reserve','entrench','demobilize'}
ROUTES=('industrial','territorial','commercial','military')

@dataclass(frozen=True)
class ReferenceConfig(DevelopmentConfig):
    roles:tuple=()
    end_mode:str='crisis'
    standing_mode:str='operating' # inherited or operating
    developed_trigger:bool=False
    minimum_choices:bool=True
    policy_bias:bool=True
    crisis_checks:int=3
    crisis_window:int=6
    earliest_crisis:int=11
    # Midgame horizon is 24, fallback at deadline; no free extension.
    will_effect:str='policy'

def config(seed,actors,width,topology,frontier,roles,**mods):
    kw=dict(actors=actors,width=width,rounds=26,seed=seed,geography='hex',frontier=frontier,topology=topology,
        posture=tuple(POSTURE[x] for x in roles),roles=roles,operations='reserve',reserve_selective=True,
        reserve_duration=99,reserve_lock=True,raid=True,market_model='hybrid',firm_fraction=.35,
        claim_mode='conditional',expansion_slots=2,combat='footprint',activation='each',formation_posture='line',
        capture_fraction=.28,routine_discount=.5,screen=True,reclaim=True,asset_guard=True,retreat=True,
        recruiting='regional',opening_grace=3,commerce='regional',carrier='legs',foreign='offtake',
        commercial_rule='friction',objectives='specific',settlements='terms',assets='cells',target_assets=True,
        commitment='old',services='targeted',expertise='specialized',will_model='contextual',
        knowledge='diffusion',estates='none',policy_model='committed',repertoire='expanded')
    kw.update(mods);return ReferenceConfig(**kw)

class Reference(Development):
    def __init__(self,c,w):
        super().__init__(c,w)
        self.planned=Counter();self.planned_actor=Counter();self.turn_plans=[];self.option_counts=[]
        self.opening_sites=[len(E.owner_sites(w,i)) for i in range(c.actors)]
        self.opening_power=None
        self.cap_streak=Counter();self.milestones=defaultdict(set)
        self.standing_parts=[];self.interest_profiles=[];self.qualification={}
    def options(self,i,e,r):
        out=super().options(i,e,r)
        role=self.c.roles[i] if self.c.roles else 'mixed'
        # Prototype policies, no costs/stats/availability differ by role.
        if not self.c.policy_bias:return out
        changes=[]
        for a in out:
            m=1.
            if role=='industrial':
                if a.kind in ('industry','extract','research-tech','license-tech'):m*=1.18
            elif role=='fortress':
                if a.kind in ('fort','entrench','reserve','warehouse'):m*=1.20
            elif role=='maneuver':
                if a.kind=='mobilize' and a.item in ('mobile','armor','cavalry'):m*=1.25
                if a.kind in ('deploy','attack') and a.item=='exploit':m*=1.15
            elif role=='siege':
                if a.kind=='mobilize' and a.item in ('siege','guns','line'):m*=1.25
                if a.kind=='raid' or a.kind=='prepare' and a.item=='raid':m*=1.12
            elif role=='expansion':
                if a.kind in CLAIMS:m*=1.45
                if a.kind in ('link','administer'):m*=1.14
            elif role=='commercial':
                if a.kind in ('link','office','foreign-right','license-tech','warehouse'):m*=1.22
                if a.kind=='extract' and a.target>=0:
                    m*=1+.20*min(1.,e['by'][i]['surplus'].get(a.item,0.))
            # Paid academy requires a foreseeable concrete job rather than
            # build all academies every game. This is valuation, not legality.
            if self.c.minimum_choices and a.kind=='academy':
                need={'military':sum(p.actor==i for p in self.deliveries),
                      'civil':sum(t.owner==i and t.integration>1 for t in self.w.sites),
                      'commercial':sum(e['by'][i]['short'].values()),
                      'logistics':sum(p.actor==i and p.site!=p.target for p in self.deliveries)}.get(a.item,0)
                if need<.5:m*=.55
            changes.append(replace(a,value=a.value*m))
        return changes
    def choose(self,i,e,r):
        if not self.c.minimum_choices:return super().choose(i,e,r)
        # One explicit order per formation plus up to three national investments.
        # Keep identical material budget and procurement ceiling; group UI
        # alternatives by project rather than duplicate mutually exclusive work.
        acts=self.options(i,e,r)
        remain=e['by'][i]['capacity'];cash=self.w.nations[i].gold;procure=0.;chosen=[]
        keys=set();sites=set();units=set();tech=set();academy=set();claim_targets=set()
        national=0;expansions=0
        pending=sum(p.actor==i for p in self.deliveries)
        for _ in range(self.c.slots+len(self.alive(i))):
            best=None
            for a in acts:
                if a.unit>=0 and a.unit in units:continue
                if a.kind in OPERATIONS and a.unit<0:continue
                if a.kind not in OPERATIONS and national>=self.c.slots:continue
                key=self.key_action(a)
                if key in keys:continue
                if a.kind in ('industry','extract','link','warehouse','repair','rebuild','office','administer','fort') and (a.kind,a.target) in sites:continue
                if a.kind in ('research-tech','license-tech') and a.item.split(':')[0] in tech:continue
                if a.kind=='academy' and a.item in academy:continue
                if a.kind in CLAIMS and (expansions>=self.c.expansion_slots or a.target in claim_targets):continue
                if self.c.recruiting=='regional' and a.kind in ('mobilize','reinforce') and pending>=2:continue
                extra=max(0.,a.cost-remain)
                if extra>1.5-procure+EPS or a.cash+a.bid+2*extra>cash+EPS:continue
                val=a.value-.16*a.cost-.23*(a.cash+a.bid)-.4*extra
                tie=(val,-a.target,a.kind,a.item,-a.unit)
                if best is None or tie>best[0]:best=(tie,a,extra)
            if best is None or best[0][0]<.4:break
            _,a,extra=best;chosen.append(a);keys.add(self.key_action(a));sites.add((a.kind,a.target))
            if a.unit>=0:units.add(a.unit)
            if a.kind not in OPERATIONS:national+=1
            if a.kind in CLAIMS:expansions+=1;claim_targets.add(a.target)
            if a.kind in ('research-tech','license-tech'):tech.add(a.item.split(':')[0])
            if a.kind=='academy':academy.add(a.item)
            if a.kind in ('mobilize','reinforce'):pending+=1
            remain=max(0.,remain-a.cost);procure+=extra;cash-=a.cash+a.bid+2*extra
        assert cash>=-EPS
        return chosen,remain,cash,procure
    def resolve_orders(self,e,r):
        plans=[self.choose(i,e,r) for i in range(self.c.actors)]
        for i,(acts,*_) in enumerate(plans):
            options=self.options(i,e,r)
            self.option_counts.append((len(options),len({a.kind for a in options}),len(acts)))
            self.turn_plans.append((r,i,[(a.kind,a.target,a.item,a.unit) for a in acts]))
            for a in acts:
                self.planned[a.kind]+=1;self.planned_actor[i,a.kind]+=1
                if a.kind=='mobilize':self.planned_actor[i,'recruit_'+a.item]+=1
        orig=self.choose;self.choose=lambda i,e,r:plans[i]
        try:return super().resolve_orders(e,r)
        finally:self.choose=orig
    def evaluate_standing(self,e,r):
        """Applied checkpoint only. No new resource or VP from cash/army/
        signatures. Useful raw output conservative upper bound by realized
        consumption/export; not exact provenance in the group ledger."""
        for i,d in enumerate(e['by']):
            own=[t for t in self.w.sites if t.owner==i and E.active(t)]
            groups=[g for g in e['groups'].values() if g.key[0]==i]
            useful={p:sum(min(g.production[p],g.use[p]+g.exported[p]) for g in groups) for p in GOODS}
            regs=Counter(t.region for t in own)
            worldregs=Counter(t.region for t in self.w.sites)
            whole=sum(v==worldregs[k] for k,v in regs.items())
            productive=sum(t.factories-t.pending>0 or t.link>0 for t in own)
            service=self.service_history[i][-1][0] if self.service_history[i] else 0.
            exports=sum(d['exports'].values())
            # Score useful operating capabilities; no signed-paper/turnover
            # score. Transport service is capped by actual real-network use.
            caps={'industry':d['power']>=3 and d['power']>=.65*d['installed'],
                  'territory':whole>=2 and productive>=3 and d['food']>=.9,
                  'energy':useful['oil']>=2.2,
                  'agrarian':useful['food']>=3.4 and d['food']>=.95,
                  'commerce':(exports>=1.2 or service>=.8) and d['partners']>=1 and productive>=2}
            for k,ok in caps.items():
                self.cap_streak[i,k]=self.cap_streak[i,k]+1 if ok else 0
                if self.cap_streak[i,k]>=3:self.milestones[i].add(k)
            active=1.25*sum(self.cap_streak[i,k]>=3 for k in caps)
            durable=.40*len(self.milestones[i])
            base=.35*len(own)+1.55*d['power']+.40*sum(useful.values())+.70*whole
            # Preserve inherited score as a diagnostic and optional reference.
            d['inherited_score']=d['score']
            operating=base+active+durable
            if self.c.standing_mode=='operating':
                d['score']=operating;self.w.nations[i].scores[-1]=operating
            self.standing_parts.append(dict(round=r,actor=i,base=base,active=active,durable=durable,
                 operating=operating,inherited=d['inherited_score'],whole=whole,useful=sum(useful.values())))
            # Read-only constituency drivers, not player stats or AI multipliers.
            self.interest_profiles.append(dict(round=r,actor=i,industrial=d['power'],land=useful['food'],
                commercial=exports+service,civic=sum(t.population*t.will for t in own)))
            operational=sum(u.size*self.readiness(u,e,r) for u in self.alive(i))
            forward=sum(u.size*self.readiness(u,e,r) for u in self.alive(i)
                        if any(self.w.sites[j].owner not in (-1,i) for j in self.w.adj[u.site]))
            complete_regions=max(2,math.ceil(.65*self.c.width))
            developed=sum(v==worldregs[k] and sum(t.region==k and (t.factories-t.pending>0 or t.link>0) for t in own)>=2 for k,v in regs.items())
            territorial=whole>=complete_regions and len(own)>=self.opening_sites[i]+2 and productive>=complete_regions and d['food']>=.9
            if self.c.developed_trigger:territorial=territorial and developed>=complete_regions
            # Relative development above opening also avoids an automatic
            # qualification for a predeveloped opening map.
            self.qualification[i]=dict(
                industrial=d['power']>=max(3.,1.15*self.c.width,1.35*self.opening_power[i]) and d['power']>=.70*d['installed'] and d['food']>=.9,
                territorial=territorial,
                commercial=(exports>=max(1.3,.45*self.c.width) or service>=.8) and d['partners']>=min(2,self.c.actors-1) and d['power']>=1.5,
                military=operational>=max(3.6,1.05*self.c.width) and forward>=2. and d['food']>=.85 and d['power']>=1.5)
        return e

class FinalCrisis:
    """One declaration, no points, no automatic diplomatic changes."""
    def __init__(self,c):
        self.c=c;self.start=0;self.end=c.rounds;self.declarations=[];self.streak=Counter();self.ever=set()
    def checkpoint(self,s,e,r,decide=None):
        if self.start:return
        scores=[d['score'] for d in e['by']];lead=max(range(len(scores)),key=lambda i:scores[i])
        candidates=[]
        for i,q in s.qualification.items():
            for k,ok in q.items():
                self.streak[i,k]=self.streak[i,k]+1 if ok else 0
                if self.streak[i,k]>=self.c.crisis_checks:self.ever.add((i,k))
            eligible=tuple(k for k in ROUTES if self.streak[i,k]>=self.c.crisis_checks)
            if r<self.c.earliest_crisis or not eligible or self.c.end_mode=='fixed':continue
            # AI may choose to wait; players can choose irrespective of rank.
            # Behind declaration is not automatic merely because of army size.
            ahead=scores[i]>=max(scores[j] for j in range(len(scores)) if j!=i)+1
            behind=i!=lead and scores[lead]-scores[i]<=6 and s.has_objective(i,lead)
            wants=decide(i,eligible) if decide else (ahead or behind)
            if wants:candidates.append((i,eligible,'ahead' if ahead else 'behind' if i!=lead else 'tied'))
        if candidates:
            self.start=r;self.end=min(self.c.rounds,r+self.c.crisis_window);self.declarations=candidates
        elif self.c.end_mode!='fixed' and r>=self.c.rounds-self.c.crisis_window:
            self.start=r;self.end=self.c.rounds

def run_reference(c,w=None,s=None):
    w=w or make_hex_world(c);s=s or Reference(c,w);h=[];crisis=FinalCrisis(c)
    for r in range(1,c.rounds+1):
        s.turn_events=[];s.tick(r)
        with s.economic_access():preview=E.economic(w,r,False,s)
        # Preserve current public standing for actual policy comparison, not
        # raw legacy preview. No second maturity update.
        if h and c.standing_mode=='operating':
            for i,d in enumerate(preview['by']):d['score']=h[-1]['scores'][i]
        s.negotiate(r,preview)
        with s.economic_access(True):e=E.economic(w,r,True,s)
        s.logistics_service(e,r);s.apply_politics(e,r);s.observe(e,r);s.last=e
        if s.opening_power is None:s.opening_power=[d['power'] for d in e['by']]
        s.evaluate_standing(e,r);crisis.checkpoint(s,e,r)
        h.append(dict(round=r,scores=[d['score'] for d in e['by']],powers=[d['power'] for d in e['by']],
                      food=mean(d['food'] for d in e['by']),trade=e['trade'],gold=[n.gold for n in w.nations],
                      will=list(s.will),sites=[d['sites'] for d in e['by']],
                      operational=[sum(u.size*s.readiness(u,e,r) for u in s.alive(i)) for i in range(c.actors)],
                      owners=[t.owner for t in w.sites],imports=[sum(d['imports'].values()) for d in e['by']]))
        if crisis.start and crisis.end!=s.c.rounds:
            s.c=replace(s.c,rounds=crisis.end);w.rules=replace(w.rules,rounds=crisis.end)
        if r>=crisis.end:break
        s.resolve_orders(e,r)
    return h,s,crisis

def minimal_config(seed=0,actors=4,width=3,topology='continental',frontier=False,
                   roles=None,fixed=False,**overrides):
    """Proposed playtest candidate after ablations; fixed=True isolates pacing."""
    roles=roles or ROLES[:actors]
    choices=dict(knowledge='basic',expertise='none',investment='none',services='old',
        foreign='none',expansion_cost=1.30,end_mode='fixed' if fixed else 'crisis',
        earliest_crisis=15,crisis_checks=4,crisis_window=7,developed_trigger=True)
    choices.update(overrides)
    return config(seed,actors,width,topology,frontier,tuple(roles),**choices)

if __name__=='__main__':
    import argparse,json
    p=argparse.ArgumentParser(description='Run one integrated lean V6 candidate campaign')
    p.add_argument('--seed',type=int,default=0);p.add_argument('--actors',type=int,choices=range(2,7),default=4)
    p.add_argument('--width',type=int,default=3);p.add_argument('--topology',choices=('continental','corridor','island'),default='continental')
    p.add_argument('--developed',action='store_true');p.add_argument('--fixed',action='store_true')
    p.add_argument('--trace',action='store_true',help='emit each resolved checkpoint and selected plan')
    a=p.parse_args();c=minimal_config(a.seed,a.actors,a.width,a.topology,a.developed,fixed=a.fixed)
    h,s,cr=run_reference(c)
    print(json.dumps(dict(rounds=len(h),roles=c.roles,standing=h[-1]['scores'],crisis=cr.start,
        declarations=cr.declarations,selected=dict(s.planned),events=dict(s.stats),
        **(dict(history=h,plans=s.turn_plans,events_log=s.events) if a.trace else {})),indent=2))
