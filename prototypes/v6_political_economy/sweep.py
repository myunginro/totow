from engine import *
from itertools import product
import csv, argparse, json

ARCH=("national","regional","network")
TOPO=("continental","corridor","island")
def matrix(stage):
    if stage=="core":
        for arch,topo,n,width,frontier in product(ARCH,TOPO,(3,5),(2,4),(False,True)):
            yield "base",Rules(arch=arch,topology=topo,actors=n,width=width,frontier=frontier)
    elif stage=="economy":
        for arch,topo,frontier in product(ARCH,TOPO,(False,True)):
            base=Rules(arch=arch,topology=topo,frontier=frontier)
            for label,kw in [
              ("base",{}),("abundant",{"scarcity":1.35}),("scarce",{"scarcity":.78}),
              ("homogeneous",{"skew":0}),("polarized",{"skew":1.35}),
              ("no-stock",{"reserves":0}),("stock-large",{"reserves":4,"reserve_rate":2}),
              ("binary",{"utilization":"binary"}),("tight-labor",{"labor":"tight"}),("no-labor",{"labor":"none"}),
              ("substitution",{"substitution":.35}),("cheap-trade",{"price":.55}),("expensive-trade",{"price":1.8}),
              ("strategic-trade",{"trade":"strategic"}),("closed",{"trade":"closed"}),
              ("thin-network",{"logistics":.50}),("wide-network",{"logistics":1.6}),
              ("industry-first",{"supply_priority":"industry"}),
            ]:yield label,replace(base,**kw)
    elif stage=="war":
        for arch,topo,frontier in product(ARCH,TOPO,(False,True)):
            base=Rules(arch=arch,topology=topo,frontier=frontier)
            for label,kw in [
              ("base",{}),("peace",{"war":False}),("hawk",{"aggression":1.65}),
              ("cautious",{"payoffs":"cautious"}),("mixed",{"payoffs":"mixed"}),("greed",{"payoffs":"greedy"}),
              ("cheap-defense",{"guard":1.6}),("weak-defense",{"guard":.6}),
              ("scarce-hawk",{"scarcity":.78,"aggression":1.65}),("scarce-hawk-no-trade",{"scarcity":.78,"aggression":1.65,"trade":"closed"}),
              ("rich-hawk",{"scarcity":1.35,"aggression":1.65}),
              ("long",{"rounds":28}),("short",{"rounds":12}),
            ]:yield label,replace(base,**kw)
    elif stage=="validation":
        for arch,topo,n,width,frontier in product(ARCH,("corridor","island"),(4,6),(3,5),(False,True)):
            base=Rules(arch=arch,topology=topo,actors=n,width=width,frontier=frontier)
            for label,kw in [
              ("base",{}),("candidate",{"substitution":.25,"reserves":3,"reserve_rate":1.5,"payoffs":"mixed","aggression":1.35}),
              ("candidate-no-war",{"substitution":.25,"reserves":3,"reserve_rate":1.5,"payoffs":"mixed","aggression":1.35,"war":False}),
              ("candidate-closed",{"substitution":.25,"reserves":3,"reserve_rate":1.5,"payoffs":"mixed","aggression":1.35,"trade":"closed"}),
            ]:yield label,replace(base,**kw)
    elif stage=="design":
        for arch,topo,frontier in product(ARCH,TOPO,(False,True)):
            base=Rules(arch=arch,topology=topo,frontier=frontier,concentration=.65,industry_cluster=True)
            for label,kw in [
              ("cluster",{}),("cluster-2slots",{"upkeep":.5,"capacity_scale":.75}),
              ("cluster-3slots",{"upkeep":.5,"capacity_scale":.75,"order_slots":3}),
              ("cluster-4slots",{"upkeep":.5,"capacity_scale":.75,"order_slots":4}),
              ("cluster-upkeep",{"upkeep":.7}),("cluster-scale",{"capacity_scale":.7}),
              ("cluster-hold",{"reserves":3,"reserve_rate":1.5,"reserve_policy":"target"}),
              ("cluster-stock-first",{"reserves":3,"reserve_rate":1.5,"reserve_order":"stock-first"}),
              ("cluster-sub",{"substitution":.3}),("cluster-food",{"food_need":.40}),
              ("cluster-mild",{"concentration":.35}),("cluster-hard",{"concentration":.85}),
              ("cluster-limited",{"campaign":"limited"}),("cluster-limited-hawk",{"campaign":"limited","aggression":1.5}),
              ("balanced-system",{"capacity_scale":.75,"upkeep":.40,"order_slots":3,"food_need":.42,"substitution":.2,"reserves":3,"reserve_rate":1.5,"campaign":"limited","payoffs":"mixed","aggression":1.25}),
              ("balanced-repeated",{"capacity_scale":.75,"upkeep":.40,"order_slots":3,"food_need":.42,"substitution":.2,"reserves":3,"reserve_rate":1.5,"campaign":"repeated","payoffs":"mixed","aggression":1.25}),
            ]:yield label,replace(base,**kw)
    elif stage=="holdout":
        for arch,topo,n,width,frontier in product(ARCH,("corridor","island"),(4,6),(3,5),(False,True)):
            base=Rules(arch=arch,topology=topo,actors=n,width=width,frontier=frontier,concentration=.65,industry_cluster=True)
            common=dict(capacity_scale=.75,upkeep=.40,order_slots=3,food_need=.42,substitution=.2,reserves=3,reserve_rate=1.5,payoffs="mixed",aggression=1.25)
            for label,kw in [
              ("cluster",{}),("balanced-limited",dict(common,campaign="limited")),
              ("balanced-repeated",dict(common,campaign="repeated")),
              ("balanced-no-trade",dict(common,campaign="limited",trade="closed")),
              ("balanced-thin-links",dict(common,campaign="limited",logistics=.55))
            ]:yield label,replace(base,**kw)
    elif stage=="pacing":
        for arch,topo,frontier in product(ARCH,TOPO,(False,True)):
            base=Rules(arch=arch,topology=topo,frontier=frontier,concentration=.6,industry_cluster=True)
            common=dict(curve=.55,upkeep=.55,mobilized_only=True,order_slots=3,food_need=.44)
            for label,kw in [
              ("cluster",{}),("curve-only",{"curve":.55}),("upkeep-marginal",{"upkeep":.55,"mobilized_only":True}),
              ("pacing",common),("pacing+limited",dict(common,campaign="limited")),
              ("pacing+persistent",dict(common,breach_rule="persistent")),
              ("pacing+limited+persistent",dict(common,campaign="limited",breach_rule="persistent")),
              ("pacing+faster-integration",dict(common,breach_rule="persistent",integration_rounds=1)),
              ("pacing+mixed",dict(common,payoffs="mixed",campaign="limited",breach_rule="persistent",aggression=1.25)),
              ("pacing+strong-defense",dict(common,guard=1.5,campaign="limited",breach_rule="persistent")),
              ("pacing+weak-defense",dict(common,guard=.65,campaign="limited",breach_rule="persistent")),
              ("pacing+abundant",dict(common,scarcity=1.2,campaign="limited",breach_rule="persistent")),
              ("pacing+scarce",dict(common,scarcity=.85,campaign="limited",breach_rule="persistent")),
            ]:yield label,replace(base,**kw)
    elif stage=="pacing-holdout":
        for arch,topo,n,width,frontier in product(ARCH,("corridor","island"),(4,6),(3,5),(False,True)):
            base=Rules(arch=arch,topology=topo,actors=n,width=width,frontier=frontier,concentration=.6,industry_cluster=True)
            common=dict(curve=.55,upkeep=.55,mobilized_only=True,order_slots=3,food_need=.44)
            for label,kw in [
              ("cluster",{}),("pacing",common),("pacing+limited",dict(common,campaign="limited",breach_rule="persistent")),
              ("pacing+mixed",dict(common,campaign="limited",breach_rule="persistent",payoffs="mixed",aggression=1.25)),
            ]:yield label,replace(base,**kw)
    elif stage=="recipes":
        for arch,topo,frontier in product(ARCH,TOPO,(False,True)):
            base=Rules(arch=arch,topology=topo,frontier=frontier,concentration=.6,industry_cluster=True,curve=.55,upkeep=.55,mobilized_only=True,order_slots=3,food_need=.44,campaign="limited",breach_rule="persistent")
            for label,kw in [
              ("single",{}),("adaptive",{"recipe_mode":"adaptive"}),("two-input",{"recipe_mode":"two-input"}),
              ("adaptive-closed",{"recipe_mode":"adaptive","trade":"closed"}),
              ("single-closed",{"trade":"closed"}),
              ("adaptive-polarized",{"recipe_mode":"adaptive","skew":1.25}),
              ("single-polarized",{"skew":1.25}),
            ]:yield label,replace(base,**kw)
    elif stage=="refine":
        for arch,topo,frontier in product(ARCH,TOPO,(False,True)):
            base=Rules(arch=arch,topology=topo,frontier=frontier)
            for label,kw in [
              ("base",{}),("partial-large",{"reserves":4,"reserve_rate":2,"substitution":.25}),
              ("partial-small",{"reserves":1,"reserve_rate":.7,"substitution":.25}),
              ("binary-large",{"reserves":4,"reserve_rate":2,"utilization":"binary"}),
              ("low-logistics",{"logistics":.5,"substitution":.25,"reserves":3}),
              ("low-logistics+wide-trade",{"logistics":.5,"price":.55,"substitution":.25,"reserves":3}),
            ]:yield label,replace(base,**kw)
    else:raise ValueError(stage)

def shock_matrix(cluster=False):
    for arch,topo,scarcity,reserve,logistics in product(ARCH,TOPO,(.8,1.15),(0.,2.,4.),(.6,1.3)):
        c=Rules(arch=arch,topology=topo,scarcity=scarcity,reserves=reserve,reserve_rate=reserve/2,frontier=True,logistics=logistics)
        yield replace(c,concentration=.75,industry_cluster=True) if cluster else c

def flatrow(d):
    return {k:v for k,v in d.items() if isinstance(v,(str,int,float,bool))}
def write(path,rows):
    with open(path,"w",newline="") as f:
        wr=csv.DictWriter(f,fieldnames=list(rows[0]));wr.writeheader();wr.writerows(rows)
def summarize(rows,keys):
    groups=defaultdict(list)
    for r in rows:groups[tuple(r[k] for k in keys)].append(r)
    result=[]
    for k,rs in groups.items():
        d=dict(zip(keys,k));d["games"]=len(rs)
        for name,value in rs[0].items():
            if name not in keys and name not in ("seed","winner") and isinstance(value,(int,float)):d[name]=round(mean(x[name] for x in rs),6)
        if "winner_type" in rs[0]:
            for typ in ("extractive","industrial","network","resilient","military"):d["winner_"+typ]=sum(x["winner_type"]==typ for x in rs)/len(rs)
        result.append(d)
    return result

def main():
    p=argparse.ArgumentParser();p.add_argument("--stage",choices=("core","economy","war","validation","refine","shock","design","holdout","shock-cluster","shock-targeted","pacing","pacing-holdout","recipes"),required=True);p.add_argument("--seeds",type=int,default=8);p.add_argument("--offset",type=int,default=0);a=p.parse_args()
    raw=[];runs=0
    if a.stage in ("shock","shock-cluster","shock-targeted"):
        for c in shock_matrix(a.stage!="shock"):
            for seed in range(a.offset,a.offset+a.seeds):
                cfg=replace(c,seed=seed);ref=shock_run(cfg);runs+=1
                for kind in (("link-targeted","port-targeted") if a.stage=="shock-targeted" else ("mine","factory","link","port","embargo","political","combined")):
                    if kind.startswith("port") and c.topology!="island":continue
                    alt=shock_run(cfg,kind);runs+=1
                    row=dict(arch=c.arch,topology=c.topology,scarcity=c.scarcity,reserves=c.reserves,logistics=c.logistics,seed=seed,shock=kind)
                    for m in ("output","rivals","ready","food","score","trade","reserves","system_output","congestion"):
                        old=mean(x[m] for x in ref[3:6]);new=mean(x[m] for x in alt[3:6])
                        row[m+"_base"]=old;row[m+"_delta"]=new-old
                        row[m+"_recovery_delta"]=mean(x[m] for x in alt[6:])-mean(x[m] for x in ref[6:])
                    raw.append(row)
        keys=["arch","topology","scarcity","reserves","logistics","shock"]
    else:
        cache={}
        for label,c in matrix(a.stage):
            for seed in range(a.offset,a.offset+a.seeds):
                cfg=replace(c,seed=seed);x=simulate(cfg);runs+=1
                # For war/validation, use paired identical-map & rule no-offense reference.
                # Reuse duplicate references within a stage. Both paths adapt normally.
                row=flatrow(x);row["label"]=label
                if a.stage in ("war","validation","design","holdout","pacing","pacing-holdout"):
                    key=replace(cfg,war=False)
                    if key not in cache:
                        cache[key]=x if not cfg.war else simulate(key);runs+=int(cfg.war)
                    ref=cache[key];ids=x["attacker_ids"]
                    row["attacker_delta"]=mean(x["scores"][i]-ref["scores"][i] for i in ids) if ids else 0.
                    row["attacker_positive"]=mean(x["scores"][i]>ref["scores"][i] for i in ids) if ids else 0.
                    row["capture_game"]=int(x["captures"]>0)
                    row["global_delta"]=x["score"]-ref["score"]
                    row["attacker_conditional_win"]=int(x["winner"] in ids) if ids else 0.
                    row["reference_winner_was_attacker"]=int(ref["winner"] in ids) if ids else 0.
                    caps=x["capturer_ids"];neutral=x["neutral_ids"]
                    row["capturer_delta"]=mean(x["scores"][i]-ref["scores"][i] for i in caps) if caps else 0.
                    row["capturer_count"]=len(caps)
                    row["neutral_delta"]=mean(x["scores"][i]-ref["scores"][i] for i in neutral) if neutral else 0.
                    row["neutral_count"]=len(neutral)
                raw.append(row)
        keys=["label","arch","topology","actors","width","frontier"]
    write(a.stage+"_raw.csv",raw);write(a.stage+"_summary.csv",summarize(raw,keys))
    print(a.stage,"rows",len(raw),"solver runs including references",runs,flush=True)
if __name__=="__main__":main()
