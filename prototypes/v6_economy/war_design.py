"""Experiment 03: goal-led conflict, negotiated peace, and economic payback.
No direct VP reward for battle or peace deals. All numbers are experimental.
"""
from dataclasses import dataclass, field, replace
from collections import Counter
import math

GOODS=("oil","ore","food")
MODES=("baseline","payback","limited","preventive","leverage")

def pair(a,b):return (min(a,b),max(a,b))

@dataclass
class Goal:
    initiator:int
    defender:int
    site:int
    kind:str # acquire, deny
    good:str
    started:int
    initial_damage:int
    battles:int=0
    victories:int=0
    defeats:int=0
    last:int=0
    initial_vp:float=0
    gains:float=0

@dataclass
class Access:
    seller:int
    buyer:int
    good:str
    amount:float
    until:int
    price:float=0.85

class WarDesign:
    def __init__(self,c):
        self.c=c;self.active={};self.truces={};self.access=[];self.metrics=Counter();self.durations=[];self.outcomes=[];self.proposals={};self.past_pairs=set();self.preparing={}
    def allowed(self,a,b,r):return self.truces.get(pair(a,b),0)<r
    def hostile(self,r,old):
        if self.c.war_mode=="payback":return old
        return set(self.active)
    def supplies(self,raw,needs,ns,r):
        """Prioritized temporary paid supply; remaining surplus may be traded normally."""
        supply=[x.copy() for x in raw];deals=[]
        self.access=[a for a in self.access if a.until>=r]
        for a in self.access:
            surplus=max(0,supply[a.seller][a.good]-needs[a.seller][a.good])
            requested=max(0,needs[a.buyer][a.good]-supply[a.buyer][a.good])
            q=min(a.amount,surplus,requested,ns[a.buyer].gold/a.price)
            if q>.05:
                supply[a.seller][a.good]-=q;supply[a.buyer][a.good]+=q
                ns[a.buyer].gold-=q*a.price;ns[a.seller].gold+=q*a.price
                self.metrics["access_deliveries"]+=1;self.metrics["access_volume"]+=q
                deals.append((a.seller,a.buyer,a.good,q))
            else:self.metrics["access_missed"]+=1
        return supply,deals
    def estimate(self,p,l,ls,lands,ns,supply,needs,ready,budget,r,operating,raw,trade_deals,rng):
        q=l.owner
        opp=[x for x in lands if x.owner==q]
        # Observation error affects the local defender estimate; payback assumes a
        # two-tick integration delay and a damaged asset, not instant full yields.
        power=(ns[p].army+min(1.75,max(0,budget-.35*ns[p].army)/2))*ready
        defense=(ns[q].army/max(1,len(opp))*2.05+1+l.infra)*rng.uniform(.82,1.18)
        odds=power/max(.01,power+defense)
        incoming=supply.copy()
        for seller,buyer,g,qty in trade_deals:
            if seller==q and buyer==p:incoming[g]-=qty
            if seller==p and buyer==q:incoming[g]+=qty
        incoming={g:max(0,v) for g,v in incoming.items()}
        before=operating(ls,ns[p],self.c.model,supply,False)[0]
        at_war=operating(ls,ns[p],self.c.model,incoming,False)[0]
        # Compare the incremental productive benefit including resource complementarity.
        candidate=replace(l,owner=p,integration=0,damage=0)
        added={g:incoming[g]+candidate.extract[g] for g in GOODS}
        after=operating(ls+[candidate],ns[p],self.c.model,added,False)[0]
        marginal=max(0,after-at_war)
        future=min(7,max(0,self.c.rounds-r-1))
        # Express upside/cost as rough production equivalents. Nonlinear standing
        # gains and damage risk are imperfect proxies; no points are awarded here.
        resource_gap={g:max(0,needs[g]-supply[g]) for g in GOODS}
        good=max(GOODS,key=lambda g:resource_gap[g]*candidate.extract[g])
        strategic=resource_gap[good]*candidate.extract[good]
        latent=.45*sum(candidate.geology.values())+.8*len(candidate.projects)
        trade_loss=max(0,before-at_war)*min(3,max(0,self.c.rounds-r))
        cost=3.5+2*(.65*odds+1.5*(1-odds))+2.2*odds+trade_loss
        # Estimate peaceful reinvestment opportunity, scaled by unclaimed land.
        free=sum(1 for x in lands if x.owner<0 and any(j.id in x.neighbors for j in ls))
        alternative=2.5+min(3,free)*1.5+.09*budget
        acquire=(odds*(marginal*.7*future+min(5,strategic)+min(3,latent))-cost-alternative)
        # Preventive intervention values an imminent rival trajectory, not mere current
        # VP. A denial war gains no territory, and may still fail to damage the site.
        pending=sum(len(x.projects) for x in opp)
        threat=max(0,ns[q].vp-ns[p].vp)+.7*pending
        local_latent=1.4*len(l.projects)+.45*sum(l.geology.values())+.8*l.factories
        denial=odds*(local_latent*min(4,max(0,self.c.rounds-r))*.8+min(9,threat)*.8)-cost-alternative
        if odds<.45:acquire-=4;denial-=4
        if self.c.war_mode!="preventive" or l.damage>=2 or (not l.projects and not l.factories):denial=-math.inf
        # Leverage is a third option: request ongoing commercial access rather
        # than seize land. We still estimate the fallback acquisition path.
        kind="deny" if denial>acquire else "acquire"
        merit=max(acquire,denial)*self.c.aggression
        return merit,odds,kind,good if strategic>.3 else "",marginal,trade_loss
    def policy(self,p,ls,net,lands,ns,raw,needs,supply,ready,budget,r,trade_deals,hostile,rng,operating,border,fallback):
        if not self.c.war or r<3:return fallback()
        best=None
        for j in border(lands,p):
            l=lands[j];q=l.owner
            if q<0 or not self.allowed(p,q,r):continue
            existing=self.active.get(pair(p,q))
            # Limit initiators to their announced objective while it is attainable.
            if existing and existing.initiator==p and existing.site!=j:continue
            if existing and existing.initiator==p and existing.kind=="deny" and l.damage>existing.initial_damage:continue
            merit,odds,kind,good,marginal,trade_loss=self.estimate(p,l,net,lands,ns,supply,needs,ready,budget,r,operating,raw,trade_deals,rng)
            if existing and existing.initiator==p:kind=existing.kind;good=existing.good
            if existing and existing.defender==p and existing.site==j:merit+=2.5 # reclamation
            if self.c.war_mode=="leverage" and good and trade_loss==0:merit+=.8
            if best is None or merit>best[0]:best=(merit,j,kind,good)
        if best and best[0]>self.c.war_threshold:
            q=lands[best[1]].owner
            if self.c.prep_rounds and pair(p,q) not in self.active:
                old=self.preparing.get(p)
                start=old[1] if old and old[0]==q and old[2]==r-1 else r
                self.preparing[p]=(q,start,r)
                if r-start<self.c.prep_rounds:
                    return "defend",None
            self.proposals[p]=(best[1],best[2],best[3])
            return "attack",best[1]
        self.preparing.pop(p,None)
        return fallback()
    def on_battle(self,p,q,j,r,lands,ns):
        key=pair(p,q)
        if self.c.war_mode=="payback":return None
        if key not in self.active:
            prop=self.proposals.get(p,(j,"acquire",""))
            kind,good=(prop[1],prop[2]) if prop[0]==j else ("acquire","")
            self.preparing.pop(p,None)
            self.active[key]=Goal(p,q,j,kind,good,r,lands[j].damage,last=r,initial_vp=ns[p].vp)
            self.metrics["war_goals"]+=1;self.metrics["goal_"+kind]+=1
            self.metrics["repeat_wars"]+=int(key in self.past_pairs);self.past_pairs.add(key)
        goal=self.active[key];goal.battles+=1;goal.last=r
        return goal
    def battle_result(self,goal,p,won):
        if goal is None:return
        if p==goal.initiator:
            goal.victories+=int(won);goal.defeats+=int(not won)
        else:
            goal.defeats+=int(won);goal.victories+=int(not won)
    def close(self,key,r,reason,ns,goal_met,fulfilled=False):
        goal=self.active.pop(key)
        self.truces[key]=r+self.c.truce_rounds
        self.metrics["peace_deals"]+=1;self.metrics["peace_"+reason]+=1
        self.metrics["met_goals"]+=int(goal_met)
        self.metrics["fulfilled_interest"]+=int(goal_met or fulfilled)
        self.durations.append(r-goal.started+1)
        self.outcomes.append((goal.initiator,goal.defender,reason,goal.battles,goal_met))
    def negotiate(self,r,lands,ns,raw,needs,plans,ready):
        if self.c.war_mode=="payback":return
        for key,g in list(self.active.items()):
            a,b=g.initiator,g.defender;l=lands[g.site]
            alive_a=any(x.owner==a for x in lands);alive_b=any(x.owner==b for x in lands)
            actual=l.owner==a if g.kind=="acquire" else l.damage>g.initial_damage
            if not (alive_a and alive_b):
                self.close(key,r,"elimination",ns,actual);continue
            a_power=ns[a].army*ready[a];b_power=ns[b].army*ready[b]
            # Mutual acceptance: defender will not casually accept loss when it has
            # an overwhelming opportunity to recover. Both can stop if no active
            # offensive intent remains, or costs accumulated and gains look poor.
            attacker_advantage=a_power/max(.5,b_power)
            resigned=attacker_advantage>=.8 or g.battles>=3 or r-g.last>=2
            if actual and resigned:
                self.close(key,r,"objective",ns,True);continue
            # Concessions substitute for control only in the leverage variant:
            # paid, finite, limited to genuine spare resources. No artificial VP.
            if self.c.war_mode=="leverage" and self.c.trade and g.good and g.battles>=1 and not actual:
                surplus=max(0,raw[b][g.good]-needs[b][g.good])
                deficit=max(0,needs[a][g.good]-raw[a][g.good])
                qty=min(1.5,surplus,deficit)
                if qty>=.5 and ns[a].gold>=qty and (attacker_advantage>=.75 or g.battles>=2):
                    self.access.append(Access(b,a,g.good,qty,r+self.c.truce_rounds))
                    self.close(key,r,"access",ns,False,True);continue
            # If a war has become futile or neither participant is choosing to
            # attack this pair, settle status quo (existing captures retained).
            mutual_inactive=(plans[a][0]!="attack" or lands[plans[a][1]].owner!=b) and (plans[b][0]!="attack" or lands[plans[b][1]].owner!=a)
            if (r-g.last>=2 and mutual_inactive) or (g.battles>=3 and attacker_advantage<.85) or (g.battles>=4 and mutual_inactive):
                self.close(key,r,"exhaustion",ns,actual)
    def stats(self):
        return {**{k:self.metrics[k] for k in ("war_goals","goal_acquire","goal_deny","peace_deals","peace_objective","peace_access","peace_exhaustion","peace_elimination","met_goals","fulfilled_interest","access_deliveries","access_missed","access_volume","repeat_wars")},
          "open_wars":len(self.active),"mean_closed_duration":sum(self.durations)/max(1,len(self.durations))}
