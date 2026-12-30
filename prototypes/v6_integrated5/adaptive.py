"""Bounded public-state strategic policy comparison, research only.
Forecasts are conservative one-step physical approximations, not true future
rollouts, perfect play, or a new player-facing resource/score."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_integrated4'))
from reserves import *

class AdaptiveLab(ReserveLab):
    def __init__(self,*a,policy='adaptive',**kw):
        self.adaptive_policy=policy;self.forecasts=[];self.active_plan=None;self.plans_paid=[];self.public_scores=[]
        super().__init__(*a,intent='baseline',**kw)
    def affordable(self,a,i,e):
        # Coarse current quote, actual planner enforces typed wallet, all
        # commitments, slots and procurement. No forced order.
        return a.cost<=e['by'][i]['capacity']+1.5+EPS and a.cash+a.bid<=self.w.nations[i].gold+EPS
    def estimate_plans(self,e,r):
        g=self.target;i,j,p,op=(g[k] for k in ('i','j','p','op'))
        d=e['by'][i];scores=[x['score'] for x in e['by']]
        cap=max(1.,d['capacity']);short=d['short'][p];imports=d['imports'][p]
        # Public score trend across prior actual checkpoints, not hidden
        # opponent options or true future RNG. Small damping for long horizon.
        slope=[0.]*self.c.actors
        if len(self.public_scores)>=3:
            slope=[max(-.7,min(.7,(a-b)/2)) for a,b in zip(scores,self.public_scores[-3])]
        full=self.c.rounds;early=full if self.model=='C' else min(full,max(22,r+7))
        horizons=[full,full,early];weights=[.5,.25,.25]
        base=[list(s+sl*min(5,h-r)*.5 for s,sl in zip(scores,slope)) for h in horizons]
        plans=[]
        def add(name,delta,cost=0.,cash=0.,delay=0,detail=None,fac=(1.,.5,1.)):
            # Work diverted from actual recent growth; cash paid lessens
            # potential procurement, bounded and not a new scoring rule.
            opportunity=min(.8,max(.10,slope[i]))*min(2.,cost/cap)+.05*cash
            f=[]
            for k,h in enumerate(horizons):
                vals=base[k].copy()
                for actor,x in delta.items():vals[actor]+=x*fac[k]*min(1.,max(0.,h-r-delay)/2)
                vals[i]-=opportunity;f.append(vals)
            ms=[x[i]-max(y for a,y in enumerate(x) if a!=i) for x in f]
            ex=sum(w*m for w,m in zip(weights,ms))
            plan=dict(name=name,margin=ms,expected=ex,worst=min(ms),forecasts=f,detail=detail or {},cost=cost,cash=cash,delay=delay)
            plans.append(plan)
        add('baseline',{},detail={'reason':'ordinary policy, no special commitment'})
        # Legal raw quote from actual ordinary planner. Only existing baseline
        # extraction actions; no unknown specialist research treated as legal.
        raw=super(ObjectiveLab,self).raw(i,e,r)
        extracts=[a for a in raw if a.kind=='extract' and a.item==p and a.target>=0 and self.affordable(a,i,e)]
        if extracts:
            a=max(extracts,key=lambda a:(self.w.sites[a.target].geology[p]*min(.3,1-self.w.sites[a.target].extraction[p])*E.condition(self.w.sites[a.target]),-a.target))
            site=self.w.sites[a.target];old=site.extraction[p]
            # Public own site: the current solver projects physical effects
            # after hypothetical completion. No material is added to live game.
            before,_,_=self.dry(r)
            try:
                site.extraction[p]=min(1.,old+.3)
                after,_,_=self.dry(r)
            finally:site.extraction[p]=old
            delta={k:1.55*(y['power']-x['power'])+.4*(sum(y['exports'].values())-sum(x['exports'].values()))
                   for k,(x,y) in enumerate(zip(before['by'],after['by']))}
            add('develop',delta,a.cost,a.cash,1,{'site':a.target,'good':p,'kind':'extract','physical_power':after['by'][i]['power']-before['by'][i]['power']},(1.,.85,1.))
        # Actual public ordinary market quote whose consent is subject to
        # later independent policy; if refusal, fallback normal. Choose
        # by current marginal actual gain and not merely named seller.
        rt=E.Routing(self.w,e['groups'],e['keys']);options=[]
        if short+imports>=.25:
            for seller in range(self.c.actors):
                if seller==i or self.enemy_trade(seller,i,r):continue
                # Existing public offered surplus and delivery evidence.
                src=[(k,h) for k,h in e['groups'].items() if k[0]==seller]
                dst=[(k,h) for k,h in e['groups'].items() if k[0]==i]
                avail=sum(h.supply[p]+h.exported[p] for k,h in src)
                reserved=sum(x.qty for x in self.contracts if x.seller==seller and x.good==p and x.end>=r and not x.cancelled)
                qty=min(.6,short+imports,max(0.,avail-reserved))
                if qty<.25 or self.w.nations[i].gold<1.8*qty or not any(self.route_quotes(rt,k,l,r) for k,h in src for l,z in dst):continue
                if any(x.seller==seller and x.buyer==i and x.good==p and x.end>=r and not x.cancelled for x in self.contracts):continue
                term=FirmTerm(seller,i,p,round(qty,5),1.2)
                if 1.2*qty-.05*max(0.,scores[i]-scores[seller])<=.10:continue
                options.append(term)
        if options:
            before,cash,_=self.dry(r)
            best=None
            for t in options:
                after,cash2,row=self.dry(r,t)
                if not row or row['actual']<.5*t.qty:continue
                delta={k:1.55*(y['power']-x['power'])+.4*(sum(y['exports'].values())-sum(x['exports'].values())) for k,(x,y) in enumerate(zip(before['by'],after['by']))}
                # actual near-term utility plus actual cost delta, not
                # guarantee of subsequent deliveries.
                val=delta[i]+.1*(cash2[i]-cash[i])
                if best is None or val>best[0]:best=(val,t,delta,cash2[i]-cash[i],row)
            if best:
                _,t,delta,cash_delta,row=best
                add('bargain',delta,0,max(0,-cash_delta),1,{'term':vars(t),'actual':row['actual'],'cash_delta':cash_delta},(1.,0.,.8))
        # Reserve and defense use explicit public low/high risk assumptions.
        # No immediate score for stored goods; scenario 2 represents route
        # interruption in which reserve release might preserve actual output.
        reserve=next((a for a in raw if a.kind=='reserve-plan' and self.affordable(a,i,e)),None)
        if reserve and imports>.25:
            # Bounded actual exposed imported input, not inventory created.
            room=sum(self.room_for_stock(self.w,h,p) for k,h in e['groups'].items() if k[0]==i)
            potential=min(.6,imports,room)
            if potential>.25:add('reserve',{i:1.0*potential},reserve.cost,reserve.cash,2,{'good':p,'potential':potential},(.15,1.,.15))
        t=self.w.sites[j];attacks=[a for a in raw if a.kind in ('prepare','attack') and a.target==j and (a.kind=='attack' or a.item=='capture') and self.affordable(a,i,e)]
        if t.owner==op and attacks and not self.aim_abort:
            a=max(attacks,key=lambda a:(a.kind=='attack',a.value))
            u=self.next_unit_by_id(a.unit);ready=u.size*self.readiness(u,e,r) if u else 0.
            resist=self.estimate_defense(t,e,r,i);chance=ready/max(.1,ready+resist)
            potential=t.geology[p]*t.extraction[p]*E.condition(t)
            # Observable local asset value; chance of becoming active
            # discounts preparation, multiple advances and integration.
            material=min(short,potential)
            land=.35+1.55*t.factories*E.condition(t)*.6+.4*potential
            cost=a.cost+2*3.3*self.c.campaign_cost
            if a.kind=='attack':cost-=3.3*self.c.campaign_cost
            add('capture',{i:(land+.8*material)*chance,op:-land*chance},cost,a.cash+.7,3+self.c.integration,
                {'site':j,'good':p,'strength':ready,'resistance':resist,'chance':chance},(1.,.25,.6))
            add('pressure',{op:-.4*potential*chance},cost*.65,a.cash+.3,2,{'site':j,'good':p,'chance':chance},(1.,.3,.8))
        # Defend an actually threatened owned operating asset. Do not
        # award free defense power or assume the rival must attack.
        threat=self.perceived_threat(i,r)
        defends=[a for a in raw if a.kind in ('fort','entrench','reserve','deploy') and a.target>=0 and self.w.sites[a.target].owner==i and threat[a.target]>0 and self.affordable(a,i,e)]
        if defends:
            a=max(defends,key=lambda a:threat[a.target]*(self.w.sites[a.target].factories+.25))
            t=self.w.sites[a.target];v=min(1.,.25*threat[t.id])*(.35+1.55*t.factories*E.condition(t))
            add('defend',{i:v},a.cost,a.cash,1,{'site':a.target,'kind':a.kind},(.5,1.,.6))
        return plans,horizons
    def evaluate_standing(self,e,r):
        super().evaluate_standing(e,r)
        self.public_scores.append([d['score'] for d in e['by']])
        if self.target is None or r<self.checkpoint or r%2!=self.checkpoint%2:return e
        if self.adaptive_policy=='baseline':return e
        if self.adaptive_policy in ('capture','pressure','bargain'):
            self.intent=self.adaptive_policy;return e
        plans,horizons=self.estimate_plans(e,r)
        if self.adaptive_policy=='develop':
            picked=next((x for x in plans if x['name']=='develop'),plans[0])
        elif self.adaptive_policy=='peace':picked=plans[0].copy();picked['name']='peace'
        else:
            risk=.25 if self.adaptive_policy=='adaptive' else 0.
            picked=max(plans,key=lambda x:((1-risk)*x['expected']+risk*x['worst'],x['expected'],x['worst'],x['name']))
        self.active_plan=picked;self.forecasts.append(dict(r=r,picked=picked['name'],plans=plans,horizons=horizons))
        self.intent=picked['name'] if picked['name'] in ('capture','pressure') else 'baseline' if picked['name']=='baseline' else 'peace'
        return e
    def raw(self,i,e,r):
        out=super().raw(i,e,r)
        if self.target is None or self.active_plan is None or i!=self.target['i']:return out
        plan=self.active_plan;name=plan['name'];detail=plan['detail']
        changed=[]
        for a in out:
            chosen=(name=='develop' and a.kind=='extract' and a.target==detail.get('site') and a.item==detail.get('good')) or (name=='reserve' and a.kind=='reserve-plan') or (name=='defend' and a.kind==detail.get('kind') and a.target==detail.get('site'))
            changed.append(replace(a,value=a.value+3.5) if chosen else a)
        return changed
    def _plan(self,i,e,r,raw):
        z=super()._plan(i,e,r,raw)
        if self.target and i==self.target['i'] and r>=self.checkpoint:
            self.plans_paid.append((r,self.active_plan['name'] if self.active_plan else self.intent,[(a.kind,a.target,a.item,a.cost,a.cash) for a in z[0]],[(j.action.kind,j.action.target,j.action.item,j.total) for j in z[1]+z[2] if j.started==r]))
        return z
    def firm_intents(self,r,e):
        terms,consents=super().firm_intents(r,e)
        if self.target and self.active_plan and self.active_plan['name']=='bargain':
            t=FirmTerm(**self.active_plan['detail']['term']);a,b=t.seller,t.buyer
            if not self.enemy_trade(a,b,r) and not any(x.buyer==b and x.good==t.good and x.end>=r and not x.cancelled for x in self.contracts):
                terms={q for q in terms if q.buyer!=b};terms.add(t);consents[b].add(t)
                if 1.2*t.qty-.05*max(0,e['by'][b]['score']-e['by'][a]['score'])>.10:consents[a].add(t)
        return terms,consents

def game(j):
    seed,mp,m,policy=j;n=F.SCENARIOS[mp][0]
    s=build(seed,mp,['A']*n,seed%4,'none',rounds=26,cls=AdaptiveLab,model=m,assurance='certified' if m=='A' else 'trial',
        roster=True,politics=True,firm=True,unified=True,compact=True,maintenance='aggregate' if m=='A' else 'typed',
        foreign=m=='C',strict=True,return_terms=m=='C',operation='denial',standing='secure' if m=='B' else 'finished',
        contract_policy='insurance',reserve_contracts=True,policy=policy)
    s.c=replace(s.c,end_mode='crisis')
    R.FinalCrisis=Collective if m=='B' else Scheduled if m=='C' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h)
    return dict(job=j,history=h,stats=dict(s.stats),scores=z['scores'],winner=winner(z['scores']),length=len(h),crisis=cr.start,
      target=s.target,target_rows=s.target_rows,forecast=s.forecasts,paid=s.plans_paid,roles=s.c.roles,types=s.types,
      reserve=s.reserve_rows,denial=s.oprows,compacts=s.compact_trace,roster_error=s.roster_audit(),cap_error=z['cap_error'],stock_error=z['stock_error'])
if __name__=='__main__':
    js=[(seed,mp,m,p) for seed,mp in ((731,'developed'),(732,'island_asym'),(733,'maritime'),(734,'eight'),(735,'fuel'),(736,'frontier'))
        for m in ('A','B','C') for p in ('baseline','develop','bargain','capture','pressure','adaptive','expected')]
    with (Path(__file__).parent/'adaptive.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
        for n,x in enumerate(pool.map(game,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(n,len(js),x['job'],bool(x['target']),flush=True)
