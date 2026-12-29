from dud import *
def main():
    modes=['A2_hard_stock_base','A2_elastic_stock_base','G_hard_stock_base','G_elastic_stock_base']
    for k in modes:MODES[k+'_foundation']=replace(MODES[k],foundation=True)
    with ProcessPoolExecutor(max_workers=4) as pool:
        rows=list(pool.map(execute_dud,product(range(4),('frontier','developed'),modes+[k+'_foundation' for k in modes],(True,)),chunksize=3));write('foundation_raw.csv',rows);summary(rows,['mode'],'foundation_summary.csv');print('foundation',len(rows),flush=True)
if __name__=='__main__':main()
