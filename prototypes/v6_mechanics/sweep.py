from lab import *
from dataclasses import replace
from collections import defaultdict
from pathlib import Path

def matrix(stage):
    if stage=="core":
        for s in SCENARIOS:
            for n in (2,3,4):
                for m in ("menu","strict","economic","hybrid","dual","tableau","program","engine"):
                    yield m,Config(mode=m,scenario=s,actors=n,width=3)
    elif stage=="variations":
        for s in SCENARIOS:
            for m in ("hybrid","dual","tableau","program","engine"):
                base=Config(mode=m,scenario=s,actors=3)
                for label,config in [
                    ("default",base),("small-hand",replace(base,hand=2)),("big-hand",replace(base,hand=6)),
                    ("production-only",replace(base,scope="production")),("wide-cards",replace(base,scope="wide")),
                    ("low-focus",replace(base,focus=0)),("high-focus",replace(base,focus=3)),
                    ("shortlist",replace(base,shortlist=2)),("one-order",replace(base,budget=1)),
                    ("three-orders",replace(base,budget=3)),("tight-world",replace(base,width=2))
                ]:yield m+"-"+label,config
    elif stage=="candidate":
        for s in SCENARIOS:
            for n in (2,4):
                for label,m,kw in [
                    ("hybrid","hybrid",{}),("flex","flex",{}),("convert","convert",{}),("flexconvert","flexconvert",{}),
                    ("cooldown","cooldown",{}),("flexconvert-tight","flexconvert",{"hand":2}),
                    ("cooldown-tight","cooldown",{"hand":2}),("engine","engine",{})]:
                    yield label,Config(mode=m,scenario=s,actors=n,width=3,rounds=20,shortlist=2,**kw)
    elif stage=="conversion":
        for s in SCENARIOS:
            for n in (2,4):
                for label,m,kw in [
                    ("hybrid","hybrid",{}),("tableau","tableau",{}),("flex","flex",{}),("convert","convert",{}),
                    ("convert-tight","convert",{"hand":2}),("flex-tight","flex",{"hand":2}),("hybrid-tight","hybrid",{"hand":2}),
                    ("charter","charter",{}),("engine","engine",{})]:
                    yield label,Config(mode=m,scenario=s,actors=n,width=4,rounds=20,shortlist=2,**kw)
    elif stage=="orders":
        for s in SCENARIOS:
            for n in (2,4):
                for label,kw in [("shared-one",{"budget":1}),("shared-two",{}),("shared-three",{"budget":3}),
                    ("civil-first",{"order_system":"civil-first"}),("parallel",{"order_system":"parallel"})]:
                    yield label,Config(mode="hybrid",scenario=s,actors=n,shortlist=2,**kw)
    elif stage=="radical":
        for s in SCENARIOS:
            for n in (2,4):
                for label,m,kw in [("menu","menu",{}),("subsidized-menu","menu",{"menu_discount":1}),
                    ("hybrid","hybrid",{}),("reserve","reserve",{}),("flex","flex",{}),
                    ("charter","charter",{}),("synergy","synergy",{}),("engine","engine",{}),("tableau","tableau",{}),
                    ("flex-tight","flex",{"hand":2}),("reserve-tight","reserve",{"hand":2}),
                    ("hybrid-tight","hybrid",{"hand":2})]:
                    yield label,Config(mode=m,scenario=s,actors=n,width=3,shortlist=2,**kw)
    elif stage=="holdout":
        for s in SCENARIOS:
            for n in (2,4):
                for m,kw in [("menu",{}),("strict",{}),("hybrid",{"shortlist":2}),("dual",{"shortlist":2}),
                             ("tableau",{"shortlist":2}),("program",{"shortlist":2}),("engine",{"shortlist":2})]:
                    yield m,Config(mode=m,scenario=s,actors=n,width=4,rounds=20,**kw)
    else:raise ValueError(stage)
def sweep(stage,seeds,offset):
    rows=[];groups=defaultdict(list)
    for label,c in matrix(stage):
        for s in range(offset,offset+seeds):
            x=run(replace(c,seed=s));x["label"]=label;rows.append(x)
            groups[label,c.scenario,c.actors,c.width].append(x)
    summary=[]
    for (label,scenario,actors,width),g in groups.items():
        y=dict(label=label,scenario=scenario,actors=actors,width=width,seeds=len(g))
        for k,v in g[0].items():
            if isinstance(v,(float,int)) and k not in ("seed","actors","width"):y[k]=round(mean(x[k] for x in g),5)
        summary.append(y)
    for suffix,data in (("raw",rows),("summary",summary)):
        with open(f"{stage}_{suffix}.csv","w",newline="") as f:
            w=csv.DictWriter(f,fieldnames=data[0]);w.writeheader();w.writerows(data)
    print(stage,len(rows),"games",len(groups),"groups")
if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--stage",choices=("core","variations","radical","orders","conversion","candidate","holdout"),required=True);p.add_argument("--seeds",type=int,default=12);p.add_argument("--offset",type=int,default=0);a=p.parse_args();sweep(a.stage,a.seeds,a.offset)
