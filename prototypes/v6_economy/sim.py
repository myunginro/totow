"""TOTOW V6: controlled economic experiments, not a military AI or final rules."""
from __future__ import annotations
import argparse
import csv
import random
from dataclasses import dataclass, field
from statistics import mean
from pathlib import Path

MODELS = ("A", "B", "C")
SCENARIOS = ("peace", "trade", "trade_break", "quick_war", "attrition", "failed_war", "defense")
NAMES = ("Continental", "Maritime", "Agrarian", "Frontier")
ROUNDS = 12

@dataclass
class Territory:
    name: str
    owner: int
    oil: int
    ore: int
    food: int
    pop: float
    base: int
    factories: int
    slots: int
    damage: int = 0  # 0 intact, 1 damaged, 2 ruined
    integration: int = 0
    pending: int = 0  # rounds of maturation remaining

    @property
    def condition(self):
        return (1.0, .5, 0.0)[self.damage]

    @property
    def online(self):
        return self.integration == 0

@dataclass
class Nation:
    gold: float = 8
    reserve: float = 3
    army: int = 1
    milestones: set[str] = field(default_factory=set)
    active: float = 0

@dataclass
class Stats:
    capacity: float = 0
    invest: float = 0
    military: float = 0
    repairs: float = 0
    unused: float = 0
    oil_gap: float = 0
    shortage_rounds: int = 0
    labor_loss: float = 0
    failed_orders: int = 0
    battle_damage: int = 0

def world(map_type="normal"):
    # Eight abstract territories. Geography is constant; individual mini-hexes are deferred.
    lands = [
        Territory("Foundry Basin",0,0,4,1,5,3,2,3),
        Territory("Western Farms",0,1,1,6,4,2,0,2),
        Territory("East Oilfield",1,5,0,1,3,1,1,2),
        Territory("Deepwater Port",1,0,1,3,5,3,1,3),
        Territory("Granary",2,0,1,8,6,2,0,3),
        Territory("Market Town",2,0,2,3,5,2,1,3),
        Territory("Frontier Oil",3,3,0,2,2,1,0,3),
        Territory("Highlands",3,0,3,4,3,2,0,3),
    ]
    if map_type=="labor":
        # Hold resource geography constant but make industrial towns thinly staffed.
        lands[0].pop=2; lands[3].pop=2; lands[5].pop=2
    return lands

def supplies(lands, pid):
    return [sum(getattr(t,g)*t.condition for t in lands if t.owner==pid and t.online)
            for g in ("oil","ore","food")]

def capacity(lands,pid,model,army,oil,ore):
    """Production is flow, not stock. One oil + one ore support each factory."""
    own=[t for t in lands if t.owner==pid and t.online]
    # One base workshop per land provides a small non-industrial economy.
    base=sum(t.base*t.condition for t in own)
    potential=sum(t.factories*t.condition for t in own)
    # Staff factories locally, without a worker allocation UI.
    scale=1.0
    if model=="C":
        pop=sum(t.pop for t in own)
        scale=max(0,1-.75*army/max(pop,1))
    staffed=sum(min(t.factories, t.pop*scale/2)*t.condition for t in own) if model!="A" else potential
    powered=min(staffed,oil*2,ore)
    return base+3*powered, max(0,3*(min(potential,oil*2,ore)-powered)), staffed, powered

def standings(lands,pid,model,nation,oil,ore,food,powered):
    owned=[t for t in lands if t.owner==pid and t.online]
    pop=sum(t.pop for t in owned)
    factories=sum(t.factories*t.condition for t in owned)
    ports=any(t.name=="Deepwater Port" and t.damage<2 for t in owned)
    # Higher-order capabilities dominate modest per-asset points.
    caps=[]
    if powered >= 2.5 and ore>=2: caps.append("heavy industry")
    if ports and oil>=2 and powered>=1: caps.append("maritime economy")
    if food>=7 and pop>=10: caps.append("agricultural network")
    if oil>=2 and powered>=2.5 and factories>=2: caps.append("mechanization")
    nation.milestones.update(caps)
    nation.active=.5*len(owned)+.5*powered+3*len(caps)
    return nation.active+len(nation.milestones),len(caps)

def simulate(model, scenario, seed=1, rounds=ROUNDS, map_type="normal"):
    assert model in MODELS and scenario in SCENARIOS
    rng=random.Random(seed)
    lands=world(map_type)
    nations=[Nation() for _ in NAMES]
    stats=[Stats() for _ in NAMES]
    history=[]
    for r in range(1,rounds+1):
        # Exogenous military events isolate economic consequences; not combat win probabilities.
        oilfield=next(t for t in lands if t.name=="East Oilfield")
        fighting=(scenario=="quick_war" and r==3) or (scenario=="attrition" and 3<=r<=6) or (scenario=="failed_war" and 3<=r<=4)
        if fighting:
            stats[0].battle_damage+=1
            if scenario!="quick_war":
                oilfield.damage=min(2,oilfield.damage+1)
                oilfield.pending=0
            nations[0].army=max(1,nations[0].army-1)
            nations[1].army=max(1,nations[1].army-1)
        if (scenario=="quick_war" and r==3) or (scenario=="attrition" and r==6):
            oilfield.owner=0
            oilfield.integration=2
            oilfield.pending=0
        # Supply is calculated before allocation. Imports are real transfers.
        gross=[supplies(lands,i) for i in range(4)]
        if scenario in ("trade","trade_break") and r>=2 and (scenario!="trade_break" or r<7):
            # Reciprocal oil-for-ore deal plus payment; real transfers, no resource creation.
            amount=min(2,max(0,gross[1][0]-2),nations[0].gold,2*gross[0][1])
            gross[0][0]+=amount; gross[1][0]-=amount
            gross[0][1]-=amount/2; gross[1][1]+=amount/2
            nations[0].gold-=amount; nations[1].gold+=amount
        row={"round":r}
        for i,n in enumerate(nations):
            s=stats[i]; own=[t for t in lands if t.owner==i]; oil,ore,food=gross[i]
            # Capacity for running oil-dependent formations; strategic physical reserve buffers shortfall.
            army_demand=max(0,n.army-1)*.5
            # Mobilization reserves are ONLY drawn if total operating demand exceeds ongoing supply.
            potential=sum(t.factories*t.condition for t in own if t.online)
            # Calculate staffed demand before using stored oil, avoiding phantom demand.
            _,_,demand_staff,_=capacity(lands,i,model,n.army,999,ore)
            need=army_demand+min(demand_staff,ore)/2
            used=min(n.reserve,max(0,need-oil)); n.reserve-=used
            avail=oil+used
            supported_army=min(army_demand,avail); avail-=supported_army
            cap,labor_loss,staffed,powered=capacity(lands,i,model,n.army,avail,ore)
            # Store otherwise unused oil gradually; max stock avoids infinite hoarding.
            fuel_used=powered/2
            n.reserve=min(6,n.reserve+min(1,max(0,avail-fuel_used)))
            gap=max(0,army_demand-supported_army)+max(0,min(staffed,ore)/2-fuel_used)
            s.oil_gap+=gap; s.shortage_rounds+=int(gap>1e-8); s.labor_loss+=labor_loss
            s.capacity+=cap
            # Treasury is a separate reserve; modest commerce supports trade, not direct factory creation.
            n.gold+=1.2+(.8 if any(t.name=="Deepwater Port" for t in own if t.online) else 0)
            budget=cap
            # Fixed policies, chosen before results; identical across variants.
            commitment=0
            if i==0:
                if scenario in ("quick_war","attrition","failed_war") and (r<=2 or fighting): commitment=4
                if scenario=="defense" and 2<=r<=6: commitment=3
            elif i==1 and fighting: commitment=3
            # Commit capacity rather than deducting abstract VP.
            cost=min(budget,commitment); budget-=cost; s.military+=cost
            if commitment and cost>=commitment: n.army=min(6,n.army+1)
            elif not commitment and n.army>1: n.army-=1
            if commitment and cost<commitment: s.failed_orders+=1
            # Reconstruction competes directly with development.
            for t in own:
                if t.damage and not fighting and budget>=3:
                    budget-=3; s.repairs+=3; t.damage-=1
            # One strategic development order per round: prioritize already supported industry,
            # otherwise prepare latent opportunity. No explicit population micro or scores purchased.
            candidates=[t for t in own if t.online and not t.damage and not t.pending and t.factories<t.slots and t.pop>=2]
            candidates.sort(key=lambda t:(-min(t.pop/2-t.factories,2),-t.ore,-t.base,t.name))
            if candidates and budget>=5:
                t=candidates[0]; t.pending=2; budget-=5; s.invest+=5
            s.unused+=budget
            score,caps=standings(lands,i,model,n,oil,ore,food,powered)
            for key,value in {"capacity":cap,"vp":score,"active":n.active,"milestone":len(n.milestones),
                              "reserve":n.reserve,"army":n.army,"capabilities":caps,"territories":len(own)}.items():
                row[f"{i}_{key}"]=value
        # Simultaneous maturation and slow growth, last. Workforces react to food and jobs;
        # random climate variation is common across paired model runs.
        food_needs=[sum(x.pop for x in lands if x.owner==i)/2 for i in range(4)]
        for t in lands:
            if t.integration>0: t.integration-=1
            elif t.pending and not t.damage:
                t.pending-=1
                if not t.pending: t.factories+=1
            food=gross[t.owner][2]
            if t.online and not t.damage and food>=food_needs[t.owner]:
                t.pop=min(2+2*t.slots,t.pop+(.25 if t.factories or t.pending else .10)*rng.uniform(.8,1.2))
            elif food<2: t.pop=max(1,t.pop-.1)
        history.append(row)
    return history,stats,lands,nations

def experiment(seeds,rounds,map_type):
    rows=[]
    for seed in range(seeds):
        for model in MODELS:
            baseline=simulate(model,"peace",seed,rounds,map_type)[0][-1]
            for scenario in SCENARIOS:
                hist,stats,lands,nations=simulate(model,scenario,seed,rounds,map_type)
                x=hist[-1]
                neutral=max(x["2_vp"],x["3_vp"])
                rows.append({"seed":seed,"map":map_type,"model":model,"scenario":scenario,
                    "A_vp":x["0_vp"],"B_vp":x["1_vp"],"neutral_vp":neutral,
                    "A_margin":x["0_vp"]-neutral,
                    "vs_peace_margin":(x["0_vp"]-neutral)-(baseline["0_vp"]-max(baseline["2_vp"],baseline["3_vp"])),
                    "A_final_capacity":x["0_capacity"],"A_total_capacity":stats[0].capacity,
                    "A_military":stats[0].military,"A_repairs":stats[0].repairs,"A_invest":stats[0].invest,"A_unused":stats[0].unused,
                    "A_oil_shortage_rounds":stats[0].shortage_rounds,"A_labor_loss":stats[0].labor_loss,
                    "A_failed_orders":stats[0].failed_orders,"B_final_capacity":x["1_capacity"],
                    "B_total_capacity":stats[1].capacity,"A_milestones":x["0_milestone"],"A_mid_vp":hist[(rounds-1)//2]["0_vp"]})
    return rows

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--seeds",type=int,default=100); ap.add_argument("--rounds",type=int,default=ROUNDS)
    ap.add_argument("--csv",type=Path); ap.add_argument("--trace",choices=SCENARIOS)
    ap.add_argument("--model",choices=MODELS,default="B")
    ap.add_argument("--map",choices=("normal","labor"),default="normal")
    args=ap.parse_args()
    if args.seeds<1 or args.rounds<1: ap.error("seeds and rounds must be positive")
    if args.trace:
        history,_,_,_=simulate(args.model,args.trace,0,args.rounds,args.map)
        for x in history:
            print(f"R{x['round']:02}  "+ "  ".join(f"{name}: {x[f'{i}_capacity']:.1f} prod / {x[f'{i}_vp']:.1f} VP" for i,name in enumerate(NAMES)))
        return
    rows=experiment(args.seeds,args.rounds,args.map)
    if args.csv:
        with args.csv.open("w",newline="") as f:
            w=csv.DictWriter(f,fieldnames=rows[0].keys());w.writeheader();w.writerows(rows)
    print(f"{len(rows)} simulations + {args.seeds*len(MODELS)} paired peace reference runs; {args.rounds} rounds")
    print("Model Scenario      A VP  B VP  Neutral  Δmargin    A prod  Cum.prod  Military  Repair  Labor lost")
    for model in MODELS:
        for scenario in SCENARIOS:
            subset=[x for x in rows if x["model"]==model and x["scenario"]==scenario]
            m=lambda k:mean(x[k] for x in subset)
            print(f"{model:5} {scenario:13} {m('A_vp'):5.1f} {m('B_vp'):5.1f} {m('neutral_vp'):8.1f} {m('vs_peace_margin'):8.1f} {m('A_final_capacity'):9.1f} {m('A_total_capacity'):9.1f} {m('A_military'):9.1f} {m('A_repairs'):7.1f} {m('A_labor_loss'):11.1f}")

if __name__=="__main__": main()
