"""Read actual TOTOW exported region graph. Synthetic 3-territory split follows
Territories.SIDES[3]; no claim to reconstruct actual minihex raster / terrain."""
from strategy import *
import argparse
from sweep_strategy import write

SIDES=(0,0,1,1,2,2)
ODD=((1,0),(1,-1),(0,-1),(-1,0),(0,1),(1,1))
EVEN=((1,0),(0,-1),(-1,-1),(-1,0),(-1,1),(0,1))
def build_world(c,path,crop=True,feature_concentration=0.):
    src=json.loads(Path(path).read_text());assert src["seats"]==c.actors
    regions={r["name"]:r for r in src["regions"]};cap=[f"P{i} Capital" for i in range(c.actors)]
    home={n:i for i in range(c.actors) for n,r in regions.items() if r["prov"]==f"P{i}"}
    # Land shortest-path distances from capitals, real named region network.
    ds=[]
    for pos in cap:
        seen={pos:0};q=[pos]
        for a in q:
            for b in regions[a]["adj"]:
                if b not in seen and b in regions:seen[b]=seen[a]+1;q.append(b)
        ds.append(seen)
    selected=set(home)
    if crop:
        selected|={b for a in home for b in regions[a]["adj"] if b in regions}
        # Ensure connections between player capitals whenever a real land path exists.
        for i in range(1,c.actors):
            j=min(range(i),key=lambda k:ds[k].get(cap[i],999))
            a=cap[i]
            if a not in ds[j]:continue
            while a!=cap[j]:
                selected.add(a);a=min((b for b in regions[a]["adj"] if b in ds[j]),key=lambda b:ds[j][b])
            selected.add(a)
    else:selected=set(regions)
    selected=sorted(selected);index={n:i for i,n in enumerate(selected)}
    rng=random.Random(c.seed+10613);ts=[];ns=[];edges={};owner_start={}
    for i in range(c.actors):
        owner_start[cap[i]]=i
        for n in sorted(n for n in selected if regions[n]["prov"]==f"P{i}" and regions[n]["kind"]=="lordship")[:2]:owner_start[n]=i
    for name in selected:
        r=regions[name];rid=index[name];x,y=r["cell"]
        h=home.get(name,min(range(c.actors),key=lambda i:(ds[i].get(name,999),i)))
        owner=owner_start.get(name,-1)
        if c.frontier and owner<0:
            distances=[d.get(name,999) for d in ds];nearest=min(distances)
            if nearest<999 and distances.count(nearest)==1:owner=distances.index(nearest)
        for k in range(3):
            sid=len(ts);geo={p:.8+1.1*rng.random() for p in GOODS}
            # Map existing region feature to V6 abstract three-good families.
            if r["feat"]=="Oil":geo["oil"]*=2.1
            elif r["feat"]=="Coal":geo["ore"]*=1.7;geo["oil"]*=1.25
            elif r["feat"]=="Farmland":geo["food"]*=2.0
            else:geo["food"]+=.35
            geo={p:v*c.scarcity for p,v in geo.items()}
            s=E.Site(sid,rid,x,y,h,owner,geo,1.3+.5*rng.random(),bool(r["seas"]))
            if owner>=0:
                s.extraction={p:.58 for p in GOODS};s.factories=int(k==0 and (r["feat"] in ("City","Coal") or c.frontier))
                s.link=int(k==0 or (r["feat"]=="Port" and k==1));s.warehouse=int(k==0)
                if k==0:s.stock={p:.28 for p in GOODS}
            else:s.extraction["food"]=.2
            ts.append(s)
        for a in range(3):
            for b in range(a+1,3):edges[3*rid+a,3*rid+b]=("land",2.5)
    if feature_concentration:
        # Preserve map-wide geological totals while concentrating fuel and ore
        # in actual exported Oil/Coal features, with smaller food concentration.
        for p in GOODS:
            rate=feature_concentration*(.32 if p=="food" else 1.)
            eligible=[t for t in ts if regions[selected[t.region]]["feat"]=={"food":"Farmland","oil":"Oil","ore":"Coal"}[p]]
            removed=sum(t.geology[p]*rate for t in ts)
            if not eligible:continue
            weight=sum(t.geology[p] for t in eligible)
            for t in ts:t.geology[p]*=1-rate
            for t in eligible:t.geology[p]+=removed*t.geology[p]/max(EPS,weight*(1-rate))
    for a in selected:
        r=regions[a];x,y=r["cell"];dirs=ODD if y&1 else EVEN
        for b in r["adj"]:
            if b not in index or a>=b:continue
            t=regions[b];delta=(t["cell"][0]-x,t["cell"][1]-y)
            if delta in dirs:
                d=dirs.index(delta);u=3*index[a]+SIDES[d];v=3*index[b]+SIDES[(d+3)%6];kind="land"
            else:u=3*index[a];v=3*index[b];kind="sea" if r["seas"] and t["seas"] else "land"
            edges[E.pair(u,v)]=(kind,1.6 if kind=="sea" else 2.)
    # A limited coastal shortcut per common sea basin; an approximation of sea routes.
    if c.topology=="island":
        for sea in src["seas"]:
            ports=[n for n in sea["regions"] if n in index]
            for a,b in zip(ports,ports[1:]):
                u,v=3*index[a],3*index[b]
                if E.pair(u,v) not in edges:edges[E.pair(u,v)]=("sea",1.6)
    for i,n in enumerate(cap):ns.append(E.Nation(i,3*index[n],("industrial","commercial","agrarian","logistical")[i%4]))
    adj=defaultdict(list)
    for a,b in edges:adj[a].append(b);adj[b].append(a)
    w=E.World(ts,ns,edges,dict(adj),erules(c));w.region_names=selected
    return w

def main():
    p=argparse.ArgumentParser();p.add_argument("--worlds",default="../../godot/data/worlds");p.add_argument("--seeds",type=int,default=2);a=p.parse_args()
    rows=[];summary=[]
    for word in ("6_6000","6_6001","6_6002"):
        path=Path(a.worlds)/(word+".json")
        for f,label,s in __import__("itertools").product((False,True),("baseline","persistent-hybrid"),range(a.seeds)):
            mod={} if label=="baseline" else dict(operations="reserve",reserve_selective=True,reserve_duration=99,reserve_lock=True,market_model="hybrid",firm_fraction=.35,concessions=True)
            c=StrategyConfig(actors=6,width=4,rounds=16,seed=54000+s,geography="godot-region",topology="island",frontier=f,**mod)
            w=build_world(c,path);x=run(c,w=w);x.update(world=word,variant=label);rows.append(x)
            print(word,f,label,s,len(w.sites),round(x["score"],2),flush=True)
    write("actual_graph_raw.csv",rows)
    from sweep_strategy import METRICS
    for f in (False,True):
        for label in ("baseline","persistent-hybrid"):
            xs=[x for x in rows if x["frontier"]==f and x["variant"]==label]
            summary.append(dict(frontier=f,variant=label,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in ["regions","territories"]+METRICS}))
    write("actual_graph_summary.csv",summary)
if __name__=="__main__":main()
