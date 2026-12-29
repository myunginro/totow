from experiments import *
ADD={
 'A_native':replace(MODES['A'],duration_override=1),
 'B_native':replace(MODES['B'],duration_override=1),
 'D_native':replace(MODES['D'],duration_override=1),
 'E_native':replace(MODES['E'],duration_override=1),
 'A_staged':replace(MODES['A'],staged=True),
 'B_staged':replace(MODES['B'],staged=True),
 'E_staged':replace(MODES['E'],staged=True),
 'C_neutral':replace(MODES['C'],smoothing_value=0.),
 'C_advanced':replace(MODES['C'],specialize=True),
 'A_advanced':replace(MODES['A'],specialize=True,duration_override=1),
 'B_advanced':replace(MODES['B'],specialize=True,duration_override=1),
 'C_no_discount':replace(MODES['C'],specialize=True,efficiency=1.),
 'A_no_discount':replace(MODES['A'],specialize=True,efficiency=1.,duration_override=1),
 'C_living_upgrade':replace(MODES['C'],specialize=True,acquire='mixed',upgrade=True),
 'C_physical':replace(MODES['C'],specialize=True,stock=True,org_scale=True),
 'F_advanced':replace(MODES['F'],specialize=True),
}
def main():
    MODES.update(ADD)
    jobs=[(seed,m,v,{},'ordinary','normal') for seed,m,v in product(range(8),MAPS,ADD)]
    with ProcessPoolExecutor(max_workers=4) as pool:out=list(pool.map(execute,jobs,chunksize=3))
    rows=[x for x,_ in out];actors=[z for _,b in out for z in b]
    write('refine_raw.csv',rows);write('refine_actor_raw.csv',actors);summary(rows,['mode'],'refine_summary.csv');summary(rows,['mode','map'],'refine_map.csv');summary(actors,['mode','role'],'refine_roles.csv')
    print('refinements',len(rows),flush=True)
if __name__=='__main__':main()
