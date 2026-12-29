"""Opportunity lifecycle experiments on the existing V6 physical production campaign."""
from pathlib import Path
import sys,random,math
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_production'))
from production import *
from collections import Counter
from dataclasses import dataclass

@dataclass(frozen=True)
class Offer:
    name:str; family:str; kinds:tuple; factor:float; cash:float; time:int; item:str=''
# Each offer changes the terms of exactly one existing legal real action.
# Positive paid cost; no generated output, money, cards, actions or standing.
OFFERS=(
    Offer('Industrial consortium','heavy',('industry','retrofit'),.80,1.35,1),
    Offer('Emergency works','civil',('industry','link','warehouse','repair','rebuild'),1.18,1.25,-1),
    Offer('Rail bond','civil',('link','warehouse'),.78,1.65,0),
    Offer('Resource concession','heavy',('extract',),.78,1.50,1),
    Offer('Land improvement','agrarian',('extract','industry'),.80,1.25,1,'food'),
    Offer('Port syndicate','naval',('link','office','shipyard'),.80,1.45,0),
    Offer('Public works','civil',('repair','rebuild','fort','administer'),.78,1.45,0),
    Offer('Mobilization contract','light',('mobilize','reinforce'),.83,1.60,0),
    Offer('Cash conservation','heavy',('industry','retrofit','extract'),1.22,.55,0),
    Offer('Frontier survey program','civil',('charter','survey','settle','administer'),.85,1.40,0),
    Offer('Commercial commission','naval',('office','warehouse','link'),1.18,.58,0),
    Offer('Agrarian cooperative','agrarian',('industry','extract'),1.18,.58,0,'food'),
)
@dataclass(frozen=True)
class LabRules(ProductionRules):
    lifecycle:str='G' # A2 C2 G / H I J K L / open (all opportunities)
    offer_hand:int=3
    offer_deck:int=6
    draft_every:int=3
    premium:float=1.
    context:str='mixed' # mixed or random choice
    agent:str='balanced' # balanced, opportunist, skeptical, longview
    retain:bool=False
    licensed:bool=False
    directed_rd:bool=False
    one_offer:bool=False
    contract_fee:float=1.12
    contract_cash:float=1.25
    prune:bool=False
    living:bool=False
    all_known:bool=False
    relief:bool=False
    rd_offer_cost:float=1.
    def __post_init__(self):
        super().__post_init__()
        assert self.lifecycle in ('A2','C2','G','H','I','J','K','L','open','none','T','U','V')
        assert 1<=self.offer_hand<=self.offer_deck<=len(OFFERS) and self.premium>=0 and self.premium<=1.5
        assert self.contract_fee>=1 and self.contract_cash>=1 and .65<=self.rd_offer_cost<=1

def rules(mode,**kw):
    return LabRules(mode if mode in ('A2','C2','none') else 'G','elastic',
        output='stock',major_only=True,implicit_retrofit=True,foundation=True,
        route_projects=True,trade_stock=True,lifecycle=mode,**kw)

def is_offer(k):return k<=-2
def oi(k):return -2-k
def code(j):return -2-j

class LabGame(ProductionGame):
    def __init__(self,c,w,ru,shock='none',trace=False,deck_salt=0):
        super().__init__(c,w,ru)
        self.offer_rng=[random.Random(47017+c.seed*2711+i*89+deck_salt*104729) for i in range(c.actors)]
        if deck_salt:
            for i in range(c.actors):self.rng[i].seed((c.seed+7)*100003+i*7937+deck_salt*104729)
        self.portfolio=[set(x.sample(range(len(OFFERS)),self.rule(i).offer_deck)) for i,x in enumerate(self.offer_rng)]
        self.deck_draw=[[] for _ in self.known];self.deck_disc=[[] for _ in self.known]
        self.offer_hand=[[] for _ in self.known];self.retain=[None for _ in self.known]
        self.program=[None for _ in self.known];self.offer_uses=[Counter() for _ in self.known]
        self.offer_stats=[Counter() for _ in self.known];self.decision=[]
        self.shock=shock;self.trace_enabled=trace;self.orig={};self.manual={}
        for i in range(c.actors):
            if self.rule(i).all_known:self.known[i].update(range(len(CAT)))
        self._actor=0
        self.temp=[set() for _ in self.known]
        self.temp_deck=[set() for _ in self.known]
        self.temp_cycle=[[] for _ in self.known]
        self.carry=[None for _ in self.known]
        self.carried=[None for _ in self.known]
        if shock=='poor':
            for t in E.owner_sites(w,0):t.factories=0;t.pending=0;t.recipes={}
    def tick(self,r):
        super().tick(r)
        if self.shock=='oil' and r==9:
            self.orig={t.id:t.extraction['oil'] for t in self.w.sites if t.home==0}
            for j in self.orig:self.w.sites[j].extraction['oil']=0.
        if self.shock=='oil' and r==15:
            for j,v in self.orig.items():self.w.sites[j].extraction['oil']=max(v,self.w.sites[j].extraction['oil'])
    def offer_match(self,i,j,a):
        o=OFFERS[j];ru=self.rule(i)
        if a.target<0 or a.kind in OPERATIONS:return False
        t=self.w.sites[a.target]
        if a.kind=='mobilize' and a.item in ('fleet','naval') and j==7:return False
        if ru.lifecycle=='I': # same terms, broader sector-based eligible methods
            return a.kind in BUILD|CLAIMS|{'retrofit','shipyard','administer','mobilize','reinforce'} and sector(a,self)==o.family
        if a.kind not in o.kinds:return False
        if o.family=='naval' and j==5 and not t.coast:return False
        if o.item=='food' and a.item not in ('food','agro','bioprocess'):return False
        return True
    def adjust(self,i,j,a):
        o=OFFERS[j];p=self.rule(i).premium
        return replace(a,cost=a.cost*(1+(o.factor-1)*p),cash=a.cash*(1+(o.cash-1)*p))
    def duration(self,a,ru,rd=False,k=-1):
        d=super().duration(a,ru,rd,k)
        if not is_offer(k) or rd:return d
        # Only major investment funding timing can change. All inherited physical
        # activation and recruitment times remain in place.
        if a.kind in ('industry','retrofit','shipyard'):
            return max(1,d+OFFERS[oi(k)].time)
        return d
    def fit(self,i,j,raw,e):
        scores=[a.value-.16*a.cost-.23*a.cash for a in raw if self.offer_match(i,j,a)]
        return max(scores,default=0.)
    def weighted(self,i,pool,n,raw,e,context):
        rng=self.offer_rng[i];pool=sorted(pool);out=[]
        while pool and len(out)<n:
            weights=[1.+min(8.,max(0.,self.fit(i,j,raw,e))) if context else 1. for j in pool]
            j=rng.choices(pool,weights=weights,k=1)[0];out.append(j);pool.remove(j)
        return out
    def refresh(self,i,raw,e,r):
        super().refresh(i,raw,e,r)
        ru=self.rule(i);m=ru.lifecycle;st=self.offer_stats[i];rng=self.offer_rng[i]
        self.offer_hand[i]=[]
        self.temp[i]=set()
        if m in ('T','U','V'):
            # Temporary engineering access to new physical projects (not
            # a price variant of routine work). No knowledge added on play.
            pool=set(range(len(CAT)))-self.known[i]
            if ru.licensed:
                pool={k for k in pool if any(k in self.known[j] and j!=i and not self.enemy_trade(i,j,r) and self.market_volume[i,j]+self.market_volume[j,i]>.10 for j in range(self.c.actors))}
            if m=='V':
                # One of the existing hand slots can become a narrowly
                # contextual foundational-work contract in an actual shortage.
                # No gifted capacity, output or knowledge. Preserves ordinary actions.
                limit=ru.offer_hand
                if ru.relief and (e['by'][i]['power']<1.2 or sum(e['by'][i]['short'].values())>4):
                    opts=[j for j in (2,3,6) if self.fit(i,j,raw,e)>0]
                    if opts:
                        self.offer_hand[i]=self.weighted(i,opts,1,raw,e,True)
                        limit=max(1,limit-1)
                # A small deck of project designs; developing one permanently
                # removes it from circulation. Optional swap changes direction.
                deck=self.temp_deck[i];deck.intersection_update(pool)
                if len(deck)<min(ru.offer_deck,len(pool)):
                    deck.update(rng.sample(sorted(pool-deck),min(ru.offer_deck-len(deck),len(pool-deck))))
                if r%ru.draft_every==1 and pool-deck and deck:
                    opts=rng.sample(sorted(pool-deck),min(3,len(pool-deck)))
                    best=max(opts,key=lambda k:self.offer_value(i,k,raw,e))
                    worst=min(sorted(deck),key=lambda k:self.offer_value(i,k,raw,e))
                    if self.offer_value(i,best,raw,e)>self.offer_value(i,worst,raw,e)+.35:
                        deck.discard(worst);deck.add(best);st['swaps']+=1
                self.temp_cycle[i]=[k for k in self.temp_cycle[i] if k in deck]
                self.carried[i]=None
                if ru.retain and self.carry[i] in deck:
                    k=self.carry[i];self.temp[i].add(k);self.carried[i]=k
                    self.temp_cycle[i]=[x for x in self.temp_cycle[i] if x!=k]
                fits={}
                if ru.living:
                    for a,k,rd in super().variants(i,raw,e,r,deck):
                        if k in deck:fits[k]=max(fits.get(k,0),a.value)
                while len(self.temp[i])<min(limit,len(deck)):
                    if not self.temp_cycle[i]:
                        self.temp_cycle[i]=sorted(deck-self.temp[i]);rng.shuffle(self.temp_cycle[i])
                    if ru.living:
                        k=rng.choices(self.temp_cycle[i],weights=[1+max(0.,fits.get(k,0.)) for k in self.temp_cycle[i]],k=1)[0]
                        self.temp_cycle[i].remove(k);self.temp[i].add(k)
                    else:self.temp[i].add(self.temp_cycle[i].pop())
                return
            if pool:
                candidates=sorted(pool)
                while candidates and len(self.temp[i])<ru.offer_hand:
                    weights=[1+max(0,self.offer_value(i,k,raw,e)) if ru.context!='random' else 1 for k in candidates]
                    k=rng.choices(candidates,weights=weights,k=1)[0];self.temp[i].add(k);candidates.remove(k)
            return
        if m not in ('H','I','J','K','L','open'):return
        if m=='open':self.offer_hand[i]=list(range(len(OFFERS)));return
        context=ru.context!='random'
        if m in ('H','I','J'):
            # Bounded deck customization: optional replacement, not universal
            # free expansion. J uses living weighted drafts; H/I uniform offers.
            if r%ru.draft_every==1:
                pool=self.weighted(i,set(range(len(OFFERS)))-self.portfolio[i],3,raw,e,m=='J' and context)
                if pool:
                    best=max(pool,key=lambda j:(self.fit(i,j,raw,e),-j))
                    worst=min(self.portfolio[i],key=lambda j:(self.fit(i,j,raw,e),j))
                    if self.fit(i,best,raw,e)>self.fit(i,worst,raw,e)+.35:
                        self.portfolio[i].remove(worst);self.portfolio[i].add(best);st['swaps']+=1
                        self.deck_draw[i]=[k for k in self.deck_draw[i] if k!=worst]
                        self.deck_disc[i]=[k for k in self.deck_disc[i] if k!=worst]
                        self.deck_disc[i].append(best)
            if m=='J':
                self.offer_hand[i]=self.weighted(i,self.portfolio[i],ru.offer_hand,raw,e,context)
            else:
                # true without-replacement circulation; cycle boundary cannot
                # produce duplicate copies in a hand.
                former=set(self.deck_draw[i]+self.deck_disc[i])
                self.deck_disc[i].extend(sorted(self.portfolio[i]-former))
                while len(self.offer_hand[i])<min(ru.offer_hand,len(self.portfolio[i])):
                    if not self.deck_draw[i]:
                        self.deck_draw[i]=self.deck_disc[i];self.deck_disc[i]=[];rng.shuffle(self.deck_draw[i])
                    j=self.deck_draw[i].pop();self.offer_hand[i].append(j)
                self.deck_disc[i].extend(self.offer_hand[i])
                assert len(set(self.deck_disc[i]+self.deck_draw[i]))==len(self.portfolio[i])
            return
        if m=='K' and self.program[i] and self.program[i][1]>=r:
            self.offer_hand[i]=[self.program[i][0]];return
        self.offer_hand[i]=self.weighted(i,range(len(OFFERS)),ru.offer_hand,raw,e,context)
        if m=='L' and ru.retain and self.retain[i] is not None:
            j=self.retain[i]
            if j not in self.offer_hand[i]:self.offer_hand[i][-1]=j
    def candidates_for_rd(self,i,raw,e,r):
        out=super().candidates_for_rd(i,raw,e,r)
        if self.rule(i).lifecycle in ('U','V') and not self.rule(i).directed_rd:
            # Same paid R&D, but learn from currently actionable technical
            # opportunities rather than a complete deterministic catalogue.
            return [(a,k) for a,k in out if k in self.temp[i] or k in self.known[i]]
        if self.rule(i).rd_offer_cost<1:
            out=[(replace(a,cost=a.cost*self.rule(i).rd_offer_cost) if k in self.temp[i] else a,k) for a,k in out]
        return out
    def variants(self,i,raw,e,r,eligible):
        base=super().variants(i,raw,e,r,eligible)
        if self.rule(i).lifecycle in ('T','U','V'):
            # All permanent permits remain usable. A licensed project has
            # the same paid physical effect, with extra contractor fee.
            out=base+[(replace(a,cost=a.cost*self.rule(i).contract_fee,cash=a.cash*self.rule(i).contract_cash),k,rd)
                         for a,k,rd in super().variants(i,raw,e,r,self.temp[i])
                         if k in self.temp[i]]
            if self.rule(i).relief:
                for j in self.offer_hand[i]:
                    for a,k,rd in base:
                        if k==-1 and self.offer_match(i,j,a):
                            if j==3 and a.item!=max(GOODS,key=lambda q:e['by'][i]['short'][q]):continue
                            out.append((self.adjust(i,j,a),code(j),False))
            return out
        # Opportunity wrappers never wrap bulk projects, because those have
        # an extra completion effect. They may wrap permanent recipe permits.
        if self.rule(i).lifecycle not in ('H','I','J','K','L','open'):return base
        unique={}
        for a,k,rd in base:
            if rd or k>=0 and CAT[k].kind!='industry':continue
            unique.setdefault(self.key_action(a),a)
        out=list(base)
        for j in self.offer_hand[i]:
            for a in unique.values():
                if self.offer_match(i,j,a):
                    b=self.adjust(i,j,a)
                    if self.rule(i).prune:
                        ru=self.rule(i)
                        if b.cost>=a.cost-EPS and b.cash>=a.cash-EPS and self.duration(b,ru,False,code(j))>=self.duration(a,ru,False,-1):continue
                    out.append((b,code(j),False))
        return out
    def phase_metrics(self,i,e,r,raw,variants,wallet,cash,reserved,eligible):
        ru=self.rule(i);st=self.offer_stats[i];st['phases']+=1
        def feasible(a,k,rd=False):
            credit,_=self.local_credit(i,a,e,reserved) if not rd else (0.,[])
            d=self.duration(a,ru,rd,k);sec='naval' if a.kind=='shipyard' else sector(a,self)
            return wallet.quote(sec,(a.cost-credit)/d) is not None and a.cash+a.bid<=cash+EPS and r+d-1<self.c.rounds
        def worth(a,k):
            return a.value-.16*a.cost-.23*(a.cash+a.bid)-.1*(self.duration(a,ru,False,k)-1)
        available=[(a,k) for a,k,rd in variants if not rd and feasible(a,k)]
        normal={(self.key_action(a)):a for a,k in available if not is_offer(k)}
        cards=[(a,k) for a,k in available if is_offer(k) or k>=0]
        vis=self.offer_hand[i] if ru.lifecycle in ('H','I','J','K','L','open') else list(eligible)
        if ru.lifecycle in ('T','U','V'):vis=list(self.temp[i])+[code(j) for j in self.offer_hand[i]];cards=[(a,k) for a,k in cards if k in self.temp[i] or is_offer(k)]
        live={oi(k) if is_offer(k) else k for a,k in cards if (is_offer(k) if ru.lifecycle in ('H','I','J','K','L','open') else k>=0)}
        if ru.lifecycle in ('T','U','V'):live={k for a,k in cards}
        st['no_offered']+=int(not vis);st['visible']+=len(vis);st['live']+=len(live);st['dead_phase']+=int(bool(vis) and not live)
        st['empty_phase']+=int(not available);st['actions']+=len(available)
        st['groups']+=len({(a.kind,a.item if a.kind in ('industry','extract','mobilize') else '') for a,k in available})
        st['card_alternatives']+=len(cards)
        # Viable alternative categories near the heuristic best. This is an
        # inspectable proxy, not evidence of fun or true optimality.
        best=max((worth(a,k) for a,k in available),default=0.)
        st['near_best']+=len({a.kind for a,k in available if worth(a,k)>=max(.4,best*.85)})
        st['card_near_best']+=int(any(worth(a,k)>=max(.4,best*.85) for a,k in cards))
        st['choice_tradeoff']+=int(any(is_offer(k) and self.key_action(a) in normal and (a.cost-normal[self.key_action(a)].cost)*(a.cash-normal[self.key_action(a)].cash)<0 for a,k in cards))
        if ru.lifecycle=='A2':
            permanent=super().variants(i,raw,e,r,self.known[i])
            missing=[a for a,k,rd in permanent if k>=0 and k not in eligible and feasible(a,k)]
            st['blocked_best']+=int(any(worth(a,k)>best+.1 for a,k,rd in permanent if k>=0 and k not in eligible and feasible(a,k)))
            st['missing']+=len(missing)
        if self.trace_enabled and i==0 and r in (3,8,10,15,20):
            def view(a,k):
                return dict(kind=a.kind,item=a.item,target=a.target,capacity=round(a.cost,2),cash=round(a.cash+a.bid,2),duration=self.duration(a,ru,False,k),unit=a.unit,card=OFFERS[oi(k)].name if is_offer(k) else CAT[k].name if k>=0 else None,value=round(worth(a,k),2))
            # collapse per action kind/card for manageable player decisions
            shortlist={}
            for a,k in sorted(available,key=lambda ak:worth(*ak),reverse=True):shortlist.setdefault((a.kind,a.item,k),view(a,k))
            ordinary=[x for x in shortlist.values() if x['card'] is None][:12]
            cardopts=[x for x in shortlist.values() if x['card'] is not None][:12]
            rdopts=[dict(kind=a.kind,item=a.item,target=a.target,capacity=round(a.cost,2),cash=round(a.cash,2),duration=self.duration(a,ru,True,k),unit=-1,card='R&D '+CAT[k].name) for a,k,rd in variants if rd and feasible(a,k,True)]
            # Project/site-specific conditions and visible information, not
            # opposing hidden plans. Rank only to compact the fixture.
            own=[dict(id=t.id,region=t.region,coast=t.coast,factories=t.factories,pending=t.pending,will=round(t.will,2),damage=round(t.damage,2),link=t.link,warehouse=t.warehouse,resources={k:round(t.geology[k],2) for k in GOODS},stocks=round(sum(self.bins[t.id].values()),2)) for t in E.owner_sites(self.w,i)]
            self.decision.append(dict(wallet={k:round(v,2) for k,v in wallet.left.items()},known=[CAT[k].name for k in sorted(self.known[i])],temporary=[CAT[k].name for k in sorted(self.temp[i])],jobs=[dict(kind=j.action.kind,item=j.action.item,target=j.action.target,paid=round(j.paid,2),total=round(j.total,2),ticks=j.ticks,duration=j.duration) for j in self.jobs[i]],sites=own,round=r,actor=i,role=self.c.roles[i],capacity=round(sum(wallet.left.values()),2),cash=round(cash,2),stocks=round(sum(sum(self.bins[t.id].values()) for t in E.owner_sites(self.w,i)),2),power=round(e['by'][i]['power'],2),short={k:round(v,2) for k,v in e['by'][i]['short'].items()},visible=[OFFERS[j].name for j in self.offer_hand[i]],options=ordinary+cardopts+rdopts[:6],selected=[]))
    def picked(self,i,r,a,k,rd):
        if rd:return
        st=self.offer_stats[i];st['picks']+=1
        if self.rule(i).lifecycle in ('T','U','V') and k in self.temp[i]:
            st['offer_picks']+=1;self.offer_uses[i][k]+=1;st['offer_'+a.kind]+=1
        if is_offer(k):
            j=oi(k);st['offer_picks']+=1;self.offer_uses[i][k if self.rule(i).relief else j]+=1
            st['offer_'+a.kind]+=1
            if self.rule(i).lifecycle=='K' and (not self.program[i] or self.program[i][1]<r):self.program[i]=(j,r+2)
        if self.trace_enabled and self.decision and self.decision[-1]['round']==r and i==0:
            self.decision[-1]['selected'].append(dict(kind=a.kind,target=a.target,item=a.item,capacity=round(a.cost,2),cash=round(a.cash+a.bid,2),card=OFFERS[oi(k)].name if is_offer(k) else CAT[k].name if k>=0 else None))

    def _plan(self,i,e,r,raw):
        self._actor=i
        ru=self.rule(i);st=self.stats_by[i];cap=mix(self,i,e,ru);wallet=Wallet(cap.copy(),.30 if ru.capacity.startswith('elastic') else 0.);cash=self.w.nations[i].gold
        paid=0.;pre_cash=0.;procure=0.;done=[];keep=[];finished=set();reserved=Counter();orders=[]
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
        # Optional one-for-one swap of an unaffordable hand card; no extra
        # draw or acquired capability. Always keep ordinary actions.
        def possible(a,k):
            credit,_=self.local_credit(i,a,e,reserved)
            d=self.duration(a,ru,False,k);sec=sector(a,self)
            if a.kind=='shipyard':sec='naval'
            return wallet.quote(sec,(a.cost-credit)/d) is not None and a.cash+a.bid<=cash+EPS
        def usable(v,k):return any(kk==k and not rd and possible(a,kk) for a,kk,rd in v)
        live={k for k in eligible if usable(variants,k)}
        st['no_specialist']+=int(bool(eligible) and not live)
        st['available_specialist']+=len(live);st['hand_slots']+=len(eligible)
        if ru.hand_fix=='adapt' and ru.architecture=='A2' and set(eligible)-live:
            alt=self.variants(i,raw,e,r,set(self.known[i])-set(eligible))
            pool=sorted({k for a,k,rd in alt if k>=0 and possible(a,k)})
            if pool:
                old=min(set(eligible)-live);new=self.rng[i].choice(pool)
                # swap out one card from hand with one that was already in deck
                for pile in (self.draw[i],self.discard[i]):
                    if new in pile:pile.remove(new);pile.append(old);break
                self.hands[i][self.hands[i].index(old)]=new;eligible=set(self.hands[i])
                variants=self.variants(i,raw,e,r,eligible);live={k for k in eligible if usable(variants,k)};st['adapted']+=1
        st['no_specialist_after']+=int(bool(eligible) and not live)
        # Optional explicit production commitment before competing projects.
        if ru.priority:
            m=self.plan_manufacturing(i,e,r,wallet,ru.priority*sum(cap.values()),reserved,orders,True);paid+=m;st['manufacturing_paid']+=m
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
        self.phase_metrics(i,e,r,raw,variants,wallet,cash,reserved,eligible)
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
                if a.kind in BUILD|{'retrofit','administer','shipyard'} and sk in sites:continue
                if a.kind in CLAIMS and (len(claims)>=self.c.expansion_slots or a.target in claims):continue
                if a.kind in ('mobilize','reinforce') and pending>=2:continue
                if rd and rd_started:continue
                if k>=0 and not rd and ru.architecture in ('A2','C2') and k in used:continue
                if ru.lifecycle in ('T','U','V') and k in self.temp[i] and k in used:continue
                if is_offer(k) and (k in used or (ru.lifecycle in ('K','L') or ru.one_offer) and any(is_offer(x) for x in used)):continue
                credit,credits=self.local_credit(i,a,e,reserved) if not rd else (0.,[])
                a=replace(a,cost=a.cost-credit)
                dur=self.duration(a,ru,rd,k)
                if dur>1 and r+dur-1>=self.c.rounds:continue
                first=a.cost/dur;sec='naval' if a.kind=='shipyard' else sector(a,self)
                if sec=='rd' and ru.capacity not in ('science','elastic_science'):sec='flex'
                if rd:sec='rd' if ru.capacity in ('science','elastic_science') else 'flex'
                allowance=1.5-procure if dur==1 and not rd and k==-1 and a.kind!='shipyard' else 0.
                q=wallet.quote(sec,first,allowance)
                # Ordinary foundational work is never restricted by the sector
                # label alone: mobilize generic effort, with a bounded penalty.
                # Specialist projects still need suitable capacity.
                if q is None and ru.foundation and k==-1 and not rd and (a.kind in BUILD|CLAIMS or a.kind=='mobilize' and a.item in ('line','rifles','balanced','cavalry')):
                    alt=wallet.quote('flex',first*1.10,allowance)
                    if alt is not None:
                        a=replace(a,cost=a.cost*1.10);first*=1.10;sec='flex';q=alt
                if q is None:
                    if sum(wallet.left.values())+EPS>=first:blocked.add((a.kind,a.target,k,rd))
                    continue
                extra=q[1]
                if a.cash+a.bid+2*extra>cash+EPS:continue
                # No arbitrary reward for smoothing or playing cards.
                value=a.value-.16*(a.cost+q[2])-.23*(a.cash+a.bid)-.10*(dur-1)-.4*extra
                if ru.policy=='exploit' and a.kind in ('industry','extract'):value+=.5
                if is_offer(k):
                    if ru.agent=='opportunist':value+=.22
                    elif ru.agent=='skeptical':value-=.22
                    elif ru.agent=='longview':value+=.18*(a.kind in ('industry','extract','link'))-.12*(dur-1)
                if (i,r) in self.manual:
                    order=self.manual[i,r]
                    label=OFFERS[oi(k)].name if is_offer(k) else CAT[k].name if k>=0 and not rd else ('R&D '+CAT[k].name if rd else None)
                    for z,d in enumerate(order):
                        if all(d.get(key)==val for key,val in (('kind',a.kind),('item',a.item),('target',a.target),('card',label))):
                            value+=100-2*z;break
                tie=(value,-a.target,a.kind,a.item,-a.unit,-k)
                if best is None or tie>best[0]:best=(tie,a,k,rd,dur,first,sec,q,credits)
            if best is None or best[0][0]<.4:break
            _,a,k,rd,dur,first,sec,q,credits=best;
            for j,p,qty in credits:reserved[j,p]+=qty
            if not rd and product(a,self) and a.target in e['keys'] and e['keys'][a.target][0]==i:
                self.next_need[i,a.target][self.good(i,product(a,self))]+=.4*(a.cost+sum(qty for _,_,qty in credits))
            wallet.pay(q);extra=q[1];procure+=extra;paid+=q[2];st['conversion']+=q[2]
            cash-=a.cash+a.bid+2*extra;keys.add(self.key_action(a));sites.add(('industry' if a.kind=='retrofit' else a.kind,a.target))
            if a.unit>=0:units.add(a.unit)
            if a.kind not in OPERATIONS:national+=1
            if a.kind in CLAIMS:claims.add(a.target)
            if a.kind in ('mobilize','reinforce'):pending+=1
            if rd:rd_started=True
            if k!=-1 and not rd:used.add(k)
            self.picked(i,r,a,k,rd)
            if dur>1 or rd or k>=0 or a.kind=='shipyard':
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
        # Residual capacity is optional inventory production, bounded by real
        # demand, local storage and actual powered industrial throughput.
        spare=sum(wallet.left.values());st['idle_before_buffer']+=spare
        m=self.plan_manufacturing(i,e,r,wallet,spare,reserved,orders);paid+=m;st['manufacturing_paid']+=m
        self.stockplan[i]=(reserved,orders)
        st['spare_buffer']+=m
        # Optional real civilian provisioning, consumed locally to alleviate
        # existing welfare need; no stock, no automatic abstract VP.
        if ru.civil:
            civ=[]
            for t in sorted(E.owner_sites(self.w,i),key=lambda t:(t.will,t.id)):
                if t.id not in e['keys'] or t.will>=.9 or not self.site_allowed(i,t,'works',e):continue
                g=e['groups'][e['keys'][t.id]]
                if g.food<.8:continue
                qty=min(1.,(.9-t.will)/.05,self.production_limit[t.id],sum(wallet.left.values())/1.2)
                if qty<.05:continue
                q=wallet.quote('flex',1.2*qty)
                if q is None:continue
                wallet.pay(q);cost=1.2*qty+q[2];paid+=cost;self.production_limit[t.id]-=qty;civ.append((t.id,qty));st['civil_paid']+=cost
            self.civilplan[i]=civ

        st['no_project']+=int(not chosen and not starts and not done)
        st['all_idle']+=int(sum(wallet.left.values())>.90*sum(cap.values()) and sum(cap.values())>.1)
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
        for j in list(done):
            if j.action.kind=='shipyard':
                self.shipyard_done.append((i,j.action.target));done.remove(j);st['project_completed']+=1
        if ru.lifecycle=='V' and ru.retain:
            pool=self.temp[i]-used-{self.carried[i]}
            self.carry[i]=max(pool,key=lambda k:self.offer_value(i,k,raw,e),default=None)
        if ru.lifecycle=='L' and ru.retain:
            pool=[j for j in self.offer_hand[i] if code(j) not in used]
            self.retain[i]=max(pool,key=lambda j:self.fit(i,j,raw,e),default=None)
        return chosen,starts,done,paid,pre_cash
