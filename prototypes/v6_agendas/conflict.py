"""Controlled cross-system situation: an overlapping land and merchant interest.
Uses the normal map, market, army, combat and development resolution."""
from experiments import *

class Conflict(Agendas):
    def __init__(self,c,w,choice,site,source):
        super().__init__(c,w);self.choice=choice;self.site=site;self.source=source
        self.opened=False;self.attack_preference=[];self.order_counts=Counter()
        # Force proximity, not a fabricated combat result: move existing
        # formations onto the contested frontier before first checkpoint.
        for i,where in ((0,source),(1,site)):
            us=[u for u in self.alive(i) if u.domain=='land']
            for u in us:u.site=where
        self.sync_forces()
    def evaluate_review(self,i,e,r):
        if i!=0 or self.opened:return
        self.opened=True
        a=Agenda(0,'land','region',self.w.sites[self.site].region,
            sum(t.owner==0 and E.active(t) and t.region==self.w.sites[self.site].region for t in self.w.sites)+1,r,r+self.c.window,agreed=True)
        if self.c.region_goal=='control':
            a=Agenda(0,'land','claim',self.site,.40,r,r+self.c.window,agreed=True)
        b=Agenda(0,'commercial','trade',1,.45,r,r+self.c.window,agreed=True)
        for mandate in ([a] if self.choice=='land' else [b] if self.choice=='trade' else [a,b] if self.choice=='both' else []):
            self.active_agendas[0,mandate.estate]=mandate;self.agenda_stats['accepted']+=1;self.agenda_stats['opened_'+mandate.estate]+=1
            if self.c.reward_timing=='upfront':self.service_tokens[0,mandate.estate]=mandate.deadline
    def options(self,i,e,r):
        opts=super().options(i,e,r)
        # Host defends (no offensive orders), buyer can attack only the
        # selected frontier target. Other development/force actions remain.
        out=[a for a in opts if a.kind not in WAR or (i==0 and a.target==self.site)]
        if i==0 and any(k[0]==0 for k in self.active_agendas):
            raw={self.key_action(a):a.value for a in Development.options(self,i,e,r)}
            diffs=[a.value-raw[self.key_action(a)] for a in out if a.kind in WAR and a.target==self.site and self.key_action(a) in raw]
            if diffs:self.attack_preference.append(mean(diffs))
        return out
    def resolve_orders(self,e,r):
        # Count actually selected commitment-related orders independent of
        # whether the eventual battle/territorial outcome succeeds.
        orig=self.choose;plans=[orig(i,e,r) for i in range(self.c.actors)]
        for x in plans[0][0]:
            if x.kind in WAR and x.target==self.site:self.order_counts[x.kind]+=1
        self.choose=lambda i,e,r:plans[i]
        try:return super().resolve_orders(e,r)
        finally:self.choose=orig

def conflict(job):
    seed,choice,bias,supply,host_force,*extra=job
    fallback,objective,window,*mode=extra[0] if extra else (False,'step',8)
    trade_mode=mode[0] if mode else 'one-shot'
    risk=mode[1] if len(mode)>1 else 0.
    c=AgendaConfig(actors=2,width=3,rounds=14,seed=seed,geography='hex',frontier=True,contested_map=False,war=True,pact=True,
        posture=('aggressive','defender'),operations='reserve',reserve_selective=True,reserve_duration=99,reserve_lock=True,
        market_model='hybrid',firm_fraction=.35,claim_mode='conditional',expansion_slots=2,
        combat='footprint',activation='each',formation_posture='line',capture_fraction=.28,routine_discount=.5,
        screen=True,reclaim=True,asset_guard=True,retreat=True,recruiting='regional',commerce='regional',
        expertise='none',will_model='contextual',knowledge='basic',foreign='none',politics_model='pledge',
        window=window,agenda_bias=bias,profile='equal',reward_timing='upfront',region_goal=objective,trade_mode=trade_mode,policy_risk=risk)
    w=make_hex_world(c)
    pairs=[(a,b) if w.sites[a].owner==0 else (b,a) for (a,b),(kind,cap) in w.edges.items()
        if kind=='land' and {w.sites[a].owner,w.sites[b].owner}=={0,1}]
    if not pairs:raise ValueError('no frontier')
    source,site=min(pairs)
    for t in w.sites:
        t.geology={'food':3.,'ore':2.5,'oil':.04 if t.owner==0 else supply}
        t.extraction={p:.8 for p in GOODS};t.stock=E.vec();t.factories=0;t.recipes={};t.link=1;t.warehouse=0
    # Domestic industry and opening forces need oil; all rich deposits owned
    # by the same commercial partner. Region itself is wanted by aristocrats.
    for t in [w.sites[w.nations[0].capital],w.sites[source]]:
        t.factories=2;t.recipes={'motor':2}
        if fallback:
            # Pre-existing mobilization stockpile and domestic field, not
            # generated on declaration of hostilities.
            t.warehouse=2;t.stock['oil']=4.;t.geology['oil']=.70
    w.sites[site].fort=0
    for n in w.nations:n.gold+=10
    s=Conflict(c,w,choice,site,source)
    for u in s.alive(1):
        if u.domain=='land':u.size*=host_force
    s.sync_forces();h,s=run(c,w,s);a=s.agenda_stats
    return dict(seed=seed,choice=choice,bias=bias,supply=supply,host_force=host_force,fallback=fallback,objective=objective,window=window,trade_mode=trade_mode,risk=risk,
        preference=mean(s.attack_preference) if s.attack_preference else 0.,prepare=s.order_counts['prepare'],attacks=s.order_counts['attack'],
        land_owned=int(w.sites[site].owner==0),land_active=int(w.sites[site].owner==0 and E.active(w.sites[site])),
        battles=s.stats['battles'],captures=s.stats['captures'],delivery=sum(v for (i,j),v in s.market_volume.items() if (i,j)==(1,0)),
        output=sum(z['powers'][0] for z in h),standing=h[-1]['scores'][0],will=mean(z[0] for z in s.estate_history[0]),
        completed_land=a['completed_land'],completed_trade=a['completed_commercial'],expired_land=a['expired_land'],expired_trade=a['expired_commercial'],
        aid=a['services'],betrayal=a['commercial_betrayal'],lapse=a['commercial_lapse'])

def main():
    jobs=list(product(range(8),('none','land','trade','both'),(.6,1.4),(.5,3.0),(.45,1.0)))
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(conflict,jobs,chunksize=4))
    write('conflict_raw.csv',rows);summarize(rows,['choice','bias','supply','host_force'],'conflict_summary.csv')
    summarize(rows,['choice','bias'],'conflict_overall.csv')
    print('conflict',len(rows),flush=True)

def stress():
    jobs=[(seed,choice,1.4,3.,host_force,(fallback,objective,window))
        for seed,choice,host_force,fallback,objective,window in product(
          range(6),('land','trade','both'),(.25,.75),(False,True),('step','control'),(6,10))]
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(conflict,jobs,chunksize=4))
    write('stress_raw.csv',rows);summarize(rows,['choice','host_force','fallback','objective','window'],'stress_summary.csv')
    summarize(rows,['choice','fallback','objective'],'stress_overall.csv')
    print('stress',len(rows),flush=True)
def sustained():
    jobs=[(seed,choice,1.4,3.,host_force,(fallback,'control',8,mode))
        for seed,choice,host_force,fallback,mode in product(range(6),('trade','both'),(.25,.75),(False,True),('one-shot','sustained'))]
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(conflict,jobs,chunksize=4))
    write('sustained_raw.csv',rows);summarize(rows,['choice','host_force','fallback','trade_mode'],'sustained_summary.csv')
    summarize(rows,['choice','fallback','trade_mode'],'sustained_overall.csv')
    print('sustained',len(rows),flush=True)
def foresight():
    jobs=[(seed,choice,1.4,3.,host_force,(fallback,'control',8,'sustained',risk))
        for seed,choice,host_force,fallback,risk in product(range(6),('trade','both'),(.25,.75),(False,True),(0.,1.,2.,4.))]
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(conflict,jobs,chunksize=4))
    write('foresight_raw.csv',rows);summarize(rows,['choice','host_force','fallback','risk'],'foresight_summary.csv')
    summarize(rows,['choice','fallback','risk'],'foresight_overall.csv')
    print('foresight',len(rows),flush=True)
if __name__=='__main__':
    if 'foresight' in sys.argv:foresight()
    elif 'sustained' in sys.argv:sustained()
    elif 'stress' in sys.argv:stress()
    else:main()
