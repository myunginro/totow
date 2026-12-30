"""Four finalist architectures with physical-demand policy and replay analysis."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_acquisition'))
from study import *
from itertools import product,combinations
ROOT=Path(__file__).parent
MODES={
 'none':MOD['none'],'ordinary':MOD['ordinary'],'G':MOD['G'],'V':MOD['V'],
 'open':MOD['open'],'hold':MOD['hold'],
 'brief_hold':replace(MOD['hold'],relief=False),
 'fresh':MOD['fresh'],'V_locked':replace(MOD['V'],draft_every=100),
 'fresh3':replace(MOD['V'],opportunity='fresh3'),
}
FOUR=('G','V','hold','open')
CORE=FOUR+('none','ordinary')
REMOVED={'bureau','institute'}
GOODS_FOR={'drilling':'oil','oreworks':'ore','irrigation':'food'}
KITS_FOR={'tools':'works','assembly':'arms','dock':'naval'}
SCENARIOS={
 'developed':(4,4,'corridor',True),
 'frontier':(4,3,'continental',False),
 'maritime':(6,3,'island',True),
 'corridor':(4,4,'corridor',True),
 'import':(4,3,'island',True),
 'eight':(8,3,'continental',True),
 'fuel':(4,4,'corridor',True),
 'island_fuel':(4,3,'island',True),
}
def opening(c,w,name):
    # Concentrate *existing* homeland resources rather than create deposits.
    if name in ('corridor','fuel'):
        for i in range(c.actors):
            home=[t for t in w.sites if t.home==i];regions=sorted({t.region for t in home})
            for z,p in enumerate(GOODS):
                source=regions[(i+z)%len(regions)]
                tot=sum(t.geology[p] for t in home)
                weight={t.id:(4. if t.region==source else .40) for t in home}
                scale=tot/sum(t.geology[p]*weight[t.id] for t in home)
                for t in home:t.geology[p]*=weight[t.id]*scale
        for (a,b),(kind,base) in w.edges.items():
            if w.sites[a].region!=w.sites[b].region:w.edge_factor[a,b]=.28
    if name in ('import','island_fuel'):
        # Actual opening counterfactual: much petroleum lies abroad; weather
        # and sanctions won't create new resources or free trade.
        oil=sum(t.geology['oil'] for t in w.sites if t.home==0)
        other=[t for t in w.sites if t.home!=0]
        for t in w.sites:
            if t.home==0:t.geology['oil']=0.;t.extraction['oil']=0.;t.stock['oil']=0.
        for t in other:t.geology['oil']+=oil/len(other)
        for (a,b),(kind,base) in w.edges.items():
            if w.sites[a].home!=w.sites[b].home and kind!='sea':w.edge_factor[a,b]=.18

    if name in ('fuel','island_fuel'):
        # Demand-binding counterfactual, not prevalence. Preserve small domestic
        # fuel path where geology exists; lower world oil/ore and prewar capital
        # capacity raises stakes. Imported and heavy/agro recipes remain viable.
        for t in w.sites:
            t.geology['oil']*=.42;t.geology['ore']*=.65
            t.stock['oil']*=.25;t.stock['ore']*=.5
        for n in w.nations:
            t=w.sites[n.capital];t.factories=max(2,t.factories);t.pending=0;t.recipes={'standard':t.factories}
        for a,b in w.edges:
            if w.sites[a].region!=w.sites[b].region:w.edge_factor[a,b]=min(.35,w.edge_factor.get((a,b),1.))

class Finalist(Study):
    def __init__(self,c,w,ru,name,forecast='physical',shock='none',salt=0,profile='balanced',focus=0,focal_salt=False):
        opening(c,w,name)
        super().__init__(c,w,ru,'none',deck_salt=0 if focal_salt else salt)
        if focal_salt and salt:
            rng=random.Random(47017+c.seed*2711+focus*89+salt*104729)
            self.offer_rng[focus]=rng
            self.portfolio[focus]=set(rng.sample(range(len(OFFERS)),self.rule(focus).offer_deck))
        self.name=name;self.forecast=forecast;self.shock_event=shock;self.profile=profile;self.focus=focus
        self.cache={};self.details={};self.metrics=[];self.orders=defaultdict(Counter);self.choices_log=[];self.choice_rows=[]
        self.prev_mfg=Counter();self.now_mfg=Counter();self.kit_saving=Counter();self.old_cut=set()
    def catalog(self,i):
        pool=super().catalog(i)-{IDS[k] for k in REMOVED}
        if self.forecast=='recipes':return pool&set(range(len(BASE)))
        if self.forecast=='facilities':return pool&({0,1,2}|set(range(len(BASE),len(CAT))))
        return pool
    def refresh(self,i,raw,e,r):
        ru=self.rule(i)
        if ru.opportunity!='fresh3':return super().refresh(i,raw,e,r)
        pool=self.catalog(i)-self.known[i];self.offer_hand[i]=[];self.temp[i]=set()
        prev=self.carry[i];self.carried[i]=None
        if ru.retain and prev in pool:self.temp[i].add(prev);self.carried[i]=prev
        q=sorted(pool-self.temp[i]);rng=self.offer_rng[i]
        while q and len(self.temp[i])<ru.offer_hand:
            k=rng.choices(q,weights=[1+max(0,self.offer_value(i,z,raw,e)) for z in q],k=1)[0]
            q.remove(k);self.temp[i].add(k)
        self.access_history.append((r,i,sorted(self.temp[i]),sorted(self.known[i])))
        self.selection[i]=[]
    def tick(self,r):
        super().tick(r)
        self.cache.clear();self.details.clear();self.prev_mfg=self.now_mfg;self.now_mfg=Counter()
        if self.shock_event=='cut':
            if r==9:
                self.old_cut=set(self.w.cut)
                self.w.cut.update(k for k,(kind,_) in self.w.edges.items()
                    if (self.w.sites[k[0]].owner==0)!=(self.w.sites[k[1]].owner==0)
                    and (kind=='sea' if self.name in ('import','maritime','island_fuel') else self.w.sites[k[0]].region!=self.w.sites[k[1]].region))
            if r==15:self.w.cut=set(self.old_cut)
        elif self.shock_event=='damage' and r==9:
            for t in E.owner_sites(self.w,0):
                if t.factories:t.damage=max(.7,t.damage)
    def group_links(self,t,e,r):
        a=e['keys'].get(t.id);v=[]
        if a is None:return v
        for j in self.w.adj[t.id]:
            b=e['keys'].get(j)
            if b is None or a==b or b[0]!=a[0] and self.enemy_trade(a[0],b[0],r):continue
            k=E.pair(a,b);cap=e['edge_limit'].get(k,0.);used=e['edge_used'].get(k,0.)
            if cap>EPS:v.append((j,b,k,cap,used))
        return v
    def forecast_service(self,i,a,e,r):
        item=facility_item(a.item);t=self.w.sites[a.target];g=e['groups'].get(e['keys'].get(t.id))
        if g is None:return (0.,0.,'no active region')
        ru=self.rule(i);d=e['by'][i];dur=BY[item].duration
        patient=self.forecast in ('patient','cheap','strong')
        span=max(0,min(12 if patient else 8,self.c.rounds-r-dur));discount=sum((.93 if patient else .86)**z for z in range(span))
        base=anchor(a.item);cond=E.condition(t)*t.will;raw=0.;worth=0.;why=''
        if item in GOODS_FOR:
            p=GOODS_FOR[item];ex=min(1.,t.extraction[p]+(.30 if base else 0))
            raw=min(.35*ru.strength,.30*ex*ru.strength)*t.geology[p]*cond
            # Local uncovered need, then imports that the current region buys.
            short=max(0,g.demand[p]-g.got[p]);local=min(raw,short)
            domestic=max(0,g.got[p]-g.production[p]-g.imported[p]-g.stock_draw[p])
            sub=min(raw-local,g.imported[p]+g.stock_draw[p]+(domestic if patient else 0.))
            left=raw-local-sub;external=0.
            for j,b,k,cap,used in self.group_links(t,e,r):
                q=e['groups'][b];need=max(0,q.demand[p]-q.got[p])
                vol=min(left,max(0,cap-used),need);external+=vol;left-=vol
                if left<=EPS:break
            useful=local+sub+external
            # Utility per physically useful raw unit, not gross production.
            worth=(.74 if p=='food' else .62)*local+.28*sub+.42*external
            why=f'{p}: local={local:.2f}, replace imports/reserves={sub:.2f}, reachable demand={external:.2f}'
        elif item in ('terminal','port'):
            # Only existing cross-group, uncut, used edges with remaining need.
            seen=set()
            for j,b,k,cap,used in self.group_links(t,e,r):
                if k in seen:continue
                seen.add(k)
                phys=E.pair(t.id,j);kind,basecap=self.w.edges[phys]
                if (kind=='sea')!=(item=='port'):continue
                edge=E.edge_cap(self.w,*phys,kind,basecap)
                inc=.20*ru.strength*edge
                demand=sum(max(0,x.demand[p]-x.got[p]) for x in (g,e['groups'][b]) for p in GOODS)
                saturation=min(1.,used/max(EPS,cap))
                served=min(inc,demand)*max(0.,(saturation-.65)/.35)
                raw+=served
            worth=.53*raw;why='additional freight on near-saturated edges with uncovered need'
        elif item in KITS_FOR:
            p=KITS_FOR[item]
            old=self.prev_mfg[t.id,p];plant=max(0,t.factories-t.pending)
            localpower=g.power*plant/max(1,sum(max(0,s.factories-s.pending) for s in g.sites))
            if base:localpower+=min(.6,max(0,g.power)/max(1,plant))
            # Current realized plant and past actual manufacturing; secondary
            # estimate from real maintenance requirement, not all idle capacity.
            need=sum(u.size for u in self.alive(i) if (u.domain=='sea')==(p=='naval'))*.12 if p!='works' else sum(self.project_need[i,s.id].get('works',0) for s in g.sites)
            qty=min(1.6*localpower,max(old,min(need,.65)))
            oldprice=self.make_cost(i,t,p,e) if t.id in e['keys'] else 1.
            saving=max(0.,oldprice-max(1.,oldprice-.35*ru.strength))
            raw=qty*saving;worth=.16*raw;why=f'{qty:.2f} likely kits x {saving:.2f} capacity saving'
        elif item=='depot':
            room=sum(max(0,self.w.rules.reserves*(t.warehouse+(1 if base else 0))*E.condition(t)-t.stock[p]) for p in GOODS)
            surplus=sum(g.waste.values());need=sum(max(0,g.demand[p]-g.got[p])+g.stock_draw[p] for p in GOODS)
            raw=min(max(0,surplus-room),2*ru.strength,need)
            worth=.22*raw;why='overflow with concurrent regional draw/shortage'
        # Exposure to current damage, time-to-service and recurring cash upkeep.
        value=max(0.,discount*(worth-.23*ru.maintenance_cash))*min(1.,E.condition(t)+.15)
        return value,raw,why
    def options_facilities(self,i,e,r):
        key=(r,i)
        if key in self.cache:return self.cache[key]
        out=[(a,k,rd) for a,k,rd in super().options_facilities(i,e,r) if facility_item(a.item) not in REMOVED and self.forecast!='recipes']
        if self.forecast!='legacy':
            raw=self.raw(i,e,r);base={(a.kind,a.target,a.item):a for a in raw}
            new=[]
            for a,k,rd in out:
                val,qty,why=self.forecast_service(i,a,e,r)
                self.details[i,a.target,a.item]=(val,qty,why)
                b=anchor(a.item)
                orig=base.get((b[0],a.target,b[1])) if b else None
                # Same base investment utility, minus an explicit delay cost;
                # no reward for a specialist label or paying more.
                baseline=max(0.,orig.value*(1-.10*(BY[facility_item(a.item)].duration-1))) if orig else 0.
                new.append((replace(a,value=baseline+val),k,rd))
            out=new
        self.cache[key]=out
        return out
    def candidates_for_rd(self,i,raw,e,r):
        out=super().candidates_for_rd(i,raw,e,r)
        if self.forecast=='legacy':return out
        result=[]
        for a,k in out:
            if k<len(BASE):result.append((a,k));continue
            # Value reusable designs from currently plausible project options,
            # not arbitrary acquisition points. Conservative horizon/reuse.
            opts=[x for x,z,_ in self.options_facilities(i,e,r) if z==k]
            val=max((self.details.get((i,x.target,x.item),(0,0,''))[0] for x in opts),default=0.)
            sites=len({x.target for x in opts})
            repeat=min(3,sites,max(0,(self.c.rounds-r)/5))
            result.append((replace(a,value=.35+.48*val+.15*repeat),k))
        return result
    def policy(self,i,a,k,rd):
        if i!=self.focus or self.profile=='balanced':return 1.
        # Competing priorities apply equally to baseline and specialist anchors.
        b=anchor(a.item) if a.kind=='facility' else ()
        kind,item=b if b else (a.kind,a.item)
        if self.profile=='security':
            if kind in ('extract','warehouse','fort','mobilize','reinforce','entrench','reserve'):return 1.24
            if kind in ('office','link','industry'):return .88
        if self.profile=='commerce':
            if kind in ('link','office','warehouse','industry'):return 1.24
            if kind in ('fort','mobilize','reinforce'):return .88
        return 1.
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        v[:]=[(replace(a,value=a.value*self.policy(i,a,k,rd)),k,rd) for a,k,rd in v]
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        # Compare the SAME affordable physical target (not merely same action type).
        def feasible(a,k,rd):
            if a.kind in OPERATIONS:return False
            credit,_=self.local_credit(i,a,e,reserved) if not rd else (0.,[])
            d=self.duration(a,self.rule(i),rd,k)
            q=wallet.quote('flex' if rd else 'naval' if a.kind=='shipyard' else sector(a,self),(a.cost-credit)/d)
            return q is not None and cash+EPS>=a.cash+a.bid and (d==1 or r+d-1<self.c.rounds)
        eligible_v=[(a,k,rd) for a,k,rd in v if feasible(a,k,rd)]
        best=max((a.value-.16*a.cost-.23*(a.cash+a.bid)-.1*(self.duration(a,self.rule(i),rd,k)-1) for a,k,rd in eligible_v),default=0.)
        fac=[(a,k) for a,k,rd in eligible_v if a.kind=='facility']
        group={(a.kind,facility_item(a.item) if a.kind=='facility' else a.item) for a,k,rd in eligible_v}
        st=self.offer_stats[i];st['menu_groups']+=len(group)
        st['facility_feasible']+=int(bool(fac))
        st['facility_near']+=int(any(a.value-.16*a.cost-.23*(a.cash+a.bid)-.1*(self.duration(a,self.rule(i),False,k)-1)>=max(.4,.85*best) for a,k in fac))
        # Compact exact facts, not hidden valuations; chosen later in phase.
        if i==0 and r in (4,8,10,14):
            choices=[]
            for a,k,rd in eligible_v:
                if a.kind not in ('extract','facility','industry','retrofit','link','research-cap','warehouse','mobilize','repair'):continue
                detail=self.details.get((i,a.target,a.item),(None,None,''))
                choices.append(dict(kind=a.kind,item=a.item,target=a.target,design=CAT[k].name if k>=0 else OFFERS[oi(k)].name if is_offer(k) else None,temporary=not rd and k in self.temp[i],cost=round(a.cost,3),cash=round(a.cash+a.bid,3),funding=self.duration(a,self.rule(i),rd,k),physical_proxy=detail[1],service=detail[2]))
            self.choice_rows.append(dict(r=r,known=[CAT[k].name for k in sorted(self.known[i])],offers=[CAT[k].name for k in sorted(self.temp[i])],wallet=dict(wallet.left),gold=cash,short=dict(e['by'][i]['short']),power=e['by'][i]['power'],options=choices))
    def picked(self,i,r,a,k,rd):
        super().picked(i,r,a,k,rd)
        self.orders[i][(a.kind,a.item,a.target)]+=1
        if i==0 and r in (4,8,10,14):
            self.choices_log.append(dict(round=r,kind=a.kind,item=a.item,target=a.target,card=CAT[k].name if k>=0 else OFFERS[oi(k)].name if is_offer(k) else None,temporary=not rd and k in self.temp[i],cost=a.cost,cash=a.cash+a.bid))
    def plan_manufacturing(self,i,e,r,wallet,limit,reserved,orders,priority=False):
        before=len(orders)
        paid=super().plan_manufacturing(i,e,r,wallet,limit,reserved,orders,priority)
        for j,p,q,cost in orders[before:]:
            self.now_mfg[j,p]+=q
            t=self.w.sites[j];item={v:k for k,v in KITS_FOR.items()}[p]
            if self.working(t,item):self.kit_saving[i]+=q*max(0.,P.ProductionGame.make_cost(self,i,t,p,e)-self.make_cost(i,t,p,e))
        return paid
    def logistics_service(self,e,r):
        super().logistics_service(e,r)
        for i,d in enumerate(e['by']):
            edges=[k for k in e['edge_limit'] if i in (k[0][0],k[1][0])]
            sat=sum(e['edge_used'][k]>=.9*e['edge_limit'][k] and e['edge_limit'][k]>EPS for k in edges)
            self.metrics.append(dict(r=r,i=i,power=d['power'],food=d['food'],cap=d['capacity'],short_oil=d['short']['oil'],short_food=d['short']['food'],short_ore=d['short']['ore'],oil_import=d['imports']['oil'],imports=sum(d['imports'].values()),exports=sum(d['exports'].values()),oil_prod=d['prod']['oil'],ore_prod=d['prod']['ore'],food_prod=d['prod']['food'],sat=sat,edges=len(edges),asset_count=sum(1 for j,item in self.operating if self.w.sites[j].owner==i),stock=sum(sum(self.bins[t.id].values()) for t in E.owner_sites(self.w,i))))

def run(job):
    stage,seed,name,mode,opp,flip,forecast,shock,salt,profile,rounds,crisis=job
    n,width,topo,developed=SCENARIOS[name]
    roles=tuple(ROLES[(seed+i)%len(ROLES)] for i in range(n))
    c=minimal_config(seed,n,width,topo,developed,roles,fixed=not crisis,rounds=rounds)
    modes=[mode]*n if not opp else [mode if (i%2==0)^flip else opp for i in range(n)]
    ruleset=tuple(replace(MODES[m],composition=True,**({'asset_cost':.70} if forecast=='cheap' else {'strength':1.5} if forecast=='strong' else {})) for m in modes)
    s=Finalist(c,make_hex_world(c),ruleset,name,forecast,shock,salt,profile,focal_salt=stage=='focal_replay')
    h,s,cr=run_reference(c,s.w,s)
    cap=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit)
    residual=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS)
    assert cap<1e-6 and residual<1e-6
    rows=[]
    for i,m in enumerate(modes):
        o=s.offer_stats[i];st=s.stats_by[i];ph=o['phases'];stats=[x for x in s.metrics if x['i']==i];mid=[x for x in stats if 9<=x['r']<=14] or stats
        assets=Counter(x for t in E.owner_sites(s.w,i) for x in s.installations[t.id])
        recipes=Counter({k:sum(g.recipe_output.get(k,0.) for g in s.last['groups'].values() if g.key[0]==i) for k in E.recipes(s.w.rules)})
        ntn=s.w.nations[i];counts=ntn.counts
        def avg(k,v=stats):return mean(x[k] for x in v)
        rows.append(dict(stage=stage,seed=seed,map=name,mode=m,opp=opp if m==mode else mode,flip=int(flip),forecast=forecast,shock=shock,salt=salt,profile=profile,actor=i,role=roles[i],played=len(h),score=h[-1]['scores'][i],pre=h[min(7,len(h)-1)]['scores'][i],rank=1+sum(x>h[-1]['scores'][i]+EPS for x in h[-1]['scores']),power=avg('power'),mid_power=avg('power',mid),readiness=mean(x['operational'][i] for x in h),mid_ready=mean(x['operational'][i] for x in h if 9<=x['round']<=14) if len(h)>=9 else 0,will=h[-1]['will'][i],sites=h[-1]['sites'][i],
        short_oil=avg('short_oil'),short_food=avg('short_food'),short_ore=avg('short_ore'),mid_oil=avg('short_oil',mid),oil_import=avg('oil_import'),mid_import=avg('oil_import',mid),exports=avg('exports'),imports=avg('imports'),oil_prod=avg('oil_prod'),ore_prod=avg('ore_prod'),food_prod=avg('food_prod'),sat=sum(x['sat'] for x in stats)/max(1,sum(x['edges'] for x in stats)),
        maint_fill=st['maint_delivered']/max(EPS,st['maint_need']),maint_need=st['maint_need'],stock=avg('stock'),kits=st['stock_produced'],kit_savings=s.kit_saving[i],installs=sum(x[1]==i for x in s.facility_trace),live_assets=avg('asset_count'),rd=st['rd_completed'],captures=counts['captures'],battles=counts['battles'],dead=o['dead_phase']/max(1,ph),facility_feasible=o['facility_feasible']/max(1,ph),facility_near=o['facility_near']/max(1,ph),temp_near=o['temp_near_phase']/max(1,ph),menu=o['menu_groups']/max(1,ph),options=o['actions']/max(1,ph),idle=st['idle']/max(EPS,st['gross']),hold_rate=o['hold_choice']/max(1,ph),swaps=o['swaps']/max(1,ph),cap_error=cap,stock_error=residual,
        assets_json=json.dumps(assets,sort_keys=True),recipes_json=json.dumps(recipes,sort_keys=True),orders_json=json.dumps({str(k):v for k,v in s.orders[i].items()},sort_keys=True),ownership=json.dumps([j for j,x in enumerate(h[-1]['owners']) if x==i]),knowledge=json.dumps(sorted(s.known[i]))))
    if stage=='case':
        return rows,dict(seed=seed,mode=mode,map=name,forecast=forecast,profile=profile,checkpoints=s.choice_rows,selected=s.choices_log,history=h,assets=s.facility_trace)
    return rows,None
def jobs(stage):
    def hom(seeds,maps,modes,forecasts=('physical',),shocks=('none',),salts=(0,),profiles=('balanced',),rounds=22,crisis=False):
        return [(stage,s,n,m,'',False,f,z,t,p,rounds,crisis) for s,n,m,f,z,t,p in product(seeds,maps,modes,forecasts,shocks,salts,profiles)]
    if stage=='core':return hom(range(201,204),('developed','corridor','import'),CORE,('legacy','physical'))
    if stage=='replay':return hom(range(211,213),('corridor','import'),FOUR, salts=(0,1,2), profiles=('balanced','security','commerce'))
    if stage=='stress':return hom(range(221,224),('corridor','import'),CORE,shocks=('none','cut','damage'))
    if stage=='mixed':return [(stage,s,n,a,b,f,'physical','none',0,'balanced',26,True) for s,n,(a,b),f in product(range(231,234),('corridor','import'),combinations(FOUR,2),(False,True))]
    if stage=='terms':return hom(range(241,244),('developed','corridor','import'),('hold','brief_hold','V','open','G'))
    if stage=='binding':return hom(range(281,284),('fuel','island_fuel'),CORE,('legacy','physical'))
    if stage=='binding_shock':return hom(range(291,293),('fuel','island_fuel'),FOUR,shocks=('none','cut','damage'))
    if stage=='sensitivity':return hom(range(311,313),('fuel','island_fuel'),FOUR,('physical','patient','cheap','strong'))
    if stage=='catalogue':return hom(range(321,324),('corridor','fuel'),FOUR,('physical','recipes','facilities'))
    if stage=='focal_replay':return hom(range(341,343),('fuel','island_fuel'),FOUR,salts=(0,1,2),profiles=('balanced','security','commerce'))
    if stage=='deck_ablation':return hom(range(351,354),('fuel','corridor'),('G','open','V','V_locked','fresh3','hold','fresh','brief_hold'))
    if stage=='wide':return hom(range(251,253),('maritime','eight'),CORE,rounds=26,crisis=True)
    if stage=='case':return hom((261,),('corridor','import'),FOUR,profiles=('balanced','security','commerce'),rounds=22)
    raise ValueError(stage)
def save(name,rows):
    with open(ROOT/name,'w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def summary(rows):
    g=defaultdict(list)
    for r in rows:g[r['mode'],r['forecast'],r['shock'],r['opp'],r['profile']].append(r)
    cols=['score','rank','power','mid_power','readiness','mid_ready','will','sites','short_oil','short_food','short_ore','mid_oil','oil_import','mid_import','imports','exports','oil_prod','sat','maint_fill','maint_need','stock','kits','kit_savings','installs','live_assets','rd','captures','battles','facility_feasible','facility_near','temp_near','menu','options','dead','idle','hold_rate','swaps','played']
    return [dict(zip(('mode','forecast','shock','opp','profile'),k))|dict(n=len(v))|{q:round(mean(r[q] for r in v),7) for q in cols} for k,v in sorted(g.items())]
if __name__=='__main__':
    stage=sys.argv[1];js=jobs(stage);rows=[];cases=[]
    print(stage,len(js),flush=True)
    with ProcessPoolExecutor(max_workers=7) as pool:
        for j,(rr,case) in enumerate(pool.map(run,js),1):
            rows+=rr
            if case:cases.append(case)
            if j%12==0:print(stage,j,flush=True)
    save(stage+'_actors.csv',rows);save(stage+'_summary.csv',summary(rows))
    if cases:
        with gzip.open(ROOT/'case_snapshots.json.gz','wt') as f:json.dump(cases,f)
    print(stage,'done',flush=True)
