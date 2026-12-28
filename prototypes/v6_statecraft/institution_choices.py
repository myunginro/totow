from focused import *
class Choice(Statecraft):
    def __init__(self,c,w,choice,aligned):
        super().__init__(c,w);self.choice=choice
        own=E.owner_sites(w,0)
        # Same geography and assets, different landed priorities.
        self.site_estate[0]={t.region for t in (own if aligned else [t for t in w.sites if t.owner not in (-1,0)])}
        self.initial_alignment=aligned
        self.eff_trace=[]
    def options(self,i,e,r):
        if i==0 and r==1:
            if self.choice=='industry':return [Action(99,2.6,.9,'industry',self.w.nations[i].capital,'standard')]
            return [Action(99,2.6,.9,'academy',self.w.nations[i].capital,'military')]
        return super().options(i,e,r)
    def apply_politics(self,e,r):
        super().apply_politics(e,r);self.eff_trace.append(self.efficiency(0,'military',e,r))
def case(job):
    choice,alignment,horizon,posture,seed=job
    c=StateConfig(actors=2,width=3,rounds=horizon,seed=seed,geography='hex',frontier=True,
        posture=(posture,'aggressive'),operations='reserve',reserve_selective=True,reserve_duration=99,reserve_lock=True,
        market_model='hybrid',claim_mode='conditional',expansion_slots=2,combat='footprint',
        activation='each',formation_posture='line',capture_fraction=.28,routine_discount=.5,screen=True,reclaim=True,
        asset_guard=True,retreat=True,recruiting='regional',commerce='regional',expertise='specialized',investment='none')
    w=make_hex_world(c);s=Choice(c,w,choice,alignment);x=run(c,w=w,s=s,trace=True)
    return dict(choice=choice,alignment=alignment,horizon=horizon,posture=posture,seed=seed,own_score=x['scores'][0],
        margin=x['scores'][0]-x['scores'][1],output=sum(h['powers'][0] for h in x['history']),expertise=mean(s.eff_trace),
        arrivals=s.stats['queue_arrived'],days_saved=s.stats['training_days_saved'],battles=x['battles'],captures=x['captures'])
if __name__=='__main__':
    jobs=list(product(('industry','academy'),(False,True),(12,30),('defender','aggressive'),range(8600,8608)))
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(case,jobs,chunksize=2))
    write('choice_raw.csv',rows);summary(rows,['choice','alignment','horizon','posture'],'choice_summary.csv')
    print(len(rows),'matched institution choices')
