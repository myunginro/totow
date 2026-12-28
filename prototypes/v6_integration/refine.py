"""Campaign refinement, new seeds and paired policy matchups."""
from sweep import *
VAR={
 "baseline":{}, "coordination":{"coordination":True}, "exposed":{"exposed_capture":True},
 "less-cost":{"campaign_cost":.75}, "target-focus":{"objective_focus":.8},
 "combined":{"coordination":True,"exposed_capture":True,"campaign_cost":.75,"objective_focus":.8},
 "combined-reactive":{"coordination":True,"exposed_capture":True,"campaign_cost":.75,"objective_focus":.8,"defense":"reactive"},
 "combined-open":{"coordination":True,"exposed_capture":True,"campaign_cost":.75,"objective_focus":.8,"visibility":"open"},
}
def main():
 p=argparse.ArgumentParser();p.add_argument("--seeds",type=int,default=12);p.add_argument("--offset",type=int,default=26000);p.add_argument("--stage",choices=("refine","defense"),default="refine");a=p.parse_args()
 if a.stage=="defense":
  variants={k:v for k,v in VAR.items() if k in ("combined",)}
  variants.update({"defense-130":dict(VAR["combined"],defense_focus=1.3),"defense-165":dict(VAR["combined"],defense_focus=1.65)})
 else:variants=VAR
 ts=[]
 for label,mod in variants.items():
  for (q,z),top,f,seed,reverse in itertools.product((("defender","aggressive"),("greed","defender"),("aggressive","greed")),("continental","island"),(False,True),range(a.seeds),(False,True)):
   c=replace(BASE,actors=2,topology=top,frontier=f,seed=a.offset+seed,posture=(z,q) if reverse else (q,z),**mod)
   ts.append((label+"|"+q+"-vs-"+z,c))
  for top,f,seed in itertools.product(("continental","corridor","island"),(False,True),range(a.seeds)):
   ts.append((label+"|mixed",replace(BASE,topology=top,frontier=f,seed=a.offset+seed,**mod)))
 print(len(ts),flush=True)
 with concurrent.futures.ProcessPoolExecutor(4) as pool:rs=list(pool.map(one,ts,chunksize=5))
 write(a.stage+"_raw.csv",rs);groups=defaultdict(list)
 for x in rs:
  label,match=x["variant"].split("|");x["match"]=match
  if match!="mixed":
   i=x["posture"].index(match.split("-vs-")[0]);x["intended_win"]=int(x["winner"]==i);x["margin"]=x["scores"][i]-x["scores"][1-i]
  else:x["intended_win"]=0;x["margin"]=0
  groups[label,match,x["frontier"]].append(x)
 out=[]
 for (v,m,f),xs in sorted(groups.items()):
  out.append(dict(variant=v,match=m,frontier=f,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in METRICS+["joint_battles","intended_win","margin"]}))
 write(a.stage+"_summary.csv",out)
if __name__=="__main__":main()
