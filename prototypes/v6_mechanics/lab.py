"""V6 mechanics lab: compare action systems on shared miniature geographic economies.
Standard library, reproducible. Deliberately heuristic, not a game-balance model.
"""
from dataclasses import dataclass, field
from collections import Counter
from statistics import mean
import random, math, argparse, csv

FAMILIES=("extract","industry","network","institute","frontier","military","diplomacy")
ECON=FAMILIES[:4]
ACTIONS=("extract","industry","network","institute","repair","settle","prepare","guard","assault","trade")
FAMILY=dict(zip(ACTIONS,("extract","industry","network","institute","network","frontier","military","military","military","diplomacy")))
MODES=("menu","strict","economic","hybrid","dual","tableau","program","engine","reserve","flex","charter","synergy","convert","flexconvert","cooldown")
GOODS=("oil","ore","food")
TRAITS=("industrial","commercial","agrarian","logistical")
SCENARIOS=("oil","corridor","estate")
@dataclass(frozen=True)
class Card:
    family:str
    grade:int=1
@dataclass
class Hex:
    q:int; r:int; territory:int
    asset:str=""
    damage:int=0
    timer:int=0
    geology:str=""
@dataclass
class Territory:
    id:int; region:int; owner:int=-1
    hexes:list=field(default_factory=list)
    integration:int=0
    adjacent:set=field(default_factory=set)
@dataclass
class Nation:
    id:int; trait:str; capital:int; deck:list
    discard:list=field(default_factory=list)
    hand:list=field(default_factory=list)
    installed:list=field(default_factory=list)
    cooldown:dict=field(default_factory=dict)
    army:float=1.5
    reserve:float=1.0
    gold:float=6
    prepared:int=-1
    prep_turn:int=-99
    scores:list=field(default_factory=list)
    milestones:set=field(default_factory=set)
    drafts:Counter=field(default_factory=Counter)
    early:Counter=field(default_factory=Counter)
    late:Counter=field(default_factory=Counter)
    stats:Counter=field(default_factory=Counter)
    estate:int=-1
    last_orders:list=field(default_factory=list)
@dataclass(frozen=True)
class Config:
    mode:str="hybrid"
    scenario:str="oil"
    actors:int=3
    width:int=3
    rounds:int=18
    seed:int=0
    hand:int=4
    draft:int=3
    focus:float=1.0
    shock:bool=True
    budget:int=2
    open_trade:bool=True
    # Only draft cards; no preselected doctrine/class.
    rarity:bool=True
    scope:str="economic" # production, economic, wide
    shortlist:int=0
    menu_discount:int=0
    order_system:str="shared"

def neighbors(q,r):
    return ((q+1,r),(q-1,r),(q,r+1),(q,r-1),(q+1,r-1),(q-1,r+1))
def world(c):
    rng=random.Random(c.seed); ts=[]; coords={}
    for y in range(2):
        for x in range(c.actors*c.width):
            i=len(ts);t=Territory(i,x)
            for dr in range(3):
                for dq in range(3):
                    h=Hex(x*3+dq,y*3+dr,i)
                    t.hexes.append(h);coords[h.q,h.r]=h
            ts.append(t)
    for t in ts:
        for h in t.hexes:
            for k in neighbors(h.q,h.r):
                if k in coords and coords[k].territory!=t.id:t.adjacent.add(coords[k].territory)
    ns=[]; w=c.actors*c.width
    for i in range(c.actors):
        x=i*c.width
        for tid in (x,w+x):
            t=ts[tid];t.owner=i
        scope=FAMILIES if c.mode=="strict" or c.scope=="wide" else ECON[:2] if c.scope=="production" else ECON
        deck=[Card(scope[j%len(scope)]) for j in range(9)]
        rng2=random.Random(c.seed*813+i);rng2.shuffle(deck)
        n=Nation(i,TRAITS[i%4],x,deck,estate=min(w-1,x+1))
        n.installed=[] if c.mode in ("convert","flexconvert") else [Card(scope[j%len(scope)]) for j in range(3)]
        ns.append(n)
    for t in ts:
        x=t.region
        # Soil/oil geology fixed on specific hexes. Distinct resource profiles.
        goods=[rng.choice(GOODS),rng.choice(GOODS),"food"]
        if c.scenario=="oil" and x%c.width==1:goods=["oil","oil","food"]
        if c.scenario=="corridor" and x%c.width==1:goods=["ore","oil","food"]
        if c.scenario=="estate" and x%c.width==1:goods=["food","ore","oil"]
        if t.owner>=0:
            goods=[("ore","oil","food")[t.owner%3],"food","ore"]
        for j,g in enumerate(goods):t.hexes[j].geology=g
        if t.owner>=0:
            t.hexes[0].asset="extract";t.hexes[1].asset="extract"
            if t.id==ns[t.owner].capital:
                t.hexes[3].asset="industry";t.hexes[4].asset="network"
        elif c.scenario=="corridor" and x%c.width==1:
            t.hexes[3].asset="industry";t.hexes[4].asset="network"
        elif c.scenario=="oil" and x%c.width==1:t.hexes[0].asset="extract"
    return ts,ns

def own(ts,n):return [t for t in ts if t.owner==n.id]
def network(ts,n):
    ls={t.id:t for t in own(ts,n) if t.integration==0}
    if not ls:return []
    start=n.capital if n.capital in ls else min(ls)
    seen={start};todo=[start]
    for k in todo:
        for j in ls[k].adjacent:
            if j in ls and j not in seen:seen.add(j);todo.append(j)
    return [ls[k] for k in sorted(seen)]
def assets(ls):
    return [h for t in ls for h in t.hexes if h.asset and h.damage==0 and h.timer==0]
def flows(ts,n,r,c):
    ls=network(ts,n);hs=assets(ls)
    raw={g:sum(1.5 for h in hs if h.asset=="extract" and h.geology==g) for g in GOODS}
    # External shock to oil supply, not card randomness. Different geographic economies respond differently.
    if c.shock and c.rounds//2<=r<c.rounds//2+3 and n.id==1:raw["oil"]*=.35
    f=sum(h.asset=="industry" for h in hs);net=sum(h.asset=="network" for h in hs)
    needs={"oil":f*.6+n.army*.22,"ore":f*.85,"food":len(ls)*.7}
    return ls,hs,raw,needs,f,net
def supply_trade(ts,ns,snap,r,c,hostile):
    supply=[x[2].copy() for x in snap]
    if not c.open_trade:return supply
    # Neighbors only; all commercial transfers conserve supply and payment.
    pairs=sorted({tuple(sorted((t.owner,ts[j].owner))) for t in ts for j in t.adjacent if t.owner>=0 and ts[j].owner>=0 and t.owner!=ts[j].owner})
    for i,j in pairs:
        if r-hostile.get((i,j),-99)<=2:continue
        for a,b in ((i,j),(j,i)):
            for g in GOODS:
                q=min(max(0,supply[a][g]-snap[a][3][g]),max(0,snap[b][3][g]-supply[b][g]),1+.25*min(snap[a][5],snap[b][5]),ns[b].gold)
                if q>.1:
                    supply[a][g]-=q;supply[b][g]+=q;ns[b].gold-=q;ns[a].gold+=q
                    ns[a].stats["trade_volume"]+=q;ns[b].stats["trade_volume"]+=q
    return supply
def capacity(snap,supply,n):
    ls,hs,raw,needs,f,net=snap
    oil=supply["oil"];ready=min(1,(oil+n.reserve)/max(.1,n.army*.22))
    use=min(n.reserve,max(0,n.army*.22+f*.6-oil));oil+=use
    powered=min(f,supply["ore"]/.85,max(0,oil-n.army*.22)/.6)
    cap=2+len(ls)*1.6+powered*2.5+net*.65 if ls else 0
    cap*=.8+.2*min(1,supply["food"]/max(.1,needs["food"]))
    return cap,powered,ready,use
def standing(ts,n,snap,supply,powered,r):
    ls,hs,raw,need,f,net=snap
    regions=Counter(t.region for t in ls)
    inst=sum(h.asset=="institute" for h in hs)
    caps=set()
    if powered>=2.5 and net>=1:caps.add("industrial")
    if powered>=1 and net>=3:caps.add("connected")
    if inst>=2 and powered>=1:caps.add("institutional")
    if raw["oil"]>=4.5 and net>=1:caps.add("energy")
    if raw["food"]>=4.5 and len(ls)>=4:caps.add("agrarian")
    if regions[n.estate]==2:caps.add("estate")
    n.milestones|=caps
    # No direct points for military forces, card ownership, or capture.
    active=len(ls)*.45+powered*.6+net*.35+3*len(caps)+.6*sum(v==2 for v in regions.values())
    return active+len(n.milestones)
def draft(n,c,r,snap,supply):
    if c.mode in ("menu","engine") or not c.draft or r%c.draft:return
    rng=random.Random(c.seed*100003+9001*n.id+79*r)
    fams=list(FAMILIES if c.mode=="strict" or c.scope=="wide" else ECON[:2] if c.scope=="production" else ECON)
    offers=[Card(f,2 if c.rarity and r>=c.draft*2 and rng.random()<.18 else 1) for f in rng.sample(fams,min(3,len(fams)))]
    n.stats["draft_options"]+=len(offers)+1
    ls,hs,raw,needs,f,net=snap
    deficit=sum(max(0,needs[g]-supply[g]) for g in GOODS)
    # Agent values cards for present use and evidence of prior investment, not a
    # preassigned archetype. Focus controls strength of endogenous specialization.
    preferences={"extract":1+deficit*.8,"industry":2+max(0,sum(supply[g]-needs[g] for g in ("oil","ore")))*.3,
        "network":1.5+max(0,len(ls)-net)*.3,"institute":1+(r/c.rounds)*1.8,
        "frontier":1.4,"military":1.4,"diplomacy":1.1}
    def val(card):return preferences[card.family]+c.focus*.32*n.drafts[card.family]+.8*(card.grade-1)
    chosen=max(offers,key=val)
    if c.mode in ("convert","flexconvert") and r>=6 and len(n.installed)<2 and net>=1:
        # Reinvest a card into an institution only after its real economy exists.
        # Conversion consumes this draft opportunity and thins the rotating deck.
        eligible=[card for card in n.hand if sum(h.asset==card.family for h in hs)>=2 and not any(x.family==card.family for x in n.installed)]
        if eligible:
            card=max(eligible,key=val)
            if val(card)+.5>=val(chosen):
                n.hand.remove(card);n.installed.append(card)
                n.stats["conversions"]+=1;n.stats["draft_options"]+=1
                return
    pool=n.installed if c.mode in ("tableau","charter") else n.deck if c.mode=="cooldown" else n.deck+n.discard+n.hand
    # Replace or pass when the deck is full rather than accumulating dead copies.
    limit=3 if c.mode in ("tableau","charter") else 11
    if len(pool)>=limit:
        old=min(pool,key=val)
        if val(chosen)<val(old)+.25:return
        if c.mode in ("tableau","charter"):n.installed.remove(old)
        else:
            for container in (n.discard,n.deck,n.hand):
                if old in container:container.remove(old);break
    if c.mode in ("tableau","charter"):n.installed.append(chosen)
    elif c.mode=="cooldown":n.deck.append(chosen)
    else:n.discard.append(chosen)
    n.drafts[chosen.family]+=1;n.stats["drafts"]+=1
    (n.early if r<=c.rounds//2 else n.late)[chosen.family]+=1
def draw(n,c,r):
    if c.mode in ("menu","tableau","charter"):return
    if c.mode=="cooldown":
        # Used cards wait one full round. Unused cards remain available, so a
        # player knows which capabilities can be relied on next turn.
        available=[card for card in n.deck if n.cooldown.get(card.family,0)<r]
        n.hand=available[:c.hand]
        return
    if c.mode!="reserve":n.discard.extend(n.hand);n.hand=[]
    rng=random.Random(c.seed*90211+n.id*193+r*17)
    while len(n.hand)<c.hand:
        if not n.deck:
            if not n.discard:break
            n.deck=n.discard;n.discard=[]
            if c.mode not in ("program","cooldown"):rng.shuffle(n.deck)
        n.hand.append(n.deck.pop(0))
def enables(n,c,action,used):
    fam=FAMILY[action]
    if c.mode=="menu":return [(None,c.menu_discount if fam in ECON else 0)]
    pool=n.installed if c.mode in ("tableau","charter") else n.hand+n.installed if c.mode in ("convert","flexconvert") else n.hand
    scope=FAMILIES if c.mode=="strict" or c.scope=="wide" else ECON[:2] if c.scope=="production" else ECON
    matched=[(i,card.grade) for i,card in enumerate(pool) if card.family==fam and fam in scope and i not in used]
    if c.mode in ("flex","flexconvert","cooldown") and fam in scope:
        alternate={"extract":"network","industry":"extract","network":"institute","institute":"industry"}
        matched += [(i,1) for i,card in enumerate(pool) if card.family==alternate.get(fam) and i not in used]
    # Strict card gate includes basic military and commercial orders. Economic
    # mode gates only economy; the hybrid mode never gates fundamentals.
    if c.mode=="strict" or (c.mode=="economic" and fam in scope):return matched
    if c.mode=="dual" and fam in scope:
        return matched+[(i,0) for i,card in enumerate(pool) if i not in used and card.family!=fam]
    return [(None,0)]+matched
def options(ts,n,snap,supply,ns,r,c,hostile):
    ls,hs,raw,needs,f,net=snap; owned=own(ts,n)
    if not owned:return []
    deficit={g:max(0,needs[g]-supply[g]) for g in GOODS};out=[]
    # Costs, heuristic desirability, target, action. Collapse identical local
    # candidates to best two per family before card assignment (a UI affordance).
    for t in ls:
        for k,h in enumerate(t.hexes):
            if h.timer:continue
            if h.damage and h.asset:out.append((5+h.damage,3,t.id,k,"repair"));continue
            if h.asset:continue
            if h.geology:
                benefit=2+1.9*deficit[h.geology]+.25*(h.geology=="oil")+.2*(n.trait=="agrarian" and h.geology=="food")
                out.append((benefit,3,t.id,k,"extract"))
            else:
                out.append((3.5-.6*(deficit["oil"]+deficit["ore"])+.3*(n.trait=="industrial")-.22*f,5,t.id,k,"industry"))
                out.append((2.8+.25*len(ls)-.45*net+.4*(n.trait=="logistical"),4,t.id,k,"network"))
                out.append((1.5+1.8*r/c.rounds+.35*f-.7*sum(x.asset=="institute" for x in hs),5,t.id,k,"institute"))
    border=sorted({j for t in owned for j in t.adjacent if ts[j].owner!=n.id})
    for j in border:
        t=ts[j]
        g=Counter(h.geology for h in t.hexes if h.geology)
        value=1+sum(g[k]*(.35+deficit[k]*.8) for k in GOODS)+1.1*sum(h.asset in ("industry","network") for h in t.hexes)
        if t.region==n.estate:value+=1.4
        if t.owner<0:out.append((value*.62+1.5,4,j,-1,"settle"));continue
        if r<4 or r>c.rounds-2:continue
        rival=ns[t.owner]
        odds=n.army/(n.army+rival.army+1)
        grievance=max(0,(rival.scores[-1] if rival.scores else 0)-(n.scores[-1] if n.scores else 0))*.07
        target=value*(.7+odds)+grievance-3
        if n.prepared==t.owner and n.prep_turn==r-1:
            out.append((target+1.2,5,j,-1,"assault"))
        elif n.army<5:out.append((target,3,j,-1,"prepare"))
    if any(ts[j].owner>=0 for j in border):
        threat=max(ns[ts[j].owner].army for j in border if ts[j].owner>=0)
        if n.army<min(4,threat+1):out.append((1.8+max(0,threat-n.army)*.8,2,-1,-1,"guard"))
    # Commercial offer is a deliberate investment to improve gold/market access,
    # routine reciprocal trade above remains available in all modes.
    if n.gold<10 and c.open_trade:out.append((1.7+.15*sum(max(0,raw[g]-needs[g]) for g in GOODS),2,-1,-1,"trade"))
    return out
def select(ts,n,snap,supply,ns,r,c,hostile,budget):
    used=set();plans=[];occupied=set();n.last_orders=[]
    opts=options(ts,n,snap,supply,ns,r,c,hostile)
    # Track actual feasible action types separately from full target/card combinations.
    initial=[o for o in opts if o[1]<=budget]
    legal_before={o[4] for o in initial}
    legal_after={o[4] for o in initial if enables(n,c,o[4],used)}
    n.stats["opportunities"]+=len(legal_before)
    n.stats["blocked_types"]+=len(legal_before-legal_after)
    n.stats["legal_types"]+=len(legal_after)
    n.stats["rounds_planned"]+=1
    if supply["oil"]+.1<snap[3]["oil"]:
        n.stats["oil_crisis"]+=1
        # Feasible crisis options with actual oil geology, not generic cards.
        useful=[o for o in initial if o[4]=="extract" and ts[o[2]].hexes[o[3]].geology=="oil"]
        n.stats["oil_response_available"]+=int(bool(useful))
        n.stats["oil_response_blocked"]+=int(bool(useful) and not any(enables(n,c,o[4],used) for o in useful))
    if "assault" in legal_before:n.stats["assault_opportunity"]+=1;n.stats["assault_blocked"]+=int("assault" not in legal_after)
    for slot in range(c.budget+(c.order_system=="parallel")):
        cand=[]
        for util,cost,t,k,a in opts:
            # Independent operational bandwidth, still paid from the SAME stock of
            # production. Reserve = one of two slots dedicated to civil investment.
            if c.order_system=="parallel" and slot==c.budget and FAMILY[a]!="military":continue
            if c.order_system=="civil-first" and slot==0 and FAMILY[a] not in ECON:continue
            if (t,k) in occupied or (a in ("prepare","assault","guard","trade","settle") and any(p[-1]==a for p in plans)):continue
            for i,grade in enables(n,c,a,used):
                if (c.mode=="charter" or c.mode in ("convert","flexconvert") and i is not None and i>=len(n.hand)) and i is not None:
                    # An institution is useful only while its supporting assets
                    # operate. It cannot discount its own prerequisites into existence.
                    source=n.installed[i] if c.mode=="charter" else n.installed[i-len(n.hand)]
                    if sum(h.asset==source.family for h in snap[1])<2:continue
                if c.mode=="synergy" and i is not None and t>=0 and k>=0:
                    complement={"extract":"network","industry":"extract","network":"industry","institute":"industry"}
                    if any(h.asset==complement.get(a) and not h.damage and not h.timer for h in ts[t].hexes):
                        grade=min(2,grade+1)
                # Same base action and costs across modes. Card grants bounded
                # efficiency; military/diplomatic cards only in strict mode.
                actual=max(1,cost-grade)
                if actual>budget:continue
                if a in ("prepare","guard","assault") and any(FAMILY[p[-1]]=="military" for p in plans):continue
                score=util+.45*grade-.12*actual
                if a=="industry" and any(p[-1]=="industry" for p in plans):score-=.8
                cand.append((score,actual,t,k,a,i,grade))
        n.stats["raw_choices"]+=len(cand)
        n.stats["slots"]+=1
        # Deduplicate same target/action/card grade (identical copies), top
        # two sites per family represent actual shortlist UI, not exact cognition.
        distinct={(a,t,k,grade) for _,_,t,k,a,_,grade in cand}
        n.stats["distinct_choices"]+=len(distinct)
        if c.shortlist:
            # One representative per action/card grade/territory, then a bounded
            # number of sites per action. Preserve the best-scored candidate.
            ordered=sorted(cand,key=lambda z:(z[0],-z[1],-z[2],-z[3]),reverse=True)
            limited=[];counts=Counter();targets=set()
            for z in ordered:
                key=(z[4],z[2],z[6])
                if key in targets or counts[z[4]]>=c.shortlist:continue
                targets.add(key);counts[z[4]]+=1;limited.append(z)
            cand=limited
        n.stats["presented_choices"]+=len(cand) if c.shortlist else len(distinct)
        if not cand:break
        score,cost,t,k,a,i,grade=max(cand,key=lambda z:(z[0],-z[1],-z[2],-z[3]))
        if score<.2:break
        budget-=cost;plans.append((cost,t,k,a));occupied.add((t,k))
        pool=n.installed if c.mode in ("tableau","charter") else n.hand+n.installed if c.mode in ("convert","flexconvert") else n.hand
        n.last_orders.append(dict(action=a,territory=t,hex=k,cost=cost,
            card=pool[i].family if i is not None else None,bonus=grade))
        if i is not None:
            used.add(i);n.stats["cards_used"]+=1
            n.stats["card_matches"]+=int(grade>0)
            if c.mode in ("convert","flexconvert") and i>=len(n.hand):n.stats["institution_uses"]+=1
            if grade>0 and r>c.rounds//2:
                n.stats["late_matches"]+=1
                n.stats["early_family_matches"]+=int(FAMILY[a] in n.early)
        elif c.mode!="menu":n.stats["basic_orders"]+=1
        n.stats["orders"]+=1;n.stats["action_"+a]+=1
        if r>c.rounds//2:n.stats["late_"+FAMILY[a]]+=1
        else:n.stats["early_"+FAMILY[a]]+=1
    if c.mode in ("tableau","charter"):
        n.stats["cards_drawn"]+=len(n.installed)
        n.stats["unused_cards"]+=len(n.installed)-len(used)
    elif c.mode!="menu":
        exposure=len(n.hand)+(len(n.installed) if c.mode in ("convert","flexconvert") else 0)
        n.stats["cards_drawn"]+=exposure
        n.stats["unused_cards"]+=exposure-len(used)
    if c.mode=="cooldown":
        for i in sorted(used):
            card=n.hand[i];n.cooldown[card.family]=r+1
            if card in n.deck:n.deck.remove(card);n.deck.append(card)
        n.hand=[]
    if c.mode=="reserve":
        remaining=[card for i,card in enumerate(n.hand) if i not in used]
        # Preserve two unspent cards: prefer rare and previously chosen families.
        keep=sorted(remaining,key=lambda card:(card.grade,n.drafts[card.family]),reverse=True)[:2]
        consumed=[card for i,card in enumerate(n.hand) if i in used]
        for card in keep:remaining.remove(card)
        n.discard.extend(consumed+remaining);n.hand=keep
    if not plans:n.stats["idle_rounds"]+=1
    return plans,budget
def run(c,trace=False):
    if c.mode not in MODES or c.actors<2 or c.width<2 or c.hand<1 or c.budget<1:raise ValueError(c)
    ts,ns=world(c);hostile={};breaches={};battles=0;captures=0;first=0;log=[]
    for r in range(1,c.rounds+1):
        rng=random.Random(c.seed*1000003+r*7919)
        for t in ts:
            t.integration=max(0,t.integration-1)
            for h in t.hexes:
                h.timer=max(0,h.timer-1)
        snap=[flows(ts,n,r,c) for n in ns]
        for n in ns:n.gold+=.75
        supply=supply_trade(ts,ns,snap,r,c,hostile)
        plans=[];read=[];guards=set()
        for i,n in enumerate(ns):
            cap,powered,ready,use=capacity(snap[i],supply[i],n)
            n.reserve=max(0,n.reserve-use)
            n.reserve=min(3,n.reserve+max(0,supply[i]["oil"]-snap[i][3]["oil"])*.4)
            n.stats["capacity"]+=cap
            if c.rounds//2<=r<c.rounds//2+3:n.stats["shock_capacity"]+=cap
            if c.rounds//2+3<=r<c.rounds//2+6:n.stats["recovery_capacity"]+=cap
            n.stats["shortage_rounds"]+=int(any(supply[i][g]+.1<snap[i][3][g] for g in GOODS))
            n.scores.append(standing(ts,n,snap[i],supply[i],powered,r))
            if c.mode=="engine":
                # Land/institution engine: assets themselves make the deck.
                # Cards vanish when an asset is disconnected/damaged/captured.
                counts=Counter(h.asset for h in snap[i][1] if h.asset in ECON)
                n.deck=[Card(f) for f in ECON]+[Card(f) for f in ECON for _ in range(min(3,counts[f]))]
                random.Random(c.seed*1733+n.id*97+r*31).shuffle(n.deck)
                n.hand=[];n.discard=[]
            if c.mode=="cooldown":
                draft(n,c,r,snap[i],supply[i]);draw(n,c,r)
            else:draw(n,c,r);draft(n,c,r,snap[i],supply[i])
            before=[(x.family,x.grade) for x in n.hand]
            p,left=select(ts,n,snap[i],supply[i],ns,r,c,hostile,max(0,cap-.45*n.army))
            if trace:
                log.append(dict(round=r,nation=i,owned=[t.id for t in own(ts,n)],hand=before,
                    institutions=[(x.family,x.grade) for x in n.installed] if c.mode in ("tableau","charter","convert","flexconvert") else [],
                    supply={g:round(supply[i][g],2) for g in GOODS},need={g:round(snap[i][3][g],2) for g in GOODS},
                    capacity=round(max(0,cap-.45*n.army),2),standing=round(n.scores[-1],2),orders=n.last_orders.copy(),
                    drafts=dict(n.drafts),army=round(n.army,2)))
            n.stats["unused_capacity"]+=left;plans.append(p);read.append(ready)
            if any(a=="guard" for _,_,_,a in p):guards.add(i)
        settlements=[];attacks=[]
        for i,p in enumerate(plans):
            n=ns[i]
            for cost,t,k,a in p:
                if a=="settle":settlements.append((i,t));continue
                if a=="prepare":
                    if ts[t].owner>=0:n.prepared=ts[t].owner;n.prep_turn=r;n.army=min(6,n.army+1.3)
                elif a=="guard":n.army=max(n.army,min(4,n.army+.8))
                elif a=="assault":attacks.append((i,t));n.prepared=-1
                elif a=="trade":n.gold+=2.5
                elif t>=0 and ts[t].owner==i:
                    h=ts[t].hexes[k]
                    if a=="repair":h.damage=max(0,h.damage-1)
                    elif not h.asset:h.asset=a;h.timer=2 if a in ("industry","institute") else 1
            if not any(a in ("prepare","guard","assault") for _,_,_,a in p):n.army=max(1,n.army-.15)
        rng.shuffle(settlements)
        for i,t in settlements:
            if ts[t].owner<0 and any(ts[j].owner==i for j in ts[t].adjacent):ts[t].owner=i;ts[t].integration=1
        rng.shuffle(attacks);seen=set()
        for i,j in attacks:
            t=ts[j];q=t.owner
            if q in (-1,i) or j in seen or not any(ts[k].owner==i for k in t.adjacent):continue
            seen.add(j);battles+=1;first=first or r;ns[i].stats["attacks"]+=1;ns[q].stats["defenses"]+=1
            hostile[tuple(sorted((i,q)))]=r
            atk=ns[i].army*read[i];de=1+ns[q].army*read[q]*(1.4 if q in guards else .65)
            won=rng.random()<atk/max(.01,atk+de)
            ns[i].army=max(.5,ns[i].army-(.5 if won else 1))
            ns[q].army=max(.5,ns[q].army-(.7 if won else .25))
            key=(i,j)
            if won and breaches.get(key,0)>=r-2:
                captures+=1;t.owner=i;t.integration=2;breaches.pop(key,None)
                ns[i].stats["captures"]+=1
                active=[h for h in t.hexes if h.asset and not h.damage]
                if active and rng.random()<.35:rng.choice(active).damage=1
            elif won:breaches[key]=r
            else:breaches.pop(key,None)
    # live end-state, no phantom future trade or reserve consumption
    final=[]
    for n in ns:
        snap=flows(ts,n,c.rounds+1,c)
        _,powered,_,_=capacity(snap,snap[2],n)
        final.append(standing(ts,n,snap,snap[2],powered,c.rounds+1))
    st=sum((n.stats for n in ns),Counter());den=c.actors*c.rounds
    earlylate=[]
    for n in ns:
        if n.early and n.late:earlylate.append(sum(v for f,v in n.late.items() if n.early[f])/sum(n.late.values()))
    selected=[n for n in ns if n.drafts]
    shares=[max(n.drafts.values())/sum(n.drafts.values()) for n in selected]
    result=dict(mode=c.mode,scenario=c.scenario,actors=c.actors,width=c.width,rounds=c.rounds,seed=c.seed,hand=c.hand,focus=c.focus,shock=c.shock,budget=c.budget,
        scope=c.scope,shortlist=c.shortlist,order_system=c.order_system,standing=mean(final),winner=max(final),winner_gap=max(final)-sorted(final)[-2],battles=battles/c.actors,captures=captures/c.actors,
        war=int(battles>0),first_war=first,trade=st["trade_volume"]/2/c.actors,capacity=st["capacity"]/den,shortage=st["shortage_rounds"]/den,
        idle=st["idle_rounds"]/den,orders=st["orders"]/den,blocked=st["blocked_types"]/max(1,st["opportunities"]),
        legal=st["legal_types"]/den,choices=st["distinct_choices"]/max(1,st["slots"]),presented=st["presented_choices"]/max(1,st["slots"]),
        card_use=st["cards_used"]/max(1,st["cards_drawn"]),matched=st["card_matches"]/max(1,st["orders"]),basic=st["basic_orders"]/max(1,st["orders"]),
        draft_options=st["draft_options"]/den,drafts=st["drafts"]/c.actors,repeat_family=mean(earlylate) if earlylate else 0,
        draft_concentration=mean(shares) if shares else 0,eliminated=sum(not own(ts,n) for n in ns),
        prep=st["action_prepare"]/c.actors,guard=st["action_guard"]/c.actors,expansion=st["action_settle"]/c.actors,
        draft_families=len(set(f for n in ns for f in n.drafts)),early_family_matches=st["early_family_matches"]/max(1,st["late_matches"]),
        crisis_block=st["oil_response_blocked"]/max(1,st["oil_response_available"]),assault_block=st["assault_blocked"]/max(1,st["assault_opportunity"]),
        milestones=mean(len(n.milestones) for n in ns),conversions=st["conversions"]/c.actors,institution_uses=st["institution_uses"]/c.actors,
        focal_standing=final[1],focal_shock_cap=ns[1].stats["shock_capacity"]/3,focal_recovery_cap=ns[1].stats["recovery_capacity"]/3)
    if trace:result["trace"]=log
    return result

if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--mode",choices=MODES,default="hybrid");p.add_argument("--scenario",choices=SCENARIOS,default="oil");p.add_argument("--seed",type=int,default=0);a=p.parse_args()
    print(run(Config(mode=a.mode,scenario=a.scenario,seed=a.seed)))
