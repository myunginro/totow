"""Paired tests over simulator variants, plus cost-matched controlled combat."""
from integrated_formations import *
from formation import *
from itertools import product
from concurrent.futures import ProcessPoolExecutor
from statistics import mean
import csv,argparse

VAR={
 'legacy-shared':dict(combat='legacy',activation='shared'),
 'legacy-separate':dict(combat='legacy',activation='separate',operations_slot=1),
 'legacy-each':dict(combat='legacy',activation='each'),
 'modular-each':dict(combat='modular',activation='each'),
 'footprint-line':dict(combat='footprint',activation='each',formation_posture='line'),
 'footprint-compact':dict(combat='footprint',activation='each',formation_posture='compact'),
 'footprint-spread':dict(combat='footprint',activation='each',formation_posture='spread'),
 'footprint-depth':dict(combat='footprint',activation='each',formation_posture='depth'),
 'footprint-easier-capture':dict(combat='footprint',activation='each',formation_posture='line',capture_fraction=.28),
 'footprint-cheap-movement':dict(combat='footprint',activation='each',formation_posture='line',routine_discount=.5),
 'footprint-legacy-fuel':dict(combat='footprint',activation='each',formation_posture='line',fuel_model='legacy'),
 'footprint-fast':dict(combat='footprint',activation='each',formation_posture='line',capture_fraction=.28,routine_discount=.5),
 'footprint-expanded':dict(combat='footprint',activation='each',formation_posture='line',repertoire='expanded'),
 'footprint-no-war':dict(combat='footprint',activation='each',formation_posture='line',war=False),
}
METRICS='score output food trade dependency battles captures hex_advances remaining_footholds military_orders reshapes war_game settled neutral_left order_industry force_mass peak_damage final_damage delivery_rate wealth mature_industry mature_territory mature_commerce mature_energy mature_agrarian milestone_industry milestone_territory milestone_commerce milestone_energy milestone_agrarian'.split()
def write(name,rows):
    with open(Path(__file__).parent/name,'w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def controlled():
    rows=[]
    src={(x,y) for x in (-3,-2,-1) for y in range(4)}
    dst={(x,y) for x in (0,1,2) for y in range(4)}
    target=(0,1)
    for a,d,posture,ready,fort in product(('line','mobile','siege','armor','rifles','guns','balanced'),('line','mobile','siege','armor','rifles','balanced'),('compact','line','spread'),(.45,1.),(0,1)):
        fp=footprint(src,(-1,1),posture,target)
        dp=footprint(dst,(0,1),'line')
        aa=Army(normalize(RECIPES[a],3),fp,ready)
        dd=Army(normalize(RECIPES[d],3),dp,1.,bool(fort))
        x=engage([aa],[dd],target,random.Random(0),fort=fort,noise=False)
        rows.append(dict(attacker=a,defender=d,posture=posture,ready=ready,fort=fort,p=x['p'],advance=int(x['advance']),
                         attack=x['attack'],defense=x['defense'],fuel=profile(aa.comp)['fuel']))
    write('controlled.csv',rows)
    # Coverage: three cells resolved independently, not sequential full-army battles.
    coverage=[]
    for p in WIDTH:
        for recipe in ('line','mobile','siege','armor','balanced'):
            body=footprint(dst,(0,1),p)
            d=Army(normalize(RECIPES[recipe],3),body,entrenched=True)
            strengths=[d.power(cell,False) for cell in dst]
            coverage.append(dict(posture=p,recipe=recipe,cells=len(body),max_local=max(strengths),min_covered=min(x for x in strengths if x>0),
                                 total_local=sum(strengths),fuel=profile(d.comp)['fuel']))
    write('coverage.csv',coverage)
    return rows
def one(args):
    label,c=args
    x=run_formations(c);x['variant']=label
    return x
def main():
    a=argparse.ArgumentParser();a.add_argument('--seeds',type=int,default=6);a.add_argument('--workers',type=int,default=4);args=a.parse_args()
    cs=controlled()
    jobs=[]
    for label,actors,frontier,seed in product(VAR,(2,4,6),(False,True),range(args.seeds)):
        c=FormationConfig(actors=actors,width=3 if actors<6 else 4,rounds=20 if actors<6 else 24,seed=63000+seed,geography='hex',frontier=frontier,
                          topology='continental',operations='reserve',reserve_selective=True,reserve_duration=99,reserve_lock=True,
                          market_model='hybrid',firm_fraction=.35,concessions=True,claim_mode='conditional',expansion_slots=2,**VAR[label])
        jobs.append((label,c))
    print('controlled',len(cs),'integrated jobs',len(jobs),flush=True)
    with ProcessPoolExecutor(args.workers) as pool:rows=list(pool.map(one,jobs,chunksize=3))
    write('integrated_raw.csv',rows)
    out=[]
    for label,actors,f in product(VAR,(2,4,6),(False,True)):
        xs=[x for x in rows if x['variant']==label and x['actors']==actors and x['frontier']==f]
        out.append(dict(variant=label,actors=actors,frontier=f,games=len(xs),**{m:round(mean(x[m] for x in xs),4) for m in METRICS}))
    write('integrated_summary.csv',out)
    overall=[]
    for label in VAR:
        xs=[x for x in rows if x['variant']==label]
        overall.append(dict(variant=label,games=len(xs),**{m:round(mean(x[m] for x in xs),4) for m in METRICS}))
    write('integrated_overall.csv',overall)
    for x in overall:print(x['variant'],x['battles'],x['captures'],x['score'],x['military_orders'],flush=True)
if __name__=='__main__':main()
