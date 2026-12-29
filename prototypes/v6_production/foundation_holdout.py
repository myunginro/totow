from foundation import *
def main():
    modes=['A2_hard_stock_base','A2_elastic_stock_base','G_hard_stock_base','G_elastic_stock_base']
    for k in modes:MODES[k+'_foundation']=replace(MODES[k],foundation=True)
    with ProcessPoolExecutor(max_workers=4) as pool:
        rows=list(pool.map(execute_dud,product(range(10,13),('developed','maritime'),modes+[k+'_foundation' for k in modes],(False,True)),chunksize=3));write('foundation_holdout_raw.csv',rows);summary(rows,['mode','poor'],'foundation_holdout_summary.csv');print('foundation holdout',len(rows),flush=True)
if __name__=='__main__':main()
