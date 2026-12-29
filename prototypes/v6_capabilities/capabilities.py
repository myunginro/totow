"""Integrated simultaneous capability, scheduling, sector capacity and R&D lab.
No new VP, currency, output or card-chain effects. Experimental fictional game.
"""
from pathlib import Path
import sys, math, random
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_cards'))
from cards import *

SECTORS=('heavy','light','naval','agrarian','civil','rd')
@dataclass(frozen=True)
class Capability:
    name:str; family:str; kind:str; item:str=''; tier:int=1
CAT=(
 Capability('Heavy process','heavy','industry','heavy'),
 Capability('Motor process','light','industry','motor'),
 Capability('Agro process','agrarian','industry','agro'),
 Capability('Precision tools','heavy','industry','precision',2),
 Capability('Modular process','light','industry','modular',2),
 Capability('Bioprocess','agrarian','industry','bioprocess',2),
 Capability('Rail corridor','civil','link'),
 Capability('Distributed depot','civil','warehouse'),
 Capability('Mining complex','heavy','extract','ore'),
 Capability('Oilfield complex','heavy','extract','oil'),
 Capability('Agricultural improvement','agrarian','extract','food'),
 Capability('Port corridor','naval','link'),
 Capability('Commercial district','naval','office'),
)
BUILD={'industry','extract','link','warehouse','repair','office','fort','rebuild'}
@dataclass(frozen=True)
class Rules:
    architecture:str='G' # C2=one active job/blueprint, A2=hand, G=permanent reusable
    capacity:str='generic' # generic, soft (.4 typed), hard (.8 typed), science (.4 typed incl R&D)
    acquisition:str='paid' # free, paid (directed), uncertain (paid directional discovery)
    schedule:bool=True
    typed:float=-1.
    rd_cost:float=2.4
    rd_time:int=2
    hand:int=3
    upgrade:bool=False
    policy:str='balanced'
    retrofit:bool=True
    rd_period:int=2
    major_only:bool=False
    implicit_retrofit:bool=False
    # R&D policy must trade off real investments, not free score incentive.
    rd_bias:float=0.
    def __post_init__(self):
        assert self.rd_cost>0 and self.rd_time>=1 and self.hand>=1 and self.rd_period>=1
        assert self.capacity in ('generic','soft','hard','science','elastic','elastic_science','expertise')
        assert self.typed==-1 or 0<=self.typed<=1
@dataclass
class Job:
    action:Action; capability:int; started:int; duration:int; total:float
    paid:float; ticks:int; sector:str; research:bool=False
    # Capability -1 denotes ordinary work. Research refers to a target capability.

def mix(s,i,e,rules):
    """Partition same gross capacity; actual output not installed nameplate.
    Civil baseline = working population, agriculture = productive food,
    naval proxy = coastal working links/shops (not yet actual shipyards).
    R&D uses population and advanced industrial practice; no science points.
    """
    d=e['by'][i];gross=d['capacity'];w=Counter({k:.07 for k in SECTORS})
    sites=E.owner_sites(s.w,i)
    for t in sites:
        q=E.condition(t)*t.will
        w['civil']+=.40*t.population*q+.18*t.link*q
        w['naval']+=.30*t.link*q*int(t.coast)+.10*t.population*q*int(t.coast)
        w['agrarian']+=.18*t.extraction['food']*t.geology['food']*q
        w['rd']+=.09*t.population*q
    for g in e['groups'].values():
        if g.key[0]!=i:continue
        for k,v in g.recipe_output.items():
            sector={'heavy':'heavy','precision':'heavy','agro':'agrarian','bioprocess':'agrarian','motor':'light','modular':'light','standard':'light'}.get(k,'light')
            w[sector]+=2.3*v
            if k in FAMILIES:w['rd']+=.15*v
    if rules.capacity not in ('science','elastic_science'):w['rd']=0.
    share=rules.typed if rules.typed>=0 else {'generic':0.,'soft':.4,'hard':.8,'science':.4,'elastic':.6,'elastic_science':.6,'expertise':0.}[rules.capacity]
    if rules.capacity=='generic':share=0.
    z=sum(w.values())
    out={k:gross*share*w[k]/z for k in SECTORS};out['flex']=gross*(1-share)
    assert abs(sum(out.values())-gross)<1e-6
    return out

@dataclass
class Wallet:
    left:dict
    conversion:float=0.
    def quote(self,sector,cost,procure=0.):
        """Same type + fungible only. Procurement covers actual national deficit
        only; it cannot magically turn unused shipyards into agricultural labor."""
        cost=max(0.,cost);b=self.left.copy()
        n=min(b.get(sector,0.),cost) if sector!='flex' else 0.
        if sector!='flex':b[sector]-=n
        need=cost-n;flex=min(b['flex'],need);b['flex']-=flex;need-=flex
        # Generic cross-sector work (tactical orders etc.) can use all remaining
        # capacity proportionally; it isn't an industrial production specialization.
        if sector=='flex' and need>EPS:
            t=sum(v for k,v in b.items() if k!='flex')
            used=min(t,need)
            if t>EPS:
                for k in b:
                    if k!='flex':b[k]*=(1-used/t)
            need-=used
        waste=0.
        if self.conversion and need>EPS:
            pool=sum(b.values());take=min(pool,need*(1+self.conversion))
            if pool>EPS:
                for k in b:b[k]*=(1-take/pool)
            served=take/(1+self.conversion);need-=served;waste=take-served
        extra=max(0.,need)
        if extra>procure+EPS or (extra>EPS and sum(b.values())>EPS):return None
        return b,extra,waste
    def pay(self,q):self.left=q[0]

def sector(a,s):
    if a.kind=='research-cap':return 'rd'
    if a.kind in ('industry','retrofit'):
        return {'heavy':'heavy','precision':'heavy','agro':'agrarian','bioprocess':'agrarian'}.get(a.item,'light')
    if a.kind=='extract':return 'agrarian' if a.item=='food' else 'heavy'
    if a.kind in ('link','warehouse','office','repair','rebuild','administer','fort') or a.kind in CLAIMS:
        return 'naval' if a.kind in ('link','office') and a.target>=0 and s.w.sites[a.target].coast else 'civil'
    if a.kind=='mobilize':return 'naval' if a.item in ('fleet','naval') else 'heavy' if a.item in ('armor','siege','guns','mobile') else 'light'
    if a.kind=='reinforce':
        u=s.next_unit_by_id(a.unit)
        return 'naval' if u and u.domain=='sea' else 'heavy' if u and u.kind in ('armor','siege','guns','mobile') else 'light'
    return 'flex'

class CapabilityGame(Reference):
    def __init__(self,c,w,rules):
        super().__init__(c,w);self.rules=rules
        self.known=[set((0,1,2)) if self.rule(i).architecture!='none' else set() for i in range(c.actors)]
        self.upgraded=[set() for _ in self.known];self.jobs=[[] for _ in self.known]
        self.rng=[random.Random((c.seed+7)*100003+i*7937) for i in range(c.actors)]
        self.draw=[[] for _ in self.known];self.discard=[[] for _ in self.known];self.hands=[[] for _ in self.known]
        self.stats_by=[Counter() for _ in self.known];self.uses=[Counter() for _ in self.known]
        self.audit=[];self.traces=[];self.rd_trace=[];self.opportunity=[];self.eligible_trace=[]
        self.last_plan={};self.free_offer={}
    def rule(self,i):return self.rules[i] if isinstance(self.rules,(tuple,list)) else self.rules
    def raw(self,i,e,r):
        # Existing knowledge service replaced, not stacked with card R&D.
        old=self.know.copy()
        try:
            self.know.update((i,k) for k in FAMILIES)
            return Reference.options(self,i,e,r)
        finally:self.know=old
    def offer_value(self,i,k,raw,e):
        cap=CAT[k];d=e['by'][i];role=self.c.roles[i];base=[a.value for a in raw if a.kind==cap.kind and (not cap.item or a.item==cap.item)]
        # Predict fit from visible geography and material balance, not future RNG.
        fit=max(base,default=.6)
        if cap.kind=='industry':
            rec=E.recipes(self.w.rules)[cap.item]
            fit+=sum(min(2.,d['short'][p])*(E.recipes(self.w.rules)['standard'][p]-rec[p]) for p in GOODS)
            fit+=.25*(role=='industrial')
        if cap.kind=='extract':fit+=.65*min(2.,d['short'][cap.item])
        if cap.family in ('naval','civil'):fit+=.45*(role in ('commercial','expansion'))
        if cap.family=='naval' and not any(t.coast for t in E.owner_sites(self.w,i)):fit-=1.5
        # modest preference for unrepresented family, not a compulsory tech tree
        fit+=.35*(cap.family not in {CAT[x].family for x in self.known[i]})
        return fit
    def candidates_for_rd(self,i,raw,e,r):
        ru=self.rule(i);busy={j.capability for j in self.jobs[i] if j.research}
        unknown=[k for k in range(len(CAT)) if k not in self.known[i] and k not in busy]
        upgrades=[k for k in sorted(self.known[i]) if ru.upgrade and k not in self.upgraded[i] and k not in busy]
        if ru.acquisition=='free':
            return []
        if ru.architecture=='none' or r>self.c.rounds-ru.rd_time-3 or r%ru.rd_period!=1%ru.rd_period:return []
        if len(busy)>=1:return []
        cap=self.w.nations[i].capital
        if cap not in e['keys'] or self.w.sites[cap].owner!=i or not E.active(self.w.sites[cap]):return []
        pool=unknown+upgrades
        if ru.acquisition=='uncertain':
            # One randomly offered candidate per sector (choose direction);
            # offers known before planning, paid research, no hidden reroll.
            pool=[self.rng[i].choice(q) for fam in SECTORS if (q:=[k for k in pool if CAT[k].family==fam])]
        out=[]
        for k in pool:
            value=.8+.60*self.offer_value(i,k,raw,e)+ru.rd_bias
            if k in self.known[i]:value-=.7
            if ru.policy=='exploit' and CAT[k].family in ('heavy','light'):value+=.7
            out.append((Action(value,ru.rd_cost,.7,'research-cap',cap,str(k)),k))
        return out
    def refresh(self,i,raw,e,r):
        ru=self.rule(i)
        if ru.architecture=='none':return
        if ru.acquisition=='free' and (r-1)%ru.rd_period==0:
            pool=[k for k in range(len(CAT)) if k not in self.known[i]]
            if pool:
                offers=self.rng[i].sample(pool,min(3,len(pool)));k=max(offers,key=lambda k:(self.offer_value(i,k,raw,e),-k))
                self.known[i].add(k);self.stats_by[i]['acquired']+=1
        if ru.architecture=='A2':
            self.discard[i].extend(self.hands[i]);self.hands[i]=[]
            present=set(self.draw[i]+self.discard[i]);self.discard[i].extend(sorted(self.known[i]-present))
            while len(self.hands[i])<min(ru.hand,len(self.known[i])):
                if not self.draw[i]:
                    # do not draw twice from same phase
                    self.draw[i]=self.discard[i];self.discard[i]=[];self.rng[i].shuffle(self.draw[i])
                self.hands[i].append(self.draw[i].pop())
            assert len(set(self.hands[i]+self.draw[i]+self.discard[i]))==len(self.known[i])
    def eligible(self,i):
        ru=self.rule(i);known=self.hands[i] if ru.architecture=='A2' else self.known[i]
        busy={j.capability for j in self.jobs[i] if not j.research}
        return set(known)-busy if ru.architecture=='C2' else set(known)
    def retrofit_counts(self,i,t):
        counts=Counter(t.recipes)
        if self.rule(i).implicit_retrofit:counts['standard']+=t.factories-sum(counts.values())
        return counts
    def valid(self,i,j,raw,r):
        t=self.w.sites[j.action.target]
        if t.owner!=i or (not E.active(t) and j.action.kind!='administer'):return False
        if E.condition(t)<.2:return False
        if j.research:return True
        if j.action.kind=='retrofit':return t.factories>0 and not t.pending and any(k!=j.action.item and n>0 for k,n in self.retrofit_counts(i,t).items())
        a=j.action;cp=CAT[j.capability] if j.capability>=0 else None
        if a.kind=='industry':return t.factories<3 and not t.pending
        if a.kind=='extract':return t.extraction[a.item]<(1.-EPS)
        if a.kind in ('link','warehouse','fort'):return getattr(t,a.kind)<2
        if a.kind=='office':return self.office[t.id]<2
        if a.kind in ('repair','rebuild'):return t.damage>.01
        return any(self.key_action(x)==self.key_action(a) for x in raw)
    def duration(self,a,ru,rd=False,k=-1):
        if rd:return ru.rd_time
        if not ru.schedule:return 1
        if ru.major_only and a.kind not in ('industry','retrofit') and k<0:return 1
        # common timing applied to basic and specialist projects; direct
        # recruitment/operations/claims retain native delivery timing.
        return 2 if a.kind in BUILD or a.kind=='retrofit' else 1
    def variants(self,i,raw,e,r,eligible):
        ru=self.rule(i);out=[]
        for a in raw:
            if a.kind=='industry' and a.item!='standard' and ru.architecture!='none':continue
            if a.kind=='industry' and a.item in FAMILIES:continue
            out.append((a,-1,False))
        if ru.architecture=='none':return out
        for k in sorted(eligible):
            cp=CAT[k]
            for a in raw:
                if a.kind!=cp.kind or cp.item and a.item!=cp.item:continue
                t=self.w.sites[a.target]
                if cp.name=='Port corridor' and not t.coast:continue
                if cp.name=='Rail corridor' and t.coast:continue
                if cp.kind=='industry':
                    out.append((replace(a,cost=a.cost*(.93 if k in self.upgraded[i] else 1.)),k,False))
                else:
                    # Bulk projects are a different physical scope: two
                    # increments, where both fit the actual site ceiling.
                    limit=1. if cp.kind=='extract' else 2
                    existing=t.extraction[a.item] if cp.kind=='extract' else self.office[t.id] if cp.kind=='office' else getattr(t,cp.kind)
                    extra=.60 if cp.kind=='extract' else 2
                    if existing+extra>limit+EPS:continue
                    out.append((replace(a,cost=a.cost*(1.58 if k not in self.upgraded[i] else 1.48),cash=a.cash*1.5,value=a.value*1.27),k,False))
            if ru.retrofit and cp.kind=='industry':
                for t in E.owner_sites(self.w,i):
                    if t.pending or not t.factories or not any(n>0 and p!=cp.item for p,n in self.retrofit_counts(i,t).items()):continue
                    g=e['groups'][e['keys'][t.id]];old=max((p for p,n in self.retrofit_counts(i,t).items() if n>0 and p!=cp.item),key=lambda p:sum(E.recipes(self.w.rules)[p][q]*e['by'][i]['short'][q] for q in GOODS))
                    old_rec=E.recipes(self.w.rules)[old];new=E.recipes(self.w.rules)[cp.item]
                    # Advantage under actual shortage. No extra factory or output.
                    diff=sum((old_rec[p]-new[p])*(min(2.5,e['by'][i]['short'][p])+.4*max(0,g.demand[p]-g.got[p])) for p in GOODS)
                    if diff>.18:out.append((Action(1.1+1.6*diff,2.3,.65,'retrofit',t.id,cp.item),k,False))
        return out
    def _plan(self,i,e,r,raw):
        ru=self.rule(i);st=self.stats_by[i];cap=mix(self,i,e,ru);wallet=Wallet(cap.copy(),.30 if ru.capacity.startswith('elastic') else 0.);cash=self.w.nations[i].gold
        paid=0.;pre_cash=0.;procure=0.;done=[];keep=[];finished=set()
        # Credit completed R&D only after all plans lock. No same-phase use.
        self.refresh(i,raw,e,r)
        for j in self.jobs[i]:
            if not self.valid(i,j,raw,r):
                st['lost_rd' if j.research else 'lost']+=1;continue
            due=min(j.total-j.paid,j.total/j.duration);q=wallet.quote(j.sector,due)
            if q is None:
                st['paused_rd' if j.research else 'paused']+=1;keep.append(j);continue
            wallet.pay(q);paid+=due+q[2];st['conversion']+=q[2];j.paid+=due;j.ticks+=1
            if j.research:st['rd_spent']+=due
            if j.ticks>=j.duration:
                assert abs(j.paid-j.total)<1e-6
                done.append(j)
                if not j.research:finished.add(j.capability)
            else:keep.append(j)
        self.jobs[i]=keep
        eligible=self.eligible(i)-finished if ru.architecture=='C2' else self.eligible(i)
        variants=self.variants(i,raw,e,r,eligible)
        variants += [(a,k,True) for a,k in self.candidates_for_rd(i,raw,e,r) if k not in {j.capability for j in done if j.research}]
        if ru.capacity=='expertise':
            spec=mix(self,i,e,replace(ru,capacity='soft',typed=1.))
            # Bounded single-pool efficiency; no additional sector currencies.
            # Strong sector can be 15% cheaper, weak 10% dearer.
            gross=sum(spec.values())
            adjusted=[]
            for a,k,rd in variants:
                sec=sector(a,self)
                factor=max(.85,min(1.10,1.10-.75*spec.get(sec,0.)/max(EPS,gross))) if sec not in ('flex','rd') and not rd else 1.
                adjusted.append((replace(a,cost=a.cost*factor),k,rd))
            variants=adjusted
        st['options']+=len(variants);st['visible']+=len(eligible)
        st['dead']+=sum(not any(k==x and not rd for _,k,rd in variants) for x in eligible)
        st['phase']+=1;st['gross']+=sum(cap.values());st['committed']+=paid
        chosen=[];starts=[];keys=set();sites=set();units=set();claims=set();used=set()
        for j in keep+done:
            if j.research:continue
            a=j.action;keys.add(self.key_action(a));sites.add(('industry' if a.kind=='retrofit' else a.kind,a.target))
        pending=sum(p.actor==i for p in self.deliveries);national=0;rd_started=bool(any(j.research for j in keep+done));blocked=set()
        for _ in range(self.c.slots+len(self.alive(i))):
            best=None
            for a,k,rd in variants:
                sk=('industry' if a.kind=='retrofit' else a.kind,a.target)
                if a.kind not in OPERATIONS and national>=self.c.slots:continue
                if a.unit>=0 and a.unit in units:continue
                if a.kind in OPERATIONS and a.unit<0:continue
                if self.key_action(a) in keys:continue
                if a.kind in BUILD|{'retrofit','administer'} and sk in sites:continue
                if a.kind in CLAIMS and (len(claims)>=self.c.expansion_slots or a.target in claims):continue
                if a.kind in ('mobilize','reinforce') and pending>=2:continue
                if rd and rd_started:continue
                if k>=0 and not rd and ru.architecture in ('A2','C2') and k in used:continue
                dur=self.duration(a,ru,rd,k)
                if dur>1 and r+dur-1>=self.c.rounds:continue
                first=a.cost/dur;sec=sector(a,self)
                if sec=='rd' and ru.capacity not in ('science','elastic_science'):sec='flex'
                if rd:sec='rd' if ru.capacity in ('science','elastic_science') else 'flex'
                q=wallet.quote(sec,first,1.5-procure if dur==1 and not rd and k<0 else 0.)
                if q is None:
                    if sum(wallet.left.values())+EPS>=first:blocked.add((a.kind,a.target,k,rd))
                    continue
                extra=q[1]
                if a.cash+a.bid+2*extra>cash+EPS:continue
                # No arbitrary reward for smoothing or playing cards.
                value=a.value-.16*(a.cost+q[2])-.23*(a.cash+a.bid)-.10*(dur-1)-.4*extra
                if ru.policy=='exploit' and a.kind in ('industry','extract'):value+=.5
                tie=(value,-a.target,a.kind,a.item,-a.unit,-k)
                if best is None or tie>best[0]:best=(tie,a,k,rd,dur,first,sec,q)
            if best is None or best[0][0]<.4:break
            _,a,k,rd,dur,first,sec,q=best;wallet.pay(q);extra=q[1];procure+=extra;paid+=q[2];st['conversion']+=q[2]
            cash-=a.cash+a.bid+2*extra;keys.add(self.key_action(a));sites.add(('industry' if a.kind=='retrofit' else a.kind,a.target))
            if a.unit>=0:units.add(a.unit)
            if a.kind not in OPERATIONS:national+=1
            if a.kind in CLAIMS:claims.add(a.target)
            if a.kind in ('mobilize','reinforce'):pending+=1
            if rd:rd_started=True
            if k>=0 and not rd:used.add(k)
            if dur>1 or rd or k>=0:
                assert extra<EPS
                paid+=first;pre_cash+=a.cash+a.bid
                j=Job(a,k,r,dur,a.cost,first,1,sec,rd)
                if dur==1:done.append(j)
                else:starts.append(j)
                st['rd_started' if rd else 'project_started']+=1
                if rd:st['rd_spent']+=first;self.rd_trace.append((r,i,k,'started',first))
                elif k>=0:st['card_started']+=1;self.uses[i][CAT[k].family]+=1
            else:chosen.append(a)
            st['spend_'+sec]+=first
        st['blocked_sector']+=len(blocked);st['selected']+=len(chosen)+len(starts)+sum(j.started==r for j in done);st['idle']+=sum(wallet.left.values())
        st['typed_idle']+=sum(v for k,v in wallet.left.items() if k!='flex')
        st['typed_total']+=sum(v for k,v in cap.items() if k!='flex')
        st['unfinished']+=len(starts)+len(keep)
        assert national<=self.c.slots
        assert paid+sum(a.cost for a in chosen)<=sum(cap.values())+procure+1e-6
        assert pre_cash+sum(a.cash+a.bid for a in chosen)+2*procure<=self.w.nations[i].gold+1e-6
        self.audit.append(dict(i=i,r=r,gross=sum(cap.values()),paid=paid,direct=sum(a.cost for a in chosen),procure=procure,idle=sum(wallet.left.values()),typed=sum(v for k,v in cap.items() if k!='flex'),typed_idle=sum(v for k,v in wallet.left.items() if k!='flex'),national=national))
        self.opportunity.append((i,r,len(variants),len(eligible),len(blocked)))
        self.traces.append((r,i,[(a.kind,a.target,a.item) for a in chosen],[(j.action.kind,j.action.target,j.capability,j.paid) for j in starts],[(j.action.kind,j.action.target,j.capability) for j in done]))
        return chosen,starts,done,paid,pre_cash
    def resolve_orders(self,e,r):
        raw=[self.raw(i,e,r) for i in range(self.c.actors)]
        full=[self._plan(i,e,r,raw[i]) for i in range(self.c.actors)]
        ee=dict(e);ee['by']=[dict(d) for d in e['by']]
        plans=[];effects=[]
        for i,(chosen,starts,done,paid,cash) in enumerate(full):
            st=self.stats_by[i];self.jobs[i].extend(starts);self.w.nations[i].gold-=cash;ee['by'][i]['capacity']-=paid
            for j in done:
                if j.research:
                    effects.append((i,j,None));continue
                if j.action.kind=='retrofit':
                    effects.append((i,j,None));continue
                a=j.action
                if j.capability>=0 and CAT[j.capability].kind!='industry':
                    t=self.w.sites[a.target];before=t.extraction[a.item] if a.kind=='extract' else self.office[t.id] if a.kind=='office' else getattr(t,a.kind)
                    effects.append((i,j,before))
                else:st['project_completed']+=1;st['card_completed']+=int(j.capability>=0)
                chosen.append(replace(a,cost=0.,cash=0.,bid=0.))
            rem=ee['by'][i]['capacity'];gold=self.w.nations[i].gold;procure=0.
            for a in chosen:
                extra=max(0.,a.cost-rem);rem=max(0.,rem-a.cost);gold-=a.cash+a.bid+2*extra;procure+=extra
            assert gold>=-EPS and procure<=1.5+EPS
            plans.append((chosen,rem,gold,procure))
        orig=self.choose;self.choose=lambda i,e,r:plans[i]
        try:Reference.resolve_orders(self,ee,r)
        finally:self.choose=orig
        # Only after ordinary simultaneous resolution. Failed or captured
        # project loses paid effort. No new actions, or secondary turn.
        for i,j,before in effects:
            st=self.stats_by[i];a=j.action;t=self.w.sites[a.target]
            if t.owner!=i or not E.active(t):st['lost_rd' if j.research else 'lost']+=1;continue
            if j.research:
                if j.capability in self.known[i]:
                    assert j.capability not in self.upgraded[i];self.upgraded[i].add(j.capability);st['upgraded']+=1
                else:self.known[i].add(j.capability);st['acquired']+=1
                st['rd_completed']+=1;self.rd_trace.append((r,i,j.capability,'complete',j.total));continue
            if a.kind=='retrofit':
                if t.pending or not t.factories:st['lost']+=1;continue
                counts=self.retrofit_counts(i,t);options=[k for k,n in counts.items() if n>0 and k!=a.item]
                if not options:st['lost']+=1;continue
                old=max(options,key=lambda k:sum(E.recipes(self.w.rules)[k][p]*e['by'][i]['short'][p] for p in GOODS))
                count=sum(counts.values());counts[old]-=1;counts[a.item]+=1;t.recipes=dict(counts)
                assert sum(t.recipes.values())==count and count<=t.factories
                st['retrofit']+=1
            elif a.kind=='extract':
                if t.extraction[a.item]+EPS<before+.3:st['lost']+=1;continue
                t.extraction[a.item]=min(1.,before+.6)
            elif a.kind=='office':
                if self.office[t.id]!=before+1:st['lost']+=1;continue
                self.office[t.id]=min(2,before+2)
            else:
                if getattr(t,a.kind)!=before+1:st['lost']+=1;continue
                setattr(t,a.kind,min(2,before+2))
            st['project_completed']+=1;st['card_completed']+=1
