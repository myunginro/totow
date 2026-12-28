from sweep import *
def main():
    ts=[]
    for mode,top,f,s in itertools.product(("fixed","crisis4","crisis6","crisis8"),("continental","corridor","island"),(False,True),range(6)):
        ts.append((mode,replace(BASE,topology=top,frontier=f,seed=30000+s,coordination=True,exposed_capture=True,
            endgame=mode!="fixed",crisis_window=int(mode[-1]) if mode!="fixed" else 6)))
    with concurrent.futures.ProcessPoolExecutor(4) as pool:rs=list(pool.map(one,ts,chunksize=4))
    write("crisis_raw.csv",rs);groups=defaultdict(list)
    for x in rs:groups[x["variant"],x["frontier"]].append(x)
    out=[]
    for (v,f),xs in sorted(groups.items()):
        out.append(dict(variant=v,frontier=f,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in ("actual_rounds","crisis_start","declared","behind_declare","initiator_won","eligible_industry","eligible_territory","eligible_commerce","eligible_military","war","battles","captures","score")}))
    write("crisis_summary.csv",out)
if __name__=="__main__":main()
