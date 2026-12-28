from focused import *
if __name__=='__main__':
    jobs=[('regional','aligned','contextual',4,f,seed,strength,('aggressive','aggressive','defender','greed'),effect)
       for effect,f,seed,strength in product(('policy','muster','recovery'),(False,True),range(8200,8208),(1.,1.5))]
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(campaign,jobs,chunksize=2))
    write('will_effect_raw.csv',rows);summary(rows,['will_effect','frontier','strength'],'will_effect_summary.csv')
    print(len(rows),'will effect campaigns')
