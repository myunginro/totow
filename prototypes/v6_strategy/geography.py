"""Nested synthetic hex map, not a port of the Godot generator.
Seven actual axial cells per territory, three territories per region initially.
Adjacency comes from touching cells; region boundaries are not movement edges.
"""
from collections import defaultdict,Counter,deque
import random, math
from dataclasses import replace
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"v6_integration"))
from integrated import E, erules, GOODS
DIR=((1,0),(0,1),(-1,1),(-1,0),(0,-1),(1,-1))
def adjacent(a):return [(a[0]+q,a[1]+r) for q,r in DIR]
def distance(a,b):
    q,r=a[0]-b[0],a[1]-b[1];return max(abs(q),abs(r),abs(q+r))
def connected(cells):
    if not cells:return False
    seen={next(iter(cells))};queue=list(seen)
    for a in queue:
        for b in adjacent(a):
            if b in cells and b not in seen:seen.add(b);queue.append(b)
    return len(seen)==len(cells)

def make_hex_world(c):
    rng=random.Random(c.seed+761);rules=erules(c)
    # Region grid; each region begins with three contiguous territory centres.
    nr=max(c.actors*c.width,c.actors+2);cols=math.ceil(math.sqrt(nr));rows=math.ceil(nr/cols)
    regs=[(x,y) for y in range(rows) for x in range(cols)][:nr]
    # Spaced geographic anchors rather than assigning every neighbour by strip.
    anchors=[rng.choice(regs)]
    while len(anchors)<c.actors:
        anchors.append(max((p for p in regs if p not in anchors),key=lambda p:(min(distance(p,a) for a in anchors),rng.random())))
    home={reg:min(range(c.actors),key=lambda i:(distance(reg,anchors[i]),i)) for reg in regs}
    # Contested neutral border zones survive developed starts if requested.
    neutral={reg for reg in regs if reg not in anchors and sum(distance(reg,a)==min(distance(reg,b) for b in anchors) for a in anchors)>1}
    sites=[];cells={};caps={};region_ids={p:i for i,p in enumerate(regs)}
    for reg in regs:
        rx,ry=reg;i=home[reg];rid=region_ids[reg]
        for k,(dx,dy) in enumerate(((0,0),(1,0),(0,1))):
            # A parallelogram of minihex centres with a fourth member in some regions.
            gx,gy=2*rx+dx,2*ry+dy
            centre=(2*gx-gy,gx+3*gy)
            sid=len(sites);cs={centre,*adjacent(centre)}
            for cell in cs:
                assert cell not in cells
                cells[cell]=sid
            owner=i if reg==anchors[i] or (c.frontier and (not c.contested_map or reg not in neutral)) else -1
            geo={p:float(.7+1.2*rng.random())*c.scarcity for p in GOODS}
            dom=("ore","oil","food","ore","food","oil")[i%6]
            for p in GOODS:geo[p]*=1+c.skew*(.78 if p==dom else -.35)
            # Neutral seams can have unusually attractive resources; those are public deposits, not free production.
            if reg in neutral:geo[GOODS[(rid+k)%3]]*=1.6
            geo["food"]+=.35
            s=E.Site(sid,rid,gx,gy,i,owner,geo,1.3+.6*rng.random(),False)
            if owner>=0:
                s.extraction={p:.6 for p in GOODS};s.factories=int(k==0);s.link=int(k==0);s.warehouse=int(k==0)
                s.stock={p:.3 if k==0 else 0 for p in GOODS}
            else:s.extraction["food"]=.2
            if reg==anchors[i] and k==0:caps[i]=sid
            sites.append(s)
    # Exchange some boundary cells to get variable 6–8 cell territories
    # while preserving size, contiguity and all territorial land adjacencies derived below.
    by=defaultdict(set)
    for a,sid in cells.items():by[sid].add(a)
    for a in sorted(cells):
        if rng.random()>.09:continue
        old=cells[a]
        for b in adjacent(a):
            new=cells.get(b,old)
            if old==new or len(by[old])<=6 or len(by[new])>=12:continue
            if connected(by[old]-{a}):
                by[old].remove(a);by[new].add(a);cells[a]=new;break
    edges={};contacts=Counter();adj=defaultdict(list)
    for a,sid in cells.items():
        for b in adjacent(a):
            if b not in cells:sites[sid].coast=True
            elif cells[b]!=sid:contacts[E.pair(sid,cells[b])]+=1
    for (a,b),n in contacts.items():
        # Contact length sets baseline, narrow boundary remains a genuine bottleneck.
        edges[a,b]=("land",min(3.,.65+.24*n))
    # Maritime shortcut is optional and not an actual water/continent simulation.
    if c.topology=="island":
        coast=[s for s in sites if s.coast]
        for i,s in enumerate(coast):
            peers=[t for t in coast if t.home!=s.home and 2<=distance((s.x,s.y),(t.x,t.y))<=4 and E.pair(s.id,t.id) not in edges]
            if peers and i%3==0:
                t=min(peers,key=lambda t:distance((s.x,s.y),(t.x,t.y)));edges[E.pair(s.id,t.id)]=("sea",1.65)
    for a,b in edges:adj[a].append(b);adj[b].append(a)
    nations=[E.Nation(i,caps[i],("industrial","commercial","agrarian","logistical")[i%4]) for i in range(c.actors)]
    w=E.World(sites,nations,edges,dict(adj),rules)
    w.hex_cells=cells;w.territory_cells=dict(by);w.neutral_regions={region_ids[p] for p in neutral}
    return w
