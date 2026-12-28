from import_world import *
from sweep_strategy import METRICS
import itertools
def main():
    p=argparse.ArgumentParser();p.add_argument("--worlds",default="../../godot/data/worlds");a=p.parse_args();rows=[]
    for word,rounds in itertools.product(("6_6000","6_6001","6_6002"),(16,24)):
        c=StrategyConfig(actors=6,width=4,rounds=rounds,seed=55001,geography="godot-region",topology="island",frontier=False,operations="reserve",reserve_selective=True,reserve_duration=99,reserve_lock=True,market_model="hybrid",firm_fraction=.35,concessions=True,claim_mode="conditional",expansion_slots=2,staging=True)
        w=build_world(c,Path(a.worlds)/(word+".json"),feature_concentration=.75)
        x=run(c,w=w);x.update(world=word);rows.append(x);print(word,rounds,x["battles"],x["captures"],flush=True)
    write("staging_raw.csv",rows);out=[]
    for rounds in (16,24):
        xs=[x for x in rows if x["rounds"]==rounds]
        out.append(dict(rounds=rounds,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in METRICS+["fast_charters"]}))
    write("staging_summary.csv",out)
if __name__=="__main__":main()
