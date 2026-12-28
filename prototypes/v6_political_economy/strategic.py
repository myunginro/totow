"""Small trade counterfactual and policy-matchup tests. No human inference."""
from engine import *
from itertools import product
from statistics import mean
import csv

def trade_fixture(arch,alternate=False,reserves=0.):
    c=Rules(arch=arch,actors=3,width=2,frontier=True,reserves=reserves,reserve_rate=reserves/2,labor="none")
    w=make_world(c)
    for s in w.sites:
        s.population=1.;s.extraction=dict.fromkeys(GOODS,1.)
        s.geology={"food":1.,"oil":0.,"ore":0.};s.factories=0;s.link=1;s.warehouse=0;s.stock=vec();s.will=1.
    for n in w.nations:n.army=2;n.fleet=0
    # A and B have reciprocal dependencies. C is an alternative only if connected.
    for k in (0,4,8):
        s=w.sites[k];s.factories=3;s.warehouse=1;s.stock.update(oil=reserves,ore=reserves)
    w.sites[2].geology["ore"]=7.
    w.sites[6].geology["oil"]=7.
    w.sites[10].geology.update(oil=8.,ore=8.)
    w.edges={}
    def edge(a,b):w.edges[pair(a,b)]=("land",9.)
    for i in range(3):
        j=4*i;edge(j,j+1);edge(j+2,j+3);edge(j,j+2)
    edge(2,4)
    if alternate:edge(2,8);edge(6,8)
    w.adj=defaultdict(list)
    for a,b in w.edges:w.adj[a].append(b);w.adj[b].append(a)
    return w
def actual_trade(arch,alt,res,embargo):
    w=trade_fixture(arch,alt,res);rows=[]
    for r in range(1,10):
        w.embargo={(0,1)} if embargo and 3<=r<=6 else set()
        d=economic(w,r)
        rows.append(dict(round=r,trade=d["trade"],**{f"{k}_{i}":v[k] for i,v in enumerate(d["by"]) for k in ("power","ready","trade","score")},**{f"gold_{i}":n.gold for i,n in enumerate(w.nations)}))
    return rows
def write(name,rows):
    with open(name,"w",newline="") as f:
        wr=csv.DictWriter(f,fieldnames=list(rows[0]));wr.writeheader();wr.writerows(rows)

def trade():
    rows=[];runs=0
    for arch,alt,res in product(("national","regional","network"),(False,True),(0.,3.)):
        a=actual_trade(arch,alt,res,False);b=actual_trade(arch,alt,res,True);runs+=2
        for x,y in zip(a,b):
            rows.append(dict(arch=arch,alternative=alt,reserves=res,**y,**{f"base_{k}":v for k,v in x.items() if k!="round"}))
    write("mutual_trade_raw.csv",rows);print("mutual",runs,"frozen solver runs,",len(rows),"checkpoint rows")
def postures():
    rows=[]
    for arch,topo,frontier,(p,q),reverse,seed,mode in product(("regional","network"),("continental","corridor"),(False,True),(("hawk","greedy"),("cautious","hawk"),("greedy","cautious")),(False,True),range(9000,9008),("baseline","pacing")):
        roles=(q,p) if reverse else (p,q)
        c=Rules(arch=arch,topology=topo,frontier=frontier,actors=2,width=3,seed=seed,concentration=.6,industry_cluster=True,postures=roles)
        if mode=="pacing":c=replace(c,curve=.55,upkeep=.55,mobilized_only=True,order_slots=3,food_need=.44,breach_rule="persistent",campaign="limited")
        z=simulate(c)
        i=roles.index(p);j=roles.index(q)
        a,b=z["scores"][i],z["scores"][j]
        rows.append(dict(arch=arch,topology=topo,frontier=frontier,mode=mode,seed=seed,reverse=reverse,p=p,q=q,p_score=a,q_score=b,p_win=1 if a>b+EPS else .5 if abs(a-b)<EPS else 0,war=z["war"],battles=z["battles"],captures=z["captures"]))
    write("posture_raw.csv",rows);print("postures",len(rows),"games")
if __name__=="__main__":trade();postures()
