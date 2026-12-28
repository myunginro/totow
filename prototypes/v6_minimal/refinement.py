"""Ablate the three optional modules separately and retest later crisis."""
from experiments import *
LEAN=VARIANTS['lean_fixed'].copy()
ADD={
 'minimal_crisis':LEAN|dict(end_mode='crisis',earliest_crisis=15,crisis_checks=4,crisis_window=7,developed_trigger=True),
 'technology_only':LEAN|dict(knowledge='diffusion'),
 'institutions_only':LEAN|dict(expertise='specialized',investment='adaptive',services='targeted'),
 'concessions_only':LEAN|dict(foreign='offtake'),
 'negotiated_access':LEAN|dict(access='rights'),
 'legacy_fixed':dict(end_mode='fixed',standing_mode='inherited')
}
def main():
    VARIANTS.update(ADD)
    jobs=[(seed,m,v,roles_for(seed,MAPS[m][0]),{}) for seed,m,v in product(range(12),MAPS,ADD)]
    # Process workers inherit the initialized variant registry on Linux.
    with ProcessPoolExecutor(max_workers=4) as pool:out=list(pool.map(execute,jobs,chunksize=3))
    rows=[a for a,_ in out];actors=[z for _,b in out for z in b]
    write('refined_raw.csv',rows);write('refined_actor_raw.csv',actors)
    summarize(rows,['variant'],'refined_summary.csv');summarize(rows,['variant','map'],'refined_map.csv')
    summarize(actors,['variant','role'],'refined_roles.csv')
    print('refined',len(rows),flush=True)
if __name__=='__main__':main()
