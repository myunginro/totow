"""Hold the final combined lean pacing candidate against matched prior cases."""
from experiments import *
ADD={
 'candidate_fixed':VARIANTS['lean_fixed']|dict(expansion_cost=1.30,developed_trigger=True,earliest_crisis=15,crisis_checks=4,crisis_window=7),
 'candidate_crisis':VARIANTS['lean_fixed']|dict(expansion_cost=1.30,developed_trigger=True,earliest_crisis=15,crisis_checks=4,crisis_window=7,end_mode='crisis')
}
def main():
    VARIANTS.update(ADD)
    jobs=[(seed,m,v,roles_for(seed,MAPS[m][0]),{}) for seed,m,v in product(range(12),MAPS,ADD)]
    with ProcessPoolExecutor(max_workers=4) as pool:out=list(pool.map(execute,jobs,chunksize=3))
    rows=[a for a,_ in out];actors=[z for _,b in out for z in b]
    write('candidate_raw.csv',rows);write('candidate_actor_raw.csv',actors)
    summarize(rows,['variant'],'candidate_summary.csv');summarize(rows,['variant','map'],'candidate_map.csv')
    summarize(actors,['variant','role'],'candidate_roles.csv')
    print('candidate',len(rows),flush=True)
if __name__=='__main__':main()
