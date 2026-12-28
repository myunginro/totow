"""Matched seed sweeps. Standard library; raw and aggregated CSV."""
from integrated import *
import csv, argparse, itertools, concurrent.futures
from collections import defaultdict
BASE=Config(settlement_base=.35,start_floor=1.2)
VARIANTS={
 "reference":{}, "original-opening":{"settlement_base":0,"start_floor":0},
 "start-floor-only":{"settlement_base":0}, "subsistence-only":{"start_floor":0},
 "no-war":{"war":False}, "spot":{"diplomacy":"spot"}, "closed":{"diplomacy":"closed"},
 "short-contract":{"contracts":1}, "long-contract":{"contracts":5},
 "no-pact":{"pact":False}, "no-transit":{"transit":False},
 "no-stock-bids":{"stock_bids":False},"no-offices":{"market_offices":False},
 "instant":{"expansion":"instant"}, "cheap-claims":{"expansion":"staged-open"},
 "no-politics":{"politics":"none"}, "reactive":{"defense":"reactive"},
 "open-intel":{"visibility":"open"}, "more-military":{"military_weight":1.35},
 "high-capacity":{"capacity_scale":1.3}, "scarce":{"scarcity":.78}, "abundant":{"scarcity":1.35},
 "concentrated":{"concentration":.85},"network":{"arch":"network"},
 "single-recipe":{"recipe":"single"},"two-slots":{"slots":2},
 "hardline":{"diplomacy_appetite":.6},"high-upkeep":{"upkeep":.85},
}
def one(t):
 label,c=t;return {"variant":label,**simulate(c)}
def jobs(stage,seeds,offset):
 if stage=="scale":
  for n,w,top,f,s in itertools.product((3,5),(2,4),("continental","corridor","island"),(False,True),range(seeds)):
   for label in ("reference","no-war"):
    yield label,replace(BASE,actors=n,width=w,topology=top,frontier=f,seed=offset+s,**VARIANTS[label])
 elif stage=="ablation":
  for label,top,f,s in itertools.product(VARIANTS,("continental","corridor","island"),(False,True),range(seeds)):
   yield label,replace(BASE,topology=top,frontier=f,seed=offset+s,**VARIANTS[label])
 elif stage=="posture":
  for p,q,top,f,s,rev in itertools.product(("defender","greed","aggressive"),("defender","greed","aggressive"),("continental","island"),(False,True),range(seeds),(False,True)):
   if (p,q) not in (("defender","aggressive"),("greed","defender"),("aggressive","greed")):continue
   yield p+"-vs-"+q,replace(BASE,actors=2,topology=top,frontier=f,seed=offset+s,posture=(q,p) if rev else (p,q))
 elif stage=="holdout":
  for label,top,f,s in itertools.product(("reference","no-war","spot","closed","cheap-claims","no-pact","more-military","scarce","single-recipe"),("continental","corridor","island"),(False,True),range(seeds)):
   yield label,replace(BASE,actors=5,width=4,topology=top,frontier=f,seed=offset+s,**VARIANTS[label])
METRICS="output food util trade dependency partners ready battles captures damage mobilized blockades blockade_turns offers accepted refused delivery_rate pacts ceasefires transit_volume stock_purchased offices sanctions cancelled settled integrated integration_stalls contested_claim_turns claim_standoffs claim_deals overseas governance score winner_gap war first_war land unsettled idle procure treasury recipe_types".split()
def write(path,rows):
 with open(path,"w",newline="") as f:
  w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def main():
 p=argparse.ArgumentParser();p.add_argument("stage",choices=("scale","ablation","posture","holdout"));p.add_argument("--seeds",type=int,default=5);p.add_argument("--offset",type=int,default=20000);p.add_argument("--workers",type=int,default=4);a=p.parse_args()
 ts=list(jobs(a.stage,a.seeds,a.offset));print(a.stage,len(ts),flush=True)
 with concurrent.futures.ProcessPoolExecutor(a.workers) as pool:rs=list(pool.map(one,ts,chunksize=4))
 write(a.stage+"_raw.csv",rs);groups=defaultdict(list)
 for x in rs:
  if a.stage=="posture":
   p=x["variant"].split("-vs-")[0];i=x["posture"].index(p);x["intended_win"]=1 if x["winner"]==i else 0
  groups[x["variant"],x["frontier"],x["topology"] if a.stage=="posture" else "all",str(x["actors"]) if a.stage=="scale" else "all"].append(x)
 summary=[]
 for (v,f,t,n),xs in sorted(groups.items()):
  summary.append(dict(variant=v,frontier=f,topology=t,actors=n,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in METRICS+(["intended_win"] if a.stage=="posture" else [])}))
 write(a.stage+"_summary.csv",summary)
 print("complete",len(rs),flush=True)
if __name__=="__main__":main()
