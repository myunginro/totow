"""V6 endgame experiment. Isolated runner over the existing hex economy.
All costs, thresholds and agent weights are diagnostic, not production rules.
"""
from dataclasses import dataclass, replace
from collections import Counter, defaultdict
from statistics import mean
import random, csv, argparse, math
import lab

ROUTES=("industrial","territorial","commercial","military","institutional")
MODES=("fixed","instant","single","multi_auto","multi","declaration")
@dataclass(frozen=True)
class Rules:
    mode:str="multi"
    actors:int=4
    width:int=3
    scenario:str="oil"
    deadline:int=20
    window:int=3
    threshold:float=25
    sustain:int=2
    floor:float=0.0 # declaration standing as fraction of current leader
    seek:float=1.2 # heuristic appetite for approaching qualification
    strict_military:bool=True
    calibrated:bool=False
    embargo:bool=False
    score_maturity:int=2
    frontier:bool=False
    trigger_min:int=1
    scale:float=1.0
    architecture:str="threshold"
    absolute_floor:float=0.0
    world_ready:bool=False
    seed:int=0

def trade(ts,ns,snaps,r,hostile,scores,leader,embargo):
    """Adjacent surplus trade, with measured actual counterparties."""
    supply=[x[2].copy() for x in snaps];vol=[0.]*len(ns);partners=[set() for n in ns]
    pairs=sorted({tuple(sorted((t.owner,ts[j].owner))) for t in ts for j in t.adjacent
                  if t.owner>=0 and ts[j].owner>=0 and t.owner!=ts[j].owner})
    for a,b in pairs:
        if r-hostile.get((a,b),-99)<=2:continue
        for i,j in ((a,b),(b,a)):
            if embargo and j==leader and scores[j]>scores[i]+4:continue
            for g in lab.GOODS:
                q=min(max(0,supply[i][g]-snaps[i][3][g]),max(0,snaps[j][3][g]-supply[j][g]),
                      1+.25*min(snaps[i][5],snaps[j][5]),ns[j].gold)
                if q>.1:
                    supply[i][g]-=q;supply[j][g]+=q;ns[j].gold-=q;ns[i].gold+=q
                    vol[i]+=q;vol[j]+=q;partners[i].add(j);partners[j].add(i)
    return supply,vol,partners

def facts(snap,sup,cap,powered,ready,n,volume,partners,c):
    ls,hs,raw,need,f,net=snap;reg=Counter(t.region for t in ls);inst=sum(h.asset=="institute" for h in hs)
    whole=sum(v==2 for v in reg.values());resources=sum(raw.values())
    # All qualifications refer to real operating conditions, not counters spent
    # on a separate track. Fractions help heuristic candidate selection only.
    if c.calibrated:
        # Slower territory, easier actual commerce and institutional access.
        landgoal,regiongoal,volgoal,instgoal,industrygoal=7,3,1.0,1,3.5
    else:landgoal,regiongoal,volgoal,instgoal,industrygoal=5,2,1.8,2,3.5
    landgoal=max(1,landgoal*c.scale);regiongoal=max(1,regiongoal*c.scale);volgoal*=c.scale;instgoal*=c.scale;industrygoal*=c.scale
    qual={
        "industrial":min(powered/industrygoal,net/2),
        "territorial":min(len(ls)/landgoal,whole/regiongoal),
        "commercial":min(volume/volgoal,len(partners),net/2,powered/1.5),
        "military":min(n.army/min(5.6,4.5*c.scale),ready/.95,cap/(10*c.scale),net/2,powered/1.5) if c.strict_military else n.army/4.5,
        "institutional":min(inst/instgoal,net/2,powered/2),
    }
    if c.architecture=="structural":
        # Local maturity of territorial regions: physical improvement on both
        # integrated territories, a complementary industry/network somewhere.
        developed=0
        for rid in reg:
            members=[t for t in ls if t.region==rid]
            if len(members)<2:continue
            sites=[lab.assets([t]) for t in members]
            if all(sites) and sum(len(x) for x in sites)>=4 and any(h.asset in ("industry","network") for x in sites for h in x):developed+=1
        qual={
          "industrial":min(powered/(3.5*c.scale),net/2),
          "territorial":min(developed/(2*c.scale),len(ls)/max(4,c.width+1)),
          "commercial":min(max(len(partners)/2,volume/(2.5*c.scale)),volume/(1.2*c.scale),net/2,powered/1),
          "military":min(n.army/3.8,ready/.95,cap/(9*c.scale),net/2,powered/1.5),
          "institutional":min(inst/(2*c.scale),net/2,powered/1.5),
        }
    caps=set()
    if powered>=2.5 and net>=1:caps.add("industrial")
    if powered>=1 and net>=3:caps.add("connected")
    if inst>=2 and powered>=1:caps.add("institutional")
    if raw["oil"]>=4.5 and net>=1:caps.add("energy")
    if raw["food"]>=4.5 and len(ls)>=4:caps.add("agrarian")
    if reg[n.estate]==2:caps.add("estate")
    if volume>=1.5 and net>=2 and partners:caps.add("commerce")
    base=len(ls)*.45+powered*.6+net*.35+.6*whole
    return qual,caps,base

def update_streak(streak,keys):
    """Continuous qualification; missing a checkpoint resets the streak."""
    for k in set(streak)|set(keys):
        streak[k]=streak[k]+1 if k in keys else 0

def winner_indices(scores):
    m=max(scores);return [i for i,s in enumerate(scores) if math.isclose(s,m,abs_tol=1e-7)]

def qualification(qual,streak,scores,i,c):
    if c.mode=="instant":return ["standing"] if scores[i]>=c.threshold else []
    if c.mode in ("single","declaration"):
        return ["standing"] if scores[i]>=c.threshold and streak[i]["standing"]>=c.sustain else []
    if c.mode in ("multi","multi_auto"):
        if scores[i]<max(max(scores)*c.floor,c.absolute_floor):return []
        return [k for k in ROUTES if qual[i][k]>=1 and streak[i][k]>=c.sustain]
    return []

def select_decl(c,r,scores,history,eligible,ns,qual):
    candidates=[i for i,x in enumerate(eligible) if x]
    if not candidates:return None,None
    if c.mode in ("multi","declaration"):
        # Forecast recent gain; allow a plausible military challenger to declare
        # from behind. This is a heuristic policy, not an equilibrium model.
        def viable(i):
            trends=[(scores[j]-history[-min(3,len(history))][j])/max(1,min(3,len(history))-1) if len(history)>1 else 0 for j in range(len(ns))]
            project=[s+c.window*t*.7 for s,t in zip(scores,trends)]
            intervention=3.5 if ns[i].prepared>=0 and ns[i].army>=3.5 else 0
            return scores[i]>=max(scores)-2 or project[i]+intervention>=max(project)-1
        candidates=[i for i in candidates if viable(i)]
        if not candidates:return None,None
    # Simultaneous declarations: highest current standing, then seeded neutral tie.
    i=max(candidates,key=lambda j:(scores[j],random.Random(c.seed*1009+r*59+j).random()))
    route=max(eligible[i],key=lambda k:qual[i].get(k,0))
    return i,route

def orders(ts,ns,n,snap,sup,c,base,r,budget,scores,progress,route,declared,remaining,ready):
    opts=lab.options(ts,n,snap,sup,ns,r,base,{},)
    # Extend original prepare/assault action: persistence and target-specific
    # breach make two successful engagements necessary, rather than instant capture.
    opts=[o for o in opts if o[-1] not in ("guard","prepare","assault","trade")]
    owned=lab.own(ts,n);border=sorted({j for t in owned for j in t.adjacent if ts[j].owner!=n.id})
    rival_targets=[j for j in border if ts[j].owner>=0]
    if n.army<5.6 and owned:opts.append((2.5,3,-1,-1,"muster"))
    for t in owned:
        enemies=[j for j in t.adjacent if ts[j].owner>=0 and ts[j].owner!=n.id]
        if not enemies:continue
        threats=[ns[ts[j].owner] for j in enemies]
        threat=max((x.army for x in threats),default=0)
        targeted=any(getattr(x,"operation",-1)==t.id for x in threats)
        value=2.1+.45*sum(h.asset in ("industry","network") for h in t.hexes)
        if targeted:value+=3.0+1.2*(declared is not None)
        elif threat>n.army*1.5:value+=.8
        opts.append((value,2,t.id,-1,"guard"))
    for j in rival_targets:
        q=ts[j].owner;t=ts[j]
        shortage={g:max(0,snap[3][g]-sup[g]) for g in lab.GOODS}
        useful=sum(.3+shortage[h.geology]*.65 for h in t.hexes if h.geology)+.85*sum(h.asset in ("industry","network") for h in t.hexes)
        value=1.2+useful*.36+.14*max(0,scores[q]-scores[n.id])
        if declared is not None and scores[q]>=max(scores)-2 and scores[n.id]>=max(scores)-12:
            value+=2.0
        if getattr(n,"operation",-1)==j and n.prep_turn<r:
            value+=1.7+1.2*int(getattr(n,"breach",-1)==j)
            if remaining<1:continue
            opts.append((value,5,j,-1,"assault"))
        elif r>=3 and remaining>=3 and n.army>=2.2:
            opts.append((value-.4,3,j,-1,"prepare"))
    # Route preference acts only before declaration. A route can change organically.
    boosts={
      "industrial":{"industry":1,"extract":.7,"network":.4},
      "territorial":{"settle":1.25,"prepare":.6,"assault":.9},
      "commercial":{"network":1.1,"extract":.6,"industry":.3},
      "military":{"muster":1.35,"prepare":.45,"network":.5,"industry":.3},
      "institutional":{"institute":1.35,"industry":.4,"network":.4},
    }.get(route,{})
    # Endgame policy favors mature standing and protection, disallows late new
    # projects that cannot mature in time. It may still make bad decisions.
    card_used=False;selected=[];occupied=set()
    for slot in range(2):
        cand=[]
        for util,cost,t,k,a in opts:
            if (t,k) in occupied or a in ("assault","prepare","muster","guard") and any(x[-1] in ("assault","prepare","muster","guard") for x in selected):continue
            if a=="settle" and any(x[-1]=="settle" for x in selected):continue
            if declared is None and c.mode in ("multi","multi_auto"):
                util+=c.seek*boosts.get(a,0)
            if a=="muster" and n.army>=4.5:util-=1.4
            if declared is not None:
                if a in ("industry","institute") and remaining<2:continue
                if a in ("extract","network","settle") and remaining<1:continue
                if a=="muster" and remaining<3:continue
                if a=="assault" and getattr(n,"breach",-1)!=t and remaining<2:continue
            fam=lab.FAMILY.get(a)
            discount=0 if card_used or fam not in lab.ECON else max([x.grade for x in n.hand if x.family==fam]+[0])
            actual=max(1,cost-discount)
            if actual>budget:continue
            cand.append((util-.11*actual+.25*discount,actual,t,k,a,discount))
        if not cand:break
        _,cost,t,k,a,discount=max(cand,key=lambda x:(x[0],-x[1],-x[2],-x[3]))
        selected.append((cost,t,k,a));occupied.add((t,k));budget-=cost;card_used|=bool(discount)
    return selected

def run(c,trace=False):
    base=lab.Config(mode="hybrid",scenario=c.scenario,actors=c.actors,width=c.width,rounds=c.deadline,seed=c.seed,shock=False)
    if c.mode not in MODES or c.window<0 or c.deadline<2 or c.sustain<1 or c.score_maturity<1 or c.scale<=0:raise ValueError(c)
    ts,ns=lab.world(base)
    if c.frontier:
        # Developed frontier control: contiguous blocks, no empty land between
        # the major nations; one reproducible actor has a preexisting operation.
        for t in ts:
            if t.owner<0:t.owner=min(c.actors-1,t.region//c.width)
            for h in t.hexes[:2]:
                if h.geology:h.asset="extract"
            if t.id%2==0:
                t.hexes[3].asset="industry";t.hexes[4].asset="network"
        for n in ns:n.army=3.0+random.Random(c.seed*101+n.id).random()
    hostile={};scores=[0.]*c.actors;history=[]; log=[]
    streak=[Counter() for n in ns];maturity=[Counter() for n in ns]
    start=None;end=c.deadline;declarer=None;route="deadline";trigger_scores=None;eligible_routes=0;prepared_ids=set();prepared_acted=set()
    route_first={};route_ever=set();qualified_count=0
    war=Counter();trade_sum=0.;posttrade=0.;pretrade=0.;prepare_at_trigger=0;after_ops=0;last_stand=None
    for n in ns:n.operation=-1;n.breach=-1;n.breach_r=-99
    if c.frontier:
        n=ns[c.seed % c.actors]
        targets=sorted({j for t in lab.own(ts,n) for j in t.adjacent if ts[j].owner!=n.id})
        if targets:n.operation=targets[0];n.prep_turn=0;n.army=4.5
    for r in range(1,c.deadline+1):
        rng=random.Random(c.seed*1000003+r*7919)
        for t in ts:
            t.integration=max(0,t.integration-1)
            for h in t.hexes:h.timer=max(0,h.timer-1)
        snap=[lab.flows(ts,n,r,base) for n in ns]
        for n in ns:n.gold+=.75
        lead=max(range(c.actors),key=lambda i:scores[i])
        supply,vol,partners=trade(ts,ns,snap,r,hostile,scores,lead,c.embargo and start is not None)
        qual=[];caps=[];read=[]
        for i,n in enumerate(ns):
            cap,powered,ready,use=lab.capacity(snap[i],supply[i],n)
            q,active,bas=facts(snap[i],supply[i],cap,powered,ready,n,vol[i],partners[i],c)
            qual.append(q);update_streak(maturity[i],active)
            matured={k for k in active if maturity[i][k]>=c.score_maturity};n.milestones|=matured
            scores[i]=bas+3*len(matured)+len(n.milestones)
            update_streak(streak[i],[k for k in ROUTES if q[k]>=1]+(["standing"] if scores[i]>=c.threshold else []))
            for k in ROUTES:
                if streak[i][k]>=c.sustain:
                    route_ever.add(k);route_first.setdefault(k,r)
            caps.append(cap);read.append(ready)
            n.reserve=max(0,n.reserve-use);n.reserve=min(3,n.reserve+max(0,supply[i]["oil"]-snap[i][3]["oil"])*.4)
            n.scores.append(scores[i])
        history.append(scores.copy())
        eligible=[qualification(qual,streak,scores,i,c) for i in range(c.actors)]
        world_ok=not c.world_ready or sum(t.owner>=0 for t in ts)/len(ts)>=.65
        if start is None and c.mode!="fixed" and (r>=c.trigger_min and world_ok or r>=c.deadline-c.window):
            i,k=select_decl(c,r,scores,history,eligible,ns,qual)
            if i is not None:
                start=r;declarer=i;route=k;trigger_scores=scores.copy();qualified_count=sum(bool(e) for e in eligible);eligible_routes=len(eligible[i])
                prepare_at_trigger=sum(n.operation>=0 for n in ns);prepared_ids={n.id for n in ns if n.operation>=0}
                end=min(c.deadline,r+(0 if c.mode=="instant" else c.window))
            elif r>=c.deadline-c.window and c.mode!="instant":
                start=r;trigger_scores=scores.copy();prepare_at_trigger=sum(n.operation>=0 for n in ns);prepared_ids={n.id for n in ns if n.operation>=0}
        if trace:log.append(dict(round=r,scores=[round(x,2) for x in scores],eligible=eligible,qual=qual,declare=declarer,route=route,end=end))
        if r>=end:break # public snapshot, after recurring delivery; no additional orders.
        trade_sum+=sum(vol)/2
        if start is None:pretrade+=sum(vol)/2
        else:posttrade+=sum(vol)/2
        plans=[]
        for i,n in enumerate(ns):
            lab.draw(n,base,r);lab.draft(n,base,r,snap[i],supply[i])
            traitroute={"industrial":"industrial","commercial":"commercial","agrarian":"territorial","logistical":"military"}[n.trait]
            preference=max(ROUTES,key=lambda k:min(1.05,qual[i][k])+(.12 if k==traitroute else 0))
            plans.append(orders(ts,ns,n,snap[i],supply[i],c,base,r,max(0,caps[i]-.45*n.army),scores,qual[i],preference,start,max(0,end-r),read[i]))
        attacks=[];settles=[];guards=set()
        for i,p in enumerate(plans):
            n=ns[i]
            for _,t,k,a in p:
                if a=="settle":settles.append((i,t))
                elif a=="muster":n.army=min(6,n.army+1.25)
                elif a=="guard":guards.add(t);n.army=max(n.army,min(4,n.army+.3))
                elif a=="prepare":n.operation=t;n.prep_turn=r;n.breach=-1;n.army=min(6,n.army+.7)
                elif a=="assault":attacks.append((i,t))
                elif t>=0 and ts[t].owner==i:
                    h=ts[t].hexes[k]
                    if a=="repair":h.damage=max(0,h.damage-1)
                    elif not h.asset:h.asset=a;h.timer=2 if a in ("industry","institute") else 1
            if not any(a in ("prepare","guard","assault","muster") for _,_,_,a in p):
                n.army=max(1,n.army-.18)
            if n.breach>=0 and not any(a=="assault" and t==n.breach for _,t,_,a in p):n.breach=-1
        rng.shuffle(settles)
        for i,t in settles:
            if ts[t].owner<0 and any(ts[j].owner==i for j in ts[t].adjacent):ts[t].owner=i;ts[t].integration=1
        rng.shuffle(attacks);seen=set()
        for i,j in attacks:
            t=ts[j];q=t.owner;n=ns[i]
            if q in (-1,i) or j in seen or not any(ts[k].owner==i for k in t.adjacent) or n.operation!=j:continue
            seen.add(j);war["battles"]+=1;war["post_battles" if start is not None else "pre_battles"]+=1
            if start is not None:
                after_ops+=1
                if i in prepared_ids:prepared_acted.add(i)
                if q==declarer:war["attacks_on_declarer"]+=1
            hostile[tuple(sorted((i,q)))]=r
            atk=n.army*read[i];de=1+ns[q].army*read[q]*(1.4 if j in guards else .65)
            # Guard can actually prevent occupation; failed attack does not
            # automatically destroy productive assets.
            won=rng.random()<atk/max(.01,atk+de)
            n.army=max(.5,n.army-(.5 if won else 1))
            ns[q].army=max(.5,ns[q].army-(.7 if won else .25))
            if won and n.breach==j and n.breach_r==r-1:
                war["captures"]+=1;war["post_captures" if start is not None else "pre_captures"]+=1
                t.owner=i;t.integration=2;n.breach=-1;n.operation=-1
                active=[h for h in t.hexes if h.asset and not h.damage]
                if active and rng.random()<.35:rng.choice(active).damage=1
            elif won:n.breach=j;n.breach_r=r
            else:n.breach=-1
    winners=winner_indices(scores);leader_at_trigger=winner_indices(trigger_scores) if trigger_scores is not None else []
    result=dict(mode=c.mode,scenario=c.scenario,actors=c.actors,width=c.width,window=c.window,deadline=c.deadline,seed=c.seed,frontier=c.frontier,calibrated=c.calibrated,floor=c.floor,seek=c.seek,strict_military=c.strict_military,embargo=c.embargo,sustain=c.sustain,trigger_min=c.trigger_min,scale=c.scale,architecture=c.architecture,absolute_floor=c.absolute_floor,world_ready=c.world_ready,
        duration=r,trigger=start or 0,route=route,eligible_routes=eligible_routes,declared=int(declarer is not None),declarer=declarer if declarer is not None else -1,
        qualified_count=qualified_count,declared_behind=int(declarer is not None and declarer not in leader_at_trigger),
        declarer_win=int(declarer in winners),leader_flip=int(bool(leader_at_trigger) and not set(winners)&set(leader_at_trigger)),
        trigger_margin=max(trigger_scores)-trigger_scores[declarer] if declarer is not None else 0,
        winner_score=max(scores),mean_score=mean(scores),winner_gap=max(scores)-sorted(scores)[-2],ties=int(len(winners)>1),
        battles=war["battles"]/c.actors,post_battles=war["post_battles"]/c.actors,post_captures=war["post_captures"]/c.actors,
        pre_battles=war["pre_battles"]/c.actors,war=int(war["battles"]>0),postwar=int(war["post_battles"]>0),postcapture=int(war["post_captures"]>0),
        prepared=prepare_at_trigger,prepared_acted=len(prepared_acted),late_flip=int(not set(winners)&set(winner_indices(history[max(0,len(history)-1-c.window)]))),attacks_on_declarer=war["attacks_on_declarer"],trade=trade_sum/(max(1,r-1)*c.actors),
        route_count=len(route_ever),**{f"first_{k}":route_first.get(k,0) for k in ROUTES})
    if trace:result["trace"]=log
    return result

if __name__=="__main__":
    parser=argparse.ArgumentParser();parser.add_argument("--mode",choices=MODES,default="multi");parser.add_argument("--seed",type=int,default=1)
    a=parser.parse_args();print(run(Rules(mode=a.mode,seed=a.seed)))
