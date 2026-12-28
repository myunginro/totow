"""Mirrored posture policies. Same synthetic map seeds per variant, not human play."""
from sweep import *
def test(job):
    variant,match,rev,frontier,seed=job
    c=FormationConfig(actors=2,width=3,rounds=22,seed=seed,geography='hex',frontier=frontier,
        posture=match[::-1] if rev else match,operations='reserve',reserve_selective=True,reserve_duration=99,reserve_lock=True,
        market_model='hybrid',firm_fraction=.35,claim_mode='conditional',expansion_slots=2,**VAR[variant])
    x=run_formations(c);i=c.posture.index(match[0])
    return dict(variant=variant,match='-'.join(match),frontier=frontier,seed=seed,reverse=rev,
                win=int(x['scores'][i]>x['scores'][1-i]),margin=x['scores'][i]-x['scores'][1-i],battles=x['battles'],captures=x['captures'])
def main():
    variants=('legacy-each','footprint-line','footprint-fast')
    jobs=list(product(variants,(('defender','aggressive'),('greed','defender'),('aggressive','greed')),(False,True),(False,True),range(65000,65006)))
    with ProcessPoolExecutor(4) as ex:rows=list(ex.map(test,jobs,chunksize=4))
    write('matchups_raw.csv',rows)
    out=[]
    for v,m,f in product(variants,('defender-aggressive','greed-defender','aggressive-greed'),(False,True)):
        xs=[x for x in rows if (x['variant'],x['match'],x['frontier'])==(v,m,f)]
        out.append(dict(variant=v,match=m,frontier=f,games=len(xs),**{k:round(mean(x[k] for x in xs),4) for k in ('win','margin','battles','captures')}))
    write('matchups_summary.csv',out);print(len(rows),'mirrored games')
if __name__=='__main__':main()
