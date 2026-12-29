"""Simultaneous V6 card life-cycle lab over the actual minimal campaign engine.
Every project produces exactly one existing paid action, never extra cards,
currency, capacity, VP or direct military commands. Diagnostic parameters."""
from pathlib import Path
import sys, random
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_minimal'))
from reference import *

@dataclass(frozen=True)
class Template:
    name:str; family:str; kind:str; item:str; orgs:tuple; duration:int; material:str
# Equal project effects across card architectures. Specialized templates target
# existing legal actions, not fictional extra production multipliers.
TEMPLATES=(
 Template('Machine works','industry','industry','standard',('industrial',),2,'ore'),
 Template('Steel plant','industry','industry','heavy',('industrial','transport'),3,'ore'),
 Template('Engine works','industry','industry','motor',('industrial','transport'),3,'oil'),
 Template('Food processing','agrarian','industry','agro',('industrial','land'),2,'food'),
 Template('Ore consortium','resource','extract','ore',('industrial',),2,'ore'),
 Template('Oil concession domestic','resource','extract','oil',('industrial','transport'),2,'ore'),
 Template('Agrarian improvement','agrarian','extract','food',('land',),2,'food'),
 Template('Railway construction','logistics','link','',('transport',),2,'ore'),
 Template('Strategic depot','logistics','warehouse','',('transport',),2,'ore'),
 Template('Reconstruction','civic','repair','',('industrial','civic'),2,'ore'),
 Template('Trade office','commercial','office','',('transport','civic'),2,'ore'),
 Template('Fortification works','military','fort','',('industrial','civic'),2,'ore'),
 Template('Precision tooling','industry','industry','precision',('industrial',),2,'ore'),
 Template('Modular manufacturing','industry','industry','modular',('industrial','transport'),3,'oil'),
 Template('Bioprocess works','agrarian','industry','bioprocess',('industrial','land'),2,'food'),
)
ORG=('industrial','transport','land','civic')
@dataclass(frozen=True)
class Card:
    id:int; template:int; level:int=0
@dataclass
class Project:
    card:Card; action:Action; started:int; duration:int; total:float
    paid:float; ticks:int; orgs:tuple; material:float=0.
@dataclass(frozen=True)
class CardRules:
    architecture:str='A' # A deck B portfolio C organization D living E upgrades F hybrid
    acquire:str='random' # random / living / directed / mixed
    staged:bool=False
    organizations:bool=False
    upgrade:bool=False
    stock:bool=False
    material:float=.20
    offer_every:int=2
    hand:int=4
    table:int=8
    efficiency:float=.80
    upgrade_step:float=.07
    min_cost:float=.65
    policy:str='ordinary' # ordinary, exploit, adaptable
    dual:bool=False
    draft_size:int=3
    org_scale:bool=False
    cancel:bool=False
    duration_override:int=0 # if 1, execute native action immediately
    smoothing_value:float=.18
    specialize:bool=False
    boundary:str="overlay" # overlay / specialist / broad (diagnostic gating)
    def __post_init__(self):
        if not (0<self.min_cost<=self.efficiency<=1 and self.upgrade_step>=0):raise ValueError('positive bounded project cost required')
        if self.boundary not in ('overlay','specialist','broad'):raise ValueError('unknown boundary')
        if min(self.offer_every,self.hand,self.table,self.draft_size)<1 or self.duration_override<0 or self.material<0:raise ValueError('invalid card limits')

MODES={
 'control':CardRules('none'),
 'A':CardRules('A'),
 'B':CardRules('B'),
 'C':CardRules('C',staged=True,organizations=True),
 'D':CardRules('A',acquire='living'),
 'E':CardRules('A',upgrade=True),
 'F':CardRules('F',acquire='mixed',staged=True,organizations=True),
 'C_upfront':CardRules('C',organizations=True),
 'C_no_org':CardRules('C',staged=True),
 'C_plain':CardRules('C'),
 'C_living':CardRules('C',acquire='living',staged=True,organizations=True),
 'C_upgrade':CardRules('C',staged=True,organizations=True,upgrade=True),
 'C_directed':CardRules('C',acquire='directed',staged=True,organizations=True),
 'A_dual':CardRules('A',dual=True),
 'B_refresh':CardRules('B',offer_every=1),
 'C_stock':CardRules('C',staged=True,organizations=True,stock=True),
 'C_scale':CardRules('C',staged=True,organizations=True,org_scale=True),
 'C_cancel':CardRules('C',staged=True,organizations=True,cancel=True),
}
def duration(rules,card):return rules.duration_override or TEMPLATES[card.template].duration
def circs(rules):return rules.architecture=='A'
def consumed(rules,card):
    # Hybrid: one-time major physical investments, reusable logistics/civic
    # blueprints. Everything uses the same underlying action effects.
    return rules.architecture=='B' or (rules.architecture=='F' and TEMPLATES[card.template].kind in ('industry','extract','fort'))
def matches(t,a):
    return t.kind==a.kind and (not t.item or t.item==a.item)
def project_key(a):return (a.kind,a.target)
def total_cost(rules,card,a):
    return a.cost*(max(rules.min_cost,rules.efficiency-card.level*rules.upgrade_step) if matches(TEMPLATES[card.template],a) else .95)
def capacity_limit(s,i,rules):
    if not rules.org_scale:return {k:1 for k in ORG}
    own=[t for t in E.owner_sites(s.w,i) if E.active(t)]
    # Physical organization proxy; not a new spendable currency. Does not
    # multiply production. Largest facilities can enable one extra concurrent job.
    counts=dict(industrial=sum(t.factories-t.pending>0 for t in own),
       transport=sum(t.link>0 for t in own),land=sum(t.extraction['food']>=.70 for t in own),
       civic=len(own))
    return {k:1+int(v>=4) for k,v in counts.items()}
def choose_tokens(rules,card,a):
    t=TEMPLATES[card.template]
    return t.orgs if rules.organizations else ()
def max_stock(s,i,a,material):
    t=s.w.sites[a.target]
    return t.stock.get(material,0.) if t.owner==i and E.active(t) else 0.
class Deck:
    def __init__(self,rules,seed):
        self.rules=rules;self.rng=random.Random(seed);self.next=0
        self.cards=[];self.draw=[];self.discard=[];self.hand=[];self.projects=[]
        self.stats=Counter();self.acquisitions=Counter();self.plays=Counter();self.upgrades=Counter()
        self.last_offer=0;self.last_begin=0;self.offer_trace=[]
        self.material_spent=Counter()
        if rules.architecture!='none':
            # Same six starting blueprints in every mode; fixed opening diversity.
            for k in ((1,2,3) if rules.boundary=="specialist" else (0,4,6,7,8,9)):self.add(k)
    def add(self,k):
        card=Card(self.next,k);self.next+=1;self.cards.append(card)
        if circs(self.rules):self.discard.append(card.id)
        return card
    def get(self,key):return next(c for c in self.cards if c.id==key)
    def eligible(self):
        busy={p.card.id for p in self.projects}
        ids=self.hand if circs(self.rules) else [c.id for c in self.cards]
        return [self.get(i) for i in ids if i not in busy]
    def offer(self,s,i,e,r,base):
        if self.last_offer==r or (r-1)%self.rules.offer_every:return
        self.last_offer=r;self.stats['offers']+=1
        d=e['by'][i];weights=[]
        counts=Counter(c.template for c in self.cards)
        for k,t in enumerate(TEMPLATES):
            w=1.
            if self.rules.acquire in ('living','mixed'):
                # State, not a card-chain reward. Keep nonzero unrelated offers.
                w+=.30*min(3.,d['power']) if t.family=='industry' else 0.
                w+=.40*min(2.,sum(d['exports'].values())+d['partners']) if t.family in ('commercial','logistics') else 0.
                w+=.35*min(2.,d['short'].get(t.item,0.)) if t.kind=='extract' else 0.
            if self.rules.acquire in ('directed','mixed'):
                good=max(GOODS,key=lambda p:d['short'][p])
                # A player proxy chooses a direction from the actual best
                # opportunities; cannot request a specific card.
                if t.kind=='extract' and t.item==good and d['short'][good]>.3:w+=1.5
                role=s.c.roles[i]
                if (role=='industrial' and t.family=='industry') or (role=='commercial' and t.family in ('commercial','logistics')) or (role=='fortress' and t.family=='military'):w+=.8
            weights.append(w)
        available=([1,2,3,12,13,14] if self.rules.boundary=='specialist' else list(range(len(TEMPLATES) if self.rules.specialize else 12)));offers=[]
        for _ in range(min(self.rules.draft_size,len(available))):
            chosen=self.rng.choices(available,weights=[weights[k] for k in available])[0]
            available.remove(chosen);offers.append(chosen)
        # Only use currently observable local legal options, no future draws.
        def score(k):
            t=TEMPLATES[k];vs=[a.value for a in base if matches(t,a)]
            v=max(vs,default=.35)
            # A new family is useful even if today no target, and duplication
            # imposes deck dilution / limited portfolio slots.
            diversity=.55 if counts[k]==0 else -.65*counts[k]
            if self.rules.policy=='exploit':
                # Greedy long-horizon repeat/compounding attack: favor factory/
                # extraction templates and lower cost. No hidden extra effects.
                v+=2.2*(t.kind=='industry')+1.1*(t.kind=='extract')
            if self.rules.policy=='adaptable':
                v+=1.4*(t.kind=='extract' and d['short'].get(t.item,0.)>.4)
            return v+diversity
        k=max(offers,key=lambda x:(score(x),-x));reusable=not circs(self.rules)
        busy={p.card.id for p in self.projects}
        # Upgrade is an alternative to acquisition, not an automatic reward.
        candidates=[c for c in self.cards if c.level==0 and c.id not in busy and c.template==k]
        if self.rules.upgrade and candidates and (self.rules.policy=='exploit' or counts[k]>=1):
            old=candidates[0];new=replace(old,level=1);self.cards[self.cards.index(old)]=new
            self.stats['upgraded']+=1;self.upgrades[k]+=1;self.offer_trace.append((r,tuple(offers),'upgrade',k));return
        if reusable and len(self.cards)>=self.rules.table:
            # Explicit replacement; never replace committed card.
            idle=[c for c in self.cards if c.id not in busy]
            if not idle:self.stats['declined']+=1;return
            old=min(idle,key=lambda c:(score(c.template),c.id))
            if score(k)<=score(old.template)+.25:self.stats['declined']+=1;return
            self.cards.remove(old);self.stats['retired']+=1
        self.add(k);self.acquisitions[TEMPLATES[k].family]+=1;self.stats['acquired']+=1
        self.offer_trace.append((r,tuple(offers),'add',k))
    def begin(self,s,i,e,r,base):
        # Only applied once per planning checkpoint. No draw on play, upgrade,
        # completion or preview. A card cannot be returned to hand mid-turn.
        if self.last_begin==r:return
        self.last_begin=r
        if self.rules.architecture=='none':return
        self.offer(s,i,e,r,base)
        if circs(self.rules):
            self.discard.extend(self.hand);self.hand=[]
            while len(self.hand)<self.rules.hand:
                if not self.draw:
                    self.draw=self.discard;self.discard=[];self.rng.shuffle(self.draw)
                    if not self.draw:break
                self.hand.append(self.draw.pop())
            assert len(set(self.hand+self.draw+self.discard))==len(self.cards)
    def use(self,card):
        self.stats['started']+=1;self.plays[TEMPLATES[card.template].family]+=1
        if consumed(self.rules,card):self.cards.remove(card)
        # circulating card stays in hand until next checkpoint; unique per plan.

class CardGame(Reference):
    def __init__(self,c,w,rules):
        super().__init__(c,w);self.card_rules=rules
        self.decks=[Deck(rules[i] if isinstance(rules,(list,tuple)) else rules,(c.seed+1)*100003+i*6151) for i in range(c.actors)]
        self.audit=[];self.project_log=[];self.card_choices=[];self.play_trace=[]
    def raw(self,i,e,r):return Reference.options(self,i,e,r)
    def specialized(self,i,e,r):
        if not self.decks[i].rules.specialize:return []
        old=self.know.copy()
        try:
            self.know.update((i,k) for k in FAMILIES)
            return [a for a in self.raw(i,e,r) if a.kind=='industry' and a.item in FAMILIES]
        finally:self.know=old
    def _installments(self,i,e,r,base):
        d=self.decks[i];rules=d.rules;rem=e['by'][i]['capacity'];done=[];keep=[];spend=0.;finished_ids=set()
        legal={self.key_action(a):a for a in base}
        # Oldest commitments first. No asset builds if installments unpaid.
        # Cancellation cannot refund previously allocated production/cash.
        for p in d.projects:
            t=self.w.sites[p.action.target]
            if t.owner!=i or not E.active(t):
                d.stats['lost']+=1
                self.project_log.append((r,i,p.card.id,'lost',p.paid,p.total))
                continue
            if rules.cancel and rules.staged and p.paid<p.total-EPS and e['by'][i]['capacity']<.75:
                d.stats['cancelled']+=1;continue
            remaining=p.total-p.paid
            due=min(remaining,p.total/p.duration) if rules.staged else 0.
            if rem+EPS<due:
                d.stats['paused']+=1;keep.append(p);continue
            rem-=due;spend+=due;p.paid+=due;p.ticks+=1
            if p.ticks>=p.duration:
                finished_ids.add(p.card.id)
                assert abs(p.paid-p.total)<1e-6
                a=legal.get(self.key_action(p.action))
                if a is None:
                    d.stats['invalidated']+=1;self.project_log.append((r,i,p.card.id,'invalid',p.paid,p.total));continue
                done.append(replace(a,cost=0.,cash=0.,bid=0.))
                d.stats['completed']+=1;self.project_log.append((r,i,p.card.id,'completed',p.paid,p.total))
            else:keep.append(p)
        d.projects=keep;d.stats['paid_capacity']+=spend
        return rem,done,spend,finished_ids
    def _plan(self,i,e,r,base,special=()):
        d=self.decks[i];rules=d.rules;gross=e['by'][i]['capacity']
        rem,done,install,finished_ids=self._installments(i,e,r,list(base)+list(special));available=rem
        d.begin(self,i,e,r,list(base)+list(special))
        cash=self.w.nations[i].gold;procure=0.;chosen=[];starts=[];paid_now=0.;pre_cash=0.
        # Completed/ongoing projects reserve incompatibilities; completing a
        # paid project doesn't require another investment slot.
        reserved={project_key(p.action) for p in d.projects}|{project_key(a) for a in done}
        keys={self.key_action(a) for a in done};sites=set(reserved)
        units={a.unit for a in done if a.unit>=0};tech=set();academy=set();claim_targets=set()
        pending=sum(p.actor==i for p in self.deliveries)+sum(a.kind in ('mobilize','reinforce') for a in done)
        orgcap=capacity_limit(self,i,rules);orgused=Counter(k for p in d.projects for k in p.orgs)
        # All opportunities visible at planning start; cannot draw or use a
        # project completed in the same phase to generate new options.
        cards=[c for c in d.eligible() if c.id not in finished_ids];card_used=set();national=expansions=0
        d.stats['busy_cards']+=sum(p.card.id in (d.hand if circs(rules) else [c.id for c in d.cards]) for p in d.projects)
        def supported(card,a):
            t=TEMPLATES[card.template]
            if matches(t,a):return True
            if not rules.dual or a.item in FAMILIES:return False
            fallback={'industry':('industry','repair'),'resource':('extract',),'agrarian':('extract',),
                      'logistics':('link','warehouse'),'civic':('repair','office'),
                      'commercial':('office','link'),'military':('fort','repair')}
            return a.kind in fallback[t.family]
        legal_cards={c.id:[a for a in list(base)+list(special) if supported(c,a) and project_key(a) not in reserved] for c in cards}
        # Count structural dead cards and affordability separately.
        d.stats['visible']+=len(cards)
        d.stats['dead']+=sum(not v for v in legal_cards.values())
        d.stats['blocked_org']+=sum(bool(v) and any(orgused[k]>=orgcap[k] for k in choose_tokens(rules,c,v[0])) for c in cards for v in [legal_cards[c.id]])
        d.stats['unaffordable']+=sum(bool(v) and not any(a.cash<=cash+EPS and (total_cost(rules,c,a)/duration(rules,c) if rules.staged else total_cost(rules,c,a))<=available+EPS for a in v) for c in cards for v in [legal_cards[c.id]])
        def direct(a):
            if rules.boundary=='overlay':return True
            if a.kind=='industry' and a.item!='standard':return False
            if rules.boundary=='broad' and (a.kind in ('link','warehouse','office','fort') or (a.kind=='extract' and a.item!='food')):return False
            return True
        candidates=[(a,None,0.,0.,0.,()) for a in base if direct(a)]
        for card in cards:
            t=TEMPLATES[card.template]
            if r+duration(rules,card)-1>=self.c.rounds:continue
            for a in legal_cards[card.id]:
                total=total_cost(rules,card,a);first=total/duration(rules,card) if rules.staged else total
                stock=rules.material if rules.stock else 0.
                orgs=choose_tokens(rules,card,a)
                if stock>max_stock(self,i,a,t.material)+EPS:d.stats['stock_block']+=1;continue
                candidates.append((a,card,total,first,stock,orgs))
        d.stats['candidates']+=len(candidates);stock_used=Counter()
        for _ in range(self.c.slots+len(self.alive(i))):
            best=None
            for a,card,total,first,stock,orgs in candidates:
                key=self.key_action(a)
                if a.unit>=0 and a.unit in units:continue
                if a.kind in OPERATIONS and a.unit<0:continue
                if a.kind not in OPERATIONS and national>=self.c.slots:continue
                if key in keys:continue
                if a.kind in ('industry','extract','link','warehouse','repair','rebuild','office','administer','fort') and project_key(a) in sites:continue
                if a.kind in ('research-tech','license-tech') and a.item.split(':')[0] in tech:continue
                if a.kind=='academy' and a.item in academy:continue
                if a.kind in CLAIMS and (expansions>=self.c.expansion_slots or a.target in claim_targets):continue
                if self.c.recruiting=='regional' and a.kind in ('mobilize','reinforce') and pending>=2:continue
                if card:
                    if card.id in card_used or any(orgused[k]>=orgcap[k] for k in orgs):continue
                    if stock and stock_used[a.target,TEMPLATES[card.template].material]+stock>max_stock(self,i,a,TEMPLATES[card.template].material)+EPS:continue
                    if first>rem+EPS or a.cash+a.bid>cash+EPS:continue
                    # Prefer time-distributed project only for genuinely useful
                    # discount or capacity smoothing. Penalize delay; no bonus
                    # for playing a card itself or via infinite action cycling.
                    delay=duration(rules,card)-1
                    val=a.value-.16*total-.23*(a.cash+a.bid)-.10*delay
                    if rules.staged:val+=rules.smoothing_value*min(2.,total-first)
                    if rules.policy=='exploit':val+=.65*(a.kind=='industry')+.20*(a.kind=='extract')
                    extra=0.;cost=first
                else:
                    extra=max(0.,a.cost-rem)
                    if extra>1.5-procure+EPS or a.cash+a.bid+2*extra>cash+EPS:continue
                    cost=a.cost;val=a.value-.16*a.cost-.23*(a.cash+a.bid)-.4*extra
                tie=(val,-a.target,a.kind,a.item,-a.unit, -card.id if card else 1)
                if best is None or tie>best[0]:best=(tie,a,card,total,cost,stock,orgs,extra)
            if best is None or best[0][0]<.4:break
            _,a,card,total,cost,stock,orgs,extra=best
            keys.add(self.key_action(a));sites.add(project_key(a))
            if a.unit>=0:units.add(a.unit)
            if a.kind not in OPERATIONS:national+=1
            if a.kind in CLAIMS:expansions+=1;claim_targets.add(a.target)
            if a.kind in ('research-tech','license-tech'):tech.add(a.item.split(':')[0])
            if a.kind=='academy':academy.add(a.item)
            if a.kind in ('mobilize','reinforce'):pending+=1
            rem=max(0.,rem-cost);cash-=a.cash+a.bid+2*extra;procure+=extra
            if card:
                starts.append(Project(card,a,r,duration(rules,card),total,cost,1,orgs,stock))
                card_used.add(card.id);orgused.update(orgs);paid_now+=cost;pre_cash+=a.cash+a.bid
                if stock:stock_used[a.target,TEMPLATES[card.template].material]+=stock
            else:chosen.append(a)
        # Card payments and ordinary payments share one capacity budget; no
        # double charge to inherited resolver and no negative spend.
        assert install+paid_now+sum(a.cost for a in chosen)<=gross+procure+1e-6
        assert pre_cash+sum(a.cash+a.bid for a in chosen)+2*procure<=self.w.nations[i].gold+1e-6
        assert len(card_used)==len(starts)
        assert all(orgused[k]<=orgcap[k] or orgused[k]==sum(k in p.orgs for p in d.projects) for k in ORG)
        d.stats['paid_capacity']+=paid_now
        d.stats['reserved_capacity']+=install
        d.stats['gross_capacity']+=gross
        d.stats['selected']+=len(chosen)+len(starts)
        d.stats['ordinary']+=len(chosen)
        d.stats['org_busy']+=sum(orgused.values())
        d.stats['org_possible']+=sum(orgcap.values())
        d.stats['project_time']+=len(d.projects)+len(starts)
        self.card_choices.append(dict(r=r,i=i,visible=len(cards),kinds=len({TEMPLATES[c.template].family for c in cards}),starts=len(starts),ordinary=len(chosen),national=national))
        assert national<=self.c.slots
        self.audit.append(dict(r=r,i=i,gross=gross,paid=install+paid_now,ordinary=sum(a.cost for a in chosen),procure=procure,cash=pre_cash))
        return done+chosen,starts,install+paid_now,pre_cash,stock_used
    def resolve_orders(self,e,r):
        # All choices are locked against a common observed state and each
        # nation's private independent RNG. No effect changes another plan.
        raw=[self.raw(i,e,r) for i in range(self.c.actors)]
        special=[self.specialized(i,e,r) for i in range(self.c.actors)]
        full=[self._plan(i,e,r,base,special[i]) for i,base in enumerate(raw)]
        ee=dict(e);ee['by']=[dict(d) for d in e['by']];plans=[]
        for i,(acts,starts,paid,cash,stocks) in enumerate(full):
            d=self.decks[i];ee['by'][i]['capacity']-=paid
            self.w.nations[i].gold-=cash
            for (target,good),qty in stocks.items():
                t=self.w.sites[target];assert t.stock[good]+EPS>=qty
                t.stock[good]-=qty;d.material_spent[good]+=qty
            for p in starts:
                self.play_trace.append((r,i,p.card.template,p.card.id,p.total,p.duration));d.use(p.card);d.stats['fallback']+=int(not matches(TEMPLATES[p.card.template],p.action));self.project_log.append((r,i,p.card.id,'started',p.paid,p.total))
                if p.duration==1:
                    assert abs(p.paid-p.total)<EPS
                    acts.append(replace(p.action,cost=0.,cash=0.,bid=0.));d.stats['completed']+=1
                    self.project_log.append((r,i,p.card.id,'completed',p.paid,p.total))
                else:d.projects.append(p)
            remain=ee['by'][i]['capacity'];money=self.w.nations[i].gold;procure=0.
            for a in acts:
                extra=max(0.,a.cost-remain);remain=max(0.,remain-a.cost);money-=a.cash+a.bid+2*extra;procure+=extra
            assert money>=-EPS and procure<=1.5+EPS
            plans.append((acts,remain,money,procure))
        orig=self.choose;self.choose=lambda i,e,r:plans[i]
        try:return super().resolve_orders(ee,r)
        finally:self.choose=orig
