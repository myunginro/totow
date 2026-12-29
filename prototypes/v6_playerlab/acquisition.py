"""Small, matched acquisition lab extending the existing physical V6 economy.
No modifications to baseline simulator. Only offer RNG is perturbed.
Run: python prototypes/v6_playerlab/acquisition.py
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_vertical'))
import experiments as X
from experiments import *
from hybrid import Hybrid
from dataclasses import dataclass
from itertools import combinations

@dataclass(frozen=True)
class AcquisitionRules(VerticalRules):
    opportunity:str='deck'  # deck / fresh / project / tailored

def variant(mode='V',opportunity='deck',**kw):
    return AcquisitionRules(**vars(rules(mode,**kw)),opportunity=opportunity)

M={
    'J':variant('J',prune=True,bundles=True),
    'V':variant('V',bundles=True),
    'Hybrid':variant(offer_hand=1,relief=True,bundles=True),
    'Hybrid_bound':variant(offer_hand=1,relief=True,bundles=True,directed_rd=False),
    'Hybrid_fresh':variant(offer_hand=1,relief=True,bundles=True,opportunity='fresh',retain=False),
    'Hybrid_plan':variant(offer_hand=1,relief=True,bundles=True,opportunity='project'),
    'Hybrid_role':variant(offer_hand=1,relief=True,bundles=True,opportunity='tailored'),
}
ROLE_GROUP={
'industrial':{'heavy','light'},'fortress':{'civil','light'},'maneuver':{'heavy','light'},
'expansion':{'agrarian','civil'},'commercial':{'naval','civil'},'siege':{'heavy','civil'},
}
class AcquisitionGame(Hybrid):
    def __init__(self,c,w,ru,shock='none',trace=False,deck_salt=0):
        # Keep self.rng (used for uncertain knowledge etc.) at the exact same
        # state. Reset only the opportunity stream and its initially drawn
        # ordinary-contract portfolio, exactly matching salt=0 initialization.
        super().__init__(c,w,ru,shock,trace,deck_salt=0)
        self.offer_rng=[random.Random(47017+c.seed*2711+i*89+deck_salt*104729) for i in range(c.actors)]
        self.portfolio=[set(x.sample(range(len(OFFERS)),self.rule(i).offer_deck)) for i,x in enumerate(self.offer_rng)]
        self.plan_hold=[None]*c.actors
        self.first_shown=[-1]*c.actors
    def refresh(self,i,raw,e,r):
        ru=self.rule(i)
        if ru.opportunity=='deck':
            super().refresh(i,raw,e,r)
            return
        # The hybrid already supplies two weighted ordinary terms. They remain
        # independent of our one offered design. Underlying temporary project
        # price, physical effect and acquisition costs stay unchanged.
        self.offer_hand[i]=self.weighted(i,range(len(OFFERS)),2,raw,e,True)
        self.temp[i]=set()
        self.carried[i]=None
        pool=self.catalog(i)-self.known[i]
        fit={k:max(0.,self.offer_value(i,k,raw,e)) for k in pool}
        rng=self.offer_rng[i]
        def draw(p,n=1):
            p=sorted(p);a=[]
            while p and len(a)<n:
                weights=[(1+fit[k])*(2.5 if ru.opportunity=='tailored' and CAT[k].family in ROLE_GROUP[self.c.roles[i]] else 1) for k in p]
                k=rng.choices(p,weights,k=1)[0];p.remove(k);a.append(k)
            return a
        if ru.opportunity=='fresh':
            self.temp[i].update(draw(pool))
            return
        # Three-turn opportunity commitment variant: an offered design stays
        # until used, learned, or expires. No extra slot or stackable discount.
        # For role-tailored control retain the ordinary V two-phase carry and
        # six-card mutable deck but vary only offer weighting (no free knowledge).
        d=self.temp_deck[i];d.intersection_update(pool)
        if len(d)<min(ru.offer_deck,len(pool)):d.update(draw(pool-d,ru.offer_deck-len(d)))
        if r%ru.draft_every==1 and pool-d and d:
            opts=draw(pool-d,3)
            best=max(opts,key=lambda k:(fit[k],-k));worst=min(d,key=lambda k:(fit[k],k))
            if fit[best]>fit[worst]+.35 and not (ru.opportunity=='project' and worst==self.plan_hold[i]):
                d.remove(worst);d.add(best);self.offer_stats[i]['swaps']+=1
        self.temp_cycle[i]=[k for k in self.temp_cycle[i] if k in d]
        if ru.opportunity=='tailored':
            if ru.retain and self.carry[i] in d:
                k=self.carry[i];self.temp[i].add(k);self.carried[i]=k
                self.temp_cycle[i]=[q for q in self.temp_cycle[i] if q!=k]
        else:
            prev=self.plan_hold[i]
            if prev is not None and prev in d and r-self.first_shown[i]<3:
                self.temp[i].add(prev);self.carried[i]=prev
                self.temp_cycle[i]=[q for q in self.temp_cycle[i] if q!=prev]
        if d and not self.temp[i]:
            if not self.temp_cycle[i]:self.temp_cycle[i]=sorted(d)
            k=draw(self.temp_cycle[i])[0];self.temp_cycle[i].remove(k);self.temp[i].add(k)
            if ru.opportunity=='project':
                self.plan_hold[i]=k;self.first_shown[i]=r
        assert len(self.temp[i])<=1 and not self.temp[i]&self.known[i]
    def picked(self,i,r,a,k,rd):
        super().picked(i,r,a,k,rd)
        if self.rule(i).opportunity=='project' and k==self.plan_hold[i] and not rd:
            self.plan_hold[i]=None
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        s=self.offer_stats[i]
        if self.temp[i]:
            s['spec_shown']+=1
            live=False
            for a,k,rd in v:
                if rd or k not in self.temp[i]:continue
                credit,_=self.local_credit(i,a,e,reserved)
                d=self.duration(a,self.rule(i),False,k)
                sec='naval' if a.kind=='shipyard' else sector(a,self)
                if wallet.quote(sec,(a.cost-credit)/d) is not None and a.cash+a.bid<=cash+EPS and r+d-1<self.c.rounds:
                    live=True;break
            s['spec_live']+=int(live)
        # Preserve ordinary-sector baseline metric; track really acquired
        # permanent designs rather than treating temporary access as knowledge.

def execute2(job):
    seed,m,mode,shock,rounds,salt=job
    a,w,t,f=X.MAPS[m]
    roles=tuple(ROLES[(seed+i)%len(ROLES)] for i in range(a))
    c=minimal_config(seed,a,w,t,f,roles,fixed=True,rounds=rounds)
    s=AcquisitionGame(c,make_hex_world(c),M[mode],shock,deck_salt=salt)
    h,s,_=run_reference(c,s.w,s)
    st=sum(s.stats_by,Counter());os=sum(s.offer_stats,Counter());ph=max(1,os['phases'])
    tot=sum(s.paid_assets.values());scores=h[-1]['scores']
    mixes=[Counter({k:sum(g.recipe_output.get(k,0.) for g in s.last['groups'].values() if g.key[0]==i) for k in E.recipes(s.w.rules)}) for i in range(a)]
    local=[Counter(x for t in E.owner_sites(s.w,i) for x in s.installations[t.id]) for i in range(a)]
    return dict(seed=seed,map=m,mode=mode,salt=salt,shock=shock,actor0=scores[0],score=mean(scores),
        operational=mean(mean(x['operational']) for x in h),power=mean(mean(x['powers']) for x in h),trade=mean(x['trade']/a for x in h),
        assets=tot/a,rd=st['rd_completed']/a,known=mean(map(len,s.known)),dud=os['dead_phase']/ph,choices=os['actions']/ph,
        spec_live=os['spec_live']/max(1,os['spec_shown']),spec_shown=os['spec_shown']/ph,temp_choices=sum(s.temp_used.values())/ph,
        idle=st['idle']/max(EPS,st['gross']),asset_diversity=X.difference(local),recipes=X.difference(mixes),
        cap_violation=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit),
        stock_violation=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS),
        actor0mix=json.dumps(mixes[0]),actor0assets=json.dumps(local[0]),actor0know=json.dumps(sorted(s.known[0])))

def tv(a,b):
    sa=sum(a.values());sb=sum(b.values())
    if not sa and not sb:return 0
    if not sa or not sb:return 1
    return .5*sum(abs(a.get(k,0)/sa-b.get(k,0)/sb) for k in a.keys()|b.keys())

def summarize(rows):
    out=[]
    for mode in M:
        rr=[r for r in rows if r['mode']==mode]
        g=defaultdict(list)
        for r in rr:g[r['seed'],r['map'],r['shock']].append(r)
        pairs=[(a,b) for v in g.values() for a,b in combinations(v,2)]
        d={'mode':mode,'n':len(rr),'pairs':len(pairs)}
        d.update({k:round(mean(r[k] for r in rr),6) for k in rr[0] if k not in ('seed','salt') and isinstance(rr[0][k],(int,float))})
        d.update(recipe_tv=round(mean(tv(json.loads(a['actor0mix']),json.loads(b['actor0mix'])) for a,b in pairs),6),
                 asset_tv=round(mean(tv(json.loads(a['actor0assets']),json.loads(b['actor0assets'])) for a,b in pairs),6),
                 score_delta=round(mean(abs(a['actor0']-b['actor0']) for a,b in pairs),6),
                 knowledge_delta=round(mean(len(set(json.loads(a['actor0know']))^set(json.loads(b['actor0know']))) for a,b in pairs),6))
        out.append(d)
    return out

def main():
    # 7 modes x 2 map types x 2 matched roles/seeds x 3 offer salts = 84.
    # Fixed 22 phases avoids endgame timing affecting replay comparison.
    jobs=list(cart((31,34),('frontier','developed'),M,('none',),(22,),(0,1,2)))
    print('jobs',len(jobs),flush=True)
    root=Path(__file__).parent
    rows=[]
    with ProcessPoolExecutor(max_workers=4) as pool:
        for x in pool.map(execute2,jobs,chunksize=1):
            rows.append(x)
            if len(rows)%14==0:print('done',len(rows),flush=True)
    for filename,rs in [('acquisition_raw.csv',rows),('acquisition_summary.csv',summarize(rows))]:
        with open(root/filename,'w',newline='') as f:
            w=csv.DictWriter(f,fieldnames=list(rs[0]));w.writeheader();w.writerows(rs)
if __name__=='__main__':main()
