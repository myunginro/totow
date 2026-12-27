"""V6 experiment 02: spatial, adaptive agents, paired counterfactuals.
This intentionally abstracts territory sites; not a replacement for Godot.
Python 3.10+, no dependencies.
"""
from __future__ import annotations
import argparse, csv, math, random
from dataclasses import dataclass, field
from statistics import mean
from pathlib import Path
from collections import Counter
from typing import Optional

GOODS=("oil","ore","food")
TRAITS=("industrial","maritime","agrarian","frontier")
MODELS=("A","B","C")

@dataclass
class Land:
    id:int
    owner:int=-1
    capital:int=-1
    neighbors:list[int]=field(default_factory=list)
    geology:dict=field(default_factory=dict)
    extract:dict=field(default_factory=dict)
    pop:float=2.
    factories:int=0
    infra:int=0
    academy:int=0
    damage:int=0
    integration:int=0
    projects:list=field(default_factory=list) # (kind, rounds left)
    @property
    def condition(self): return (1,.5,0)[self.damage]
    @property
    def online(self): return self.integration==0
    @property
    def slots(self): return 3+self.infra
    @property
    def used(self): return self.factories+self.academy+sum(k=="factory" or k=="academy" for k,_ in self.projects)

@dataclass
class Nation:
    id:int
    trait:str
    gold:float=8
    reserve:float=2
    army:float=2
    milestones:set=field(default_factory=set)
    vp:float=0
    active:float=0

@dataclass
class Config:
    actors:int=4
    territories:int=20
    rounds:int=18
    model:str="B"
    aggression:float=1.
    war:bool=True
    trade:bool=True
    labor:bool=False
    seed:int=0
    war_mode:str="baseline"
    war_threshold:float=1.0
    truce_rounds:int=3
    maturation:int=2
    active_weight:float=1.0
    milestone_weight:float=1.0
    prep_rounds:int=0
    integration_rounds:int=2
    clustered:bool=False
    guard_concentration:float=0.0
    guard_loss_multiplier:float=1.0
    guard_failed_damage:float=.65
    capture_steps:int=1
    guard_min_odds:float=0.0
    guard_protect:bool=False
    guard_recruit_cap:float=0.0
    fixed_opening:int=0
    attack_budget:float=3.5
    fixed_postures:tuple=() # diagnostic only: (greed, guard, rush) by nation
    def validate(self):
        if not 2<=self.actors<=12 or self.territories<2*self.actors or self.rounds<1:
            raise ValueError("Need 2–12 actors, at least two territories each, positive rounds")
        if self.model not in MODELS or self.aggression<0: raise ValueError("invalid model or aggression")
        if self.war_mode not in ("baseline","payback","limited","preventive","leverage") or self.truce_rounds<1 or self.maturation<1 or self.active_weight<0 or self.milestone_weight<0 or self.prep_rounds<0 or self.integration_rounds<1: raise ValueError("invalid war or scoring configuration")
        if self.capture_steps<1 or not 0<=self.guard_failed_damage<=1 or not 0<=self.guard_min_odds<=1 or self.guard_concentration<0 or self.guard_loss_multiplier<0 or self.guard_recruit_cap<0 or self.fixed_opening<0 or self.attack_budget<2: raise ValueError("invalid combat diagnostic configuration")
        if self.fixed_postures and (len(self.fixed_postures)!=self.actors or any(x not in ("","greed","guard","rush") for x in self.fixed_postures)): raise ValueError("invalid fixed posture assignment")

def generate(c):
    c.validate(); rng=random.Random(c.seed)
    w=math.ceil(math.sqrt(c.territories)); h=math.ceil(c.territories/w)
    lands=[]
    for i in range(c.territories):
        x=i%w; y=i//w
        nb=[j for j in (i-1,i+1,i-w,i+w) if 0<=j<c.territories and abs(j%w-x)+abs(j//w-y)==1]
        g={k:rng.choice((0,0,1,2,3)) for k in GOODS};g["food"]+=1
        land=Land(i,neighbors=nb,geology=g,extract={k:min(g[k],1) for k in GOODS},pop=rng.uniform(1,3))
        lands.append(land)
    if c.clustered:
        # Broad geological belts: each scarce industrial good concentrates around
        # different centers. Keep food and the starting trait bonuses intact.
        geo_rng=random.Random(c.seed+938199)
        centers=geo_rng.sample(range(c.territories),2)
        for l in lands:
            for g,j in zip(("oil","ore"),centers):
                distance=abs(l.id%w-j%w)+abs(l.id//w-j//w)
                l.geology[g]=max(0,4-distance)+geo_rng.choice((0,0,1))
                l.extract[g]=min(l.geology[g],1)
    # Maximum bipartite matching makes disjoint adjacent start pairs even on
    # crowded irregular maps. Choose spread-out pairs, then apply traits once.
    order=[l.id for l in lands if (l.id%w+l.id//w)%2==0];rng.shuffle(order)
    match={}
    def augment(i,seen):
        nb=lands[i].neighbors.copy();rng.shuffle(nb)
        for j in nb:
            if j in seen:continue
            seen.add(j)
            if j not in match or augment(match[j],seen):match[j]=i;return True
        return False
    for i in order:augment(i,set())
    pairs=sorted((i,j) for j,i in match.items());rng.shuffle(pairs)
    if len(pairs)<c.actors:raise ValueError("not enough connected starting pairs")
    starts=[]
    for p in range(c.actors):
        i,j=max(pairs,key=lambda z:min((abs(z[0]%w-k%w)+abs(z[0]//w-k//w) for k in starts),default=0))
        pairs.remove((i,j));starts.append(i)
        for k in (i,j):lands[k].owner=p;lands[k].pop=3 if c.labor else 5
        capital=lands[i];capital.capital=p;capital.factories=2;capital.infra=1
        trait=TRAITS[p%4]
        if trait=="industrial":capital.geology["ore"]=max(3,capital.geology["ore"]);capital.extract["ore"]=2
        elif trait=="maritime":capital.geology["oil"]=max(2,capital.geology["oil"]);capital.extract["oil"]=2
        elif trait=="agrarian":capital.geology["food"]=max(4,capital.geology["food"]);capital.extract["food"]=3;capital.pop+=2
        else:lands[j].pop+=1;lands[j].infra=1
    return lands,[Nation(i,TRAITS[i%4]) for i in range(c.actors)]

def own(lands,p):return [l for l in lands if l.owner==p]
def border(lands,p):
    return sorted({j for l in lands if l.owner==p for j in l.neighbors if lands[j].owner!=p})
def connected(ls,p):
    """Only integrated territories connected to the national capital contribute
    to national production. A lost capital relocates in this abstract model."""
    by={l.id:l for l in ls if l.online}
    if not by:return []
    start=next((l.id for l in by.values() if l.capital==p),None)
    if start is None:start=max(by,key=lambda j:(by[j].infra+by[j].factories, -j))
    seen={start};queue=[start]
    for j in queue:
        for k in by[j].neighbors:
            if k in by and k not in seen:seen.add(k);queue.append(k)
    return [by[j] for j in sorted(seen)]

def raw_supply(ls):
    return {g:sum(l.extract[g]*l.condition for l in ls if l.online) for g in GOODS}
def labor_capacity(ls,n,model):
    pop=sum(l.pop for l in ls if l.online)
    factor=max(.2,1-.7*n.army/max(pop,1)) if model=="C" else 1
    return sum((l.factories if model=="A" else min(l.factories,l.pop*factor/2))*l.condition for l in ls if l.online)
def operating(ls,n,model,supply,commit=True):
    """Army supply takes priority; factory supply is continuous. Reserve only covers actual need."""
    staff=labor_capacity(ls,n,model)
    max_industry=min(staff,supply["ore"])
    demand=.23*n.army
    needed=demand+max_industry/2
    draw=min(n.reserve,max(0,needed-supply["oil"]))
    fuel=supply["oil"]+draw
    readiness=min(1,fuel/max(demand,.001))
    powered=min(max_industry,max(0,fuel-demand)*2)
    if commit:n.reserve=min(6,n.reserve-draw+min(1,max(0,fuel-demand-powered/2)))
    cap=sum((2+l.infra*.5)*l.condition for l in ls if l.online)+3*powered
    food_need=sum(l.pop for l in ls if l.online)/2
    shortage=max(0,needed-fuel)+max(0,staff-supply["ore"])+max(0,food_need-supply["food"])
    if food_need>0 and supply["food"]<food_need:
        cap*=.7+.3*supply["food"]/food_need
    return cap,powered,readiness,shortage

def demand(ls,n,model):
    staff=labor_capacity(ls,n,model)
    return {"oil":staff/2+.23*n.army,"ore":staff,"food":sum(l.pop for l in ls if l.online)/2}

def trade_round(lands,nations,raw,needs,hostile,enabled,rng):
    """A unit sale transfers existing supply and gold. Seller keeps its own demand.
    Only adjacent nations deal in this version; repeated deals form ongoing relationships.
    """
    supply=[dict(x) for x in raw]; deals=[]
    if not enabled:return supply,deals
    pairs={(min(l.owner,lands[j].owner),max(l.owner,lands[j].owner)) for l in lands if l.owner>=0 for j in l.neighbors if lands[j].owner>=0 and l.owner!=lands[j].owner}
    pairs=sorted(pairs-hostile);rng.shuffle(pairs)
    corridors={p:sum(l.infra*l.condition for l in lands if l.owner==p and l.online) for p in range(len(nations))}
    for a,b in pairs:
        for seller,buyer in ((a,b),(b,a)):
            for g in GOODS:
                surplus=max(0,supply[seller][g]-needs[seller][g])
                deficit=max(0,needs[buyer][g]-supply[buyer][g])
                amount=min(1+.25*min(corridors[seller],corridors[buyer]),surplus,deficit,nations[buyer].gold)
                if amount<.2:continue
                supply[seller][g]-=amount;supply[buyer][g]+=amount
                nations[seller].gold+=amount;nations[buyer].gold-=amount
                deals.append((seller,buyer,g,amount))
    return supply,deals

def score(ls,n,powered,supply,active_weight=1.0,milestone_weight=1.0):
    caps=set();food=supply["food"]
    if powered>=3 and sum(l.infra for l in ls if l.online)>=1:caps.add("industrial")
    if powered>=6 and sum(l.infra for l in ls if l.online)>=3:caps.add("advanced_industry")
    if powered>=3 and supply["oil"]>=3:caps.add("mechanized")
    if food>=7 and sum(l.pop for l in ls if l.online)>=12:caps.add("agrarian")
    if sum(l.academy*l.condition for l in ls if l.online)>=2 and powered>=2:caps.add("research")
    if sum(l.infra*l.condition for l in ls if l.online)>=4 and len(ls)>=3:caps.add("network")
    n.milestones |= caps
    n.active=.5*sum(l.online for l in ls)+.5*powered+3*len(caps)
    n.vp=active_weight*n.active+milestone_weight*len(n.milestones)
    return caps

def value(l,raw,need):
    # Economic potential and denial are different from current output.
    return (1+1.2*l.factories+.8*l.infra+.6*l.academy+
        sum((.6+1.2*max(0,need[g]-raw[g]))*(l.extract[g]+.35*l.geology[g]) for g in GOODS))

def choose_policy(p,ls,lands,nations,raw,needs,readiness,cap,c,r,hostile,rng):
    n=nations[p]; targets=border(lands,p); enemies=[j for j in targets if lands[j].owner>=0]; free=[j for j in targets if lands[j].owner<0]
    # Perceived opponent force is noisy, not perfect scouting. Threat increases when a
    # neighbor is stronger and has valuable land to gain.
    foreign=sorted({lands[j].owner for j in enemies})
    threat=max((nations[q].army/max(n.army,1)*(1.3 if (min(p,q),max(p,q)) in hostile else 1) for q in foreign),default=0)
    best=None; best_score=-math.inf
    if c.war and r>=3:
        for j in enemies:
            l=lands[j];q=l.owner
            power=n.army*readiness*(1.12 if n.trait=="industrial" else 1)
            defense=(nations[q].army/max(1,len(own(lands,q)))*1.7+1+l.infra)*rng.uniform(.8,1.2)
            odds=power/(power+defense)
            v=value(l,raw,needs)
            time=(c.rounds-r)/max(1,c.rounds)
            # No unconditional reward for war; expected acquisition and denial vs costs.
            utility=(odds*v*(.6+time) - (1-odds)*7 - 3.5 - .20*cap)*c.aggression
            if odds<.46:utility-=4
            if utility>best_score:best,best_score=j,utility
    settle=max(free,key=lambda j:value(lands[j],raw,needs),default=None)
    settle_value=value(lands[settle],raw,needs)*.65 if settle is not None else 0
    if best is not None and best_score>max(2,settle_value):
        return "attack",best
    # A weak or exposed nation invests in readiness; others build capacity.
    if threat>1.45 and n.army<2+len(ls)*1.5:return "defend",None
    if settle is not None and cap>=4 and sum(l.pop for l in ls)>=4:return "settle",settle
    # Develop a deterrent if military investment has fallen below the size of the economy.
    if foreign and n.army<min(8,1+cap/6):return "defend",None
    return "grow",None

def invests(ls,raw,needs,model,n):
    choices=[]
    for l in ls:
        if not l.online:continue
        if l.damage:
            choices.append((100+l.factories+sum(l.extract.values()),l.id,"repair",3));continue
        if len(l.projects)>=2:continue
        kinds={k for k,_ in l.projects}
        for g in GOODS:
            k="extract:"+g
            if l.extract[g]<l.geology[g] and k not in kinds:
                shortage=max(0,needs[g]-raw[g])
                choices.append((2+shortage*2+(1 if n.trait=="agrarian" and g=="food" else 0),l.id,k,4))
        if l.used<l.slots and "factory" not in kinds and l.pop>=2:
            gap=max(0,needs["ore"]-raw["ore"])+max(0,needs["oil"]-raw["oil"])
            staff_penalty=max(0,l.factories+1-l.pop/2)*1.3 if model!="A" else 0
            choices.append((6-gap*1.4-staff_penalty+(1 if n.trait=="industrial" else 0),l.id,"factory",6))
        if l.infra<3 and "infra" not in kinds:
            choices.append((3.5+max(0,l.used-l.slots+1)*2+(1 if n.trait=="frontier" else 0),l.id,"infra",5))
        if l.used<l.slots and l.academy<1 and "academy" not in kinds and l.pop>=3:
            choices.append((2.5+(2 if sum(x.factories for x in ls)>=4 else 0),l.id,"academy",6))
    return sorted(choices,key=lambda x:(-x[0],x[1],x[2]))

def finish_projects(lands,needs,supply,rng):
    for l in lands:
        if l.owner<0:continue
        if l.integration:
            l.integration-=1;continue
        if l.damage:continue
        waiting=[]
        for kind,left in l.projects:
            if left>1:waiting.append((kind,left-1));continue
            if kind.startswith("extract:"):
                g=kind.split(":")[1];l.extract[g]+=1
            elif kind=="factory":l.factories+=1
            elif kind=="infra":l.infra+=1
            elif kind=="academy":l.academy+=1
        l.projects=waiting
        if supply[l.owner]["food"]>=needs[l.owner]["food"]:
            l.pop=max(l.pop,min(3+2*l.infra+2*l.factories,l.pop+(.2+.10*l.infra)*rng.uniform(.8,1.2)))
        else:l.pop=max(1,l.pop-.12)

def run(c,trace=False):
    lands,ns=generate(c); n=c.actors
    if c.war_mode!="baseline":
        from war_design import WarDesign
        design=WarDesign(c)
    else:design=None
    total_cap=[0.]*n; used=[0.]*n; idle=[0.]*n; war_spend=[0.]*n; infra_spend=[0.]*n
    attacks=[0]*n; wins=[0]*n; settle_count=0; battle_count=0; damage_count=0
    shortage_rounds=0; trades=0; trade_volume=0.; first_war=None; first_trade=None; hostile=set(); pair_round={}; war_pairs=set(); engaged=set(); battle_sites=Counter()
    leader_at_mid=None; lead_share_mid=0.; rows=[]; actions=Counter(); research_spend=0.; reserve_spend=0.
    breakthroughs={};scores_history=[]; initial_owned=[len(own(lands,i)) for i in range(n)]
    for r in range(1,c.rounds+1):
        rng=random.Random(c.seed*1000003+r*1009) # round-specific, common across variants
        ownings=[own(lands,p) for p in range(n)]
        networks=[connected(ls,p) for p,ls in enumerate(ownings)]
        raw=[raw_supply(ls) for ls in networks];needs=[demand(ls,ns[i],c.model) for i,ls in enumerate(networks)]
        for i,x in enumerate(ns): x.gold+=.9+sum(l.infra*.18 for l in networks[i] if l.online)
        hostile={pair for pair,last in pair_round.items() if r-last<=2}
        if design:
            hostile=design.hostile(r,hostile)
            contracted,access_deals=design.supplies(raw,needs,ns,r)
            supply,deals=trade_round(lands,ns,contracted,needs,hostile,c.trade,rng)
            deals=access_deals+deals
        else:supply,deals=trade_round(lands,ns,raw,needs,hostile,c.trade,rng)
        if deals and first_trade is None:first_trade=r
        trades+=len(deals);trade_volume+=sum(x[3] for x in deals)
        # Snapshot all economies and decisions before resolving actions.
        budgets=[];ready=[]
        for i,x in enumerate(ns):
            cap,powered,rd,short=operating(networks[i],x,c.model,supply[i])
            score(networks[i],x,powered,supply[i],c.active_weight,c.milestone_weight)
            budgets.append(cap);ready.append(rd);total_cap[i]+=cap
            shortage_rounds+=int(short>.1)
        if not design:
            plans=[choose_policy(i,ownings[i],lands,ns,raw[i],needs[i],ready[i],budgets[i],c,r,hostile,rng) if ownings[i] else ("grow",None) for i in range(n)]
        else:
            from dataclasses import replace as dc_replace
            peaceful=dc_replace(c,war=False)
            design.proposals={}
            plans=[]
            for i in range(n):
                plans.append(design.policy(i,ownings[i],networks[i],lands,ns,raw[i],needs[i],supply[i],ready[i],budgets[i],r,deals,hostile,rng,operating,border,
                  lambda:choose_policy(i,ownings[i],lands,ns,raw[i],needs[i],ready[i],budgets[i],peaceful,r,hostile,rng)) if ownings[i] else ("grow",None))
        # Deliberately extreme policies for controlled head-to-head triangle tests.
        # All use the same remaining-budget investment policy.
        if c.fixed_postures:
            for i,posture in enumerate(c.fixed_postures):
                if not ownings[i] or not posture:continue
                foreign=[j for j in border(lands,i) if lands[j].owner>=0]
                if r<=c.fixed_opening:
                    posture="greed"
                if posture=="rush" and c.war and r>=3 and foreign:
                    plans[i]=("attack",max(foreign,key=lambda j:value(lands[j],raw[i],needs[i])))
                elif posture=="guard" and foreign:
                    plans[i]=("defend",None)
                elif posture=="greed" or not foreign:
                    free=[j for j in border(lands,i) if lands[j].owner<0]
                    plans[i]=("settle",max(free,key=lambda j:value(lands[j],raw[i],needs[i]))) if free and budgets[i]>=4 and sum(l.pop for l in ownings[i])>=4 else ("grow",None)
        attacks_now=[];settles=[]
        for i,(posture,target) in enumerate(plans):
            actions[posture]+=1
            x=ns[i];ls=ownings[i];budget=budgets[i]
            # Military readiness and sustained deployment consume current capacity.
            upkeep=min(budget,.35*x.army);budget-=upkeep;war_spend[i]+=upkeep
            if posture in ("attack","defend"):
                m=min(budget,c.attack_budget if posture=="attack" else 3)
                if posture=="defend" and c.guard_recruit_cap:
                    # Defense is a posture and an operating cost, not endless
                    # recruitment. Excess recruitment allocation stays civilian.
                    m=min(m,.75+2*max(0,c.guard_recruit_cap-x.army))
                    recruitment=max(0,m-.75)
                else:recruitment=min(3.5,m) if posture=="attack" else m
                budget-=m;war_spend[i]+=m
                x.army=min(sum(l.pop for l in ls)*.75+1,x.army+recruitment/2)
                if posture=="attack" and m>=max(2,c.attack_budget-1.5):attacks_now.append((i,target))
            elif posture=="settle" and budget>=4:
                budget-=4;settles.append((i,target));infra_spend[i]+=4
            else:
                # Demobilization and civilian reinvestment rather than army hoarding.
                x.army=max(1,x.army-.35)
            # Spend remaining capacity on multiple distinct projects; no free carryover.
            for utility,j,kind,cost in invests(networks[i],raw[i],needs[i],c.model,x):
                l=lands[j]
                if budget<cost or utility<.1:continue
                if kind=="repair":
                    if not l.damage:continue
                    l.damage-=1
                else:
                    if l.damage or len(l.projects)>=2 or any(k==kind for k,_ in l.projects):continue
                    if kind in ("factory","academy") and l.used>=l.slots:continue
                    l.projects.append((kind,c.maturation if kind in ("factory","academy") else 1))
                budget-=cost;infra_spend[i]+=cost
                if kind=="academy":research_spend+=cost
            # A limited, optional reserve investment absorbs surplus, not all idle industry.
            if budget>=2 and x.reserve<4 and supply[i]["oil"]>needs[i]["oil"]+1.5:
                q=min(budget/2,2,4-x.reserve,supply[i]["oil"]-needs[i]["oil"]-1)
                if q>=.5:x.reserve+=q;budget-=2*q;reserve_spend+=2*q
            used[i]+=budgets[i]-budget;idle[i]+=budget
        # Resolve simultaneous settlement conflicts, then attacks in shuffled order.
        rng.shuffle(settles)
        for i,j in settles:
            l=lands[j]
            if l.owner==-1 and any(lands[k].owner==i for k in l.neighbors):
                l.owner=i;l.integration=1;l.pop=max(2,l.pop);settle_count+=1
        # Capture requires an adjacent owned site. A defender's full army is not present
        # on every frontier; committed defense posture increases local concentration.
        rng.shuffle(attacks_now); attacked=set()
        for i,j in attacks_now:
            l=lands[j];q=l.owner
            if q<0 or q==i or j in attacked or not any(lands[k].owner==i for k in l.neighbors):continue
            if design and not design.allowed(i,q,r):continue
            goal=design.on_battle(i,q,j,r,lands,ns) if design else None
            attacked.add(j);attacks[i]+=1;battle_count+=1;engaged.update((i,q));battle_sites[j]+=1
            pair=(min(i,q),max(i,q));war_pairs.add(pair);pair_round[pair]=r
            if first_war is None:first_war=r
            power=ns[i].army*ready[i]
            defending=ns[q].army*ready[q]/max(1,len(ownings[q]))*(2.5 if plans[q][0]=="defend" else 1.7)+1+l.infra
            if plans[q][0]=="defend" and c.guard_concentration:
                defending=max(defending,ns[q].army*ready[q]*c.guard_concentration+1+l.infra)
            chance=power/(power+defending) if power+defending else .5
            victory=rng.random()<chance and (plans[q][0]!="defend" or chance>=c.guard_min_odds)
            # Both sides take losses; persistent damage reflects repeated fighting.
            ns[i].army=max(.5,ns[i].army-(.65 if victory else 1.5)*(c.guard_loss_multiplier if plans[q][0]=="defend" else 1))
            ns[q].army=max(.5,ns[q].army-(1.25 if victory else .5))
            # A successful assault is not necessarily occupation. Consecutive
            # successful attacks at the same site represent a sustained breach.
            key=(i,j)
            prev,steps=breakthroughs.get(key,(0,0))
            if victory:breakthroughs[key]=(r,steps+1 if prev==r-1 else 1)
            else:breakthroughs.pop(key,None)
            occupy=victory and breakthroughs[key][1]>=c.capture_steps
            damage_chance=.45 if victory else c.guard_failed_damage if plans[q][0]=="defend" else .65
            if c.guard_protect and plans[q][0]=="defend" and not occupy:damage_chance=0
            if rng.random()<damage_chance:
                old=l.damage;l.damage=min(2,l.damage+1);damage_count+=l.damage-old
                l.projects=[]
            if victory:
                if goal and goal.kind=="deny" and i==goal.initiator:
                    old=l.damage;l.damage=min(2,l.damage+1);damage_count+=l.damage-old;l.projects=[]
                elif occupy:
                    wins[i]+=1;l.owner=i;l.integration=c.integration_rounds;l.projects=[];breakthroughs.pop(key,None)
            if design:design.battle_result(goal,i,victory)
        if design:design.negotiate(r,lands,ns,raw,needs,plans,ready)
        finish_projects(lands,needs,supply,rng)
        # End-of-round current standing recomputed without spending reserves a second time.
        # Recompute supply from live ownership (new trade isn't assumed for the future).
        # Preserve existing deals only for sides still at peace; clamp by actual supply.
        after_net=[connected(own(lands,i),i) for i in range(n)]
        after=[raw_supply(ls) for ls in after_net]
        for a,b,g,amount in deals:
            if pair_round.get((min(a,b),max(a,b)))==r:continue
            q=min(amount,after[a][g]);after[a][g]-=q;after[b][g]+=q
        for i,x in enumerate(ns):
            ls=after_net[i]
            _,powered,_,_=operating(ls,x,c.model,after[i],False)
            score(ls,x,powered,after[i],c.active_weight,c.milestone_weight)
        scores=[x.vp for x in ns];scores_history.append(scores)
        if r==max(1,c.rounds//2):
            leader_at_mid=max(range(n),key=lambda i:scores[i]);lead_share_mid=max(scores)/max(sum(scores),1)
        if trace:rows.append((r,[(x.id,round(x.vp,1),len(own(lands,x.id)),round(x.army,1),plans[x.id][0]) for x in ns]))
    scores=[x.vp for x in ns];winner=max(range(n),key=lambda i:scores[i]);land_counts=[len(own(lands,i)) for i in range(n)]
    ranking=sorted(scores,reverse=True)
    return dict(seed=c.seed,actors=n,territories=c.territories,rounds=c.rounds,model=c.model,aggression=c.aggression,
      war=c.war,trade=c.trade,labor=c.labor,battles=battle_count,war_pairs=len(war_pairs),first_war=first_war or 0,
      first_trade=first_trade or 0,trade_deals=trades,trade_volume=trade_volume,settlements=settle_count,
      conquers=sum(wins),damage=damage_count,unused=sum(idle)/max(sum(total_cap),1),
      military_share=sum(war_spend)/max(sum(total_cap),1),shortage_share=shortage_rounds/(n*c.rounds),
      leader_stays=int(leader_at_mid==winner),mid_lead_share=lead_share_mid,
      winner_share=max(scores)/max(sum(scores),1),winner_gap=ranking[0]-ranking[1],
      winner=winner,winner_attacker=int(attacks[winner]>0),winner_trait=ns[winner].trait,repeat_battles=sum(v-1 for v in battle_sites.values()),
      unclaimed=sum(l.owner<0 for l in lands),eliminated=sum(k==0 for k in land_counts),
      total_vp=sum(scores),mean_vp=mean(scores),mean_capacity=sum(total_cap)/(n*c.rounds),
      winner_vp=scores[winner],grow=actions["grow"],defend=actions["defend"],attack=actions["attack"],settle=actions["settle"],
      nation_scores=scores,nation_attacks=attacks,nation_wins=wins,nation_land=land_counts,nation_capacity=total_cap,
      nation_initial=initial_owned,nation_engaged=sorted(engaged),trace=rows,war_mode=c.war_mode,
      **(design.stats() if design else {}))

def batch(seeds,rounds,models,actors,sizes,scope,fixed,aggression,trade,war,labor=False):
    for n in actors:
        for t in (sorted(set(fixed)) if scope=="fixed" else [n*s for s in sizes]):
            if t<2*n:continue
            for m in models:
                for k in range(seeds):
                    c=Config(n,t,rounds,m,aggression,war,trade,labor,k)
                    a=run(c)
                    # Paired peaceful counterfactual controls for map seed and economic rules.
                    peaceful=run(Config(n,t,rounds,m,aggression,False,trade,labor,k)) if war else a
                    at=[i for i,v in enumerate(a["nation_attacks"]) if v]
                    neutral=[i for i,v in enumerate(a["nation_attacks"]) if not v]
                    untouched=[i for i in range(n) if i not in a["nation_engaged"]]
                    # Non-initiators may be defenders; don't label them untouched neutrals.
                    a["attacker_vp_delta"]=mean(a["nation_scores"][i]-peaceful["nation_scores"][i] for i in at) if at else 0
                    a["noninitiator_vp_delta"]=mean(a["nation_scores"][i]-peaceful["nation_scores"][i] for i in neutral) if neutral else 0
                    a["untouched_vp_delta"]=mean(a["nation_scores"][i]-peaceful["nation_scores"][i] for i in untouched) if untouched else 0
                    a["untouched_count"]=len(untouched)
                    a["peace_total_vp_delta"]=a["total_vp"]-peaceful["total_vp"]
                    a["attackers"]=len(at)
                    yield a

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--seeds",type=int,default=25);ap.add_argument("--rounds",type=int,default=18)
    ap.add_argument("--actors",type=int,nargs="+",default=[3,4,6,8])
    ap.add_argument("--sizes",type=int,nargs="+",default=[3,5,8],help="territories per actor")
    ap.add_argument("--fixed",type=int,nargs="+",default=[24],help="fixed world territory counts")
    ap.add_argument("--scope",choices=("density","fixed"),default="density")
    ap.add_argument("--models",nargs="+",choices=MODELS,default=list(MODELS))
    ap.add_argument("--aggression",type=float,default=1);ap.add_argument("--no-trade",action="store_true");ap.add_argument("--no-war",action="store_true");ap.add_argument("--labor",action="store_true")
    ap.add_argument("--csv",type=Path);ap.add_argument("--trace",action="store_true")
    a=ap.parse_args()
    if a.seeds<1:ap.error("seeds must be positive")
    if a.trace:
        n=a.actors[0];t=a.fixed[0] if a.scope=="fixed" else n*a.sizes[0]
        x=run(Config(n,t,a.rounds,a.models[0],a.aggression,not a.no_war,not a.no_trade,a.labor),True)
        for r,row in x.pop("trace"):print(r,row)
        print(x);return
    rows=list(batch(a.seeds,a.rounds,a.models,a.actors,a.sizes,a.scope,a.fixed,a.aggression,not a.no_trade,not a.no_war,a.labor))
    if not rows:ap.error("no valid configurations")
    scalar=[k for k,v in rows[0].items() if not isinstance(v,list)]
    if a.csv:
        with a.csv.open("w",newline="") as f:
            wr=csv.DictWriter(f,fieldnames=scalar,extrasaction="ignore");wr.writeheader();wr.writerows(rows)
    print(f"{len(rows)} games, plus paired peaceful references when war enabled; {a.rounds} rounds")
    print("N   T Model Battles War% Deals  Idle% Mil% First  MidLead% WinAtk% AttackerΔ")
    for key in sorted({(x["actors"],x["territories"],x["model"]) for x in rows}):
        g=[x for x in rows if (x["actors"],x["territories"],x["model"])==key];avg=lambda k:mean(x[k] for x in g)
        fw=[x["first_war"] for x in g if x["first_war"]]
        print(f"{key[0]:2} {key[1]:3} {key[2]:5} {avg('battles'):7.2f} {100*len(fw)/len(g):4.0f} {avg('trade_deals'):5.1f} {100*avg('unused'):6.1f} {100*avg('military_share'):5.1f} {mean(fw) if fw else 0:5.1f} {100*avg('leader_stays'):8.1f} {100*avg('winner_attacker'):7.1f} {avg('attacker_vp_delta'):9.2f}")

if __name__=="__main__":main()
