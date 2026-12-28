from endgame_lab import *
from itertools import product
def matrix(stage):
    if stage=="core":
        for n,w,f,s in product((3,4,6),(2,4),(False,True),("oil","corridor")):
            base=Rules(actors=n,width=w,frontier=f,scenario=s,window=4,trigger_min=5,scale=1.25,calibrated=True,floor=.65)
            for m in ("fixed","instant","single","declaration","multi_auto","multi"):
                yield m,replace(base,mode=m)
            yield "naive-multi",replace(base,mode="multi",scale=1,calibrated=False,floor=0,trigger_min=1)
    elif stage=="stress":
        for w,f in product((2,3,4),(False,True)):
            base=Rules(actors=4,width=w,frontier=f,window=4,trigger_min=5,scale=1.25,calibrated=True,floor=.65)
            for label,kw in [
               ("candidate",{}),("window2",{"window":2}),("window6",{"window":6}),
               ("no-floor",{"floor":0}),("high-floor",{"floor":.9}),("early-declaration",{"trigger_min":1}),
               ("late-declaration",{"trigger_min":8}),("sustain1",{"sustain":1}),("sustain3",{"sustain":3}),
               ("lower-qualification",{"scale":1}),("higher-qualification",{"scale":1.5}),
               ("weak-army",{"strict_military":False}),("no-route-seeking",{"seek":0}),("route-rush",{"seek":3}),
               ("embargo",{"embargo":True}),("instant-maturity",{"score_maturity":1}),
            ]:yield label,replace(base,**kw)
    elif stage=="architecture":
        for n,w,f in product((3,5),(3,5),(False,True)):
            base=Rules(actors=n,width=w,frontier=f,scenario="estate",window=4,trigger_min=5,scale=1.0,calibrated=True,floor=.65,architecture="structural")
            for name,kw in [
               ("structural",{}),("structural-floor12",{"absolute_floor":12}),("structural-floor16",{"absolute_floor":16}),
               ("structural-world",{"world_ready":True,"trigger_min":1}),("structural-world-floor12",{"world_ready":True,"trigger_min":1,"absolute_floor":12}),
               ("structural-sustain3",{"sustain":3}),("structural-window6",{"window":6}),
               ("structural-scale125",{"scale":1.25}),("structural-no-seek",{"seek":0}),("structural-rush",{"seek":3}),
               ("threshold-reference",{"architecture":"threshold","scale":1.25}),
            ]:yield name,replace(base,**kw)
    elif stage=="validation":
        for n,w,f,scenario in product((4,6),(2,4),(False,True),("oil","corridor")):
            base=Rules(actors=n,width=w,frontier=f,scenario=scenario,window=4,trigger_min=5,scale=1.0,calibrated=True,floor=.65,architecture="structural")
            for name,kw in [
               ("single",{"mode":"single"}),("structural",{}),("structural-long",{"window":6}),
               ("structural-long-sustain3",{"window":6,"sustain":3}),("structural-world-long",{"window":6,"world_ready":True,"trigger_min":1}),
               ("deadline-control",{"absolute_floor":1000}),
            ]:yield name,replace(base,**kw)
    elif stage=="holdout":
        for n,w,f in product((3,5),(3,5),(False,True)):
            base=Rules(actors=n,width=w,frontier=f,scenario="estate",window=4,trigger_min=5,scale=1.25,calibrated=True,floor=.65)
            for name,kw in [("fixed",{"mode":"fixed"}),("single",{"mode":"single"}),("multi",{}),("multi-long",{"window":6}),("multi-late",{"trigger_min":8}),("multi-higher",{"scale":1.5})]:
                yield name,replace(base,**kw)
    else:raise ValueError(stage)

def main():
    p=argparse.ArgumentParser();p.add_argument("--stage",choices=("core","stress","architecture","validation","holdout"),required=True);p.add_argument("--seeds",type=int,default=8);p.add_argument("--offset",type=int,default=0);a=p.parse_args()
    rows=[];groups=defaultdict(list)
    for label,c in matrix(a.stage):
        for seed in range(a.offset,a.offset+a.seeds):
            x=run(replace(c,seed=seed));x["label"]=label;rows.append(x)
            groups[label,c.actors,c.width,c.frontier,c.scenario].append(x)
    summaries=[]
    for (label,n,w,f,scenario),g in groups.items():
        d=dict(label=label,actors=n,width=w,frontier=f,scenario=scenario,seeds=len(g))
        for k in ("duration","trigger","declared","declared_behind","declarer_win","leader_flip","late_flip","winner_score","mean_score","winner_gap","battles","pre_battles","post_battles","post_captures","war","postwar","postcapture","prepared","prepared_acted","trade","route_count","eligible_routes","trigger_margin","attacks_on_declarer"):
            d[k]=round(mean(x[k] for x in g),5)
        for route in ROUTES+("standing","deadline"):
            d["trigger_"+route]=sum(x["route"]==route for x in g)/len(g)
        for route in ROUTES:
            d["eligible_"+route]=sum(bool(x["first_"+route]) for x in g)/len(g)
        summaries.append(d)
    for suffix,data in (("raw",rows),("summary",summaries)):
        with open(f"endgame_{a.stage}_{suffix}.csv","w",newline="") as f:
            wr=csv.DictWriter(f,fieldnames=data[0]);wr.writeheader();wr.writerows(data)
    print(a.stage,len(rows),"games",len(groups),"configurations")
if __name__=="__main__":main()
