"""Designed mechanism experiments, separate from randomized worlds."""
from engine import *
from itertools import product
import csv

def fixture(arch="regional",reserves=2.,redundant=False,importer=False,priority="military",mode="partial"):
    c=Rules(arch=arch,actors=3,width=2,frontier=True,trade="open" if importer else "closed",reserves=reserves,reserve_rate=reserves/2,
            utilization=mode,supply_priority=priority,labor="none",topology="corridor")
    # 3 nations, each 4 sites, clean resource inputs and fixed recipes.
    w=make_world(c)
    for s in w.sites:
        s.population=1.;s.extraction=dict.fromkeys(GOODS,1.)
        s.geology={"food":1.,"oil":0.,"ore":0.}
        s.factories=0;s.link=1;s.warehouse=0;s.stock=vec();s.will=1.
    for n in w.nations:n.army=2;n.fleet=0
    # Factory on A's capital, oil + ore on remote territory.
    a=w.sites[0];a.factories=3;a.warehouse=1
    a.stock={"food":0,"oil":reserves,"ore":reserves}
    w.sites[2].geology["ore"]=4
    if importer:
        w.sites[4].geology["oil"]=6.;w.sites[4].geology["ore"]=2.
    else:w.sites[2].geology["oil"]=5.
    # Other nations use supply and make trade competition credible.
    w.sites[4].factories=1;w.sites[8].factories=1
    w.sites[6].geology.update(oil=2.0,ore=3.0);w.sites[10].geology.update(oil=2.0,ore=3.)
    w.edges={}
    def edge(x,y,cap=9):w.edges[pair(x,y)]=("land",cap)
    for i in range(3):
        j=4*i;edge(j,j+1);edge(j+2,j+3);edge(j,j+2)
        if redundant:edge(j+1,j+3)
    edge(2,4);edge(6,8)
    w.adj=defaultdict(list)
    for x,y in w.edges:w.adj[x].append(y);w.adj[y].append(x)
    return w

def run_fixture(arch,reserves,redundant,importer,shock,priority,mode):
    w=fixture(arch,reserves,redundant,importer,priority,mode)
    rows=[]
    for r in range(1,10):
        on=3<=r<=6
        if shock=="route":w.cut={(0,2)} if on else set()
        if shock=="embargo":w.embargo={pair(0,j) for j in (1,2)} if on else set()
        if shock=="mine":w.sites[2].extraction["oil"]=.1 if on else 1.
        if shock=="factory":w.factory_factor[0]=.25 if on else 1.
        e=economic(w,r);d=e["by"][0]
        rows.append(dict(round=r,power=d["power"],ready=d["ready"],stock=w.sites[0].stock["oil"],trade=d["trade"],food=d["food"],output_other=mean(x["power"] for x in e["by"][1:])))
    return rows
def main():
    rows=[];runs=0
    for arch,reserves,redundant,importer,priority,mode in product(("national","regional","network"),(0.,2.,5.),(False,True),(False,True),("military","industry"),("partial","binary")):
        ref=run_fixture(arch,reserves,redundant,importer,"none",priority,mode);runs+=1
        for shock in ("route","embargo","mine","factory"):
            alt=run_fixture(arch,reserves,redundant,importer,shock,priority,mode);runs+=1
            for r,(x,y) in enumerate(zip(alt,ref),1):
                rows.append(dict(arch=arch,reserves=reserves,redundant=redundant,importer=importer,shock=shock,priority=priority,mode=mode,**x,
                                 baseline=y["power"],delta=x["power"]-y["power"],ready_delta=x["ready"]-y["ready"]))
    with open("controlled_raw.csv","w",newline="") as f:
        wr=csv.DictWriter(f,fieldnames=rows[0]);wr.writeheader();wr.writerows(rows)
    print("controlled",runs,"solver runs /",len(rows),"checkpoint rows")
if __name__=="__main__":main()
