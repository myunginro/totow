"""Matched scripted attack vs no-attack, with two rival policies and neutral.
All quantities are fictional game abstractions."""
from integrated_formations import *
from sweep import write
from itertools import product
from statistics import mean
from concurrent.futures import ProcessPoolExecutor

def fixture(seed,combat,stance,attack,recipe):
    c=FormationConfig(actors=3,width=3,rounds=12,seed=seed,geography='hex',frontier=True,
        combat=combat,activation='each',operations='reserve',market_model='hybrid',pact=False,
        formation_posture='line',capture_fraction=.43)
    w=make_hex_world(c)
    borders=[(a.id,j) for a in w.sites if a.owner>=0 for j in w.adj[a.id] if w.sites[j].owner not in (-1,a.owner)]
    if not borders:return None
    src,dst=sorted(borders)[seed%len(borders)]
    a,b=w.sites[src].owner,w.sites[dst].owner;neutral=next(i for i in range(3) if i not in (a,b))
    s=FormationSystems(c,w);s.units=[]
    for t in w.sites:
        t.extraction={p:.8 for p in GOODS};t.geology={p:max(2.6,v) for p,v in t.geology.items()}
    t=w.sites[dst];t.factories=2;t.recipes={'standard':2};t.link=2
    u=s.spawn(a,recipe,src,2.8,1)
    rear=max((z.id for z in w.sites if z.owner==b and z.id!=dst),key=lambda k: (k not in w.adj[dst],k))
    v=s.spawn(b,'line',dst if stance=='local' else rear,2.4,1)
    s.spawn(neutral,'line',w.nations[neutral].capital,1.5,1);s.sync_forces()
    def script(system,i,e,r):
        acts=[Action(vv,cost,cash,k,site,p) for vv,cost,cash,site,k,p in E.candidates(w,w.nations[i],e,r) if k in ('extract','industry','link','warehouse','repair','stabilize')]
        if i==b and stance=='local' and r==1:acts.append(Action(30,1.8,.25,'entrench',v.site,unit=v.id))
        if i==a and attack and r<=7 and t.owner==b and u.size>.2:
            if u.objective!=dst:acts.append(Action(30,1.65,.3,'prepare',dst,'capture',u.id))
            else:acts.append(Action(30,2.475,.55,'attack',dst,unit=u.id))
        return acts
    s.script=script;x=run(c,True,w,s)
    return dict(seed=seed,combat=combat,stance=stance,recipe=recipe,attack=attack,capture=int(t.owner==a),
        advances=s.stats['hex_advances'],battles=x['battles'],attacker=x['scores'][a],defender=x['scores'][b],
        neutral=x['scores'][neutral],relative=x['scores'][a]-max(x['scores'][b],x['scores'][neutral]),
        damage=x['damage'],defender_output=sum(h['powers'][b] for h in x['history']),trade=x['trade'])
def pair(job):
    args=job
    a=fixture(*args[:3],True,args[3]);b=fixture(*args[:3],False,args[3])
    if a is None:return None
    for k in ('attacker','defender','neutral','relative','defender_output','trade'):a['delta_'+k]=a[k]-b[k]
    return a
def main():
    jobs=list(product(range(64000,64008),('legacy','modular','footprint'),('local','rear'),('line','mobile','siege')))
    with ProcessPoolExecutor(4) as ex:rows=[x for x in ex.map(pair,jobs,chunksize=4) if x is not None]
    write('campaign_raw.csv',rows)
    out=[]
    for c,st,rec in product(('legacy','modular','footprint'),('local','rear'),('line','mobile','siege')):
        xs=[x for x in rows if (x['combat'],x['stance'],x['recipe'])==(c,st,rec)]
        if not xs:continue
        out.append(dict(combat=c,stance=st,recipe=rec,pairs=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in ('capture','advances','battles','damage','delta_attacker','delta_defender','delta_neutral','delta_relative','delta_defender_output','delta_trade')}))
    write('campaign_summary.csv',out)
    print('matched pairs',len(rows),flush=True)
if __name__=='__main__':main()
