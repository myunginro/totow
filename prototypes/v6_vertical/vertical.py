"""V6 physical design families. Experimental, no production game edits.
Paid installations occupy sites, not national multiplier slots. All effects
feed existing commodity/route/industrial ledgers and apply after plan lock.
"""
from pathlib import Path
import sys,math,random
from contextlib import contextmanager
from dataclasses import dataclass,replace
from collections import Counter,defaultdict
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_decklab'))
import lab as L
import capabilities as C
import production as P
from lab import *
BASE=tuple(CAT)
@dataclass(frozen=True)
class Design:
    name:str; family:str; item:str; cost:float; cash:float; duration:int=2
    detail:str=''
DESIGNS=(
 Design('Precision workshop','heavy','tools',3.1,.9,2,'Works manufacture: use less paid capacity at a powered plant.'),
 Design('Equipment assembly line','light','assembly',3.0,.9,2,'Arms manufacture: lower paid capacity cost at a powered plant.'),
 Design('Irrigation works','agrarian','irrigation',2.5,.75,2,'Improve actual extraction of food from existing productive farmland.'),
 Design('Deep extraction works','heavy','drilling',3.0,.90,2,'Improve actual oil extraction at an existing producing site.'),
 Design('Ore beneficiation','heavy','oreworks',2.8,.8,2,'Improve existing ore extraction; no ore from empty land.'),
 Design('Rail freight terminal','civil','terminal',2.7,.85,2,'Increase capacity of adjacent land freight edges.'),
 Design('Port cargo terminal','naval','port',3.1,1.,2,'Increase capacity on adjacent sea freight edges.'),
 Design('Regional reserve depot','civil','depot',2.5,.8,2,'Expand local raw and manufactured reserve space.'),
 Design('Dry dock','naval','dock',3.5,1.1,3,'Reduce paid naval manufacture costs at an active coastal plant.'),
 Design('Settlement bureau','civil','bureau',2.4,.75,2,'Accelerate integration of one adjacent controlled territory per checkpoint.'),
 Design('Engineering institute','rd','institute',2.8,.9,2,'Allows paid R&D at a local institute; actual practice can lower cost.'),
)
CAT=BASE+tuple(Capability(x.name,x.family,'facility',x.item,2) for x in DESIGNS)
# Existing simulator uses module-level catalogue for R&D and paid completion.
# The old project options are kept separate below, never passed a facility action.
C.CAT=CAT;L.CAT=CAT;P.CAT=CAT
C.BUILD.add('facility') # shared planner's same-site lock and product credit
OLD_SECTOR=L.sector
def sector(a,s):
    if a.kind=='facility':return next(d.family if d.family!='rd' else 'civil' for d in DESIGNS if d.item==facility_item(a.item))
    return OLD_SECTOR(a,s)
L.sector=sector
OLD_PRODUCT=P.product
def product(a,s):
    p=OLD_PRODUCT(a,s)
    if a.kind in ('mobilize','reinforce') and a.target>=0:
        i=s.w.sites[a.target].owner
        if i>=0 and getattr(s.rule(i),'composition',False):
            kind=a.item if a.kind=='mobilize' else getattr(s.next_unit_by_id(a.unit),'kind','')
            if kind in ('armor','siege','guns','mobile'):return 'works'
    return p
L.product=product;P.product=product
IDS={d.item:len(BASE)+i for i,d in enumerate(DESIGNS)}
BY={d.item:d for d in DESIGNS}
def facility_item(item):return item.split('|')[0]
def anchor(item):return tuple(item.split('|')[1:]) if '|' in item else ()
@dataclass(frozen=True)
class VerticalRules(LabRules):
    catalogue:str='full' # full / legacy / ordinary
    slots_per_site:int=2
    strength:float=1.
    maintenance_cash:float=.10
    practice:float=0.
    family_gate:str='none' # none / local (exclude structural impossibility in draw)
    context_weight:float=1.
    asset_cost:float=1.
    asset_bias:float=0.
    rarity:bool=False
    bundles:bool=False
    bundle_cost:float=1.
    bundle_bias:float=.60
    composition:bool=False
    institute_service:bool=False
    prune_facilities:bool=False
    def __post_init__(self):
        super().__post_init__()
        assert self.catalogue in ('full','legacy','ordinary')
        assert self.slots_per_site in (1,2,3) and 0<=self.strength<=1.5 and self.maintenance_cash>=0 and self.asset_cost>=.65 and 0<=self.practice<=.35
        assert .7<=self.bundle_cost<=1.2 and 0<=self.bundle_bias<=1.
        assert self.family_gate in ('none','local') and 0<=self.context_weight<=3

def rules(mode='V',**kw):
    defaults=dict(output='split',major_only=True,implicit_retrofit=True,foundation=True,route_projects=True,trade_stock=True,lifecycle=mode)
    if mode=='V':defaults.update(retain=True,living=True,directed_rd=True)
    defaults.update(kw)
    return VerticalRules(mode if mode in ('A2','C2','none') else 'G','elastic',**defaults)

class VerticalGame(LabGame):
    def __init__(self,c,w,ru,shock='none',trace=False,deck_salt=0):
        super().__init__(c,w,ru,'none' if shock in ('port','damage','trade') else shock,trace,deck_salt)
        self.scenario=shock;self.installations={t.id:set() for t in w.sites};self.operating=set()
        self.paid_assets=Counter();self.operated=Counter();self.asset_effect=Counter();self.asset_loss=Counter()
        self.asset_spend=Counter();self.facility_finished=[];self.facility_started=Counter();self.asset_options=Counter()
        self.asset_practice=defaultdict(Counter);self.asset_history=[];self.facility_trace=[];self.temp_used=Counter()
        self._facility_options={};self._facility_round=-1;self._old_cut=None
        self.last_asset={};self.last_forecast={};self.metric_rows=[];self.base_edges={}
        for i in range(c.actors):
            if self.rule(i).catalogue!='full':self.known[i].intersection_update(range(len(BASE)))
        # No free installations in any mode.
    def catalog(self,i):
        return set(range(len(CAT) if self.rule(i).catalogue=='full' else len(BASE)))
    def working(self,t,item):
        return E.active(t) and E.condition(t)>.32 and self.prereq(t,item) and (t.id,item) in self.operating
    def prereq(self,t,item):
        if item in ('tools','assembly','dock'):return t.factories>t.pending and (item!='dock' or t.coast and t.link>0)
        if item in ('irrigation','drilling','oreworks'):
            g={'irrigation':'food','drilling':'oil','oreworks':'ore'}[item]
            return t.geology[g]>.35 and t.extraction[g]>.10
        if item=='port':return t.coast and t.link>0 and any(self.w.edges[E.pair(t.id,j)][0]=='sea' for j in self.w.adj[t.id])
        if item=='terminal':return t.link>0 and any(self.w.edges[E.pair(t.id,j)][0]!='sea' for j in self.w.adj[t.id])
        if item=='depot':return t.warehouse>0
        if item=='bureau':return t.link>0
        if item=='institute':return t.factories>t.pending or t.population>=1
        return False
    def product_allowed(self,i,item):
        if not self.rule(i).prune_facilities:return True
        out=self.rule(i).output
        if item=='assembly':return out=='split'
        if item=='dock':return out in ('split','dual')
        if item=='institute':return self.rule(i).architecture!='none'
        return True
    def can_install(self,i,t,item):
        return self.product_allowed(i,item) and t.owner==i and E.active(t) and E.condition(t)>.32 and item not in self.installations[t.id] and len(self.installations[t.id])<self.rule(i).slots_per_site and self.prereq(t,item)
    def key_action(self,a):
        b=anchor(a.item) if a.kind=='facility' else ()
        if b:
            kind,item=b
            return (kind,a.target,'' if kind in ('industry','extract') else item,a.unit)
        if a.kind in ('industry','retrofit','extract'):return ('industry' if a.kind=='retrofit' else a.kind,a.target,'',a.unit)
        return super().key_action(a)
    def bundle_legal(self,i,t,item):
        f=facility_item(item);b=anchor(item)
        if not b:return self.can_install(i,t,f)
        if not self.product_allowed(i,f) or t.owner!=i or not E.active(t) or E.condition(t)<=.32 or f in self.installations[t.id] or len(self.installations[t.id])>=self.rule(i).slots_per_site:return False
        kind,p=b
        if kind=='industry':
            return t.factories<3 and not t.pending and (f!='dock' or t.coast and t.link>0)
        if kind=='extract':return t.geology[p]>.35 and t.extraction[p]<1-EPS
        if kind=='link':
            return t.link<2 and (f!='port' or t.coast and any(self.w.edges[E.pair(t.id,j)][0]=='sea' for j in self.w.adj[t.id])) and (f!='terminal' or any(self.w.edges[E.pair(t.id,j)][0]!='sea' for j in self.w.adj[t.id]))
        if kind=='warehouse':return t.warehouse<2
        return False
    def tick(self,r):
        owners=self.prior_owner.copy()
        super().tick(r)
        if self.scenario=='port' and r==9:
            self._old_cut=set(self.w.cut)
            self.w.cut.update(k for k,(kind,_) in self.w.edges.items() if kind=='sea' and any(self.w.sites[j].home==0 for j in k))
        if self.scenario=='port' and r==15 and self._old_cut is not None:self.w.cut=set(self._old_cut)
        if self.scenario=='damage' and r==9:
            for t in self.w.sites:
                if t.owner==0 and t.factories:t.damage=max(t.damage,.75)
        if self.scenario=='trade' and r==9:self.w.embargo.update(E.pair(0,j) for j in range(1,self.c.actors))
        if self.scenario=='trade' and r==15:self.w.embargo.difference_update(E.pair(0,j) for j in range(1,self.c.actors))
        self.operating=set();self._facility_options={};self._facility_round=r
        for t in sorted(self.w.sites,key=lambda t:t.id):
            if t.owner!=owners[t.id]:
                for item in sorted(self.installations[t.id]):self.asset_loss['captured']+=1
            if t.owner<0:
                self.asset_loss['abandoned']+=len(self.installations[t.id]);self.installations[t.id].clear();continue
            # Real recurring cash cost paid before the economic checkpoint.
            # Existing damage and disruption affect operation; no hidden HP pool.
            for item in sorted(self.installations[t.id]):
                if not E.active(t) or E.condition(t)<=.32 or not self.prereq(t,item):continue
                n=self.w.nations[t.owner];fee=self.rule(t.owner).maintenance_cash
                if n.gold+EPS<fee:continue
                n.gold-=fee;self.asset_spend['upkeep']+=fee;self.operating.add((t.id,item));self.operated[item]+=1
                self.asset_practice[t.owner][item]+=1
        # A paid bureau affects one actual adjacent already-owned integration
        # timer. No new claim, population, or instant capture.
        serviced=set()
        for sid,item in sorted(self.operating):
            if item!='bureau':continue
            t=self.w.sites[sid]
            opts=[self.w.sites[j] for j in self.w.adj[sid] if self.w.sites[j].owner==t.owner and self.w.sites[j].integration>0 and j not in serviced]
            if opts:
                q=min(opts,key=lambda x:(x.integration,x.id));q.integration=max(0,q.integration-1);serviced.add(q.id);self.asset_effect[item]+=1
        self.asset_history.append((r,dict(Counter(x for _,x in self.operating))))
    @contextmanager
    def economic_access(self,apply=False):
        # Alter only actual physical source rates, raw storage and edge
        # capacity during the existing conserved commodity solver.
        with super().economic_access(apply):
            restore={};edges=self.w.edge_factor.copy()
            if apply:
                self.base_edges=Counter()
                for (a,b),(kind,base) in self.w.edges.items():
                    x,y=self.w.sites[a],self.w.sites[b]
                    if not E.active(x) or not E.active(y):continue
                    ka,kb=self.key(self.w,x),self.key(self.w,y)
                    if ka!=kb:self.base_edges[E.pair(ka,kb)]+=E.edge_cap(self.w,a,b,kind,base)
            try:
                for sid,item in sorted(self.operating):
                    t=self.w.sites[sid];strength=self.rule(t.owner).strength
                    if not self.working(t,item):continue
                    if item in ('irrigation','drilling','oreworks'):
                        g={'irrigation':'food','drilling':'oil','oreworks':'ore'}[item]
                        old=t.extraction[g];restore[sid,item]=old
                        increase=min(.35*strength,old*.30*strength) # never produce at inactive extraction
                        t.extraction[g]=old+increase
                        if apply:self.asset_effect[item]+=increase*t.geology[g]*E.condition(t)*t.will
                    elif item in ('terminal','port'):
                        for j in self.w.adj[sid]:
                            k=E.pair(sid,j);kind=self.w.edges[k][0]
                            if (kind=='sea')!=(item=='port'):continue
                            self.w.edge_factor[k]=min(edges.get(k,1.)*(1+.40*strength),self.w.edge_factor.get(k,1.)+.20*strength*edges.get(k,1.))
                            if apply:self.asset_effect[item]+=max(0,self.w.edge_factor[k]-edges.get(k,1.))
                    elif item=='depot':
                        restore[sid,item]=t.warehouse;t.warehouse+=strength
                        if apply:self.asset_effect[item]+=strength*E.condition(t)
                yield
            finally:
                for (sid,item),value in restore.items():
                    t=self.w.sites[sid]
                    if item=='depot':t.warehouse=value
                    else:t.extraction[{'irrigation':'food','drilling':'oil','oreworks':'ore'}[item]]=value
                self.w.edge_factor=edges
    def room(self,t):
        base=super().room(t)
        if self.working(t,'depot'):
            # Add storage to total room, not above the actual current limit.
            ru=self.rule(t.owner)
            return max(0.,ru.buffer*(.45*t.factories+.8*(t.warehouse+ru.strength)+.25*t.link)*E.condition(t)-sum(self.bins[t.id].values()))
        return base
    def make_cost(self,i,t,p,e):
        base=super().make_cost(i,t,p,e)
        item={'works':'tools','arms':'assembly','naval':'dock'}[p]
        if self.working(t,item):return max(1.,base-.35*self.rule(i).strength)
        return base
    def limit_sites(self,i,e):
        base=super().limit_sites(i,e)
        # Throughput is already allocated from the actual powered factory.
        # Do not multiply a group's available industrial output.
        return base
    def logistics_service(self,e,r):
        before=self.consumed.copy()
        if any(self.rule(i).composition for i in range(self.c.actors)):self.composition_logistics(e,r)
        else:super().logistics_service(e,r)
        self.asset_effect['extra_freight_used']+=sum(max(0.,v-self.base_edges.get(k,v)) for k,v in e['edge_used'].items())
        for sid,item in self.operating:
            if item=='depot':
                t=self.w.sites[sid];self.asset_effect['extra_raw_stored']+=sum(max(0.,q-self.w.rules.reserves*t.warehouse*E.condition(t)) for q in t.stock.values())
        # Track actual delivered logistics at campaign level, rather than
        # treating an installation as supply or an automatic readiness bonus.
        self.asset_effect['delivered_equipment']+=sum((self.consumed-before).values())
    def plan_manufacturing(self,i,e,r,wallet,limit,reserved,orders,priority=False):
        before=len(orders)
        paid=super().plan_manufacturing(i,e,r,wallet,limit,reserved,orders,priority)
        for j,p,q,cost in orders[before:]:
            t=self.w.sites[j];base=super().make_cost(i,t,p,e)
            saving=q*max(0.,base-self.make_cost(i,t,p,e))
            if saving>EPS:
                self.asset_effect['kit_savings']+=saving;self.asset_effect['kits_specialized']+=q
                self.asset_effect[{'works':'tools','arms':'assembly','naval':'dock'}[p]+'_kits']+=q
        return paid
    def options_facilities(self,i,e,r):
        if i in self._facility_options:return self._facility_options[i]
        ru=self.rule(i);out=[];d=e['by'][i]
        if ru.catalogue=='legacy':return out
        busy={(j.action.target,j.action.item) for j in self.jobs[i] if j.action.kind=='facility'}
        # Target relevance based on actual production, shortages, geography and
        # observable use. No card play bonus in the policy.
        for t in E.owner_sites(self.w,i):
            g=e['groups'].get(e['keys'].get(t.id))
            if g is None:continue
            for x in DESIGNS:
                item=x.item
                if not self.can_install(i,t,item) or (t.id,item) in busy:continue
                value=0.;detail=0.
                if item in ('irrigation','drilling','oreworks'):
                    p={'irrigation':'food','drilling':'oil','oreworks':'ore'}[item]
                    detail=.30*t.extraction[p]*t.geology[p]*E.condition(t)*t.will
                    value=.9+detail*(1.4+.50*min(3.,d['short'][p]))
                    if d['surplus'][p]>1:value-=.4
                elif item in ('tools','assembly','dock'):
                    p={'tools':'works','assembly':'arms','dock':'naval'}[item]
                    units=sum(u.size for u in self.alive(i) if (u.domain=='sea')==(p=='naval'))
                    demand=1. if p=='works' else .4+.12*units
                    local=1.6*g.power*max(0,t.factories-t.pending)/max(1.,sum(max(0,s.factories-s.pending) for s in g.sites))
                    detail=min(demand,local)*.25
                    if ru.output!='split' and p=='arms' or ru.output not in ('split','dual') and p=='naval':detail=0.
                    value=.8+5*detail+.10*min(4.,units)
                elif item in ('terminal','port'):
                    edges=[E.pair(t.id,j) for j in self.w.adj[t.id] if (self.w.edges[E.pair(t.id,j)][0]=='sea')==(item=='port')]
                    detail=sum(e['edge_used'].get(E.pair(e['keys'].get(t.id,(-1,0)),e['keys'].get(j,(-2,0))),0.) for j in self.w.adj[t.id] if E.pair(t.id,j) in edges)
                    value=1.3+.32*min(5.,detail)+.25*min(3.,sum(d['short'].values()))+.4*(self.c.roles[i]=='commercial')
                elif item=='depot':
                    detail=sum(t.stock.values())+sum(self.bins[t.id].values())
                    value=1.1+.35*min(4.,detail)+.12*min(3.,sum(d['short'].values()))
                elif item=='bureau':
                    nearby=[self.w.sites[j] for j in self.w.adj[t.id]]
                    detail=sum(q.owner==i and q.integration>0 for q in nearby)+.35*sum(q.owner<0 for q in nearby)
                    value=.9+1.1*detail+.35*(self.c.roles[i]=='expansion')
                elif item=='institute':
                    detail=len(self.catalog(i)-self.known[i])
                    value=1.05+.10*min(8.,detail)+.45*(ru.practice>0)+.25*(t.id!=self.w.nations[i].capital)+.35*(ru.institute_service)
                # Expected service, not standing points. No universal
                # advantage for large installed asset counts.
                value= .7+ru.strength*(value-.7)+ru.asset_bias
                out.append((Action(value,x.cost*ru.asset_cost,x.cash,'facility',t.id,item),IDS[item],False))
        if ru.bundles:
            # Bundles perform one existing legal underlying action plus the paid
            # installation, using one national project slot. No free base work.
            ordinary=self.raw(i,e,r)
            kinds={'industry':('tools','assembly','dock','institute'),'extract':('irrigation','drilling','oreworks'),'link':('terminal','port','bureau'),'warehouse':('depot',)}
            expected={'irrigation':'food','drilling':'oil','oreworks':'ore'}
            values={(a.target,a.item):a.value for a,k,rd in out}
            for a in ordinary:
                if a.kind not in kinds or a.kind=='industry' and a.item!='standard':continue
                t=self.w.sites[a.target]
                for f in kinds[a.kind]:
                    if f in expected and a.item!=expected[f]:continue
                    item=f+'|'+a.kind+'|'+a.item
                    if not self.bundle_legal(i,t,item) or (t.id,item) in busy:continue
                    x=BY[f];val=values.get((t.id,f),1.4+.25*(f in ('drilling','irrigation','oreworks')))
                    out.append((Action(a.value+ru.bundle_bias*val,a.cost+x.cost*ru.asset_cost*ru.bundle_cost,a.cash+x.cash,'facility',t.id,item),IDS[f],False))
        self._facility_options[i]=out
        return out
    def offer_value(self,i,k,raw,e):
        if k<len(BASE):return super().offer_value(i,k,raw,e)
        a=[a.value-.16*a.cost-.23*a.cash for a,z,_ in self.options_facilities(i,e,self._facility_round) if z==k]
        return max(a,default=-.35)
    def refresh(self,i,raw,e,r):
        ru=self.rule(i)
        if ru.lifecycle!='V':
            super().refresh(i,raw,e,r)
            self.temp[i].intersection_update(self.catalog(i));self.known[i].intersection_update(self.catalog(i))
            if ru.catalogue=='legacy':self.hands[i]=[k for k in self.hands[i] if k<len(BASE)]
            return
        # V: sample and mutate a bounded deck of unknown project designs.
        # Living context is actual eligibility, not hidden future plans.
        self.offer_hand[i]=[];self.temp[i]=set();rng=self.offer_rng[i]
        pool=self.catalog(i)-self.known[i]
        fo=self.options_facilities(i,e,r)
        fit={k:max(0.,self.offer_value(i,k,raw,e)) for k in pool}
        if ru.prune_facilities:pool={k for k in pool if k<len(BASE) or self.product_allowed(i,CAT[k].item)}
        if ru.family_gate=='local':
            # Geography only: retain future-use designs, but remove unbuildable
            # coastal projects for inland states. No hard industry gate.
            own=E.owner_sites(self.w,i)
            if not any(t.coast for t in own):pool-={IDS['port'],IDS['dock'],11}
        limit=ru.offer_hand
        if ru.relief and (e['by'][i]['power']<1.2 or sum(e['by'][i]['short'].values())>4):
            opts=[j for j in (2,3,6) if self.fit(i,j,raw,e)>0]
            if opts:self.offer_hand[i]=self.weighted(i,opts,1,raw,e,True);limit=max(1,limit-1)
        deck=self.temp_deck[i];deck.intersection_update(pool)
        def draw(pool,n):
            a=sorted(pool);out=[]
            while a and len(out)<n:
                weights=[(1+ru.context_weight*fit.get(k,0.))*(.45 if ru.rarity and k>=len(BASE) and CAT[k].item in ('dock','institute','drilling') else 1) for k in a]
                k=rng.choices(a,weights,k=1)[0];a.remove(k);out.append(k)
            return out
        if len(deck)<min(ru.offer_deck,len(pool)):deck.update(draw(pool-deck,ru.offer_deck-len(deck)))
        if r%ru.draft_every==1 and pool-deck and deck:
            opts=draw(pool-deck,3);best=max(opts,key=lambda k:(fit[k],-k));worst=min(deck,key=lambda k:(fit[k],-k))
            if fit[best]>fit[worst]+.35:
                deck.remove(worst);deck.add(best);self.offer_stats[i]['swaps']+=1
        self.temp_cycle[i]=[k for k in self.temp_cycle[i] if k in deck];self.carried[i]=None
        if ru.retain and self.carry[i] in deck:
            k=self.carry[i];self.temp[i].add(k);self.carried[i]=k;self.temp_cycle[i]=[q for q in self.temp_cycle[i] if q!=k]
        while len(self.temp[i])<min(limit,len(deck)):
            if not self.temp_cycle[i]:self.temp_cycle[i]=sorted(deck-self.temp[i]);rng.shuffle(self.temp_cycle[i])
            if not self.temp_cycle[i]:break
            k=draw(self.temp_cycle[i],1)[0] if ru.living else self.temp_cycle[i][-1]
            self.temp_cycle[i].remove(k);self.temp[i].add(k)
        assert len(self.temp[i])<=limit and self.temp[i]<=deck and not self.temp[i]&self.known[i]
    def candidates_for_rd(self,i,raw,e,r):
        # inherited catalogue and fee; local institute can host the exact same
        # R&D job even if the capital is lost. No extra job slot.
        out=[(a,k) for a,k in super().candidates_for_rd(i,raw,e,r) if k in self.catalog(i)]
        ru=self.rule(i);sites=[t for t in E.owner_sites(self.w,i) if self.working(t,'institute')]
        if sites and not out and ru.architecture!='none' and r%ru.rd_period==1%ru.rd_period and r<=self.c.rounds-ru.rd_time-3 and not any(j.research for j in self.jobs[i]):
            pool=self.catalog(i)-self.known[i]
            if ru.lifecycle=='V' and not ru.directed_rd:pool&=self.temp[i]
            if pool:
                t=min(sites,key=lambda t:t.id)
                out=[(Action(.8+.60*self.offer_value(i,k,raw,e)+ru.rd_bias,ru.rd_cost,.7,'research-cap',t.id,str(k)),k) for k in sorted(pool)]
        if ru.institute_service and sites and ru.rd_time>1:
            # A maintained local institution supplies a paid accelerated
            # research delivery option, at the same national research slot.
            host=min(sites,key=lambda t:t.id)
            alt=[(replace(a,target=host.id,cash=a.cash+.35),k) for a,k in out if a.target!=host.id]
            out=[(replace(a,cash=a.cash+.35) if a.target==host.id else a,k) for a,k in out]+alt
        result=[]
        for a,k in out:
            if k>=len(BASE) and sites and ru.practice:
                gain=min(ru.practice,.06*self.asset_practice[i][CAT[k].item])
                # discounted only after actual maintained operation, never free
                if gain>0:a=replace(a,cost=max(.65*ru.rd_cost,a.cost*(1-gain)))
            result.append((a,k))
        return result
    def variants(self,i,raw,e,r,eligible):
        ru=self.rule(i)
        # Legacy superclass cannot resolve a new kind; never supply it to its raw
        # bulk project constructor. Append exactly one facility action per design/site.
        out=super().variants(i,raw,e,r,set(eligible)&set(range(len(BASE))))
        opts=self.options_facilities(i,e,r)
        for a,k,_ in opts:
            if ru.catalogue=='ordinary':out.append((a,-1,False))
            elif ru.catalogue=='full' and k in eligible:out.append((a,k,False))
            elif ru.catalogue=='full' and k in self.temp[i]:out.append((replace(a,cost=a.cost*ru.contract_fee,cash=a.cash*ru.contract_cash),k,False))
        # ordinary facility action must be staged and intercepted even k=-1
        return out
    def duration(self,a,ru,rd=False,k=-1):
        if rd and ru.institute_service and a.target>=0 and self.working(self.w.sites[a.target],'institute'):return max(1,ru.rd_time-1)
        if a.kind=='facility' and not rd:return BY[facility_item(a.item)].duration
        return super().duration(a,ru,rd,k)
    def valid(self,i,j,raw,r):
        if j.action.kind=='facility':return self.bundle_legal(i,self.w.sites[j.action.target],j.action.item)
        return super().valid(i,j,raw,r)
    def _plan(self,i,e,r,raw):
        chosen,starts,done,paid,cash=super()._plan(i,e,r,raw)
        for j in starts+done:
            if j.research and j.started==r and j.duration<self.rule(i).rd_time:
                self.asset_effect['institute_accelerated']+=1
        for j in starts:
            if j.action.kind=='facility':
                self.facility_started[facility_item(j.action.item)]+=1
                self.asset_spend['project_start_cost']+=j.total
                if j.capability in self.temp[i]: self.temp_used[facility_item(j.action.item)]+=1
        for j in done[:]:
            if j.action.kind=='facility':
                self.facility_finished.append((i,j));done.remove(j)
        return chosen,starts,done,paid,cash
    def resolve_orders(self,e,r):
        self.facility_finished=[]
        super().resolve_orders(e,r)
        for i,j in self.facility_finished:
            a=j.action;t=self.w.sites[a.target]
            assert abs(j.paid-j.total)<1e-6
            if not self.bundle_legal(i,t,a.item):self.asset_loss['failed_completion']+=1;continue
            f=facility_item(a.item);b=anchor(a.item)
            if b:
                kind,p=b
                if kind=='industry':
                    t.factories+=1;t.pending+=1;t.timer=2;t.recipes[p]=t.recipes.get(p,0)+1;t.pending_recipe=p
                    self.stats['recipe_'+p]+=1
                elif kind=='extract':t.extraction[p]=min(1.,t.extraction[p]+.30)
                elif kind=='link':t.link+=1
                elif kind=='warehouse':t.warehouse+=1
                self.stats['bundle_'+kind]+=1
            self.installations[t.id].add(f);self.paid_assets[f]+=1;self.asset_spend['completed_capacity']+=j.total
            self.stats_by[i]['project_completed']+=1;self.stats_by[i]['card_completed']+=int(j.capability>=0)
            self.facility_trace.append((r,i,t.id,a.item,j.total))
        # Every installation arises from a paid completion; no duplicate project.
        assert sum(len(v) for v in self.installations.values())<=sum(self.paid_assets.values())
        self.ledger()
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        opts=self.options_facilities(i,e,r)
        st=self.offer_stats[i]
        # Count actual paid facility alternatives, and distinct project types
        # rather than multiple sites being presented as distinct card choices.
        fac=[(a,k) for a,k,rd in v if a.kind=='facility' and wallet.quote(sector(a,self),a.cost/self.duration(a,self.rule(i),False,k)) is not None and a.cash<=cash+EPS]
        st['physical_options']+=len(fac);st['physical_groups']+=len(set(a.item for a,k in fac))
        st['physical_eligible']+=int(bool(fac))
        if self.trace_enabled and i==0 and self.decision and self.decision[-1]['round']==r:
            d=self.decision[-1];d['assets']={str(t.id):sorted(self.installations[t.id]) for t in E.owner_sites(self.w,i)}
            d['physical_choices']=[dict(name=BY[facility_item(a.item)].name,item=a.item,target=a.target,cost=round(a.cost,2),cash=a.cash,duration=BY[facility_item(a.item)].duration,effect=BY[facility_item(a.item)].detail,temporary=k in self.temp[i]) for a,k in fac][:20]

    def composition_logistics(self,e,r):
        super(P.ProductionGame,self).logistics_service(e,r)
        # Maintain fleets and armies: reassign up to 50% of already charged
        # explicit force upkeep to physical maintenance work, not extra free capacity.
        self.production_limit={}
        for i in range(self.c.actors):self.production_limit.update(self.limit_sites(i,e))
        self.supply={};self.mfg_turn={}
        for i in range(self.c.actors):
            ru=self.rule(i)
            if ru.output=='none' or not ru.maintenance:continue
            d=e['by'][i];n=self.w.nations[i];rules=self.w.rules;units=self.alive(i)
            gross=sum(g.capacity for g in e['groups'].values() if g.key[0]==i)*rules.capacity_scale
            gross=min(gross,5.)+max(0.,gross-5.)*rules.curve
            force=max(0,n.army-1.5)+max(0,n.fleet-.5) if rules.mobilized_only else n.army+n.fleet
            rebate=max(0.,min(gross,d['capacity']+.50*rules.upkeep*force)-d['capacity'])
            d['capacity']+=rebate
            # Need is proportional to reallocated existing upkeep. Minimal forces
            # remain viable; existing food/oil costs remain unchanged.
            demand=.5*rules.upkeep*force/1.2
            total=sum(u.size for u in units)
            spent=0.;delivered=0.
            for u in sorted(units,key=lambda u:u.id):
                if demand<EPS or total<EPS:self.supply[u.id]=1.;continue
                unit_need=demand*u.size/total
                parts={self.good(i,'naval' if u.domain=='sea' else 'arms'):unit_need}
                if ru.composition and ru.output=='split' and u.domain=='land':
                    comp=self.comp(u);mix=sum(comp.values())
                    heavy=sum(comp.get(k,0.) for k in ('artillery','mechanized','armor','engineer'))/max(EPS,mix)
                    heavy=max(.1,min(.9,heavy))
                    parts={'works':unit_need*heavy,'arms':unit_need*(1-heavy)}
                unit_got=0.
                for p,need in parts.items():
                    if need<=EPS:continue
                    self.asset_effect['need_'+p]+=need
                    # same type inventories, then direct manufacture with current
                    # reallocated capacity. No output synthesized when industry is idle.
                    got=0.
                    if ru.output in ('stock','dual','split'):
                        got=self.draw_supply(i,p,u.site,need,e,r)
                        if ru.trade_stock and got+EPS<need:got+=self.draw_supply(i,p,u.site,need-got,e,r,True)
                    if got+EPS<need:
                        route=self.route(e);dst=e['keys'].get(u.site)
                        candidates=[]
                        typ=p
                        for t in E.owner_sites(self.w,i):
                            if dst is None or not self.site_allowed(i,t,typ,e):continue
                            path=route.path(e['keys'][t.id],dst)
                            if path is not None:candidates.append((len(path),self.make_cost(i,t,typ,e),t.id,path))
                        for _,price,j,path in sorted(candidates):
                            qty=min(need-got,self.production_limit[j],max(0.,rebate-spent)/price)
                            qty=route.move(path,qty)
                            if qty<=EPS:continue
                            for k in path:e['edge_used'][k]=e['edge_used'].get(k,0.)+qty;assert e['edge_used'][k]<=e['edge_limit'][k]+EPS
                            self.production_limit[j]-=qty;spent+=qty*price;got+=qty;self.manufactured[p]+=qty;self.consumed[p]+=qty;self.costs['maintenance']+=qty*price
                            if got+EPS>=need:break
                    unit_got+=got;self.asset_effect['delivered_'+p]+=got
                self.supply[u.id]=min(1.,unit_got/max(EPS,unit_need));delivered+=unit_got
            d['capacity']-=spent
            self.maintenance_rows.append((r,i,demand,delivered,rebate,spent))
            self.stats_by[i]['maint_need']+=demand;self.stats_by[i]['maint_delivered']+=delivered
            self.stats_by[i]['maint_rebate']+=rebate;self.stats_by[i]['maint_spent']+=spent
        if any(self.rule(i).route_projects for i in range(self.c.actors)):
            self.route_project_stocks(e,r)
        self.project_need=self.next_need;self.next_need=defaultdict(Counter)
