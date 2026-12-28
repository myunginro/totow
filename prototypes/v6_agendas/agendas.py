"""V6 estate agenda diagnostics. All effects are on existing paid actions and
realized outcomes; no new victory points or mandatory political actions."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_development'))
from development import *

ESTATES=('industrial','land','commercial','civic')
WAR=('prepare','attack','raid','blockade')
COLONY=('survey','charter','settle')
@dataclass(frozen=True)
class AgendaConfig(DevelopmentConfig):
    politics_model:str='pledge' # none, static, passive, directional, pledge
    pledge_slots:int=1
    window:int=6
    service_ttl:int=6
    agenda_bias:float=.85
    breach_will:float=.04
    breach_cooldown:int=4
    service_slots:int=1
    region_goal:str='step' # step, entire or control
    profile:str='mixed' # mixed, equal, landed, industrial
    reward_timing:str='earned' # earned or upfront
    service_model:str='time' # time or coordination
    review_mode:str='periodic' # periodic or event
    trade_mode:str='one-shot' # one-shot or sustained
    background_weight:float=0. # persistent unpromised interests
    policy_risk:float=0. # AI-only forecast of opportunity cost, not a rule

@dataclass
class Agenda:
    actor:int;estate:str;kind:str;target:int;threshold:float
    opened:int;deadline:int;need:int=2;good:str='';streak:int=0
    agreed:bool=False;initial:float=0.;power_at_start:float=0.
    checks:int=0;delivered_checks:int=0

class Agendas(Development):
    def __init__(self,c,w):
        super().__init__(c,w)
        self.active_agendas={};self.service_tokens={};self.cooldown={};self.breach_until={}
        self.agenda_stats=Counter();self.timeline=[];self.reviews=Counter()
        self.background={};self.flex_offers={};self.seen_signatures=set();self.last_review={};self.estate_history=defaultdict(list)
        self.profiles={}
        for i in range(c.actors):
            dominant=({'industrial':'industrial','commercial':'commercial','agrarian':'land','logistical':'civic'}[w.nations[i].trait]
                if c.profile=='mixed' else ('land' if c.profile=='landed' else c.profile))
            self.profiles[i]={k:(1.35 if k==dominant else .9) if c.profile!='equal' else 1. for k in ESTATES}
    def record(self,r,i,kind,a=None,**extra):
        self.timeline.append(dict(round=r,actor=i,event=kind,estate=a.estate if a else '',kind=a.kind if a else '',target=a.target if a else -1,**extra))
    def trade_with(self,i,j):
        return sum(q for (a,b,p),q in self.last_delivery.items() if (a,b) in ((i,j),(j,i)))
    def state(self,a,e):
        i=a.actor;d=e['by'][i]
        if a.kind=='output':return d['power']
        if a.kind=='region':
            return sum(t.region==a.target and t.owner==i and E.active(t) for t in self.w.sites)
        if a.kind=='claim':
            t=self.w.sites[a.target]
            if t.owner==i:return 1. if E.active(t) else .75
            return len(self.footholds.get((i,t.id),()))/max(1,len(self.cells(t.id)))
        if a.kind=='trade':return self.trade_with(i,a.target)
        if a.kind=='food':return d['food']
        if a.kind=='restore':
            t=self.w.sites[a.target]
            return min(t.will,1-t.damage) if t.owner==i and E.active(t) else 0.
        raise ValueError(a.kind)
    def propose(self,i,e,r):
        c=self.c;d=e['by'][i];own=E.owner_sites(self.w,i)
        if not own:return []
        # New industrial capacity measured by delivered output, not installed plants.
        p=d['power'];good=max(('oil','ore'),key=lambda k:(d['short'][k],d['demand'][k]))
        out=[Agenda(i,'industrial','output',-1,p+.60,r,r+c.window,good=good,initial=p,power_at_start=p)]
        # A real incomplete neighboring region. All targets are currently
        # adjacent to owned active territory; no future invisible holdings.
        adjacent={j for t in own for j in self.w.adj[t.id] if self.w.sites[j].owner!=i}
        regs={self.w.sites[j].region for j in adjacent}
        if regs:
            def priority(reg):
                ts=[t for t in self.w.sites if t.region==reg]
                n=sum(t.owner==i and E.active(t) for t in ts)
                # Landed constituencies prefer historic geography, then
                # consolidation, then places already touching their borders.
                return (sum(t.home==i for t in ts),n,sum(t.id in adjacent for t in ts),-reg)
            reg=max(regs,key=priority);ts=[t for t in self.w.sites if t.region==reg]
            n=sum(t.owner==i and E.active(t) for t in ts)
            if c.region_goal=='control':
                target=min((t.id for t in ts if t.id in adjacent))
                out.append(Agenda(i,'land','claim',target,.40,r,r+c.window,initial=0.))
            else:out.append(Agenda(i,'land','region',reg,len(ts) if c.region_goal=='entire' else n+1,r,r+c.window,initial=n))
        # Merchant groups articulate existing partner relationships. A new
        # route can be chosen only with visible contact, not speculative enemy stock.
        contacts={self.w.sites[j].owner for j in adjacent if self.w.sites[j].owner>=0}
        candidates=[j for j in range(c.actors) if i!=j and not self.enemy_trade(i,j,r)
                    and (self.trade_with(i,j)>.10 or j in contacts)]
        if candidates:
            j=max(candidates,key=lambda j:(self.trade_with(i,j),-j))
            volume=self.trade_with(i,j)
            out.append(Agenda(i,'commercial','trade',j,max(.20,.8*volume),r,r+c.window,initial=volume))
        # Civic interests are actual affected populations, not a culture score.
        troubled=[t for t in self.w.sites if t.owner==i and (not E.active(t) or min(t.will,1-t.damage)<.79)]
        if d['food']<.90:
            out.append(Agenda(i,'civic','food',-1,.95,r,r+c.window,good='food',initial=d['food']))
        elif troubled:
            t=min(troubled,key=lambda t:(min(t.will,1-t.damage),-t.population,t.id))
            out.append(Agenda(i,'civic','restore',t.id,.85,r,r+c.window,initial=min(t.will,1-t.damage) if E.active(t) else 0.))
        return out
    def relevance(self,a,x,e):
        # Signed, local, interpretable preferences. No extra legal orders.
        i=a.actor;t=self.w.sites[x.target] if x.target>=0 and x.target<len(self.w.sites) and x.kind!='sanction' else None
        if a.kind=='output':
            if x.kind=='industry':return 1.
            if x.kind=='extract' and x.item==a.good:return .80
            if x.kind=='foreign-right' and a.good=='oil':return .85
            if x.kind in ('repair','link') and t and t.factories>0:return .65
            if x.kind in (*COLONY,*WAR) and t and t.geology[a.good]>1.5 and e['by'][i]['short'][a.good]>.3:return .65
            if x.kind=='research-tech' or x.kind=='license-tech':return .30
        if t and ((a.kind=='region' and t.region==a.target) or (a.kind=='claim' and t.id==a.target)):
            if x.kind in (*COLONY,'administer','prepare','attack'):return 1.
            if x.kind=='fort' and t.owner==i:return .25
        if a.kind=='trade':
            j=a.target
            if (t and t.owner==j and x.kind in WAR) or (x.kind=='sanction' and x.target==j):return -1.
            if x.kind=='foreign-right' and t and t.owner==j:return 1.
            if x.kind=='license-tech' and int(x.item.split(':')[1])==j:return .65
            if t and x.kind=='link' and t.owner==i and any(self.w.sites[k].owner==j for k in self.w.adj[t.id]):return .8
            if t and x.kind=='office' and t.owner==i:return .4
        if a.kind=='food':
            if x.kind=='extract' and x.item=='food':return 1.
            if x.kind=='repair' and t and t.geology['food']>1.5:return .6
            if x.kind in (*COLONY,'prepare','attack') and t and t.geology['food']>2:return .5
            if x.kind=='link':return .35
        if a.kind=='restore' and x.target==a.target:
            if x.kind in ('repair','administer','stabilize'):return 1.
            if x.kind=='fort':return .30
        return 0.
    def afford(self,i,x,e):
        capacity=e['by'][i]['capacity'];extra=max(0,x.cost-capacity)
        return extra<=1.5+EPS and x.cash+x.bid+2*extra<=self.w.nations[i].gold+EPS
    def signature(self,a,e):
        if a.kind=='output':
            deficit=e['by'][a.actor]['short'][a.good]
            return (a.actor,a.estate,a.good,int(deficit>.25),int(deficit>1.))
        if a.kind=='trade':return (a.actor,a.estate,a.target,int(a.initial>=.20))
        return (a.actor,a.estate,a.kind,a.target)
    def evaluate_review(self,i,e,r):
        offers=[a for a in self.propose(i,e,r) if (i,a.estate) not in self.active_agendas and self.cooldown.get((i,a.estate),0)<=r]
        if self.c.review_mode=='event':
            if self.last_review.get(i,-99)+4>r:return
            if sum(k[0]==i for k in self.active_agendas)>=self.c.pledge_slots:return
            offers=[a for a in offers if self.signature(a,e) not in self.seen_signatures]
            if not offers:return
            self.seen_signatures.update(self.signature(a,e) for a in offers)
            self.last_review[i]=r
        # Evaluate existing legal opportunities, not a hidden strategy search.
        opts=[x for x in super().options(i,e,r) if self.afford(i,x,e)]
        best=max((x.value-.16*x.cost-.23*(x.cash+x.bid) for x in opts),default=0.)
        preferences=[]
        for a in offers:
            matching=[x for x in opts if self.relevance(a,x,e)>.25]
            top=max(matching,key=lambda x:x.value-.16*x.cost-.23*(x.cash+x.bid),default=None)
            gap=(best-(top.value-.16*top.cost-.23*(top.cash+top.bid))) if top else 9.
            # Already functioning merchant relationships can be deliberately
            # maintained without an additional paid trade action.
            maintain=a.kind=='trade' and a.initial>=a.threshold
            # A long or unreachable claim is less attractive than a practical
            # one. No penalty for declining. The heuristic is not a player.
            fit=1.0 if maintain else max(0.,1.-gap/3.)
            weight=self.profiles[i][a.estate]
            # Weak profiles have less reason to promise; high priority means
            # more willingness, not higher national production.
            value=fit*weight
            preferences.append((value,a,top))
            self.agenda_stats['proposed']+=1
        if len(preferences)>=2:
            self.agenda_stats['multi_reviews']+=1
            tops={self.key_action(x) for _,_,x in preferences if x}
            self.agenda_stats['divergent_reviews']+=int(len(tops)>=2)
            self.agenda_stats['opposed_reviews']+=int(any(self.relevance(a,x,e)<0 for _,a,_ in preferences for _,b,x in preferences if x and a is not b))
        if self.c.politics_model=='passive':
            selected=preferences # no promise, no direction, no penalty
        else:
            slots=max(0,self.c.pledge_slots-sum(k[0]==i for k in self.active_agendas))
            selected=[z for z in sorted(preferences,key=lambda z:(-z[0],z[1].estate)) if z[0]>=.30][:slots]
        for _,a,_ in selected:
            a.agreed=self.c.politics_model!='passive'
            self.active_agendas[i,a.estate]=a
            self.agenda_stats['accepted' if a.agreed else 'tracked']+=1
            self.agenda_stats['opened_'+a.estate]+=1
            self.record(r,i,'pledge' if a.agreed else 'track',a,threshold=a.threshold,initial=a.initial)
            if a.agreed and self.c.politics_model=='pledge' and self.c.reward_timing=='upfront':
                if self.service_tokens.get((i,a.estate),0)<r:self.service_tokens[i,a.estate]=a.deadline
                else:self.agenda_stats['overlap_token']+=1
        self.reviews[i]+=1
    def observe(self,e,r):
        super().observe(e,r)
        if self.c.politics_model in ('none','static'):return
        # A promise can be completed only by realized outcomes on consecutive
        # applied checkpoints. Preview calls never award political credit.
        for k,a in list(self.active_agendas.items()):
            if r<=a.opened:continue
            value=self.state(a,e)
            a.streak=a.streak+1 if value+EPS>=a.threshold else 0
            sustained=a.kind=='trade' and self.c.trade_mode=='sustained'
            if sustained:
                a.checks+=1;a.delivered_checks+=int(value+EPS>=a.threshold)
                # Maintaining a relationship is not a two-tick quest. Keep
                # the commitment live throughout its term.
                if r<a.deadline:continue
            achieved=(2*a.delivered_checks>=a.checks and a.delivered_checks>=2) if sustained else a.streak>=a.need
            if achieved:
                self.agenda_stats['completed']+=1;self.agenda_stats['completed_'+a.estate]+=1
                self.record(r,a.actor,'fulfilled',a,value=value)
                if self.c.politics_model!='directional' and (self.c.reward_timing=='earned' or not a.agreed):
                    if self.service_tokens.get(k,0)>=r:self.agenda_stats['overlap_token']+=1
                    else:self.service_tokens[k]=r+self.c.service_ttl
                del self.active_agendas[k]
            elif r>=a.deadline:
                self.agenda_stats['expired']+=1;self.agenda_stats['expired_'+a.estate]+=1
                self.record(r,a.actor,'expired',a,value=value)
                if sustained:
                    # An external route outage or shortage is not a betrayal.
                    # The service relationship lapses, but no breach penalty.
                    self.agenda_stats['commercial_lapse']+=1
                    if self.c.reward_timing=='upfront':self.service_tokens.pop(k,None)
                elif a.agreed and self.c.politics_model=='pledge':
                    self.cooldown[k]=r+self.c.breach_cooldown
                    self.breach_until[k]=r+3
                    if self.c.reward_timing=='upfront':self.service_tokens.pop(k,None)
                    self.agenda_stats['breached']+=1
                del self.active_agendas[k]
        for k,v in list(self.service_tokens.items()):
            if r>v:
                self.agenda_stats['unused']+=1;del self.service_tokens[k]
        if self.c.background_weight and (r-1)%4==0:
            for i in range(self.c.actors):
                current={a.estate:a for a in self.propose(i,e,r)}
                old=self.background.get(i,{})
                # Past trading partners remain relevant through temporary
                # hostility or interruption, rather than immediately erasing
                # the merchant constituency's interest.
                if 'commercial' in old:
                    prior=old['commercial']
                    if self.market_volume[i,prior.target]+self.market_volume[prior.target,i]>.5:
                        if 'commercial' not in current or current['commercial'].initial<.30:
                            current['commercial']=prior
                self.background[i]=current
        # No offers in final window (nor rewards for running out the clock).
        if r<=self.c.rounds-self.c.window and (self.c.review_mode=='event' or (r-1)%self.c.window==0):
            for i in range(self.c.actors):self.evaluate_review(i,e,r)
        for i in range(self.c.actors):
            broken=sum(k[0]==i and r<=v for k,v in self.breach_until.items())
            self.will[i]=clip(self.will[i]-min(.12,self.c.breach_will*broken))
            self.estate_history[i].append((self.will[i],sum(k[0]==i for k in self.active_agendas),broken))
    def service_for(self,i,x,r):
        if self.c.politics_model in ('none','static','directional'):return None
        if self.c.service_model=='coordination':
            domains={'industry':('industrial',),'extract':('industrial',),'repair':('civic','industrial'),
                'mobilize':('land',),'reinforce':('land',),'fort':('land',),
                'foreign-right':('commercial',),'license-tech':('commercial',),'link':('commercial',),
                'office':('commercial',),'administer':('civic',),'stabilize':('civic',)}
            candidates=domains.get(x.kind,())
        else:
            estate={'industry':'industrial','mobilize':'land','foreign-right':'commercial','license-tech':'commercial',
                    'administer':'civic','repair':'civic'}.get(x.kind)
            candidates=(estate,) if estate else ()
        candidates=[estate for estate in candidates if self.service_tokens.get((i,estate),0)>=r]
        if not candidates:return None
        estate=min(candidates,key=lambda k:(self.service_tokens[i,k],k))
        # Actual local network: a functioning national capital or relevant
        # institution, and controlled connection to the recipient. Commercial
        # work is prepared at home, not magically at a foreign concession.
        domain={'industrial':'civil','land':'military','commercial':'commercial','civic':'civil'}[estate]
        inst=self.institutions.get((i,domain))
        hub=inst[0] if inst and inst[1]<=r else self.w.nations[i].capital
        t=self.w.sites[hub]
        if t.owner!=i or not E.active(t) or E.condition(t)<.5 or self.asset_cells.get(hub,{}).get('industry') in self.held(hub):return None
        if x.kind not in ('foreign-right','license-tech') and x.target!=hub and not owned_path(self.w,i,hub,x.target):
            # Administration can be supplied to a contiguous unintegrated
            # site through a connected neighbor, exactly as normal integration.
            if x.kind!='administer' or not self.connected(i,x.target,r,False):return None
        return estate
    def options(self,i,e,r):
        out=super().options(i,e,r)
        if self.c.politics_model in ('none','static'):return out
        active=[a for k,a in self.active_agendas.items() if k[0]==i and a.agreed]
        changed=[]
        self.flex_offers[i]=None
        if self.c.service_model=='coordination':
            # ONE explicitly offered administration/planning service per
            # checkpoint. Reduce abstract procurement capacity, not cash,
            # goods or factory/army requirements. No overlapping discounts.
            choices=[(x,self.service_for(i,x,r)) for x in out if x.cost>=1.0]
            choices=[(x,k) for x,k in choices if k]
            if choices:
                item,estate=max(choices,key=lambda z:(z[0].value,-z[0].target,z[0].kind,z[0].item))
                self.flex_offers[i]=(self.key_action(item),estate,min(.45,.18*item.cost))
        for x in out:
            signal=sum(self.relevance(a,x,e)*self.profiles[i][a.estate] for a in active)
            # Unpromised structural interests still exist. A promise adds a
            # specific obligation, not the entire national political system.
            if self.c.background_weight:
                active_estates={a.estate for a in active}
                signal+=self.c.background_weight*sum(self.relevance(a,x,e)*self.profiles[i][a.estate] for a in self.background.get(i,{}).values() if a.estate not in active_estates)
            bonus=self.c.agenda_bias*max(-1.,min(1.,signal))
            if self.c.policy_risk and x.kind in (*WAR,'sanction'):
                # This is a decision heuristic, not a penalty applied to
                # human orders. Estimate foregone commercial access and
                # broken promise from current delivered oil and reserves.
                target=x.target if x.kind=='sanction' else self.w.sites[x.target].owner if x.target>=0 else -1
                a=next((a for a in active if a.kind=='trade' and a.target==target),None)
                if a and not self.enemy_trade(i,target,r):
                    d=e['by'][i];stock=sum(t.stock['oil'] for t in E.owner_sites(self.w,i))
                    dependency=self.last_delivery[target,i,'oil']/max(.1,d['demand']['oil']+stock)
                    exposure=.8+1.8*min(1.,dependency)+.35*min(2.,self.trade_with(i,target))
                    bonus-=self.c.policy_risk*exposure*(.45 if x.kind=='prepare' else 1.)
            if self.c.service_model=='coordination':
                offer=self.flex_offers[i]
                if offer and self.key_action(x)==offer[0]:
                    x=replace(x,cost=x.cost-offer[2]);bonus+=.25
            elif self.service_for(i,x,r):bonus+=.45
            changed.append(replace(x,value=x.value+bonus))
        return changed
    def resolve_orders(self,e,r):
        plans=[self.choose(i,e,r) for i in range(self.c.actors)]
        # Use the same de-duplication as the inherited development resolver
        # before assigning finite support. A discarded factory design must
        # not redeem a commitment or claim a capacity saving.
        unique=[]
        for i,(acts,*_) in enumerate(plans):
            kept=[];sites=set();tech=set()
            for x in acts:
                if x.kind=='industry':
                    if x.target in sites:continue
                    sites.add(x.target)
                if x.kind in ('research-tech','license-tech'):
                    key=x.item.split(':')[0]
                    if key in tech or (i,key) in self.know or (i,key) in self.research:continue
                    tech.add(key)
                kept.append(x)
            idle=e['by'][i]['capacity'];cash=self.w.nations[i].gold;procure=0.
            for x in kept:
                extra=max(0,x.cost-idle);idle=max(0,idle-x.cost);procure+=extra;cash-=x.cash+x.bid+2*extra
            unique.append((kept,idle,cash,procure))
        plans=unique
        prior_jobs={id(p) for p in self.deliveries};prior_rights={id(x) for x in self.licenses};prior_research=set(self.research)
        before={t.id:(t.owner,t.factories,t.pending,t.integration,t.damage,t.will) for t in self.w.sites}
        service_candidates=[]
        for i,(acts,*_) in enumerate(plans):
            for x in acts:
                if self.c.service_model=='coordination':
                    offer=self.flex_offers.get(i)
                    if offer and self.key_action(x)==offer[0]:
                        service_candidates.append((i,offer[1],x))
                else:
                    estate=self.service_for(i,x,r)
                    if estate:service_candidates.append((i,estate,x))
                for a in self.active_agendas.values():
                    if a.actor==i and a.agreed:
                        v=self.relevance(a,x,e)
                        if v>.25:self.agenda_stats['aligned_orders']+=1
                        if v<-.25:self.agenda_stats['opposed_orders']+=1
        prior_hostile=self.w.hostile.copy()
        orig=self.choose;self.choose=lambda i,e,r:plans[i]
        try:ret=super().resolve_orders(e,r)
        finally:self.choose=orig
        used=Counter()
        for i,estate,x in service_candidates:
            if used[i]>=self.c.service_slots or self.service_tokens.get((i,estate),0)<r:continue
            if self.c.service_model=='coordination':
                # This service prepares the chosen paid order, before
                # resolution. A subsequent military loss cannot undo the
                # work. Refund-rejected concessions and license conflicts
                # do not count as paid services.
                if x.kind=='foreign-right' and not any(id(a) not in prior_rights and a.investor==i and a.site==x.target for a in self.licenses):continue
                if x.kind=='license-tech':
                    key=(i,x.item.split(':')[0]);proj=self.research.get(key)
                    if key in prior_research or not proj or proj[2]!='license':continue
                used[i]+=1;self.service_tokens.pop((i,estate))
                self.agenda_stats['services']+=1;self.agenda_stats['service_'+estate]+=1
                self.agenda_stats['capacity_saved']+=self.flex_offers[i][2]
                self.record(r,i,'service',None,source=estate,action=x.kind,site=x.target)
                continue
            # Recheck hub control after battles, not just intent.
            if not self.service_for(i,x,r):continue
            t=self.w.sites[x.target];owner,fac,pend,integ,damage,will=before[x.target]
            saved=False
            if x.kind=='industry' and t.owner==i and t.factories>fac and t.pending>pend and t.timer>1:
                t.timer-=1;saved=True
            elif x.kind=='mobilize':
                p=next((p for p in self.deliveries if id(p) not in prior_jobs and p.actor==i and p.target==x.target and p.component==x.item and p.unit<0 and p.remaining>1),None)
                if p:p.remaining-=1;saved=True
            elif x.kind=='foreign-right':
                right=next((a for a in self.licenses if id(a) not in prior_rights and a.investor==i and a.site==x.target and a.ready>r+1),None)
                if right:right.ready-=1;right.end-=1;saved=True
            elif x.kind=='license-tech':
                key=(i,x.item.split(':')[0]);proj=self.research.get(key)
                if key not in prior_research and proj and proj[2]=='license' and proj[1]>r+1:
                    self.research[key]=(proj[0],proj[1]-1,proj[2]);saved=True
            elif x.kind=='administer' and owner==t.owner==i and t.integration>1 and t.integration<integ and self.connected(i,t.id,r,False):
                t.integration-=1;saved=True
            elif x.kind=='repair' and owner==t.owner==i and t.damage<damage-EPS and t.damage>EPS:
                t.damage=max(0,t.damage-.15);saved=True
            if saved:
                used[i]+=1;self.service_tokens.pop((i,estate))
                self.agenda_stats['services']+=1;self.agenda_stats['service_'+estate]+=1
                self.record(r,i,'service',None,source=estate,action=x.kind,site=x.target)
        self.resolve_betrayals(r,prior_hostile)
        return ret

    def resolve_betrayals(self,r,prior_hostile):
        if self.c.trade_mode=='sustained':
            # Deliberately starting hostilities against the promised partner
            # breaks the pledge. Using defensive force after their aggression,
            # or an external shipment interruption, is not a betrayal.
            for key,a in list(self.active_agendas.items()):
                if a.kind!='trade' or not a.agreed:continue
                i,j=a.actor,a.target
                kinds=('battle','raid','blockade','sanction')
                first=next((ev for ev in self.turn_events if ev.get('event') in kinds and
                    {ev.get('actor'),ev.get('defender',ev.get('target'))}=={i,j}),None)
                if first and first.get('actor')==i and (r-prior_hostile.get(E.pair(i,j),-99)>3 or first.get('event')=='sanction'):
                    self.agenda_stats['expired']+=1;self.agenda_stats['expired_commercial']+=1
                    self.agenda_stats['breached']+=1;self.agenda_stats['commercial_betrayal']+=1
                    self.cooldown[key]=r+self.c.breach_cooldown;self.breach_until[key]=r+3
                    self.service_tokens.pop(key,None);self.active_agendas.pop(key)
                    self.record(r,i,'commercial_betrayal',a)
