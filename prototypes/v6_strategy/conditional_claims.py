"""Faster uncontested charter keeps the actual staged integration/migration rules."""
from import_world import *
from sweep_strategy import METRICS
import itertools
def main():
    p=argparse.ArgumentParser();p.add_argument("--worlds",default="../../godot/data/worlds");a=p.parse_args();rows=[]
    for word,f,rounds in itertools.product(("6_6000","6_6001","6_6002"),(False,True),(16,24)):
        c=StrategyConfig(actors=6,width=4,rounds=rounds,seed=55001,geography="godot-region",topology="island",frontier=f,operations="reserve",reserve_selective=True,reserve_duration=99,reserve_lock=True,market_model="hybrid",firm_fraction=.35,concessions=True,claim_mode="conditional")
        w=build_world(c,Path(a.worlds)/(word+".json"),feature_concentration=.75);x=run(c,w=w);x.update(world=word);rows.append(x)
        print(word,f,rounds,x["settled"],x["battles"],flush=True)
    write("conditional_raw.csv",rows);out=[]
    for f,rounds in itertools.product((False,True),(16,24)):
        xs=[x for x in rows if x["rounds"]==rounds and x["frontier"]==f]
        out.append(dict(frontier=f,rounds=rounds,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in METRICS+["fast_charters"]}))
    write("conditional_summary.csv",out)
if __name__=="__main__":main()
