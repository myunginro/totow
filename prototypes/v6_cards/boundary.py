"""Test replacing baseline specialist actions vs adding another menu of discounts."""
from finalists import *
from stress import shock
MODES.update({
 'specialist_C':replace(ADD['C_living_upgrade'],boundary='specialist',smoothing_value=0.,efficiency=1.),
 'specialist_A':replace(ADD['A_advanced'],boundary='specialist',efficiency=1.),
 'specialist_B':replace(ADD['B_advanced'],boundary='specialist',efficiency=1.),
 'broad_C':replace(ADD['C_living_upgrade'],boundary='broad',smoothing_value=0.,efficiency=1.),
 'broad_A':replace(ADD['A_advanced'],boundary='broad',efficiency=1.),
})
def main():
    modes=('control','C_living_upgrade','C_neutral_fullcost','A_advanced','specialist_C','specialist_A','specialist_B','broad_C','broad_A')
    with ProcessPoolExecutor(max_workers=4) as pool:
        rows=list(pool.map(neutral,product(range(6),('duel','frontier','developed','maritime'),modes),chunksize=3))
        write('boundary_raw.csv',rows);summary(rows,['mode'],'boundary_summary.csv');summary(rows,['mode','map'],'boundary_map.csv');print('boundaries',len(rows),flush=True)
        rows=list(pool.map(shock,product(range(6),('control','C_living_upgrade','specialist_C','specialist_A','broad_C','broad_A'),(False,True)),chunksize=3))
        write('boundary_shock_raw.csv',rows);summary(rows,['mode','shock'],'boundary_shock_summary.csv');print('boundary shocks',len(rows),flush=True)
if __name__=='__main__':main()
