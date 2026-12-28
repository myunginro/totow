from import_world import *
from sweep_strategy import METRICS
import itertools
def main():
    p=argparse.ArgumentParser();p.add_argument("--worlds",default="../../godot/data/worlds");a=p.parse_args()
    rows=[]
    for word,rounds,slots in itertools.product(("6_6000","6_6001","6_6002"),(16,24),(2,3)):
        c=StrategyConfig(actors=6,width=4,rounds=rounds,seed=55001,geography="godot-region",topology="island",frontier=False,operations="reserve",reserve_selective=True,reserve_duration=99,reserve_lock=True,market_model="hybrid",firm_fraction=.35,concessions=True,claim_mode="conditional",expansion_slots=slots)
        w=build_world(c,Path(a.worlds)/(word+".json"),feature_concentration=.75);x=run(c,w=w);x.update(world=word);rows.append(x)
        print(word,rounds,slots,x["settled"],x["battles"],flush=True)
    write("expansion_scale_raw.csv",rows);out=[]
    for rounds,slots in itertools.product((16,24),(2,3)):
        xs=[x for x in rows if x["rounds"]==rounds and x["expansion_slots"]==slots]
        out.append(dict(rounds=rounds,expansion_slots=slots,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in METRICS+["fast_charters"]}))
    write("expansion_scale_summary.csv",out)
if __name__=="__main__":main()
