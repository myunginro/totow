"""Two provisional integrated end-to-end candidates. Fictional game design.
Per-element strength in the inherited paid formation budget; not an
individual human casualty model or a separate equipment economy.
"""
from integrated_model import *
from formation import TYPES
@dataclass
class Element:
    kind:str
    share:float
    strength:float  # paid budget-equivalent mass; cost weight applied in comp

class Candidate(IntegratedModel):
    def __init__(self,*a,model='A',roster=True,politics=True,**kw):
        self.model=model;self.roster=roster;self.domestic=politics
        self.elements={};self.roster_in=Counter();self.roster_loss=Counter();self.roster_events=[]
        self.attackers=set();self.current_round=1;self.domestic_facts=[];self.secure_log=[]
        super().__init__(*a,**kw)
        # Existing purpose-specific institutions (no new currency); use
        # inherited service implementation and re-evaluate alignment.
        if politics:
            self.c=replace(self.c,expertise='specialized',services='targeted',investment='adaptive')
        self.secured_history=[]
    def spawn(self,owner,kind,site,size,r):
        u=super().spawn(owner,kind,site,size,r)
        if self.roster:
            shares={'fleet':1.} if u.domain=='sea' else {k:v*TYPES[k][5] for k,v in self.compositions[u.id].items()}
            total=sum(shares.values());assert total>0
            # Split each component into persistent elements, with finite
            # strength. Their budget shares sum to one formation.
            es=[]
            for k,v in sorted(shares.items()):
                n=max(1,int(round(4*v/total)))
                es += [Element(k,v/total/n,size*v/total/n) for _ in range(n)]
            self.elements[u.id]=es;self.roster_in[owner]+=size
            self.roster_events.append((r,u.id,'spawn',size))
        return u
    def reconcile(self,u):
        if not self.roster:return
        es=self.elements[u.id];old=sum(x.strength for x in es);target=max(0,u.size)
        if target<=.2:
            target=0.;u.size=0.
        delta=target-old
        if abs(delta)<1e-9:return
        if delta<0:
            left=-delta
            # Exposure differs by component and operation. Preserve total
            # parent casualty budget; shift its allocation across elements.
            # Artillery partially screened, front-line rifle/engineer/cavalry
            # bear more pressure. Naval formation remains a single element.
            weights={'rifle':1.15,'engineer':1.12,'cavalry':1.15,'artillery':.65,
                     'armor':1.10 if u.id in self.attackers else .8,
                     'mechanized':1.10,'fleet':1.}
            while left>1e-9:
                den=sum(x.strength*weights[x.kind] for x in es)
                if den<=EPS:break
                take=left;actual=0.
                for x in es:
                    loss=min(x.strength,take*x.strength*weights[x.kind]/den)
                    x.strength-=loss;actual+=loss
                if actual<=1e-10:break
                left-=actual
            assert abs(sum(x.strength for x in es)-target)<1e-6
            self.roster_loss[u.owner]+=-delta;self.roster_events.append((self.current_round,u.id,'loss',-delta))
        else:
            # Incoming paid reinforcing delivery rebuilds missing component
            # strength toward intended mix. No instant healing from time.
            need=[max(0,target*x.share-x.strength) for x in es];den=sum(need)
            assert den+EPS>=delta
            for x,n in zip(es,need):x.strength+=delta*n/max(EPS,den)
            self.roster_in[u.owner]+=delta;self.roster_events.append((self.current_round,u.id,'reinforcement',delta))
    def comp(self,u):
        if not self.roster or u.id not in self.elements:return super().comp(u)
        self.reconcile(u);out=Counter()
        for x in self.elements[u.id]:
            if x.kind in TYPES:out[x.kind]+=x.strength/TYPES[x.kind][5]
        return dict(out)
    def roster_audit(self):
        if not self.roster:return 0.
        for u in self.units:self.reconcile(u)
        residual=0.
        for i in range(self.c.actors):
            mass=sum(x.strength for u in self.units if u.owner==i for x in self.elements[u.id])
            residual=max(residual,abs(self.roster_in[i]-self.roster_loss[i]-mass))
        assert residual<1e-6
        self.sync_forces();return residual
    def local_battle(self,i,j,units,e,r,rng):
        self.attackers={u.id for u in units}
        try:super().local_battle(i,j,units,e,r,rng)
        finally:
            self.roster_audit();self.attackers=set()
    def connected(self,owner,target,r,transit=False):
        # Secured integration B: a contested occupied target cannot become
        # a mature province from the passage of time alone. Repair/defense
        # remain direct; established isolated sites still produce locally.
        if self.model=='B' and self.w.sites[target].integration>0:
            if self.held(target) or self.w.sites[target].damage>.65:return False
        return super().connected(owner,target,r,transit)
    def tick(self,r):
        self.current_round=r
        super().tick(r)
        self.roster_audit()
    def resolve_orders(self,e,r):
        before={id(x) for x in self.deliveries}
        super().resolve_orders(e,r)
        self.roster_audit()
        if self.domestic:
            # Low will creates delay, not random denial or a cost multiplier.
            # Includes food hardship and actual realized losses via inherited
            # will recurrence. No pay-to-reset morale action.
            for x in self.deliveries:
                if id(x) not in before and x.unit<0 and self.will[x.actor]<.55:
                    x.remaining+=1;self.stats['will_muster_delays']+=1
    def alignments(self,i,e):
        d=e['by'][i];land,industry=super().alignment(i,e)
        # Derived from actual welfare/operations; no standalone tracks.
        home=E.owner_sites(self.w,i);civic=.5*d['food']+.5*mean([t.will for t in home] or [.4])
        commercial=min(1.,.4+.2*d['partners']+.15*sum(d['exports'].values()))
        military=max(0.,min(1.,.6*self.will[i]+.4*min(1.,d['ready'])))
        return dict(land=land,industry=industry,civic=civic,commercial=commercial,military=military)
    def efficiency(self,i,domain,e,r):
        if not self.domestic:return super().efficiency(i,domain,e,r)
        inst=self.institutions.get((i,domain))
        if not inst or not self.institution_ready(i,domain,r):return 0.
        t=self.w.sites[inst[0]]
        if E.condition(t)<.3:return 0.
        a=self.alignments(i,e)
        support={'military':.5*a['military']+.5*a['land'],
                 'civil':.5*a['land']+.5*a['civic'],
                 'logistics':.5*a['industry']+.5*a['commercial'],
                 'commercial':a['commercial']}.get(domain,a['civic'])
        return (.08+.20*support)*min(1.,.5+.1*self.evidence[i,domain])
    def apply_politics(self,e,r):
        super().apply_politics(e,r)
        if self.domestic:self.domestic_facts.append((r,[self.alignments(i,e) for i in range(self.c.actors)]))
    def evaluate_standing(self,e,r):
        super().evaluate_standing(e,r)
        self.roster_audit()
        if self.model!='B':return e
        # Secure value in inhabited, functioning provinces instead of flat
        # territory trophies. Local industry remains valuable despite lack
        # of capital connection, as long as it actually operates.
        scores=[]
        for i,d in enumerate(e['by']):
            part=self.standing_parts[-self.c.actors+i]
            own=[t for t in self.w.sites if t.owner==i and E.active(t) and t.id in e['keys']]
            popref=max(.1,mean(t.population for t in self.w.sites))
            town=sum(min(1.5,t.population/popref)*e['groups'][e['keys'][t.id]].food*E.condition(t) for t in own)
            regions=Counter(t.region for t in own);allregs=Counter(t.region for t in self.w.sites)
            secure=sum(v==allregs[k] and sum(t.region==k and (t.factories-t.pending>0 or t.link>0) and E.condition(t)>=.45 for t in own)>=2 for k,v in regions.items())
            raw=part['useful']
            # Do not reward exports produced by deterioration of local demand
            # (first pilot pathology). Actual useful resources retained, but
            # productive settlement and mature regional contribution changed.
            score=.35*town+1.55*d['power']+.4*raw+.70*secure+part['active']+part['durable']
            scores.append(score)
            self.facts[-1]['actors'][i].update(secure_value=score,inhabited=town,secure_regions=secure)
        self.secured_history.append(scores)
        for i,d in enumerate(e['by']):
            score=min(scores[i],mean(s[i] for s in self.secured_history[-3:]))
            d['score']=score;self.w.nations[i].scores[-1]=score
            self.facts[-1]['actors'][i]['secure_score']=score
        self.secure_log.append((r,scores))
        return e

def candidate_game(j):
    seed,mp,model,roster,politics,firm,unified=j;n=F.SCENARIOS[mp][0]
    s=build(seed,mp,['A']*n,seed%4,'none',rounds=26,cls=Candidate,model=model,roster=roster,politics=politics,firm=firm,unified=unified)
    s.c=replace(s.c,end_mode='crisis')
    R.FinalCrisis=Collective if model=='B' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h);res=s.roster_audit()
    return dict(job=j,scores=z['scores'],winner=winner(z['scores']),length=len(h),crisis=cr.start,
      declarations=cr.declarations,stats=dict(s.stats),firm_log=s.firm_log,contracts=[vars(x) for x in s.contracts],
      specialties=[d for d in z['decisions'] if d['special']],subtypes=s.subtypes,
      roster_error=res,roster_in=dict(s.roster_in),roster_loss=dict(s.roster_loss),roster_events=s.roster_events,
      final_elements={u.id:dict(owner=u.owner,site=u.site,size=u.size,units=[vars(x) for x in s.elements.get(u.id,[])]) for u in s.units},
      domestic=s.domestic_facts,history=h,facts=s.facts,cap_error=z['cap_error'],stock_error=z['stock_error'])
if __name__=='__main__':
    js=[(seed,mp,model,roster,politics,firm,unified)
        for seed,mp in ((621,'developed'),(622,'island_asym'),(623,'maritime'),(624,'eight'))
        for model in ('A','B') for roster,politics,firm,unified in ((True,True,True,True),(False,True,True,True),(True,False,True,True),(True,True,False,True))]
    p=Path(__file__).parent
    with (p/'candidates.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
        for n,x in enumerate(pool.map(candidate_game,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(n,len(js),x['job'],flush=True)
