"""Operational order allowance (not extra production) vs baseline."""
from sweep_strategy import *
from import_world import build_world
def main():
    p=argparse.ArgumentParser();p.add_argument("--worlds",default="../../godot/data/worlds");a=p.parse_args()
    rows=[]
    for word,rounds in itertools.product(("6_6000","6_6001","6_6002"),(16,24)):
        c=StrategyConfig(actors=6,width=4,rounds=rounds,seed=55001,geography="godot-region",topology="island",frontier=False,operations="reserve",reserve_selective=True,reserve_duration=99)
        # Use same expansion/staging configuration as zero-bandwidth control.
        c=replace(c,reserve_lock=True,market_model="hybrid",firm_fraction=.35,concessions=True,claim_mode="conditional",expansion_slots=2,staging=True,operations_slot=1)
        w=build_world(c,Path(a.worlds)/(word+".json"),feature_concentration=.75);x=run(c,w=w);x.update(world=word);rows.append(x);print(word,rounds,x["battles"],x["war_game"],flush=True)
    write("bandwidth_actual_raw.csv",rows);out=[]
    for rounds in (16,24):
        xs=[x for x in rows if x["rounds"]==rounds];out.append(dict(rounds=rounds,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in METRICS+["fast_charters"]}))
    write("bandwidth_actual_summary.csv",out)
    ts=[]
    for allowance,f,match,s,rev in itertools.product((0,1),(False,True),(("defender","aggressive"),("greed","defender"),("aggressive","greed")),range(8),(False,True)):
        ts.append((str(allowance),"-vs-".join(match),replace(BASE,actors=2,geography="hex",frontier=f,topology="continental",posture=match[::-1] if rev else match,seed=57000+s,
            operations="reserve",reserve_selective=True,reserve_duration=99,reserve_lock=True,staging=True,operations_slot=allowance)))
    with concurrent.futures.ProcessPoolExecutor(4) as pool:rs=list(pool.map(one,ts,chunksize=4))
    write("bandwidth_posture_raw.csv",rs);groups=defaultdict(list)
    for x in rs:groups[x["variant"],x["frontier"],x["match"]].append(x)
    out=[]
    for (v,f,m),xs in sorted(groups.items()):out.append(dict(variant=v,frontier=f,match=m,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in METRICS+["pair_win","margin"]}))
    write("bandwidth_posture_summary.csv",out)
if __name__=="__main__":main()
