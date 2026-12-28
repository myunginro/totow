"""V6 integrated political economy slice. Abstract fictional game mechanics.
Reuse the conserved economy solver; optional hooks do not change old labs."""
from dataclasses import dataclass, field, replace
from collections import Counter, defaultdict, deque
from statistics import mean
from pathlib import Path
import sys, random, math, copy, json
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"v6_political_economy"))
import engine as E
GOODS=E.GOODS
EPS=E.EPS
@dataclass(frozen=True)
class Config:
    actors:int=4; width:int=3; topology:str="corridor"; frontier:bool=False
    rounds:int=22; seed:int=0; arch:str="regional"
    concentration:float=.55; scarcity:float=1.05; skew:float=.8
    recipe:str="adaptive"; reserve:float=2.5; reserve_rate:float=1.25
    slots:int=3; military:str="formations" # national (legacy), formations
    defense:str="committed" # reactive vs committed
    visibility:str="scouted" # open or scouted
    diplomacy:str="contracts" # spot, contracts, closed
    pact:bool=True; transit:bool=True; contracts:int=3
    politics:str="local" # local, none
    expansion:str="staged" # instant, staged, staged-open (cheaper)
    expansion_cost:float=1.; integration:int=2
    upkeep:float=.5; curve:float=.60; food_need:float=.44
    aggression:float=1.; diplomacy_appetite:float=1.
    posture:tuple=(); war:bool=True; stock_bids:bool=True
    market_offices:bool=True; selective:bool=True
    settlement_base:float=0.; start_floor:float=0.; military_weight:float=1.; capacity_scale:float=1.
    coordination:bool=False; exposed_capture:bool=False; campaign_cost:float=1.; objective_focus:float=0.
    endgame:bool=False; crisis_window:int=6; crisis_checks:int=2; earliest_crisis:int=9
    defense_focus:float=1.

@dataclass
class Unit:
    id:int; owner:int; kind:str; site:int; size:float=1.5
    ready_at:int=1; fatigue:float=0.; entrench_until:int=0; entrench_from:int=0
    objective:int=-1; prepared_at:int=-1; task:str=""
    pressure:float=0.; last_attack:int=-99; moving_to:int=-1; arrival:int=0
    @property
    def domain(self):return "sea" if self.kind=="fleet" else "land"

# Unconditional attack differences deliberately small. Distinction comes from
# movement, fuel need, persistence and ability to occupy or deny routes.
DOCTRINE={
 "line":dict(fuel=.25,steps=1,attack=1.,defend=1.10,damage=.09,progress=1.,occupation=True),
 "mobile":dict(fuel=.64,steps=2,attack=1.08,defend=.78,damage=.10,progress=1.,occupation=True),
 "siege":dict(fuel=.47,steps=1,attack=.94,defend=.88,damage=.20,progress=1.40,occupation=False),
 "fleet":dict(fuel=.55,steps=2,attack=1.,defend=1.,damage=.06,progress=1.,occupation=False),
}

@dataclass
class Contract:
    id:int; seller:int; buyer:int; good:str; qty:float; price:float
    start:int; end:int; reserve:bool=False
    delivered:float=0.; promised:float=0.; cancelled:bool=False
@dataclass
class Claim:
    owner:int; target:int; sponsor:int; progress:int=1; start:int=0; last:int=0
@dataclass
class Action:
    value:float; cost:float; cash:float; kind:str; target:int=-1
    item:str=""; unit:int=-1; bid:float=0.

def erules(c):
    return E.Rules(arch=c.arch,actors=c.actors,width=c.width,topology=c.topology,frontier=c.frontier,
        scarcity=c.scarcity,skew=c.skew,rounds=c.rounds,seed=c.seed,concentration=c.concentration,
        industry_cluster=True,recipe_mode=c.recipe,reserves=c.reserve,reserve_rate=c.reserve_rate,
        order_slots=c.slots,curve=c.curve,mobilized_only=True,upkeep=c.upkeep,food_need=c.food_need,capacity_scale=c.capacity_scale,
        campaign="limited",breach_rule="persistent",aggression=c.aggression,war=c.war)

class Systems:
    def __init__(self,c,w):
        self.c=c;self.w=w;self.custom_market=c.diplomacy!="spot"
        self.units=[];self.contracts=[];self.pacts={};self.transit={};self.trust=defaultdict(float)
        self.claims={};self.reserve_until=defaultdict(int);self.reputation=Counter();self.stats=Counter()
        self.events=[];self.turn_events=[];self.visible={};self.discovered=defaultdict(set)
        self.failed=Counter();self.pressure={};self.blockades={};self.fort_pending={};self.sanctions={}
        self.last=None;self.next_unit=0;self.next_contract=0
        self.claim_sources={};self.office={s.id:0 for s in w.sites}
        self.army_base={n.id:n.army for n in w.nations};self.base_fleet={n.id:n.fleet for n in w.nations}
        self.original_pop=sum(s.population for s in w.sites)
        if c.start_floor and not c.frontier:
            for i in range(c.actors):
                own=[s for s in w.sites if s.home==i and s.owner==i]
                donors=[s for s in w.sites if s.home==i and s.owner<0]
                for p in GOODS:
                    target=c.start_floor*(sum(s.population for s in own)*c.food_need/.6 if p=="food" else 1.4)
                    need=max(0,target-sum(s.geology[p] for s in own))
                    avail=sum(s.geology[p]*.7 for s in donors)
                    delta=min(need,avail)
                    if avail>EPS:
                        for s in donors:s.geology[p]-=delta*s.geology[p]*.7/avail
                        for s in own:s.geology[p]+=delta/len(own)
        self.edge_base=dict(w.edges)
        self.site_estate={i:set(s.region for s in w.sites if s.home==i and s.x%c.width==1) for i in range(c.actors)}
        self.trade_links=Counter();self.initial_land=Counter(s.owner for s in w.sites if s.owner>=0)
        if c.military=="formations":
            for n in w.nations:
                sites=E.owner_sites(w,n.id)
                home=n.capital
                # Deployed frontier units start near rival territory; opening
                # garrisons begin at home. Variation is in available formations,
                # not permanent nation-wide combat bonuses.
                border=[s for s in sites if any(w.sites[j].owner not in (-1,n.id) for j in w.adj[s.id])]
                start=max(border,key=lambda s:s.x).id if c.frontier and border else home
                self.spawn(n.id,"line",start,1.5 if not c.frontier else 1.8,1)
                if c.frontier:
                    kind=("mobile","siege","line","mobile")[n.id%4]
                    self.spawn(n.id,kind,start,1.35,1)
                if c.topology=="island":
                    ports=[s for s in sites if s.coast]
                    if ports:
                        pos=max(ports,key=lambda s:(any(w.edges[E.pair(s.id,j)][0]=="sea" and w.sites[j].owner>=0 for j in w.adj[s.id]),s.link)).id
                        self.spawn(n.id,"fleet",pos,.75 if not c.frontier else 1.3,1)
            self.sync_forces()
        # Initial commercial opportunity is anchored to territory; office
        # upgrades expand number of counterparties and ability to contract.
        for n in w.nations:
            if n.trait=="commercial" and c.market_offices:self.office[n.capital]=1
    def event(self,r,kind,**kv):
        d=dict(r=r,event=kind,**kv);self.events.append(d);self.turn_events.append(d)
    def spawn(self,owner,kind,site,size,r):
        u=Unit(self.next_unit,owner,kind,site,size,ready_at=r)
        self.next_unit+=1;self.units.append(u);return u
    def alive(self,owner=None):
        return [u for u in self.units if u.size>.2 and (owner is None or u.owner==owner)]
    def sync_forces(self):
        if self.c.military!="formations":return
        for n in self.w.nations:
            n.army=sum(u.size for u in self.alive(n.id) if u.domain=="land")
            n.fleet=sum(u.size for u in self.alive(n.id) if u.domain=="sea")
    def key(self,w,s):
        if self.c.arch!="regional":return E.group_key(s,w.rules)
        # Pool within region unless its important internal physical connection
        # is interrupted: split into site nodes when capacity is nearly gone.
        siblings=[x for x in w.sites if x.region==s.region and x.id!=s.id and E.active(x) and x.owner==s.owner]
        if siblings:
            other=siblings[0].id;k=E.pair(s.id,other)
            if k in w.edges and E.edge_cap(w,k[0],k[1],*w.edges[k])<.25:
                return (s.owner,s.region*3+s.y+1)
        return (s.owner,s.region*3)
    def stations(self,w,r):
        if self.c.military=="national":
            for n in w.nations:
                for domain,size,rate in (("land",n.army,.38),("sea",n.fleet,.34)):
                    loc=E.location(w,n,domain)
                    if loc:yield loc.id,domain,size*rate
            return
        for u in self.alive():
            if w.sites[u.site].owner==u.owner and E.active(w.sites[u.site]):
                yield u.site,u.domain,u.size*DOCTRINE[u.kind]["fuel"]
    def office_count(self,i):
        return sum(self.office[s.id] for s in E.owner_sites(self.w,i))
    def pact_active(self,a,b,r):return self.pacts.get(E.pair(a,b),-1)>=r
    def transit_active(self,a,b,r):return self.transit.get(E.pair(a,b),-1)>=r
    def enemy_trade(self,a,b,r):
        k=E.pair(a,b)
        return (k in self.w.embargo or (r-self.w.hostile.get(k,-99)<=2 and not self.pact_active(a,b,r)))
    def route_between(self,route,src,dst,r):
        path=route.path(src,dst,True)
        if path is not None:return path,None
        if not self.c.transit:return None,None
        a,b=src[0],dst[0]
        for mid in range(self.c.actors):
            if mid not in (a,b) and self.transit_active(a,mid,r) and self.transit_active(b,mid,r) and not self.enemy_trade(a,mid,r) and not self.enemy_trade(b,mid,r):
                path=route.path(src,dst,True,(mid,))
                if path is not None:return path,mid
        return None,None

    def market(self,w,r,gs,route,order,gold,apply):
        """Actual contract shipments. Contracts allocate existing surplus only;
        imports for reserves are held aside until all exports resolve."""
        by=Counter();goods=Counter();paid=0.;denied=0.;partners=defaultdict(set);stock_buys=defaultdict(E.vec)
        if self.c.diplomacy=="closed":return by,goods,paid,denied,partners
        live=[x for x in self.contracts if not x.cancelled and x.start<=r<=x.end]
        # Rotate buyer priority, longer commitments first; explicit terms fixed for term.
        for con in sorted(live,key=lambda x:(x.start,(x.buyer-r)%self.c.actors,x.id)):
            remaining=con.qty;delivered=0.
            if self.enemy_trade(con.seller,con.buyer,r):
                denied+=remaining
            else:
                dsts=[k for k in order if k[0]==con.buyer]
                srcs=[k for k in order if k[0]==con.seller]
                for dst in dsts:
                    if remaining<=EPS:break
                    g=gs[dst];p=con.good
                    need=max(0,g.demand[p]-g.got[p])
                    if con.reserve and self.c.stock_bids:
                        room=max(0,sum(w.rules.reserves*s.warehouse*E.condition(s) for s in g.sites)-g.stockstart[p]-g.supply[p]-stock_buys[dst][p])
                    else:room=0.
                    for src in srcs:
                        if remaining<=EPS or need+room<=EPS:break
                        s=gs[src]
                        path,mid=self.route_between(route,src,dst,r)
                        if path is None:continue
                        price=con.price;fee=.12*price if mid is not None else 0.
                        q=route.move(path,min(remaining,need+room,s.supply[p],gold[con.buyer]/max(.1,price+fee)))
                        if q<=EPS:continue
                        for_stock=max(0,q-need);used=q-for_stock
                        need-=used;room-=for_stock
                        s.supply[p]-=q;s.exported[p]+=q;g.got[p]+=used;g.imported[p]+=q;stock_buys[dst][p]+=for_stock
                        gold[con.buyer]-=q*(price+fee);gold[con.seller]+=q*price
                        if mid is not None:gold[mid]+=q*fee
                        by[con.buyer]+=q;by[con.seller]+=q;goods[p]+=q;paid+=q*(price+fee)
                        partners[con.seller].add(con.buyer);partners[con.buyer].add(con.seller)
                        remaining-=q;delivered+=q
                        if apply:
                            self.stats["stock_purchased"]+=for_stock;self.stats["transit_volume"]+=q if mid is not None else 0
                            self.trade_links[con.seller,con.buyer]+=q
            if apply:
                con.promised+=con.qty;con.delivered+=delivered
                self.stats["promised"]+=con.qty;self.stats["delivered"]+=delivered
                self.trust[E.pair(con.seller,con.buyer)]=E.clamp(self.trust[E.pair(con.seller,con.buyer)]+.07*delivered/max(.1,con.qty),-1,1)
                self.stats["contract_checks"]+=1
                if delivered>EPS:self.event(r,"delivery",seller=con.seller,buyer=con.buyer,good=con.good,volume=round(delivered,3),promised=con.qty)
        # Physically purchased excess can enter warehouse or waste at final
        # accounting; never re-exported in the same checkpoint.
        for dst,v in stock_buys.items():E.add(gs[dst].supply,v)
        return by,goods,paid,denied,partners

    def negotiate(self,r,preview):
        c=self.c;w=self.w
        if c.diplomacy!="contracts":return
        bs=preview["by"];score=[x["score"] for x in bs]
        # Actual decision proxies: propose per buyer need, accept only with
        # plausible surplus, reachable geography and expected commercial payoff.
        # Existing contracts remain in force unless voluntarily cancelled;
        # physical non-delivery is recorded rather than fined as political breach.
        active=[x for x in self.contracts if not x.cancelled and x.end>=r]
        for con in active:
            k=E.pair(con.seller,con.buyer)
            # Hardline cancellation deliberately costly; avoid double-counting
            # war disruption as deliberate cancellation.
            if self.enemy_trade(con.seller,con.buyer,r):continue
            lead=score[con.buyer]-score[con.seller]
            if c.diplomacy_appetite<.85 and lead>7 and w.nations[con.seller].gold>5 and con.good=="oil":
                cost=min(w.nations[con.seller].gold,1.5)
                w.nations[con.seller].gold-=cost;w.nations[con.buyer].gold+=cost
                con.cancelled=True;self.reputation[con.seller]-=1;self.trust[k]=E.clamp(self.trust[k]-.3,-1.,1.)
                self.stats["cancelled"]+=1;self.event(r,"contract_cancel",by=con.seller,against=con.buyer,compensation=cost)
        active=[x for x in active if not x.cancelled]
        # Reachability checked on current physical graph with real third-party
        # transit; no magical world market.
        route=E.Routing(w,preview["groups"],preview["keys"])
        pairs=set()
        for a,b in w.edges:
            x,y=w.sites[a],w.sites[b]
            if E.active(x) and E.active(y) and x.owner!=y.owner and E.edge_cap(w,a,b,*w.edges[a,b])>EPS:pairs.add(E.pair(x.owner,y.owner))
        # Negotiate limited ceasefire where both experienced costly fighting or
        # fuel shortage, including a short reciprocal nonaggression commitment.
        if c.pact:
            for a,b in sorted(pairs):
                k=E.pair(a,b)
                last=w.hostile.get(k,-99)
                if self.pact_active(a,b,r):continue
                a_losses=self.failed[a,b];b_losses=self.failed[b,a]
                tension=max(a_losses,b_losses)>0 or last==r-1
                shortage=bs[a]["ready"]<.75 or bs[b]["ready"]<.75
                if c.selective and tension and r-last<=3 and (a_losses+b_losses>=2 or shortage):
                    # both consent when fatigue/loss/cost outweighs estimated gain
                    if (a_losses>0 or bs[a]["ready"]<.8 or not self.has_objective(a,b)) and (b_losses>0 or bs[b]["ready"]<.8 or not self.has_objective(b,a)):
                        self.pacts[k]=r+2;self.stats["ceasefires"]+=1;self.event(r,"ceasefire",a=a,b=b,until=r+2)
                        self.clear_pressure(a,b);self.clear_pressure(b,a)
        # Transit is a reciprocal permission between partners; third-party
        # route requires permission from both ends and pays its transit owner.
        if c.transit:
            for a,b in sorted(pairs):
                k=E.pair(a,b)
                if self.enemy_trade(a,b,r) or self.transit_active(a,b,r):continue
                if self.trust[k]>.08 or (bs[a]["short"]["oil"]>.15 and bs[b]["short"]["ore"]>.15 and self.office_count(a)+self.office_count(b)>0):
                    # Border states can decline an economically unfriendly proposal.
                    if self.trust[k]>=-.15 and abs(score[a]-score[b])<13:
                        self.transit[k]=r+3;self.stats["transit_agreements"]+=1;self.event(r,"transit",a=a,b=b)
        for j in sorted({x.target for x in self.claims.values()}):
            competing=[x for x in self.claims.values() if x.target==j]
            if len(competing)!=2:continue
            a,b=sorted(competing,key=lambda x:self.value_target(x.owner,w.sites[j],preview),reverse=True)
            if self.pact_active(a.owner,b.owner,r) and self.value_target(a.owner,w.sites[j],preview)-self.value_target(b.owner,w.sites[j],preview)>1.0 and w.nations[a.owner].gold>=2:
                w.nations[a.owner].gold-=1.2;w.nations[b.owner].gold+=1.2
                self.claims.pop((b.owner,j),None);self.stats["claim_deals"]+=1
                self.event(r,"claim_deal",buyer=a.owner,seller=b.owner,site=j)
        # Project outstanding obligations, not just raw deposits, to limit double-selling.
        reserved=Counter()
        for x in active:reserved[x.seller,x.good]+=x.qty
        live_need=Counter()
        for x in active:live_need[x.buyer,x.good]+=x.qty
        order=sorted(range(c.actors),key=lambda i:(i-r)%c.actors)
        for buyer in order:
            if bs[buyer]["sites"]<=0:continue
            office=self.office_count(buyer);max_offers=1+int(office>0)+int(office>=2)
            offers=0
            p_order=sorted(GOODS,key=lambda p:-(bs[buyer]["short"][p]+.15*int(p=="oil")))
            for p in p_order:
                short=bs[buyer]["short"][p]
                reserve_room=0.
                if c.stock_bids and self.reserve_until[buyer]>=r:
                    reserve_room=sum(max(0,w.rules.reserves*s.warehouse*E.condition(s)-s.stock[p]) for s in E.owner_sites(w,buyer))*.35
                need=max(0,short+reserve_room)
                if need<.18 or offers>=max_offers:continue
                candidates=[]
                for seller in order:
                    if seller==buyer or self.enemy_trade(seller,buyer,r):continue
                    if any(x.seller==seller and x.buyer==buyer and x.good==p for x in active):continue
                    surplus=max(0,bs[seller]["prod"][p]-bs[seller]["demand"][p]-reserved[seller,p])
                    if surplus<.18:continue
                    reachable=any(self.route_between(route,s,d,r)[0] is not None for s in preview["groups"] if s[0]==seller for d in preview["groups"] if d[0]==buyer)
                    if not reachable:continue
                    qty=min(need,surplus,1.1+.55*min(2,office+self.office_count(seller)))
                    price=1.+.20*min(2,short)-.10*max(0,self.trust[E.pair(seller,buyer)])
                    if w.nations[buyer].gold<price*.2:continue
                    qty=min(qty,w.nations[buyer].gold/max(.1,price))
                    # seller weighs recurring revenue and imported dependency
                    # against helping a leader. Refusal is always possible.
                    mutual=sum(min(bs[seller]["short"][g],bs[buyer]["surplus"][g]) for g in GOODS if g!=p)
                    gain=price*qty*(1.1 if w.nations[seller].gold<5 else .6)+.7*mutual+.5*self.trust[E.pair(seller,buyer)]-.08*max(0,score[buyer]-score[seller])/max(.4,c.diplomacy_appetite)
                    candidates.append((gain,seller,qty,price))
                if not candidates:continue
                gain,seller,qty,price=max(candidates)
                self.stats["offers"]+=1;offers+=1
                if gain<.16 or qty<.18:
                    self.stats["refused"]+=1;self.event(r,"refused",seller=seller,buyer=buyer,good=p);continue
                term=max(1,c.contracts if office or self.office_count(seller) else min(2,c.contracts))
                con=Contract(self.next_contract,seller,buyer,p,qty,price,r,r+term-1,reserve_room>.15)
                self.next_contract+=1;self.contracts.append(con);active.append(con);reserved[seller,p]+=qty;live_need[buyer,p]+=qty
                self.stats["accepted"]+=1;self.event(r,"contract",seller=seller,buyer=buyer,good=p,qty=round(qty,2),term=term,reserve=con.reserve)
                k=E.pair(seller,buyer)
                if c.pact and not self.pact_active(seller,buyer,r) and self.trust[k]>.15 and not self.has_objective(seller,buyer) and not self.has_objective(buyer,seller):
                    self.pacts[k]=r+term-1;self.stats["pacts"]+=1;self.event(r,"pact",a=seller,b=buyer,until=r+term-1)
    def has_objective(self,a,b):
        return any(u.objective>=0 and self.w.sites[u.objective].owner==b for u in self.alive(a))
    def clear_pressure(self,a,b):
        for u in self.alive(a):
            if u.objective>=0 and self.w.sites[u.objective].owner==b:u.objective=-1;u.task="";u.pressure=0.
        for k in list(self.pressure):
            if k[0]==a and self.w.sites[k[1]].owner==b:self.pressure.pop(k,None)

    def connected(self,owner,target,r,transit=False):
        w=self.w;owned=[s.id for s in E.owner_sites(w,owner)]
        if not owned:return False
        cap=w.nations[owner].capital
        if cap not in owned:cap=owned[0]
        q=deque([cap]);seen={cap}
        while q:
            x=q.popleft()
            if x==target:return True
            for j in w.adj[x]:
                if j in seen or E.edge_cap(w,*E.pair(x,j),*w.edges[E.pair(x,j)])<.2:continue
                t=w.sites[j]
                allowed=t.owner==owner and (E.active(t) or j==target)
                if transit and t.owner>=0 and self.transit_active(owner,t.owner,r) and not self.enemy_trade(owner,t.owner,r):allowed=E.active(t)
                if allowed:seen.add(j);q.append(j)
        return False

    def tick(self,r):
        w=self.w;c=self.c
        # Real blockades affect physical edges on the following checkpoint.
        w.edge_factor.clear()
        for k,(owner,unit,port,until) in list(self.blockades.items()):
            u=next((u for u in self.alive(owner) if u.id==unit),None)
            other=w.sites[port].owner
            if r>until or not u or u.objective!=port or not self.targetable(u,port) or (other>=0 and self.pact_active(owner,other,r)):
                self.blockades.pop(k,None);continue
            w.edge_factor[k]=.20
            self.stats["blockade_turns"]+=1
        self.sanctions={k:v for k,v in self.sanctions.items() if v[1]>=r}
        w.embargo=set(self.sanctions)
        for j,(owner,when) in list(self.fort_pending.items()):
            if r>=when:
                if w.sites[j].owner==owner:w.sites[j].fort+=1
                self.fort_pending.pop(j)
        for s in w.sites:
            if s.integration>0 and s.owner>=0:
                if c.politics=="none" or (s.will>=.47 and self.connected(s.owner,s.id,r,c.transit)):
                    s.integration-=1
                    if s.integration==0:self.stats["integrated"]+=1;self.event(r,"integrated",owner=s.owner,site=s.id)
                else:self.stats["integration_stalls"]+=1
            s.timer=max(0,s.timer-1)
            if s.timer==0:s.pending=0;s.pending_recipe=""
            s.disruption=max(0,s.disruption-.10)
        if c.military=="formations":
            for u in self.alive():
                if u.moving_to>=0 and u.arrival<=r:
                    if w.sites[u.moving_to].owner==u.owner and E.active(w.sites[u.moving_to]):u.site=u.moving_to
                    u.moving_to=-1
                if w.sites[u.site].owner!=u.owner:
                    # Displaced forces must withdraw to adjacent friendly ground
                    # or are removed; no teleport to a distant capital.
                    opts=[j for j in w.adj[u.site] if w.sites[j].owner==u.owner and E.active(w.sites[j])]
                    if opts:u.site=min(opts);u.size*=.72;u.ready_at=r+1;u.objective=-1;u.task="";self.stats["withdrawals"]+=1
                    else:u.size=0;self.stats["disbanded"]+=1
                if u.last_attack<r-1:u.fatigue=max(0,u.fatigue-.25)
            self.sync_forces()
        for key,claim in list(self.claims.items()):
            if w.sites[claim.target].owner>=0 or r-claim.last>3:self.claims.pop(key,None);continue
            # An outpost consumes real treasury while waiting; if unaffordable,
            # it is abandoned. No permanent free ownership marker.
            n=w.nations[claim.owner]
            if n.gold<.16:self.claims.pop(key,None);self.stats["claims_abandoned"]+=1
            else:n.gold-=.16
        for k,v in list(self.pressure.items()):
            if v[1]<r-2:self.pressure.pop(k,None)
        # Prior observation is the latest available information except for
        # visible neighboring positions and active reconnaissance orders.
        if self.c.visibility=="open":self.visible={u.id:(u.site,u.size,u.objective) for u in self.alive()}
        elif r%2==1:self.visible={u.id:(u.site,u.size,u.objective) for u in self.alive()}

    def readiness(self,u,e,r):
        if u.ready_at>r or u.moving_to>=0:return 0.
        k=e["keys"].get(u.site)
        if k is None:return 0.
        g=e["groups"][k]
        return E.clamp(g.readiness*(1-.48*u.fatigue)*(.75+.25*g.food))
    def reachable(self,u):
        w=self.w;steps=DOCTRINE[u.kind]["steps"];q=deque([(u.site,0)]);seen={u.site}
        while q:
            a,d=q.popleft()
            if d>=steps:continue
            for b in w.adj[a]:
                if b in seen or w.sites[b].owner!=u.owner or not E.active(w.sites[b]):continue
                kind=w.edges[E.pair(a,b)][0]
                if u.domain=="sea" and not w.sites[b].coast:continue
                if u.domain=="land" and kind=="sea":continue
                if E.edge_cap(w,*E.pair(a,b),*w.edges[E.pair(a,b)])<.25:continue
                seen.add(b);q.append((b,d+1))
        return sorted(seen-{u.site})
    def targetable(self,u,j):
        if j not in self.w.adj[u.site]:return False
        k=E.pair(u.site,j);kind=self.w.edges[k][0]
        return (u.domain=="sea" and self.w.sites[j].coast and (kind=="sea" or self.w.sites[u.site].coast)) or (u.domain=="land" and kind=="land")

    def value_target(self,i,t,e):
        base=E.target_value(self.w,self.w.nations[i],t,e)
        # Orthogonal interests from regional completion and different input
        # needs, not a VP reward for conquest itself.
        if t.region in self.site_estate[i]:base+=.85
        if any(s.region==t.region and s.owner==i for s in self.w.sites):base+=.65
        return base
    def settlement_options(self,i,e,r):
        w=self.w;n=w.nations[i];out=[]
        for t in w.sites:
            if t.owner>=0:continue
            sponsors=[]
            for j in w.adj[t.id]:
                s=w.sites[j]
                if s.owner!=i or not E.active(s) or s.population<1.:continue
                kind=w.edges[E.pair(j,t.id)][0]
                if kind=="sea" and not any(u.domain=="sea" and u.site==j and self.readiness(u,e,r)>.45 for u in self.alive(i)):
                    if self.c.military!="national":continue
                sponsors.append(s)
            if not sponsors:continue
            sponsor=max(sponsors,key=lambda s:(s.population,s.link))
            claim=self.claims.get((i,t.id));other=max((x.progress for (owner,j),x in self.claims.items() if owner!=i and j==t.id),default=0)
            if claim and other>claim.progress+1:continue
            typ="settle" if self.c.expansion=="instant" else "charter" if claim else "survey"
            val=2.2+.65*self.value_target(i,t,e)+(.85 if claim else 0)-.45*other
            if typ=="survey":cost=2.4
            elif typ=="charter":cost=2.9
            else:cost=3.3
            if self.c.expansion=="staged-open":cost*=.72
            if w.edges[E.pair(sponsor.id,t.id)][0]=="sea":cost+=.8
            # competing claims require an extra actual treasury bid to resolve
            # ties, no automatic war or free settlement on collision.
            bid=min(1.5,max(0,n.gold-1.)) if claim and other>=claim.progress else 0.
            out.append(Action(val,cost*self.c.expansion_cost,.7,typ,t.id,str(sponsor.id),bid=bid))
        return out

    def estimate_defense(self,t,e,r,viewer):
        q=t.owner
        if q<0:return 0
        d=1.+.85*t.fort
        for u in self.alive(q):
            if self.c.visibility=="open" or t.id in self.discovered[viewer] or u.site in self.w.adj[self.w.nations[viewer].capital]:
                pos,size,_=u.site,u.size,u.objective
            else:pos,size,_=self.visible.get(u.id,(-1,0.,-1))
            if pos==t.id:d+=size*.85*DOCTRINE[u.kind]["defend"]*(1.3 if u.entrench_from<=r<=u.entrench_until else 1.)
        return d
    def military_options(self,i,e,r):
        if self.c.military=="national":return []
        w=self.w;c=self.c;n=w.nations[i];d=e["by"][i];ls=E.owner_sites(w,i)
        if not ls:return []
        policy=c.posture[i] if c.posture else "mixed"
        hawk=c.aggression*(1.45 if policy=="aggressive" else .6 if policy=="defender" else .55 if policy=="greed" else (1.15 if i%2 else .95))
        out=[];own=self.alive(i)
        threats=Counter()
        for u in self.alive():
            if u.owner!=i and u.objective>=0 and w.sites[u.objective].owner==i:
                if c.visibility=="open" or self.visible.get(u.id,(-1,0.,-1))[2]==u.objective or u.objective in self.discovered[i]:threats[u.objective]+=1
        frontier=[s for s in ls if any(w.sites[j].owner not in (-1,i) for j in w.adj[s.id])]
        enemies=[w.sites[j] for s in frontier for j in w.adj[s.id] if w.sites[j].owner not in (-1,i)]
        if len(own)<4 and frontier:
            pos=max(frontier,key=lambda s:(threats[s.id],s.link,s.population))
            for kind in ("line","mobile","siege","fleet"):
                if kind=="fleet" and (c.topology!="island" or not pos.coast):continue
                if kind!="fleet" and sum(u.kind==kind for u in own)>=2:continue
                opportunity=max([self.value_target(i,t,e) for t in enemies]+[0.])
                v=1.2+.23*opportunity+.4*sum(threats.values())+.55*(policy=="defender" and kind=="line")
                if kind in ("mobile","siege"):v*=hawk
                if kind=="line" and policy=="defender":v*=c.defense_focus
                if kind=="fleet":v+=.4*sum(w.edges[E.pair(pos.id,j)][0]=="sea" for j in w.adj[pos.id])
                if policy=="greed" and not threats:v*=.65
                out.append(Action(v,3.1,.9,"mobilize",pos.id,kind))
        for u in own:
            if u.ready_at>r or u.moving_to>=0:continue
            s=w.sites[u.site];read=self.readiness(u,e,r)
            if threats[u.site] or (policy=="defender" and s in frontier):
                val=(2.30+.65*threats[u.site]+.28*self.value_target(i,s,e))*(c.defense_focus if policy=="defender" or threats[u.site] else 1.)
                if u.entrench_until>=r:val-=1.
                out.append(Action(val,1.8,.25,"entrench",s.id,unit=u.id))
            if u.size>.8 and (read<.30 or (policy=="greed" and not threats)):
                out.append(Action(1.7+(1-read)*.7,1.,0,"demobilize",s.id,unit=u.id))
            if u.size<2.4 and read>.60 and frontier:
                out.append(Action(2.+.45*sum(threats.values())+.45*hawk,2.5,.6,"reinforce",s.id,unit=u.id))
            for dest in self.reachable(u):
                q=w.sites[dest]
                borders=[w.sites[j] for j in w.adj[dest] if w.sites[j].owner not in (-1,i) and self.target_kind(u,q,j)]
                opportunity=max([self.value_target(i,t,e) for t in borders if not self.pact_active(i,t.owner,r)]+[0.])
                current=max([self.value_target(i,w.sites[j],e) for j in w.adj[s.id] if w.sites[j].owner not in (-1,i) and self.targetable(u,j) and not self.pact_active(i,w.sites[j].owner,r)]+[0.])
                val=1.+.34*hawk*(opportunity-current)+.7*threats[dest]-.5*threats[s.id]+.16*(q.link-s.link)
                if u.domain=="land" and policy=="defender":val+=.45*c.defense_focus*int(q in frontier and s not in frontier)+.4*(c.defense_focus-1)*threats[dest]
                out.append(Action(val,1.7,.3,"deploy",dest,unit=u.id))
            if not c.war or r<3:continue
            for j in w.adj[u.site]:
                t=w.sites[j]
                if t.owner<0 or t.owner==i or t.integration or not self.targetable(u,j) or self.pact_active(i,t.owner,r):continue
                if read<.25:continue
                de=self.estimate_defense(t,e,r,i)
                p=u.size*read*DOCTRINE[u.kind]["attack"]/(max(.1,u.size*read*DOCTRINE[u.kind]["attack"]+de))
                v=self.value_target(i,t,e)
                if c.objective_focus:
                    k=e["keys"].get(t.id);g=e["groups"].get(k)
                    if g:
                        v+=c.objective_focus*(t.factories*E.condition(t)+sum(min(e["by"][i]["short"][p],t.geology[p]*t.extraction[p]) for p in GOODS)+.6*int(t.region in self.site_estate[i]))
                horizon=max(0,c.rounds-r-1)/max(1,c.rounds*.5)
                existing=self.pressure.get((i,j),(0.,-99))[0]
                val=hawk*(1.0+.56*v*min(1.35,horizon)*(.55+p)+.75*existing-.6*self.failed[i,t.owner])
                if c.selective and p<.22:val-=1.25
                if u.kind=="fleet":
                    # A blockade is an alternative to occupation, tied to a
                    # specific maritime edge and visible delivery exposure.
                    k=E.pair(u.site,j)
                    if w.edges[k][0]=="sea":
                        dep=e["by"][t.owner]["dep"]
                        benefit=1.5+4*dep+.22*v
                        if u.task=="blockade" and u.objective==j and u.prepared_at<r:
                            out.append(Action(hawk*benefit+1.,2.4,.4,"blockade",j,unit=u.id))
                        elif k not in self.blockades:
                            out.append(Action(hawk*benefit,2.,.3,"prepare",j,"blockade",u.id))
                    continue
                if u.prepared_at<r and u.objective==j:
                    out.append(Action(val+2.0,3.3*c.campaign_cost,.55,"attack",j,unit=u.id))
                elif r<c.rounds-2:
                    out.append(Action(val+.25,2.2*c.campaign_cost,.3,"prepare",j,"capture",u.id))
                if c.visibility=="scouted" and j not in self.discovered[i] and r<c.rounds-2:
                    out.append(Action(1.5+.22*v+.35*(policy=="defender"),1.25,.2,"scout",j,unit=u.id))
        return out
    def target_kind(self,u,s,j):
        return self.w.edges[E.pair(s.id,j)][0]=="land" if u.domain=="land" else self.w.sites[j].coast and s.coast

    def options(self,i,e,r):
        w=self.w;c=self.c;n=w.nations[i];d=e["by"][i];acts=[]
        policy=c.posture[i] if c.posture else "mixed"
        eco=1.18 if policy=="greed" else .87 if policy=="aggressive" else 1.
        # Reuse existing industrial, extraction, reserve storage and infrastructure options.
        for v,cost,cash,t,a,p in E.candidates(w,n,e,r):
            if a in ("settle","prepare","assault","muster","guard","fort"):continue
            if a=="industry" and r>=c.rounds-1:continue
            acts.append(Action(v*eco,cost,cash,a,t,p))
        acts+=self.settlement_options(i,e,r)
        acts += [replace(a,value=a.value*c.military_weight) for a in self.military_options(i,e,r)]
        own=E.owner_sites(w,i)
        for s in own:
            if c.market_offices and self.office[s.id]<1 and s.link>0 and c.diplomacy=="contracts":
                dneed=sum(d["short"].values());export=sum(d["surplus"].values())
                val=1.65+.45*min(2,dneed)+.25*min(3,export)+.45*(n.trait=="commercial")+.35*(s.coast and c.topology=="island")-.37*self.office_count(i)
                acts.append(Action(val,2.6,.9,"office",s.id))
            if c.politics=="local":
                if s.will<.82:acts.append(Action(2.2+2*(1-s.will),1.9,.6,"administer",s.id))
            threat=sum(u.objective==s.id for u in self.alive() if u.owner!=i)
            if s.fort<2 and s.id not in self.fort_pending and (threat or (policy=="defender" and any(w.sites[j].owner not in (-1,i) for j in w.adj[s.id]))):
                acts.append(Action((2.3+.4*threat+.26*self.value_target(i,s,e))*(c.defense_focus if policy=="defender" or threat else 1.),2.8,.8,"fort",s.id))
        if c.politics=="local":
            for s in w.sites:
                if s.owner==i and not E.active(s):
                    acts.append(Action(2.2+.65*self.value_target(i,s,e),2.0,.5,"administer",s.id))
        if c.stock_bids and c.diplomacy=="contracts" and self.reserve_until[i]<r and any(s.warehouse>0 for s in own):
            room=sum(max(0,w.rules.reserves*s.warehouse*E.condition(s)-s.stock[p]) for s in own for p in GOODS)
            risk=sum(1 for u in self.alive() if u.owner!=i and u.objective>=0 and w.sites[u.objective].owner==i)
            if room>1.5 and n.gold>3:
                acts.append(Action(1.3+.32*min(3,room)+.5*min(2,risk)+.4*(n.trait=="logistical"),1.1,.1,"reserve-plan"))
        if c.politics=="local" and c.diplomacy=="contracts":
            for j in range(c.actors):
                if j==i or E.pair(i,j) in self.sanctions or self.pact_active(i,j,r):continue
                dep=e["by"][j]["dep"];loss=d["dep"]
                volume=self.trade_links[i,j]/max(1,r-1)
                # Explicit embargo sacrifices commerce and may break contracts.
                if volume>.2 and e["by"][j]["score"]>d["score"]+3:
                    value=.9+4*dep-3.5*loss+.25*volume
                    acts.append(Action(value,1.2,.3,"sanction",j))
        return acts
    def choose(self,i,e,r):
        n=self.w.nations[i];d=e["by"][i];acts=self.options(i,e,r);chosen=[]
        cash=n.gold;remain=d["capacity"];procure=0.
        for slot in range(self.c.slots):
            valid=[]
            for a in acts:
                if any(x.kind==a.kind and x.target==a.target and x.item==a.item and (not self.c.coordination or x.unit==a.unit) for x in chosen):continue
                if a.unit>=0 and any(x.unit==a.unit for x in chosen):continue
                if a.kind in ("survey","charter","settle") and any(x.kind in ("survey","charter","settle") for x in chosen):continue
                if a.kind in ("industry","office","extract","link","warehouse","repair","administer","fort") and any(x.kind==a.kind and x.target==a.target for x in chosen):continue
                extra=max(0,a.cost-remain)
                if extra>1.5-procure+EPS or a.cash+a.bid+2*extra>cash+EPS:continue
                v=a.value-.16*a.cost-.23*(a.cash+a.bid)-.4*extra
                valid.append((v,a,extra))
            if not valid:break
            val,a,extra=max(valid,key=lambda x:(x[0],-x[1].target,x[1].kind,x[1].item,-x[1].unit))
            if val<.40:break
            chosen.append(a);remain=max(0,remain-a.cost);procure+=extra;cash-=a.cash+a.bid+2*extra
        return chosen,remain,cash,procure
    def next_unit_by_id(self,i):return next((u for u in self.alive() if u.id==i),None)

    def resolve_claims(self,r,claims):
        c=self.c;w=self.w
        contenders=defaultdict(list)
        for i,a in claims:
            t=w.sites[a.target];src=int(a.item)
            if t.owner>=0 or not E.active(w.sites[src]) or w.sites[src].owner!=i or w.sites[src].population<1.:continue
            key=i,t.id
            if a.kind=="settle":
                contenders[t.id].append((i,2,a.bid,src));continue
            if key not in self.claims:self.claims[key]=Claim(i,t.id,src,1,r,r)
            else:
                x=self.claims[key];x.progress+=1;x.last=r
            v=self.claims[key]
            self.stats["claim_actions"]+=1
            if v.progress>=2:contenders[t.id].append((i,v.progress,a.bid,src))
            if sum(j==t.id for _,j in self.claims)>1:self.stats["contested_claim_turns"]+=1
        rng=random.Random(c.seed*9103+r)
        for j,entries in sorted(contenders.items()):
            t=w.sites[j]
            if t.owner>=0:continue
            z=sorted(entries,key=lambda x:(x[1],x[2]),reverse=True)
            if len(z)>1 and z[0][1:3]==z[1][1:3]:
                if c.expansion!="instant":self.stats["claim_standoffs"]+=1;continue
                rng.shuffle(z)
            i,progress,bid,src=z[0]
            # A still-live rival that has invested more blocks unilateral taking;
            # competing chartering or diplomacy can resolve the situation later.
            if c.expansion!="instant" and any(owner!=i and target==j and x.progress>progress for (owner,target),x in self.claims.items()):continue
            t.owner=i;t.integration=c.integration if c.expansion!="instant" else 1;t.will=.68 if c.politics=="local" else .82
            t.extraction["food"]=max(t.extraction["food"],c.settlement_base)
            if c.expansion!="instant":
                moving=min(.35,max(0,w.sites[src].population-.9))
                w.sites[src].population-=moving;t.population+=moving
            for k in list(self.claims):
                if k[1]==j:self.claims.pop(k,None)
            self.stats["settled"]+=1;w.nations[i].counts["settled"]+=1
            if w.edges[E.pair(src,j)][0]=="sea":self.stats["overseas"]+=1
            self.event(r,"settled",actor=i,site=j,sponsor=src)
    def resolve_orders(self,e,r):
        w=self.w;c=self.c;plans=[self.choose(i,e,r) for i in range(c.actors)]
        attacks=defaultdict(list);blockades=[];claims=[]
        for i,(_,_,cash,_) in enumerate(plans):w.nations[i].gold=max(0,cash)
        for i,(chosen,idle,cash,procure) in enumerate(plans):
            n=w.nations[i];self.stats["idle"]+=idle;self.stats["procure"]+=procure
            for a in chosen:
                self.stats["order_"+a.kind]+=1;n.counts[a.kind]+=1
                u=self.next_unit_by_id(a.unit)
                if a.kind in ("survey","charter","settle"):claims.append((i,a));continue
                if a.kind=="mobilize":
                    if a.target>=0 and E.active(w.sites[a.target]) and w.sites[a.target].owner==i:
                        self.spawn(i,a.item,a.target,1.25,r+2);self.stats["mobilized"]+=1
                elif a.kind=="deploy" and u:
                    u.moving_to=a.target;u.arrival=r+1;u.objective=-1;u.task="";u.entrench_until=0;u.pressure=0.
                elif a.kind=="reinforce" and u:
                    u.size=min(2.7,u.size+.55);u.ready_at=r+1
                elif a.kind=="demobilize" and u:u.size=max(.2,u.size-.65);u.objective=-1;u.task=""
                elif a.kind=="entrench" and u:
                    u.entrench_from=r if c.defense=="reactive" else r+1;u.entrench_until=r+2
                elif a.kind=="scout" and u:
                    self.discovered[i].add(a.target);self.stats["scouted"]+=1
                elif a.kind=="prepare" and u:
                    if self.targetable(u,a.target) and w.sites[a.target].owner not in (-1,i) and not self.pact_active(i,w.sites[a.target].owner,r):
                        u.objective=a.target;u.prepared_at=r;u.task=a.item;u.entrench_until=0
                elif a.kind=="attack" and u:attacks[i,a.target].append(u)
                elif a.kind=="blockade" and u:blockades.append((i,a.target,u))
                elif a.kind=="reserve-plan":self.reserve_until[i]=r+3;self.stats["reserve_plans"]+=1
                elif a.kind=="sanction":
                    j=a.target;k=E.pair(i,j);self.sanctions[k]=(i,r+2);w.embargo.add(k);self.stats["sanctions"]+=1
                    # A political cancellation of live contracts is costly;
                    # distinguishes voluntary refusal from physical disruption.
                    for con in self.contracts:
                        if con.cancelled or con.end<r or E.pair(con.seller,con.buyer)!=k:continue
                        con.cancelled=True;cost=min(n.gold,.7);n.gold-=cost;w.nations[j].gold+=cost;self.stats["cancelled"]+=1
                    self.trust[k]=E.clamp(self.trust[k]-.35,-1,1);self.event(r,"sanction",actor=i,target=j)
                elif a.target>=0:
                    s=w.sites[a.target]
                    if s.owner!=i:continue
                    if a.kind=="repair":s.damage=max(0,s.damage-.45)
                    elif a.kind in ("administer","stabilize"):
                        s.will=min(1,s.will+.2)
                        if s.integration and self.connected(i,s.id,r,c.transit):s.integration=max(1,s.integration-1)
                        self.stats["governance"]+=1
                    elif a.kind=="fort":
                        if c.defense=="reactive":s.fort+=1
                        else:self.fort_pending[s.id]=(i,r+1)
                    elif a.kind=="office":self.office[s.id]+=1;self.stats["offices"]+=1
                    elif a.kind=="industry":
                        s.factories+=1;s.pending+=1;s.timer=2
                        if w.rules.recipe_mode!="single":
                            recipe=a.item or "standard";s.recipes[recipe]=s.recipes.get(recipe,0)+1;s.pending_recipe=recipe
                            self.stats["recipe_"+recipe]+=1
                    elif a.kind=="extract":s.extraction[a.item]=min(1.,s.extraction[a.item]+.30)
                    elif a.kind=="link":s.link+=1
                    elif a.kind=="warehouse":s.warehouse+=1
        self.resolve_claims(r,claims)
        rng=random.Random(c.seed*109003+r*7919)
        combos=sorted(attacks);rng.shuffle(combos)
        for i,j in combos:
            t=w.sites[j];q=t.owner
            us=[u for u in attacks[i,j] if u.objective==j and u.prepared_at<r and self.targetable(u,j) and self.readiness(u,e,r)>.20 and u.size>.2]
            if not us or q in (-1,i) or self.pact_active(i,q,r):continue
            land=[u for u in self.alive(q) if u.site==j and u.domain=="land" and u.moving_to<0]
            defense=1.+.90*t.fort+sum(u.size*self.readiness(u,e,r)*DOCTRINE[u.kind]["defend"]*(1.65 if u.entrench_from<=r<=u.entrench_until else .78) for u in land)
            attack=sum(u.size*self.readiness(u,e,r)*DOCTRINE[u.kind]["attack"] for u in us)
            # Sustained siege pressure reduces the fortification component,
            # but occupation still requires a ground force that can hold.
            progress=self.pressure.get((i,j),(0.,-99))[0]
            if any(u.kind=="siege" for u in us):defense=max(.85,defense-min(.6,progress*.25)*t.fort)
            p=E.clamp(.5+1.40*(attack/max(.1,attack+defense)-.5),.06,.94)
            win=rng.random()<p;self.stats["battles"]+=1;n=w.nations[i];n.counts["battles"]+=1;w.nations[q].counts["defended"]+=1
            self.stats["success"]+=int(win);self.stats["mil_"+us[0].kind+"_battles"]+=1
            self.stats["joint_battles"]+=int(len(us)>1)
            for u in us:
                u.size=max(.12,u.size-(.11 if win else .30));u.fatigue=min(1,u.fatigue+.20);u.last_attack=r
            for v in land:
                v.size=max(.12,v.size-(.24 if win else .09));v.fatigue=min(1,v.fatigue+.14)
            damage=min(.24,sum(DOCTRINE[u.kind]["damage"] for u in us)*(.8 if win else .35))
            old=t.damage;t.damage=min(.85,t.damage+damage);self.stats["damage"]+=t.damage-old
            w.hostile[E.pair(i,q)]=r;self.trust[E.pair(i,q)]=E.clamp(self.trust[E.pair(i,q)]-.2,-1,1)
            if win:
                progress+=max(DOCTRINE[u.kind]["progress"] for u in us);self.failed[i,q]=max(0,self.failed[i,q]-1)
            else:
                progress=max(0,progress-.20);self.failed[i,q]+=1
            self.pressure[i,j]=(progress,r)
            occupiers=[u for u in us if DOCTRINE[u.kind]["occupation"] and u.size>.45]
            # An exposed site is vulnerable to a credible unopposed occupation;
            # prepared defenders or permanent fortifications still require a campaign.
            threshold=1. if c.exposed_capture and not land and t.fort==0 else 2.
            capture=win and progress>=threshold and bool(occupiers)
            self.event(r,"battle",actor=i,target=j,defender=q,win=win,p=round(p,2),capture=capture,doctrine=us[0].kind)
            if capture:
                t.owner=i;t.integration=c.integration;t.will=max(.4,t.will-.27);self.stats["captures"]+=1;n.counts["captures"]+=1
                self.office[j]=max(0,self.office[j]-1);self.pressure.pop((i,j),None)
                lead=max(occupiers,key=lambda u:u.size);lead.site=j;lead.ready_at=r+1;lead.objective=-1;lead.task=""
                for u in us:u.objective=-1;u.task=""
                self.failed[i,q]=0
            elif not win and c.selective and self.failed[i,q]>=2:
                for u in us:u.objective=-1;u.task=""
                self.stats["campaign_abandon"]+=1;self.clear_pressure(i,q)
        rng.shuffle(blockades)
        for i,j,u in blockades:
            t=w.sites[j];q=t.owner
            if q in (-1,i) or u.domain!="sea" or u.objective!=j or not self.targetable(u,j) or self.pact_active(i,q,r) or self.readiness(u,e,r)<.35:continue
            enemy=sum(v.size*self.readiness(v,e,r) for v in self.alive(q) if v.domain=="sea" and v.site==j)
            p=E.clamp(.58+.20*(u.size*self.readiness(u,e,r)-enemy),.12,.9)
            self.stats["blockade_attempts"]+=1
            if rng.random()<p:
                for k,(domain,base) in w.edges.items():
                    if domain=="sea" and j in k:self.blockades[k]=(i,u.id,j,r+2)
                self.stats["blockades"]+=1;w.hostile[E.pair(i,q)]=r
                w.nations[i].counts["battles"]+=1
                self.event(r,"blockade",actor=i,target=j,defender=q)
            else:u.size=max(.2,u.size-.2)
            u.fatigue=min(1,u.fatigue+.17);u.last_attack=r
        self.sync_forces()
        assert abs(sum(s.population for s in w.sites)-self.original_pop)<1e-6
        return plans

    def apply_politics(self,e,r):
        if self.c.politics!="local":return
        # Local welfare rather than total national abundance; the core solver
        # still applies national welfare drift. This small supplemental term
        # exposes poor regions even if the overall nation is well supplied.
        for s in self.w.sites:
            if E.active(s):
                g=e["groups"][e["keys"][s.id]]
                if g.food<.75:
                    s.will=E.clamp(s.will-.08*(.75-g.food),.4,1.)
                    self.stats["local_hardship"]+=1
                elif g.food>=.95 and s.will<.9:s.will=min(1.,s.will+.025)
            elif s.owner>=0 and s.integration>0:
                if not self.connected(s.owner,s.id,r,self.c.transit):s.will=max(.4,s.will-.035)
                else:s.will=min(.9,s.will+.025)


class Crisis:
    """Optional shared countdown on operational capabilities, not a new score."""
    def __init__(self,c):
        self.c=c;self.streak=Counter();self.start=0;self.end=c.rounds;self.declarations=[];self.qualifying=Counter()
    def checkpoint(self,s,e,r):
        c=self.c;w=s.w
        if self.start:return
        scores=[d["score"] for d in e["by"]];leader=max(range(c.actors),key=lambda i:scores[i])
        candidates=[]
        for i,d in enumerate(e["by"]):
            own=E.owner_sites(w,i);regs=Counter(t.region for t in own)
            units=s.alive(i);operational=sum(u.size*s.readiness(u,e,r) for u in units)
            forward=sum(u.size*s.readiness(u,e,r) for u in units if any(w.sites[j].owner not in (-1,i) for j in w.adj[u.site]) or u.entrench_until>=r)
            predicates={
                "industry": d["power"]>=max(3.,1.3*c.width) and d["power"]>=.66*d["installed"] and d["food"]>=.85,
                "territory": sum(v>=2 for v in regs.values())>=max(2,math.ceil(.75*c.width)) and len(own)>=2*max(2,math.ceil(.75*c.width)) and d["food"]>=.9 and sum(t.link>0 for t in own)>=max(2,c.width),
                "commerce": d["trade"]>=max(1.5,.5*c.width) and d["partners"]>=min(2,c.actors-1) and s.office_count(i)>=1,
                "military": operational>=max(3.6,1.05*c.width) and forward>=2. and d["food"]>=.85 and d["power"]>=1.5}
            eligible=[]
            for route,ok in predicates.items():
                self.streak[i,route]=self.streak[i,route]+1 if ok else 0
                if self.streak[i,route]>=c.crisis_checks:eligible.append(route);self.qualifying[route]+=1
            if r<c.earliest_crisis or not eligible:continue
            # Agent may wait. Behind declaration requires existing supported objective
            # against leader, not generic army size, and a credible score gap.
            ahead=scores[i]>=max(scores[j] for j in range(c.actors) if j!=i)+1.
            behind=(i!=leader and scores[leader]-scores[i]<=6 and s.has_objective(i,leader) and operational>=2.8)
            if ahead or behind:
                candidates.append((i,tuple(eligible),"ahead" if ahead else "behind"))
        if candidates or r>=c.rounds-c.crisis_window:
            self.start=r;self.end=min(c.rounds,r+c.crisis_window);self.declarations=candidates
            s.event(r,"crisis",declarations=candidates,deadline=self.end)

def simulate(c,trace=False):
    w=E.make_world(erules(c));sys=Systems(c,w);series=[];out=[];first_war=0;crisis=Crisis(c)
    for r in range(1,c.rounds+1):
        sys.turn_events=[];sys.tick(r)
        # Read-only checkpoint allows policies to plan offers against current
        # supplies; actual accepted flows resolve once on same physical graph.
        if c.diplomacy=="contracts":
            preview=E.economic(w,r,False,sys);sys.negotiate(r,preview)
        e=E.economic(w,r,True,sys)
        sys.apply_politics(e,r);sys.last=e;d=e["by"]
        out.append(dict(output=mean(x["power"] for x in d),food=mean(x["food"] for x in d),util=sum(x["power"] for x in d)/max(.1,sum(x["installed"] for x in d)),
                        trade=e["trade"]/c.actors,dependency=mean(x["dep"] for x in d),partners=mean(x["partners"] for x in d),ready=mean(sys.readiness(u,e,r) for u in sys.alive()) if sys.alive() else 0.))
        if c.endgame:
            crisis.checkpoint(sys,e,r)
            if crisis.start:sys.c=replace(c,rounds=crisis.end)
        if r<crisis.end:
            plans=sys.resolve_orders(e,r)
            if not first_war and any(x["event"] in ("battle","blockade") for x in sys.turn_events):first_war=r
        else:plans=[]
        if trace:series.append(dict(round=r,scores=[x["score"] for x in d],output=[x["power"] for x in d],offers=[x for x in sys.turn_events if x["event"] in ("contract","refused")],events=list(sys.turn_events),
                                    plans=[[a.__dict__ for a in p[0]] for p in plans],owners=[s.owner for s in w.sites],positions=[u.__dict__.copy() for u in sys.alive()]))
        if r>=crisis.end:break
    scores=[x["score"] for x in d];winner=max(range(c.actors),key=lambda i:scores[i])
    counts=sys.stats;total=sum(counts["recipe_"+k] for k in ("standard","heavy","motor","agro"))
    result={**c.__dict__,**{k:mean(x[k] for x in out) for k in out[0]},**{k:counts[k] for k in (
        "battles","success","damage","captures","joint_battles","mobilized","withdrawals","disbanded","campaign_abandon","blockade_attempts","blockades","blockade_turns",
        "offers","refused","accepted","promised","delivered","contract_checks","pacts","ceasefires","transit_agreements","transit_volume","cancelled","sanctions","stock_purchased","reserve_plans",
        "offices","claim_actions","contested_claim_turns","claim_standoffs","claims_abandoned","claim_deals","settled","overseas","integrated","integration_stalls","local_hardship","governance",
        "scouted","mil_line_battles","mil_mobile_battles","mil_siege_battles","idle","procure")}}
    # Main winner score is the economy's active capabilities, no military VP.
    result.update(score=mean(scores),winner=winner,winner_score=max(scores),winner_gap=max(scores)-sorted(scores)[-2],
                  scores=scores,attackers=tuple(n.id for n in w.nations if n.counts["battles"]),capturers=tuple(n.id for n in w.nations if n.counts["captures"]),
                  war=int(bool(first_war)),first_war=first_war,war_allowed=c.war,delivery_rate=counts["delivered"]/max(.1,counts["promised"]),
                  land=mean(x["sites"] for x in d),unsettled=sum(s.owner<0 for s in w.sites),stock=mean(sum(sum(s.stock.values()) for s in w.sites if s.owner==i) for i in range(c.actors)),
                  units=len(sys.alive())/c.actors,forts=sum(s.fort for s in w.sites)/c.actors,treasury=mean(n.gold for n in w.nations),
                  contested_estates=sum(any(s.region in sys.site_estate[i] and s.owner not in (-1,i) for s in w.sites) for i in range(c.actors)),
                  recipe_types=sum(counts["recipe_"+k]>0 for k in ("standard","heavy","motor","agro")),
                  **{f"recipe_{k}_share":counts["recipe_"+k]/max(1,total) for k in ("standard","heavy","motor","agro")})
    result["idle"]/=max(1,c.actors*(r-1));result["procure"]/=max(1,c.actors*(r-1))
    result.update(actual_rounds=r,crisis_start=crisis.start,declared=int(bool(crisis.declarations)),declarations=crisis.declarations,
                  behind_declare=int(any(z[2]=="behind" for z in crisis.declarations)),initiator_won=int(any(z[0]==winner for z in crisis.declarations)),
                  **{"eligible_"+k:crisis.qualifying[k] for k in ("industry","territory","commerce","military")})
    if trace:result["trace"]=series
    return result

if __name__=="__main__":
    import argparse
    p=argparse.ArgumentParser();p.add_argument("--seed",type=int,default=0);p.add_argument("--frontier",action="store_true");p.add_argument("--topology",default="corridor");p.add_argument("--trace",action="store_true");a=p.parse_args()
    print(json.dumps(simulate(Config(seed=a.seed,frontier=a.frontier,topology=a.topology),a.trace),indent=2))
