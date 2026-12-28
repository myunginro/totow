"""Resource specialization and pacing on the exported Godot region graphs."""
from import_world import *
from sweep_strategy import METRICS
import itertools
VAR={"16-reference":(16,0.,1.,False),"24-reference":(24,0.,1.,False),
     "16-heterogeneity":(16,.75,1.,False),"24-heterogeneity":(24,.75,1.,False),
     "24-fast-expansion":(24,.75,.60,False),"24-instant-expansion":(24,.75,1.,True),
     "24-extreme":(24,.90,.60,False)}
def main():
    p=argparse.ArgumentParser();p.add_argument("--worlds",default="../../godot/data/worlds");a=p.parse_args();rows=[]
    for label,(rounds,conc,cost,instant) in VAR.items():
        for word,f in itertools.product(("6_6000","6_6001","6_6002"),(False,True)):
            c=StrategyConfig(actors=6,width=4,rounds=rounds,seed=55001,geography="godot-region",topology="island",frontier=f,operations="reserve",reserve_selective=True,reserve_duration=99,reserve_lock=True,
                market_model="hybrid",firm_fraction=.35,concessions=True,expansion_cost=cost,expansion="instant" if instant else "staged")
            w=build_world(c,Path(a.worlds)/(word+".json"),feature_concentration=conc)
            x=run(c,w=w);x.update(world=word,variant=label,feature_concentration=conc);rows.append(x)
            print(label,word,f,len(w.sites),round(x["trade"],2),x["battles"],flush=True)
    write("actual_refine_raw.csv",rows);out=[]
    for label in VAR:
        for f in (False,True):
            xs=[x for x in rows if x["variant"]==label and x["frontier"]==f]
            out.append(dict(variant=label,frontier=f,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in ["regions","territories"]+METRICS}))
    write("actual_refine_summary.csv",out)
if __name__=="__main__":main()
