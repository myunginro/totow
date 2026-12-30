"""Paired asymmetric starts and deliberately curated specialist portfolios.
No changes to parent rules/engine. Run from any directory.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_finalists'))
import finalists as F
from finalists import *
from collections import defaultdict
ROOT=Path(__file__).parent
NAMES=('fuel exporter','food exporter','industrial importer','transport hub')
# Relative abundance weights; normalize *world* totals per resource.
WEIGHTS=({'food':.75,'ore':1.1,'oil':3.5},{'food':3.2,'ore':.65,'oil':.40},
         {'food':.65,'ore':1.6,'oil':.20},{'food':1.05,'ore':.65,'oil':.60})
EXPERT=(9,10,3,6)
DIRECTIVES={'supply':{'heavy','agrarian'},'works':{'heavy','light'},
            'network':{'civil','naval'},'flexible':set()}
DEFAULT=('supply','supply','works','network')
ORIG=F.Finalist
JOB=None
LAST=None

def assignment(c,rotate):return tuple((i+rotate)%4 for i in range(c.actors))
def nation_opening(c,w,rotate,variant):
    types=assignment(c,rotate)
    # Same public total resource scarcity and initial footprint in all
    # variants. No free units, research rewards, or architecture-specific buffs.
    for t in w.sites:
        t.geology['oil']*=.55;t.geology['ore']*=.80
        t.stock['oil']*=.55
    if variant=='balanced':return types
    mild=variant in ('mild','mild_heritage','focused','focused_recipe')
    focused=variant in ('focused','focused_recipe')
    if variant not in ('plant','route'):
        for p in GOODS:
            total=sum(t.geology[p] for t in w.sites)
            for t in w.sites:
                weight=WEIGHTS[types[t.home]][p]
                strength=({'food':.10,'oil':.30,'ore':.20}[p] if focused else .45)
                t.geology[p]*=(1+strength*(weight-1)) if mild else weight
            scale=total/sum(t.geology[p] for t in w.sites)
            for t in w.sites:t.geology[p]*=scale
    if variant not in ('geo','route'):
        owned=[t for t in w.sites if t.owner>=0]
        total=sum(t.factories for t in owned)
        for t in owned:t.factories=0;t.pending=0;t.recipes={}
        for n in w.nations:w.sites[n.capital].factories=1
        quotas=[1.0 if t==0 else .7 if t==1 else 2.3 if t==2 else 1.2 for t in types]
        if mild:quotas=[1+.4*(q-1) for q in quotas]
        awarded=[1]*c.actors
        for _ in range(total-c.actors):
            i=max(range(c.actors),key=lambda k:quotas[k]/(awarded[k]+.5))
            home=sorted((t for t in owned if t.owner==i),key=lambda t:(t.factories,t.id))
            if home:home[0].factories+=1;awarded[i]+=1
        for t in owned:
            if t.factories:t.recipes={'standard':t.factories}
    if variant not in ('geo','plant'):
        total=sum(base for kind,base in w.edges.values())
        for (a,b),(kind,base) in list(w.edges.items()):
            hub=any(t.owner>=0 and types[t.owner]==3 for t in (w.sites[a],w.sites[b]))
            weight=1.65 if hub else .85
            w.edges[a,b]=kind,base*((1+.5*(weight-1)) if mild else weight)
        scale=total/sum(base for _,base in w.edges.values())
        for k,(kind,base) in list(w.edges.items()):w.edges[k]=kind,base*scale
    if variant=='focused_recipe':
        # Existing physical installation of common starting heavy process.
        # No design grant, no free capacity, one selected plant per importer.
        for i,typ in enumerate(types):
            if typ==2:
                t=w.sites[w.nations[i].capital]
                if t.factories:t.recipes={'heavy':1,'standard':t.factories-1}
    return types

class Nations(ORIG):
    def __init__(self,c,w,ru,name,*args,**kwargs):
        global LAST
        _,_,_,_,_,_,_,_,_,_,_,_,rotate,asym,plan=JOB
        self.types=nation_opening(c,w,rotate,asym)
        if JOB[0]=='portfolio':kwargs['focal_salt']=True
        super().__init__(c,w,ru,name,*args,**kwargs)
        self.plan=plan;self.asym=asym;self.portfolio_history=[];self.opens={};self.selected=[];self.network=Counter()
        if asym in ('heritage','mild_heritage'):
            for i,t in enumerate(self.types):
                if self.rule(i).architecture!='none':self.known[i].add(EXPERT[t])
        self.initial=[dict(type=NAMES[t],geo={p:sum(x.geology[p] for x in E.owner_sites(w,i)) for p in GOODS},
                           plants=sum(x.factories for x in E.owner_sites(w,i)),knowledge=sorted(self.known[i]),
                           sites=len(E.owner_sites(w,i))) for i,t in enumerate(self.types)]
        LAST=self
    def directive(self,i):
        return self.plan if i==0 and self.plan!='native' else DEFAULT[self.types[i]]
    def refresh(self,i,raw,e,r):
        ru=self.rule(i)
        if ru.opportunity in ('fresh_uniform','fresh_diverse'):
            pool=self.catalog(i)-self.known[i];rng=self.offer_rng[i]
            self.temp[i]=set();self.offer_hand[i]=[];self.carried[i]=None
            if ru.retain and self.carry[i] in pool:
                self.carried[i]=self.carry[i];self.temp[i].add(self.carry[i])
            q=sorted(pool-self.temp[i])
            while q and len(self.temp[i])<3:
                fam={CAT[z].family for z in self.temp[i]}
                weights=[1. if ru.opportunity=='fresh_uniform' else
                          (1+max(0.,self.offer_value(i,k,raw,e)))*(1.5 if CAT[k].family not in fam else .6) for k in q]
                k=rng.choices(q,weights=weights,k=1)[0];q.remove(k);self.temp[i].add(k)
            self.access_history.append((r,i,sorted(self.temp[i]),sorted(self.known[i])))
            self.selection[i]=[]
        elif ru.opportunity!='curated':
            super().refresh(i,raw,e,r)
        else:
            # A declared strategy biases portfolio selection, NOT valuation of
            # ordinary actions or the physical payoff of a specialist. At setup
            # choose up to four from favored families, two from elsewhere.
            # After each 3 phases, inspect 3 alternatives and optionally swap 1.
            pool=self.catalog(i)-self.known[i]; deck=self.temp_deck[i]
            deck.intersection_update(pool);rng=self.offer_rng[i]
            fam=DIRECTIVES[self.directive(i)]
            def fit(k):return max(0.,self.offer_value(i,k,raw,e))
            def draw(q,n,context=True):
                q=sorted(q);out=[]
                while q and len(out)<n:
                    k=rng.choices(q,weights=[1+fit(z) if context else 1 for z in q],k=1)[0]
                    q.remove(k);out.append(k)
                return out
            if not deck:
                preferred={k for k in pool if CAT[k].family in fam}
                deck.update(draw(preferred,min(4,ru.offer_deck)))
                deck.update(draw(pool-deck,ru.offer_deck-len(deck)))
            elif len(deck)<min(ru.offer_deck,len(pool)):
                deck.update(draw(pool-deck,ru.offer_deck-len(deck)))
            if r>1 and r%ru.draft_every==1 and pool-deck and deck:
                opts=draw(pool-deck,3)
                value=lambda k:fit(k)+(.85 if CAT[k].family in fam else 0.)
                b=max(opts,key=lambda k:(value(k),-k));a=min(deck,key=lambda k:(value(k),k))
                if value(b)>value(a)+.35:
                    deck.remove(a);deck.add(b);self.offer_stats[i]['swaps']+=1
            self.temp[i]=set();self.offer_hand[i]=[];self.carried[i]=None
            self.temp_cycle[i]=[k for k in self.temp_cycle[i] if k in deck]
            if ru.retain and self.carry[i] in deck:
                k=self.carry[i];self.temp[i].add(k);self.carried[i]=k
                self.temp_cycle[i]=[z for z in self.temp_cycle[i] if z!=k]
            while len(self.temp[i])<min(ru.offer_hand,len(deck)):
                if not self.temp_cycle[i]:self.temp_cycle[i]=sorted(deck-self.temp[i])
                if not self.temp_cycle[i]:break
                k=draw(self.temp_cycle[i],1)[0];self.temp_cycle[i].remove(k);self.temp[i].add(k)
            self.access_history.append((r,i,sorted(self.temp[i]),sorted(self.known[i])))
            self.selection[i]=[]
            assert self.temp[i]<=deck and len(deck)<=6 and not self.temp[i]&self.known[i]
        self.portfolio_history.append(dict(r=r,i=i,offers=sorted(self.temp[i]),deck=sorted(self.temp_deck[i]),known=sorted(self.known[i]),carried=self.carried[i]))
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        if r==1:
            from play import label
            opts=[]
            for a,k,rd in v:
                if a.kind in OPERATIONS:continue
                credit,_=self.local_credit(i,a,e,reserved) if not rd else (0.,[])
                dur=self.duration(a,self.rule(i),rd,k)
                if wallet.quote('flex' if rd else 'naval' if a.kind=='shipyard' else sector(a,self),(a.cost-credit)/dur) is None or cash+EPS<a.cash+a.bid:continue
                opts.append(dict(kind=a.kind,item=a.item,site=a.target,design=label(a,k,rd),research=rd,temporary=not rd and k in self.temp[i],
                     work=round(a.cost-credit,3),cash=round(a.cash+a.bid,3),rounds=dur))
            d=e['by'][i]
            self.opens[i]=dict(start=self.initial[i],cash=round(cash,3),wallet=dict(wallet.left),short=d['short'],imports=d['imports'],
                 power=d['power'],options=opts,offers=[CAT[k].name for k in sorted(self.temp[i])],
                 sites=[dict(id=t.id,region=t.region,factories=t.factories,geology=t.geology.copy(),extraction=t.extraction.copy(),link=t.link,coast=t.coast) for t in E.owner_sites(self.w,i)])
    def picked(self,i,r,a,k,rd):
        super().picked(i,r,a,k,rd)
        if a.kind not in OPERATIONS:self.selected.append(dict(i=i,r=r,kind=a.kind,item=a.item,site=a.target,k=k,rd=rd,temp=not rd and k in self.temp[i],work=a.cost,cash=a.cash+a.bid))
    def logistics_service(self,e,r):
        super().logistics_service(e,r)
        for (i,j),vol in self.market_volume.items():self.network[i,j]=vol

F.SCENARIOS['island_asym']=(4,3,'island',True)
F.MODES['G_continuous']=replace(F.MODES['G'],rd_period=1)
F.MODES['fresh_uniform']=replace(F.MODES['fresh3'],opportunity='fresh_uniform')
F.MODES['fresh_diverse']=replace(F.MODES['fresh3'],opportunity='fresh_diverse')
F.MODES['V_plan']=replace(F.MODES['V'],opportunity='curated')
F.MODES['fresh_noretain']=replace(F.MODES['fresh3'],retain=False)
F.MODES['V_fixed_plan']=replace(F.MODES['V_plan'],draft_every=100)
F.Finalist=Nations
MODES2=('G','V_plan','fresh3','open','none')
def run_one(job):
    global JOB,LAST
    JOB=job
    rows,_=F.run(job[:12]);s=LAST
    for row in rows:
        i=row['actor'];o=s.opens[i];row.update(rotate=job[12],asym=job[13],directive=s.directive(i),nation=NAMES[s.types[i]],start_plants=o['start']['plants'],start_oil=o['start']['geo']['oil'],start_ore=o['start']['geo']['ore'],start_food=o['start']['geo']['food'],start_power=o['power'],start_short_oil=o['short']['oil'],start_cash=o['cash'],start_known=len(o['start']['knowledge']))
        hist=[x for x in s.portfolio_history if x['i']==i];selected=[x for x in s.selected if x['i']==i]
        row.update(drawn=len(set(k for x in hist for k in x['offers'])),used=sum(x['temp'] for x in selected),commission_spend=sum(x['work'] for x in selected if x['temp']),research_spend=sum(x['work'] for x in selected if x['rd']),
                   portfolio_family_share=mean(sum(CAT[k].family in DIRECTIVES[s.directive(i)] for k in x['deck'])/max(1,len(x['deck'])) for x in hist),
                   partner_count=sum(vol>.1 for (j,k),vol in s.network.items() if j==i),
                   trade_concentration=max((v for (j,k),v in s.network.items() if j==i),default=0)/max(EPS,sum(v for (j,k),v in s.network.items() if j==i)))
    case=dict(job=job,openings=s.opens,portfolio=s.portfolio_history,selected=s.selected,trade={str(k):v for k,v in s.network.items()},metrics=s.metrics)
    return rows,case

def jobs(stage):
    def j(seed,map,mode,rot,asym,plan='native',salt=0,profile='balanced',shock='none',opp='',flip=False,crisis=False,rounds=22):
        return (stage,seed,map,mode,opp,flip,'physical',shock,salt,profile,rounds,crisis,rot,asym,plan)
    if stage=='matrix':
        return [j(seed,map,m,seed%4,a) for seed,map,m,a in product(range(401,405),('developed','island_asym'),MODES2,('balanced','physical','heritage'))]
    if stage=='holdout':
        return [j(seed,map,m,seed%4,'physical',crisis=True,rounds=26) for seed,map,m in product(range(421,424),('maritime','eight'),MODES2)]
    if stage=='portfolio':
        return [j(seed,'developed',m,seed%4,'physical',plan, salt) for seed,m,plan,salt in product(range(431,434),('V_plan','V_fixed_plan','V','fresh3','fresh_noretain'),('supply','network'),(0,1)) if m in ('V_plan','V_fixed_plan') or plan=='supply']
    if stage=='stress':
        return [j(seed,'developed',m,seed%4,'physical',shock=z) for seed,m,z in product(range(441,445),MODES2,('none','damage','cut'))]
    if stage=='viable_holdout':
        return [j(seed,map,m,seed%4,'focused',crisis=True,rounds=26) for seed,map,m in product(range(491,494),('maritime','eight'),MODES2)]
    if stage=='priorities':
        return [j(seed,'developed',m,seed%4,'focused',profile=p) for seed,m,p in product(range(501,505),('G','V_plan','fresh3'),('balanced','security','commerce'))]
    if stage=='viable':
        return [j(seed,map,m,seed%4,a) for seed,map,m,a in product(range(481,485),('developed','island_asym'),('G','V_plan','fresh3','none'),('balanced','focused','focused_recipe'))]
    if stage=='refine':
        return [j(seed,map,m,seed%4,a) for seed,map,m,a in product(range(471,475),('developed','island_asym'),('G','V_plan','fresh3','none'),('balanced','geo','plant','route','mild','mild_heritage')) if a in ('balanced','mild','mild_heritage') or m in ('G','none')]
    if stage=='rules':
        return [j(seed,map,m,seed%4,'physical') for seed,map,m in product(range(461,465),('developed','island_asym'),('G','G_continuous','fresh3','fresh_uniform','fresh_diverse'))]
    if stage=='mixed':
        return [j(seed,'developed',a,seed%4,'physical',opp=b,flip=f,crisis=True,rounds=26) for seed,(a,b),f in product(range(451,455),combinations(MODES2[:3],2),(False,True))]
    raise ValueError(stage)

def main(stage):
    js=jobs(stage);rows=[];cases=[]
    print(stage,len(js),flush=True)
    with ProcessPoolExecutor(max_workers=7) as pool:
        for n,(r,c) in enumerate(pool.map(run_one,js),1):
            rows+=r;cases.append(c)
            if n%10==0:print(stage,n,flush=True)
    with gzip.open(ROOT/(stage+'_actors.csv.gz'),'wt',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
    with gzip.open(ROOT/(stage+'_cases.json.gz'),'wt') as f:json.dump(cases,f)
    print(stage,'done',len(rows),flush=True)
if __name__=='__main__':main(sys.argv[1])
