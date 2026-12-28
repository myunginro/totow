from sweep_strategy import *
# Compare persistent commitment, better reservation discipline, developmental
# follow-through cost, and refined private-intel support policies on fresh seeds.
VAR={
 "baseline":{},
 "selective-six":{"operations":"reserve","reserve_selective":True,"reserve_duration":6},
 "persistent":{"operations":"reserve","reserve_selective":True,"reserve_duration":99},
 "persistent-lock":{"operations":"reserve","reserve_selective":True,"reserve_duration":99,"reserve_lock":True},
 "persistent-project":{"operations":"reserve","reserve_selective":True,"reserve_duration":99,"reserve_lock":True,"project_commitment":1.35},
 "operation-lock":{"operations":"combined","reserve_selective":True,"reserve_duration":99,"reserve_lock":True,"intel":True},
 "project-alone":{"project_commitment":1.35},
}
VAR["persistent"]={"operations":"reserve","reserve_selective":True,"reserve_duration":99}
def main():
    p=argparse.ArgumentParser();p.add_argument("--seeds",type=int,default=10);p.add_argument("--offset",type=int,default=51000);a=p.parse_args()
    ts=[]
    for label,mod in VAR.items():
        for f,match,s,reverse in itertools.product((False,True),(("defender","aggressive"),("greed","defender"),("aggressive","greed")),range(a.seeds),(False,True)):
            ts.append((label,"-vs-".join(match),replace(BASE,actors=2,geography="hex",frontier=f,topology="continental",posture=match[::-1] if reverse else match,seed=a.offset+s,**mod)))
        for f,s in itertools.product((False,True),range(a.seeds)):
            ts.append((label,"mixed",replace(BASE,actors=4,geography="hex",frontier=f,topology="continental",seed=a.offset+s,**mod)))
    print("refine",len(ts),flush=True)
    with concurrent.futures.ProcessPoolExecutor(4) as pool:rs=list(pool.map(one,ts,chunksize=4))
    write("refine_raw.csv",rs);groups=defaultdict(list)
    for x in rs:groups[x["variant"],x["frontier"],x["match"]].append(x)
    out=[]
    for (v,f,m),xs in sorted(groups.items()):
        out.append(dict(variant=v,frontier=f,match=m,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in METRICS+["pair_win","margin","project_capacity","project_delays"]}))
    write("refine_summary.csv",out)
if __name__=="__main__":main()
