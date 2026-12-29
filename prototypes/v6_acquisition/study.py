"""Integrated acquisition follow-up; run from anywhere with Python 3."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_playerlab'))
from acquisition import AcquisitionGame,variant,tv
from contracts import ContractGame
from acquisition import *
from dataclasses import replace
from itertools import product,combinations
from statistics import mean

ROOT=Path(__file__).parent
H=dict(offer_hand=1,relief=True,bundles=True)
MOD={
 'none':variant('none',catalogue='legacy',bundles=True),
 'ordinary':variant('none',catalogue='ordinary',bundles=True),
 'G':variant('G',bundles=True),
 'J':variant('J',bundles=True,prune=True),
 'V':variant('V',bundles=True),
 'H':variant(**H),
 'fresh':variant(opportunity='fresh',retain=False,**H),
 'hold':variant(opportunity='hold',**H),
 'program':variant(opportunity='program',bundles=True),
 'H_program':variant(opportunity='program',**H),
 'exposure':variant(opportunity='exposure',retain=False,**H),
 'practice':variant(opportunity='fresh',retain=False,practice=.30,**H),
 'family':variant(opportunity='family',**H),
 'open':variant(opportunity='open',bundles=True),
 'open_equal':variant(opportunity='open',bundles=True,contract_fee=1.,contract_cash=1.),
 'open_high':variant(opportunity='open',bundles=True,contract_fee=1.3,contract_cash=1.5),
 'H_equal':variant(contract_fee=1.,contract_cash=1.,**H),
 'H_high':variant(contract_fee=1.3,contract_cash=1.5,**H),
 'brief':variant(opportunity='brief',offer_hand=1,retain=False,bundles=True),
 'brief_program':variant(opportunity='program',offer_hand=1,relief=False,bundles=True),
 'doc_open':variant(opportunity='doc_open',bundles=True),
 'doc_fresh':variant(opportunity='doc_fresh',retain=False,**H),
}
@dataclass
class DocumentedAction(Action):
    """Extra paid engineering documentation, not a second installation."""
    document:bool=True

class Study(AcquisitionGame,ContractGame):
    def __init__(self,c,w,ru,shock='none',deck_salt=0):
        super().__init__(c,w,ru,shock,deck_salt=deck_salt)
        self.agenda=[set() for _ in self.known]
        self.family=[None for _ in self.known]
        self.hold=[None for _ in self.known]
        self.age=[0 for _ in self.known]
        self.previews=[{} for _ in self.known]
        self.selection=[[] for _ in self.known]
        self.hold_events=[]
        self.access_history=[]
    def refresh(self,i,raw,e,r):
        ru=self.rule(i);m=ru.opportunity
        if m=='deck':
            super().refresh(i,raw,e,r)
        elif m=='fresh':
            super().refresh(i,raw,e,r)
        else:
            self.offer_hand[i]=self.weighted(i,range(len(OFFERS)),2,raw,e,True) if ru.offer_hand==1 and ru.relief else []
            self.temp[i]=set()
            self.carried[i]=None
            pool=self.catalog(i)-self.known[i]
            fit={k:self.offer_value(i,k,raw,e) for k in sorted(pool)}
            self.previews[i]=fit
            rng=self.offer_rng[i]
            def pick(p,n):
                q=sorted(p);res=[]
                while q and len(res)<n:
                    k=rng.choices(q,weights=[1+max(0.,fit[k]) for k in q],k=1)[0]
                    q.remove(k);res.append(k)
                return res
            def rank(p,n):
                return sorted(p,key=lambda k:(-fit[k],k))[:n]
            if m in ('open','doc_open'):
                self.temp[i]=pool.copy() # on-demand paid commissioning, no hand or terms
            elif m=='program':
                self.agenda[i]&=pool
                if (r-1)%4==0:
                    old=self.agenda[i].copy()
                    self.agenda[i]=set(rank(pool,ru.offer_hand))
                    self.offer_stats[i]['agenda_change']+=len(old^self.agenda[i])
                    self.offer_stats[i]['agenda_windows']+=1
                self.temp[i]=self.agenda[i].copy()
            elif m=='exposure':
                # Practice is maintained operation at a site, including captured assets.
                # Cumulative realized trading relationship, checked for present hostility.
                traded={k for j in range(self.c.actors) if j!=i and not self.enemy_trade(i,j,r)
                        and self.market_volume[i,j]+self.market_volume[j,i]>.10 for k in self.known[j]}
                practiced={k for k in pool if k>=len(BASE) and self.asset_practice[i][CAT[k].item]>0}
                src=pool&(traded|practiced)
                self.temp[i].update(pick(src,1))
                self.offer_stats[i]['source_empty']+=int(not src)
                self.offer_stats[i]['source_trade']+=int(bool(self.temp[i]&traded))
                self.offer_stats[i]['source_practice']+=int(bool(self.temp[i]&practiced))
            elif m=='hold':
                prev=self.hold[i]
                if prev is not None and prev in pool and self.age[i]<3:
                    self.temp[i]={prev};self.carried[i]=prev;self.age[i]+=1
                else:
                    self.hold[i]=None;self.age[i]=1
                    self.temp[i].update(pick(pool,1))
            elif m in ('brief','doc_fresh'):
                self.temp[i].update(pick(pool,1))
            elif m=='family':
                if (r-1)%4==0 and pool:
                    self.family[i]=CAT[rank(pool,1)[0]].family
                self.temp[i].update(pick(pool,1))
            assert self.temp[i]<=pool and (m in ('open','doc_open') or len(self.temp[i])<=ru.offer_hand)
        self.access_history.append((r,i,sorted(self.temp[i]),sorted(self.known[i])))
        self.selection[i]=[]
    def candidates_for_rd(self,i,raw,e,r):
        out=super().candidates_for_rd(i,raw,e,r)
        if self.rule(i).opportunity=='family':
            out=[(a,k) for a,k in out if CAT[k].family==self.family[i]]
        if self.rule(i).opportunity.startswith('doc_'):
            # Facility knowledge must be paid for in an actual practical
            # project; legacy recipe/process directed research is unchanged.
            out=[(a,k) for a,k in out if k<len(BASE)]
        return out
    def variants(self,i,raw,e,r,eligible):
        v=super().variants(i,raw,e,r,eligible)
        ru=self.rule(i)
        if not ru.opportunity.startswith('doc_'):return v
        pending={j.capability for j in self.jobs[i] if isinstance(j.action,DocumentedAction)}
        for a,k,rd in list(v):
            if rd or a.kind!='facility' or k not in self.temp[i] or k in pending:continue
            # Forecast bounded repeat savings at other currently viable sites.
            # No direct installation/knowledge points; use the planner's same
            # cost weights. Assumes at most 3 further purchases, uncertain.
            other_sites={b.target for b,z,_ in self.options_facilities(i,e,r) if z==k and b.target!=a.target}
            repeat=min(3,len(other_sites),max(0,(self.c.rounds-r)/5))
            saving=.16*a.cost*(1-1/ru.contract_fee)+.23*a.cash*(1-1/ru.contract_cash)
            val=.65*repeat*saving
            b=DocumentedAction(**vars(a));b=replace(b,value=a.value+val,cost=a.cost+.65*ru.rd_cost,cash=a.cash+.5)
            v.append((b,k,False))
        return v
    def resolve_orders(self,e,r):
        before=len(self.facility_trace)
        super().resolve_orders(e,r)
        completed=set(self.facility_trace[before:])
        for i,j in self.facility_finished:
            a=j.action
            if not isinstance(a,DocumentedAction):continue
            if (r,i,a.target,a.item,j.total) not in completed:continue
            if j.capability not in self.known[i]:
                self.known[i].add(j.capability)
                self.stats_by[i]['documented']+=1
                self.stats_by[i]['documented_cost']+=.65*self.rule(i).rd_cost
    def picked(self,i,r,a,k,rd):
        super().picked(i,r,a,k,rd)
        self.selection[i].append((k,rd))
        if isinstance(a,DocumentedAction):self.stats_by[i]['documentation_started']+=1
    def _plan(self,i,e,r,raw):
        result=super()._plan(i,e,r,raw)
        if self.rule(i).opportunity=='hold':
            k=next(iter(self.temp[i]),None)
            used=k is not None and any(x==k for x,_ in self.selection[i])
            # Hold only if currently useful enough relative to the best possible
            # new draw; pass on poor relevance, use, learning, or expiry.
            fit=self.previews[i]
            keep=(k is not None and not used and self.age[i]<3 and fit[k]>0
                  and fit[k]>=.75*max(fit.values(),default=0))
            self.hold[i]=k if keep else None
            self.offer_stats[i]['hold_choice']+=int(keep)
            self.offer_stats[i]['release_choice']+=int(k is not None and not keep and not used)
            if i==0:self.hold_events.append((r,k,self.age[i],used,keep))
        return result
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        st=self.offer_stats[i]
        # Distinct affordable temporary specialist DESIGN identities; don't
        # confuse many compatible sites with distinct strategic paths.
        vals={}
        for a,k,rd in v:
            if rd or a.kind in OPERATIONS:continue
            d=self.duration(a,self.rule(i),False,k);credit,_=self.local_credit(i,a,e,reserved)
            sec='naval' if a.kind=='shipyard' else sector(a,self)
            if wallet.quote(sec,(a.cost-credit)/d) is None or a.cash+a.bid>cash+EPS or (d>1 and r+d-1>=self.c.rounds):continue
            val=a.value-.16*(a.cost-credit)-.23*(a.cash+a.bid)-.1*(d-1)
            vals[k]=max(vals.get(k,-1e9),val)
        st['temp_count']+=len(self.temp[i])
        live=set(vals)&self.temp[i]
        st['temp_live_count']+=len(live)
        st['temp_live_phase']+=int(bool(live))
        st['temp_near_phase']+=int(any(vals[k]>=max(.4,.85*max(vals.values())) for k in live))
        st['temp_missing_phase']+=int(not self.temp[i])
        st['rd_options']+=len({k for a,k,rd in v if rd})
        st['national_feasible_phase']+=int(bool(vals))

def run(job):
    cohort,seed,m,a_mode,b_mode,flip,shock,rounds,salt,bias,crisis=job
    actors,width,topo,developed=MAPS[m]
    roles=tuple(ROLES[(seed+i)%len(ROLES)] for i in range(actors))
    c=minimal_config(seed,actors,width,topo,developed,roles,fixed=not crisis,rounds=rounds)
    modes=[a_mode]*actors if not b_mode else [a_mode if (i%2==0)^flip else b_mode for i in range(actors)]
    ru=tuple(replace(MOD[k],bundle_bias=bias,agent='skeptical' if bias<.4 and cohort!='matched_bias' else 'balanced',policy='exploit' if rounds>=40 else MOD[k].policy) for k in modes)
    s=Study(c,make_hex_world(c),ru,shock,deck_salt=salt)
    h,s,cr=run_reference(c,s.w,s)
    scores=h[-1]['scores']; mid=[x for x in h if 9<=x['round']<=14] or h
    cap=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit)
    stock=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS)
    assert cap<1e-6 and stock<1e-6
    assert sum(len(v) for v in s.installations.values())<=sum(s.paid_assets.values())
    rows=[]
    for i,mode in enumerate(modes):
        o=s.offer_stats[i];st=s.stats_by[i];ph=max(1,o['phases'])
        mix={k:sum(g.recipe_output.get(k,0.) for g in s.last['groups'].values() if g.key[0]==i) for k in E.recipes(s.w.rules)}
        assets=Counter(k for t in E.owner_sites(s.w,i) for k in s.installations[t.id])
        rows.append(dict(cohort=cohort,seed=seed,map=m,mode=mode,opponent=b_mode if mode==a_mode else a_mode,flip=int(flip),shock=shock,rounds=rounds,salt=salt,bias=bias,crisis=int(crisis),actor=i,role=roles[i],played=len(h),
        score=scores[i],rank=1+sum(x>scores[i]+EPS for x in scores),win=int(scores[i]>=max(scores)-EPS),pre_score=h[min(7,len(h)-1)]['scores'][i],
        readiness=mean(x['operational'][i] for x in h),mid_readiness=mean(x['operational'][i] for x in mid),mid_power=mean(x['powers'][i] for x in mid),will=h[-1]['will'][i],
        assets=sum(assets.values()),installs=sum(x[1]==i for x in s.facility_trace),rd=st['rd_completed'],known=len(s.known[i]),documented=st['documented'],doc_started=st['documentation_started'],
        dead=o['dead_phase']/ph,temp_live=o['temp_live_phase']/ph,temp_missing=o['temp_missing_phase']/ph,temp_live_per_slot=o['temp_live_count']/max(1,o['temp_count']),temp_near=o['temp_near_phase']/ph,
        choices=o['actions']/ph,near=o['near_best']/ph,rd_opts=o['rd_options']/ph,national_feasible=o['national_feasible_phase']/ph,idle=st['idle']/max(EPS,st['gross']),hold=o['hold_choice']/ph,source_empty=o['source_empty']/ph,source_trade=o['source_trade']/ph,source_practice=o['source_practice']/ph,agenda_change=o['agenda_change']/max(1,o['agenda_windows']),cap_error=cap,stock_error=stock,
        mix=json.dumps(mix,sort_keys=True),asset_mix=json.dumps(assets,sort_keys=True),known_set=json.dumps(sorted(s.known[i]))))
    return rows

def jobs(stage):
    def j(cohort,seeds,maps,modes,shocks=('none',),rounds=22,salts=(0,),bias=.60,crisis=False):
        return [(cohort,s,m,k,'',False,z,rounds,t,bias,crisis) for s,m,k,z,t in product(seeds,maps,modes,shocks,salts)]
    if stage=='core':return j(stage,range(51,54),('frontier','developed','maritime'),('none','ordinary','G','J','V','H','fresh','hold','program','H_program','exposure','practice','family'))
    if stage=='ablation':return j(stage,range(51,54),('frontier','developed','maritime'),('open',))+j(stage,range(101,104),('frontier','developed','maritime'),('none','ordinary','G','V','H','fresh','hold','program','H_program','open'),bias=.3)
    if stage=='replay':return j(stage,(61,62),('developed','maritime'),('none','ordinary','G','J','V','H','fresh','hold','program','H_program'),salts=(0,1,2))
    if stage=='stress':return j(stage,(71,72),('developed','maritime'),('none','ordinary','G','H','fresh','program','H_program','exposure'),('none','poor','oil','port'),bias=.3)
    if stage=='mixed':return [(stage,s,m,a,b,f,'none',26,0,.3,True) for s,m,(a,b),f in product(range(81,84),('developed','maritime'),(('H','ordinary'),('H','G'),('H','fresh'),('H','program'),('H','H_program'),('V','program')),(False,True))]
    if stage=='matched_bias':return j(stage,range(51,54),('frontier','developed','maritime'),('none','ordinary','G','V','H','fresh','hold','program','H_program','open'),bias=.3)
    if stage=='price':return j(stage,range(111,114),('developed','maritime'),('G','V','H','H_equal','H_high','open','open_equal','open_high','fresh','brief','H_program','brief_program'))
    if stage=='mixed_open':return [(stage,s,m,a,b,f,'none',26,0,.3,True) for s,m,(a,b),f in product(range(121,124),('developed','maritime'),(('open','H'),('open','V'),('open','G'),('open','none')),(False,True))]
    if stage=='documentation':return j(stage,range(151,154),('frontier','developed','maritime'),('G','H','fresh','open','doc_open','doc_fresh'))
    if stage=='long':return j(stage,(91,92),('developed',),('ordinary','G','V','H','program','H_program'),rounds=44,bias=.6)
    raise ValueError(stage)

def write(name,rows):
    with open(ROOT/name,'w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def summarize(rows):
    g=defaultdict(list)
    for r in rows:g[r['mode'],r['shock'],r['opponent']].append(r)
    keys=('score','rank','win','readiness','mid_power','mid_readiness','will','assets','installs','rd','known','documented','doc_started','dead','temp_live','temp_missing','temp_live_per_slot','temp_near','choices','near','rd_opts','national_feasible','idle','hold','source_empty','source_trade','source_practice','agenda_change','played')
    return [dict(mode=k[0],shock=k[1],opponent=k[2],n_actor=len(v),**{q:round(mean(r[q] for r in v),6) for q in keys},cap_error=max(r['cap_error'] for r in v),stock_error=max(r['stock_error'] for r in v)) for k,v in sorted(g.items())]
def replay(rows):
    groups=defaultdict(list)
    for r in rows:groups[r['mode'],r['seed'],r['map'],r['actor']].append(r)
    result=defaultdict(list)
    for k,rs in groups.items():
        for a,b in combinations(rs,2):
            result[k[0]].append((abs(a['score']-b['score']),tv(json.loads(a['mix']),json.loads(b['mix'])),tv(json.loads(a['asset_mix']),json.loads(b['asset_mix'])),len(set(json.loads(a['known_set']))^set(json.loads(b['known_set'])))))
    return [dict(mode=k,n_pairs=len(v),score_swing=mean(x[0] for x in v),recipe_tv=mean(x[1] for x in v),asset_tv=mean(x[2] for x in v),knowledge_delta=mean(x[3] for x in v)) for k,v in sorted(result.items())]
if __name__=='__main__':
    stage=sys.argv[1];js=jobs(stage);rows=[]
    print(stage,len(js),flush=True)
    with ProcessPoolExecutor(max_workers=7) as pool:
        for i,rr in enumerate(pool.map(run,js),1):
            rows.extend(rr)
            if i%12==0:print(stage,i,flush=True)
    write(stage+'_actors.csv',rows);write(stage+'_summary.csv',summarize(rows))
    if stage=='replay':write('replay_pairs_summary.csv',replay(rows))
    print(stage,'done',flush=True)
