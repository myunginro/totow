from focused import *
if __name__=='__main__':
    jobs=[('regional',expert,will,a,f,seed,1.,('aggressive','defender') if a==2 else ('aggressive','defender','greed','mixed'))
       for expert,will,(a,f),seed in product(('none','aligned','specialized'),('none','contextual'),((2,True),(4,False)),range(8160,8166))]
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(campaign,jobs,chunksize=2))
    write('specialized_raw.csv',rows);summary(rows,['expertise','will','actors','frontier'],'specialized_summary.csv')
    print(len(rows),'specialized campaign runs')
