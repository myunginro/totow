"""TOTOW V6 geographic political economy diagnostic; standard library only.
All quantities are abstract game units. Architecture is a pooling boundary, not a faction.
"""
from dataclasses import dataclass, field, replace
from collections import defaultdict, Counter, deque
from statistics import mean
import random, math

GOODS=("food","oil","ore")
EPS=1e-8
def vec(): return dict.fromkeys(GOODS,0.)
def add(a,b):
    for g in GOODS:a[g]+=b[g]
def frac(a,b):return min(1.,a/max(EPS,b)) if b>EPS else 1.
def clamp(x,a=0.,b=1.):return min(b,max(a,x))

@dataclass(frozen=True)
class Rules:
    arch:str="regional"  # national, regional, network
    actors:int=4
    width:int=3
    topology:str="continental" # continental, corridor, island
    scarcity:float=1.
    skew:float=.8
    frontier:bool=False
    rounds:int=18
    trade:str="open" # open, strategic, closed
    reserves:float=2. # warehouse capacity per level per good
    reserve_rate:float=1. # withdrawal cap per level per good
    utilization:str="partial" # partial or binary
    labor:str="soft" # none, soft, tight
    logistics:float=1.
    price:float=1.
    aggression:float=1.
    guard:float=1.
    supply_priority:str="military" # military, industry
    substitution:float=0. # fraction of industrial oil demand replaced by ore
    payoffs:str="balanced" # balanced, greedy, cautious, mixed
    war:bool=True
    seed:int=0
    concentration:float=0. # redistribute each homeland's fixed geological totals
    industry_cluster:bool=False
    reserve_policy:str="surplus" # surplus or target (retain to refill before exports)
    reserve_order:str="trade-first" # or stock-first
    order_slots:int=2
    capacity_scale:float=1.
    upkeep:float=0. # productive capacity consumed per army/fleet unit
    food_need:float=.52
    campaign:str="repeated" # or limited
    curve:float=1. # marginal capacity after opening allowance
    mobilized_only:bool=False
    breach_rule:str="consecutive" # or persistent while pressure maintained
    integration_rounds:int=2
    postures:tuple=() # optional per-player posture diagnostic
    recipe_mode:str="single" # single, adaptive, two-input (no agro), expertise
    commerce_standing:bool=True # legacy commercial milestone; optional removal

@dataclass
class Site:
    id:int; region:int; x:int; y:int; home:int; owner:int
    geology:dict; population:float; coast:bool
    extraction:dict=field(default_factory=vec)
    factories:int=0; link:int=0; warehouse:int=0; fort:int=0
    damage:float=0.; disruption:float=0.; will:float=1.; integration:int=0
    stock:dict=field(default_factory=vec)
    timer:int=0  # newly built factory capacity activates after timer
    pending:int=0
    recipes:dict=field(default_factory=dict);pending_recipe:str=""
@dataclass
class Nation:
    id:int; capital:int; trait:str; gold:float=7.; army:float=1.5; fleet:float=.5
    operation:int=-1; domain:str="land"; prep_round:int=-10; breach:int=-1; breach_round:int=-10
    milestones:set=field(default_factory=set); streak:Counter=field(default_factory=Counter)
    counts:Counter=field(default_factory=Counter); scores:list=field(default_factory=list)
    last_pressure:float=0.; failed:int=0; cooldown:int=0
@dataclass
class World:
    sites:list; nations:list; edges:dict; adj:dict; rules:Rules
    hostile:dict=field(default_factory=dict); embargo:set=field(default_factory=set)
    cut:set=field(default_factory=set)
    edge_factor:dict=field(default_factory=dict); factory_factor:dict=field(default_factory=dict)

def make_world(c):
    assert c.width>=2 and c.actors>=2 and c.arch in ("national","regional","network")
    rng=random.Random(c.seed); ns=[]; ts=[]; edges={}
    width=c.width*c.actors
    for x in range(width):
        home=x//c.width; col=x%c.width
        for y in range(2):
            i=2*x+y; owner=home if c.frontier or col==0 else -1
            # Resource abundance varies both locally and by national geography;
            # trait does not change with architecture/policy.
            base={g:(.55+1.7*rng.random()) for g in GOODS}
            dominant=("ore","oil","food","ore","food","oil")[home%6]
            for g in GOODS:base[g]*=c.scarcity*(1+c.skew*(.9 if g==dominant else -.45))
            if col>0 and rng.random()<.30:
                g=rng.choice(GOODS);base[g]*=1.8
            base["food"]+=.35
            if c.topology=="island" and y==1:base["food"]*=.85
            s=Site(i,x,x,y,home,owner,base,1.5+.8*rng.random(),y==1)
            if owner>=0:
                s.extraction={g:(.6 if col==0 else .72) for g in GOODS}
                s.factories=1 if col==0 and y==0 else (1 if c.frontier and rng.random()<.48 else 0)
                s.link=1 if col==0 or (c.frontier and y==1) else 0
                s.warehouse=1 if col==0 else 0
                if c.reserves>0 and col==0:s.stock={g:min(c.reserves,.35) for g in GOODS}
            elif rng.random()<.2:
                s.extraction[rng.choice(GOODS)]=.4
            ts.append(s)
    if c.concentration:
        # Redistribute the same total amount within each homeland; food is
        # less concentrated, and each site keeps some deposits.
        rr=random.Random(c.seed+987123)
        for i in range(c.actors):
            own=[s for s in ts if s.home==i]
            for p in GOODS:
                amount=sum(s.geology[p] for s in own)
                conc=c.concentration*(.38 if p=="food" else 1.)
                chosen=rr.choice(own)
                for s in own:s.geology[p]*=1-conc
                chosen.geology[p]+=conc*amount
            if c.industry_cluster and c.frontier:
                count=sum(s.factories for s in own)
                for s in own:s.factories=0
                for s in own:
                    q=min(count,3);s.factories=q;count-=q
    def edge(a,b,kind="land",base=2.8):
        edges[tuple(sorted((a,b)))]=(kind,base)
    for x in range(width):
        edge(2*x,2*x+1,base=3.2)
        if x+1>=width:continue
        boundary=x//c.width!=(x+1)//c.width
        if c.topology=="island" and boundary:
            edge(2*x+1,2*(x+1)+1,"sea",2.2)
        elif c.topology=="corridor" and (x%c.width==0 or boundary):
            y=(x+c.seed)%2;edge(2*x+y,2*(x+1)+y,base=1.35)
        else:
            edge(2*x,2*(x+1),base=2.8);edge(2*x+1,2*(x+1)+1,base=2.8)
            if c.topology=="continental":edge(2*x+1,2*(x+1),base=1.8)
    if c.topology=="island":
        # Outer sea route provides a second possible access path, not a teleport.
        edge(1,2*(width-1)+1,"sea",1.5)
    adj=defaultdict(list)
    for (a,b),v in edges.items():adj[a].append(b);adj[b].append(a)
    for i in range(c.actors):
        ns.append(Nation(i,2*i*c.width,("industrial","commercial","agrarian","logistical")[i%4],
                         army=2.7 if c.frontier else 1.5,fleet=1.2 if c.topology=="island" else .5))
    return World(ts,ns,edges,dict(adj),c)

def condition(s):return max(0.,1-s.damage)*max(0.,1-s.disruption)
def active(s):return s.owner>=0 and s.integration==0
def owner_sites(w,i):return [s for s in w.sites if active(s) and s.owner==i]
def pair(a,b):return tuple(sorted((a,b)))
def group_key(s,c):
    return (s.owner,0 if c.arch=="national" else s.region if c.arch=="regional" else s.id)
def edge_cap(w,a,b,kind,base):
    c=w.rules;s,t=w.sites[a],w.sites[b]
    if (a,b) in w.cut:return 0.
    if kind=="sea":
        if not(s.coast and t.coast):return 0.
        # Existing small port operates without upgrades, but damaged ports lose throughput.
        cap=base*(.5+.38*(s.link+t.link))
    else:cap=base+.65*(s.link+t.link)
    return cap*c.logistics*min(condition(s),condition(t))*w.edge_factor.get((a,b),1.)
def location(w,n,domain):
    sites=owner_sites(w,n.id)
    if not sites:return None
    if n.operation>=0:
        near=[s for s in sites if n.operation in w.adj[s.id] and
              (domain=="sea")== (w.edges[pair(s.id,n.operation)][0]=="sea")]
        if near:return max(near,key=lambda s:(s.link,condition(s),-s.id))
    if domain=="sea":
        ports=[s for s in sites if s.coast]
        if ports and w.rules.topology=="island":return max(ports,key=lambda s:(s.link,condition(s),-s.id))
        return None
    return next((s for s in sites if s.id==n.capital),sites[0])

@dataclass
class Group:
    key:tuple; sites:list
    supply:dict=field(default_factory=vec); reserve:dict=field(default_factory=vec)
    demand:dict=field(default_factory=vec); got:dict=field(default_factory=vec)
    production:dict=field(default_factory=vec)
    stockstart:dict=field(default_factory=vec)
    use:dict=field(default_factory=vec)
    factory:float=0.; pop:float=0.; army_need:float=0.; fleet_need:float=0.
    food:float=1.; power:float=0.; readiness:float=1.; fready:float=1.
    imported:dict=field(default_factory=vec); exported:dict=field(default_factory=vec)
    stock_draw:dict=field(default_factory=vec); waste:dict=field(default_factory=vec)
    capacity:float=0.
    recipes:dict=field(default_factory=dict);civil_need:float=0.
    recipe_output:dict=field(default_factory=dict)

def recipes(c):
    choices={"standard":{"food":0.,"oil":.68*(1-c.substitution),"ore":.9+.68*c.substitution}}
    if c.recipe_mode!="single":
        choices.update(heavy={"food":0.,"oil":.30,"ore":1.25},motor={"food":0.,"oil":1.05,"ore":.46})
        if c.recipe_mode in ("adaptive","expertise"):choices["agro"]={"food":1.15,"oil":.35,"ore":.22}
        if c.recipe_mode=="expertise":
            # Optional experimental methods: substitute one scarce material
            # for another; neither is a universal production multiplier.
            choices.update(precision={"food":.15,"oil":.12,"ore":1.20},
                           modular={"food":.15,"oil":.92,"ore":.24},
                           bioprocess={"food":1.40,"oil":.12,"ore":.26})
    return choices

class Routing:
    def __init__(self,w,groups,keys):
        self.w=w;self.res={};self.original={};self.adj=defaultdict(list)
        self.physical=defaultdict(list)
        for (a,b),(kind,base) in sorted(w.edges.items()):
            if a not in keys or b not in keys:continue
            x,y=keys[a],keys[b]
            if x==y:continue
            cap=edge_cap(w,a,b,kind,base)
            k=pair(x,y)
            if cap>EPS:self.res[k]=self.res.get(k,0.)+cap;self.physical[k].append((a,b))
        self.original=self.res.copy()
        for a,b in self.res:self.adj[a].append(b);self.adj[b].append(a)
    def path(self,src,dst,foreign=False,transit=()):
        if src==dst:return []
        if not foreign and src[0]!=dst[0]:return None
        owners={src[0],dst[0]}|set(transit);q=deque([src]);prev={src:None}
        while q:
            a=q.popleft()
            for b in self.adj[a]:
                if b in prev or b[0] not in owners or self.res[pair(a,b)]<EPS:continue
                # Foreign transfer crosses the border once, no transit/re-export.
                if foreign and src[0]!=dst[0] and a[0]==dst[0] and b[0]!=dst[0]:continue
                if transit and a[0]!=src[0] and b[0]==src[0]:continue
                prev[b]=a
                if b==dst:
                    path=[]
                    while prev[b] is not None:
                        path.append(pair(b,prev[b]));b=prev[b]
                    return path[::-1]
                q.append(b)
        return None
    def move(self,path,amount):
        if path is None:return 0.
        amount=min([amount]+[self.res[k] for k in path])
        for k in path:self.res[k]-=amount
        return amount

def economic(w,r,apply=True,extensions=None):
    """One checkpoint. Exact commodity and gold accounting; local use first, then
    domestic routing, bilateral trade, reserve release; shared edge capacity.
    All residual unmatched inputs can be stored locally or written as waste."""
    c=w.rules;gs={};keys={}
    # Nonintegrated sites and their reserves stay physically present but dormant.
    for s in w.sites:
        if not active(s):continue
        k=extensions.key(w,s) if extensions is not None else group_key(s,c);keys[s.id]=k
        if k not in gs:gs[k]=Group(k,[])
        g=gs[k];g.sites.append(s)
        g.pop+=s.population
        factor=condition(s)*s.will*w.factory_factor.get(s.id,1.)
        g.factory+=(s.factories-s.pending)*factor
        if c.recipe_mode!="single":
            counts=Counter(s.recipes);counts["standard"]+=s.factories-sum(counts.values())
            if s.pending:counts[s.pending_recipe or "standard"]-=s.pending
            for recipe,count in counts.items():g.recipes[recipe]=g.recipes.get(recipe,0.)+max(0,count)*factor
        for p in GOODS:
            raw=s.geology[p]*s.extraction[p]*condition(s)*s.will
            g.production[p]+=raw;g.supply[p]+=raw
            g.stockstart[p]+=s.stock[p]
            g.reserve[p]+=min(s.stock[p],c.reserve_rate*s.warehouse*condition(s)) if c.reserves>0 else 0.
    if extensions is not None:
        for site,domain,quantity in extensions.stations(w,r):
            if site in keys:
                g=gs[keys[site]]
                if domain=="land":g.army_need+=quantity
                else:g.fleet_need+=quantity
    else:
        for n in w.nations:
            loc=location(w,n,"land");sea=location(w,n,"sea")
            if loc is not None:gs[keys[loc.id]].army_need+=.38*n.army
            if sea is not None:gs[keys[sea.id]].fleet_need+=.34*n.fleet
    for g in gs.values():
        military=g.army_need+g.fleet_need
        if c.labor!="none":
            # Mobilization displaces some productive labor, never manually assign workers.
            work=max(.15,g.pop-military*(1.1 if c.labor=="tight" else .45))
            g.factory=min(g.factory,work/(1.15 if c.labor=="tight" else .7))
        g.civil_need=c.food_need*g.pop
        if c.recipe_mode!="single":
            scale=g.factory/max(EPS,sum(g.recipes.values()))
            g.recipes={k:v*scale for k,v in g.recipes.items()}
            g.demand={"food":g.civil_need,"oil":military,"ore":0.}
            for k,v in g.recipes.items():
                for p,qty in recipes(c)[k].items():g.demand[p]+=qty*v
        else:g.demand={"food":g.civil_need,"oil":military+.68*g.factory*(1-c.substitution),"ore":g.factory*(.9+.68*c.substitution)}
    route=Routing(w,gs,keys)
    order=sorted(gs,key=lambda k:((k[0]-r)%c.actors,k[1]))
    # Resource priorities across a nation: civilian food, then oil and ore.
    # Local supply is protected before any voluntarily exported resource.
    for k in order:
        g=gs[k]
        for p in GOODS:
            q=min(g.supply[p],g.demand[p]);g.supply[p]-=q;g.got[p]+=q
    # Route within national borders to satisfy shortages.
    for k in order:
        g=gs[k]
        for p in GOODS:
            for src in order:
                if src[0]!=k[0] or src==k or gs[src].supply[p]<=EPS:continue
                need=g.demand[p]-g.got[p]
                if need<=EPS:break
                q=route.move(route.path(src,k),min(need,gs[src].supply[p]))
                gs[src].supply[p]-=q;g.got[p]+=q
    def withdraw():
        if c.reserves>0:
            for k in order:
                g=gs[k]
                for p in GOODS:
                    for src in [k]+[x for x in order if x[0]==k[0] and x!=k]:
                        s=gs[src]
                        need=g.demand[p]-g.got[p]
                        if need<=EPS:break
                        if s.reserve[p]<=EPS:continue
                        q=route.move(route.path(src,k),min(s.reserve[p],need))
                        s.reserve[p]-=q;s.stock_draw[p]+=q;g.got[p]+=q
    if c.reserve_order=="stock-first":withdraw()
    gold=[n.gold for n in w.nations];gold_before=sum(gold)
    trade_by=Counter();trade_p=Counter();payments=0.;denied=0.;partners=defaultdict(set)
    score=[n.scores[-1] if n.scores else 0 for n in w.nations]
    if extensions is not None and extensions.custom_market:
        trade_by,trade_p,payments,denied,partners=extensions.market(w,r,gs,route,order,gold,apply)
    else:
        if c.trade!="closed":
            for k in order:
                g=gs[k];buyer=k[0]
                for p in GOODS:
                    if g.demand[p]-g.got[p]<=EPS:continue
                    # Price rises with aggregate shortage; no external resource creation.
                    totneed=sum(max(0,x.demand[p]-x.got[p]) for x in gs.values())
                    totsur=sum(x.supply[p] for x in gs.values())
                    price=c.price*(.7+.65*totneed/max(.1,totneed+totsur))
                    for src in order:
                        seller=src[0];s=gs[src]
                        if seller==buyer or s.supply[p]<=EPS:continue
                        need=g.demand[p]-g.got[p]
                        if need<=EPS:break
                        path=route.path(src,k,True)
                        if path is None:continue
                        retained=0.
                        if c.reserve_policy=="target":
                            target=.65*sum(c.reserves*z.warehouse*condition(z) for z in s.sites)
                            retained=max(0,target-s.stockstart[p]+s.stock_draw[p])
                        potential=min(need,max(0,s.supply[p]-retained),gold[buyer]/price)
                        if pair(seller,buyer) in w.embargo or r-w.hostile.get(pair(seller,buyer),-99)<=2:
                            denied+=potential;continue
                        # Strategic trade policy withholds from an established lead
                        # unless payment is comparatively valuable to the seller.
                        if c.trade=="strategic" and score[buyer]>score[seller]+3 and gold[seller]>3 and p in ("oil","ore"):
                            denied+=potential;continue
                        q=route.move(path,potential)
                        if q<=EPS:continue
                        gold[buyer]-=q*price;gold[seller]+=q*price;payments+=q*price
                        s.supply[p]-=q;g.got[p]+=q;g.imported[p]+=q;s.exported[p]+=q
                        trade_by[buyer]+=q;trade_by[seller]+=q;trade_p[p]+=q
                        partners[buyer].add(seller);partners[seller].add(buyer)
    if c.reserve_order!="stock-first":withdraw()
    # Real consumption from allocated supplies; unmatched inputs remain at
    # delivery location and may be stored. Individual commodity conservation.
    stock_after=vec();consumed=vec();waste=vec();raw=vec();stock_before=vec()
    for g in gs.values():
        if c.recipe_mode!="single":
            g.food=frac(g.got["food"],g.civil_need)
            military=g.army_need+g.fleet_need
            civ=min(g.got["food"],g.civil_need)
            available=g.got.copy();available["food"]-=civ
            mil=0.
            if c.supply_priority=="military":
                mil=min(military,available["oil"]);available["oil"]-=mil
            use=vec();output={}
            recipe=recipes(c)
            # Greedy fractional utilization of installed recipe families, most
            # readily supplied first. Trade quantities still conserved.
            def feasible(k):return min([g.recipes[k]]+[available[p]/v for p,v in recipe[k].items() if v>EPS])
            for k in sorted(g.recipes,key=lambda k:(-frac(feasible(k),g.recipes[k]),k)):
                x=feasible(k)*(.5+.5*g.food);output[k]=x
                for p,v in recipe[k].items():available[p]-=v*x;use[p]+=v*x
            if c.utilization=="binary" and sum(output.values())+EPS<g.factory:
                for p in GOODS:available[p]+=use[p];use[p]=0.
                output={}
            if c.supply_priority!="military":mil=min(military,available["oil"])
            g.recipe_output=output;g.power=sum(output.values());g.readiness=frac(mil,military);g.fready=g.readiness
            g.use={"food":civ+use["food"],"oil":mil+use["oil"],"ore":use["ore"]}
        else:
            g.food=frac(g.got["food"],g.demand["food"])
            military=g.army_need+g.fleet_need
            oil_factory=.68*(1-c.substitution);ore_factory=.9+.68*c.substitution
            if c.supply_priority=="military":
                mil=min(military,g.got["oil"]);available=max(0,g.got["oil"]-mil)
            else:
                provisional=min(g.factory,g.got["oil"]/max(EPS,oil_factory),g.got["ore"]/ore_factory)
                available=provisional*oil_factory;mil=min(military,max(0,g.got["oil"]-available))
            power=min(g.factory,available/max(EPS,oil_factory),g.got["ore"]/ore_factory)
            if c.utilization=="binary" and power+EPS<g.factory:power=0.
            g.power=power*(.5+.5*g.food)
            g.readiness=frac(mil,military);g.fready=g.readiness
            g.use={"food":min(g.got["food"],g.demand["food"]),"oil":mil+g.power*oil_factory,"ore":g.power*ore_factory}
        g.capacity=(.42*g.pop+2.3*g.power)*(.55+.45*g.food)
        for p in GOODS:
            g.supply[p]+=g.got[p]-g.use[p]
            q=g.stock_draw[p]
            # Actual physical stock deduction and re-storage. Damaged stores
            # cannot receive above their available capacity; existing stocks survive.
            remain={s.id:s.stock[p] for s in g.sites}
            for s in g.sites:
                d=min(q,remain[s.id],c.reserve_rate*s.warehouse*condition(s))
                remain[s.id]-=d;q-=d
            assert abs(q)<1e-6
            avail=g.supply[p]
            for s in g.sites:
                room=max(0,c.reserves*s.warehouse*condition(s)-remain[s.id])
                v=min(avail,room);remain[s.id]+=v;avail-=v
                if apply:s.stock[p]=remain[s.id]
                stock_after[p]+=remain[s.id]
            g.waste[p]=avail;waste[p]+=avail;raw[p]+=g.production[p]
            stock_before[p]+=g.stockstart[p];consumed[p]+=g.use[p]
    for p in GOODS:assert abs(stock_before[p]+raw[p]-consumed[p]-stock_after[p]-waste[p])<1e-5,(p,stock_before,raw,consumed,stock_after,waste)
    assert abs(sum(gold)-gold_before)<1e-6 and min(gold)>=-EPS
    by=[]
    for n in w.nations:
        own=[g for g in gs.values() if g.key[0]==n.id];ls=[s for g in own for s in g.sites]
        def agg(attr):return sum(getattr(g,attr) for g in own)
        def commodities(attr):return {p:sum(getattr(g,attr)[p] for g in own) for p in GOODS}
        demand=commodities("demand");got=commodities("got");prod=commodities("production")
        powered=agg("power");food=frac(sum(min(g.got["food"],g.civil_need) for g in own),sum(g.civil_need for g in own))
        gross=agg("capacity")*c.capacity_scale
        gross=min(gross,5.)+max(0.,gross-5.)*c.curve
        cost_force=max(0,n.army-1.5)+max(0,n.fleet-.5) if c.mobilized_only else n.army+n.fleet
        capacity=max(0.,gross-c.upkeep*cost_force)
        loc=location(w,n,"land");sea=location(w,n,"sea")
        ready=gs[keys[loc.id]].readiness if loc else 0.
        fready=gs[keys[sea.id]].fready if sea else 0.
        imports=commodities("imported");exports=commodities("exported")
        dep=sum(imports.values())/max(.1,sum(demand.values()))
        # Throughput and material capabilities rather than currency hoarding or battles.
        reg=Counter(s.region for s in ls);integrated=sum(v>=2 for v in reg.values())
        active_caps=set()
        if powered>=2.5:active_caps.add("industry")
        if integrated>=2 and len(ls)>=4:active_caps.add("territory")
        if c.commerce_standing and sum(imports.values())>=1.2 and sum(exports.values())>=.6:active_caps.add("commerce")
        if prod["oil"]>=3.:active_caps.add("energy")
        if food>=.95 and prod["food"]>=3.5:active_caps.add("agrarian")
        if apply:
            for cap in set(n.streak)|active_caps:n.streak[cap]=n.streak[cap]+1 if cap in active_caps else 0
            n.milestones|={cap for cap in active_caps if n.streak[cap]>=2}
        matured=sum(n.streak[x]>=2 for x in active_caps)
        score_now=.62*len(ls)+1.9*powered+.35*sum(s.link*condition(s) for s in ls)+.4*integrated+1.8*matured+.65*len(n.milestones)
        if apply:
            n.gold=gold[n.id]+.22*len(ls)+.32*powered # taxes after conserved trade
            n.scores.append(score_now)
            for s in ls:s.will=clamp(s.will+(.035 if food>=.9 else -.095*(1-food)),.4,1.)
        by.append(dict(sites=len(ls),power=powered,installed=sum(s.factories-s.pending for s in ls),capacity=capacity,food=food,ready=ready,fready=fready,demand=demand,got=got,prod=prod,imports=imports,exports=exports,dep=dep,trade=trade_by[n.id],partners=len(partners[n.id]),stockdraw=sum(commodities("stock_draw").values()),score=score_now,
                       short={p:max(0,demand[p]-got[p]) for p in GOODS},surplus={p:max(0,prod[p]-demand[p]) for p in GOODS},warehouse=sum(s.warehouse for s in ls)))
    congestion=sum(route.original[k]-route.res[k] for k in route.res)/max(.1,sum(route.original.values()))
    return dict(by=by,groups=gs,keys=keys,trade=sum(trade_p.values()),trade_goods=dict(trade_p),payments=payments,denied=denied,congestion=congestion,
                raw=raw,waste=waste,consumed=consumed,stock_before=stock_before,stock_after=stock_after,
                gold_before=gold_before,gold_after_trade=sum(gold),edge_used={k:route.original[k]-route.res[k] for k in route.res},edge_limit=route.original)

def settle_tick(w):
    for s in w.sites:
        s.integration=max(0,s.integration-1)
        s.timer=max(0,s.timer-1)
        if s.timer==0:s.pending=0;s.pending_recipe=""
        s.disruption=max(0,s.disruption-.1)

def target_value(w,n,t,e):
    d=e["by"][n.id];rival=e["by"][t.owner] if t.owner>=0 else None
    v=1.5+.5*t.factories+.25*t.link+.25*t.population
    for p in GOODS:
        v+=t.geology[p]*max(.25,t.extraction[p])*(.23+.65*min(2,d["short"][p]))
    if rival and t.owner!=n.id:
        v+=.09*max(0,rival["score"]-d["score"])
        # Denial is most useful if the opponent actually depends on the target.
        v+=.30*t.factories*rival["power"]/max(1,rival["installed"])
    return v

def attack_power(n,d,domain):
    return (n.fleet*d["fready"] if domain=="sea" else n.army*d["ready"])
def defense_power(w,t,e,domain,guard=False,pressure=1):
    n=w.nations[t.owner];d=e["by"][n.id]
    # Field force is dispersed among exposed territories; an active guard
    # concentrates it on one objective. No globally applied guard effect.
    borders=sum(any(w.sites[k].owner!=n.id and w.sites[k].owner>=0 for k in w.adj[s.id]) for s in owner_sites(w,n.id))
    force=attack_power(n,d,domain)
    return 1.+t.fort*.85+force*(.34/max(1,borders)**.3 + (.55*w.rules.guard if guard else 0.))/max(1,pressure)**.35

def candidates(w,n,e,r):
    c=w.rules;d=e["by"][n.id];ls=owner_sites(w,n.id)
    if not ls:return []
    own_ids={s.id for s in ls};opts=[]
    kind=n.trait
    policy=c.postures[n.id] if c.postures else c.payoffs
    econ_bias=1.2 if policy=="greedy" else .9 if policy=="cautious" else 1.
    hawk=c.aggression*(.7 if policy=="cautious" else .65 if policy=="greedy" else 1.65 if policy=="hawk" else (1.25 if policy=="mixed" and n.id%2 else .75 if policy=="mixed" else 1.))
    def push(v,cost,t,a,g="",cash=1.):
        opts.append((v,cost,cash,t,a,g))
    pressure={s.id:sum(x.operation==s.id for x in w.nations if x.id!=n.id) for s in ls}
    rivals=[x for x in w.nations if x.id!=n.id and x.operation in own_ids]
    # Early development, scarce inputs, alternative expansion, military preparation.
    for s in ls:
        g=e["groups"][e["keys"][s.id]]
        if s.damage>.01:push(3.2+2.4*s.damage+.3*s.factories,2,s.id,"repair")
        if s.will<.83:push(2.1+2*(1-s.will),2,s.id,"stabilize")
        for p in GOODS:
            if s.extraction[p]<.99:
                gain=s.geology[p]*min(.30,1-s.extraction[p])
                external=sum(min(1.5,x["short"][p]) for i,x in enumerate(e["by"]) if i!=n.id)
                local=max(0,g.demand[p]-g.got[p])
                push(econ_bias*(1.3+gain*(.8+1.1*min(2,d["short"][p])+.65*min(1.,local)+(.16*external if c.trade!="closed" else 0)) + (.25 if kind=="agrarian" and p=="food" else 0)),2.3,s.id,"extract",p)
        if s.factories<3 and not s.pending:
            # Don't count inputs already fully committed as cheap surplus.
            extra_o=max(0,g.production["oil"]+g.imported["oil"]-g.demand["oil"])
            extra_m=max(0,g.production["ore"]+g.imported["ore"]-g.demand["ore"])
            if c.arch=="national":extra_o=max(extra_o,d["surplus"]["oil"]);extra_m=max(extra_m,d["surplus"]["ore"])
            likelihood=min(1.,.3+.55*min(extra_o/.68,extra_m/.9)+.15*int(d["partners"]>0))
            if c.recipe_mode=="single":
                push(econ_bias*(1.2+3.5*likelihood+.35*(kind=="industrial")-.18*s.factories),3.6,s.id,"industry")
            else:
                choices=recipes(c)
                surplus={p:max(0,g.production[p]+g.imported[p]-g.demand[p]) for p in GOODS}
                for k,recipe in choices.items():
                    # Existing shortages penalize dependence; local excess can
                    # induce a different new plant recipe without preset classes.
                    possible=min([2.]+[surplus[p]/qty for p,qty in recipe.items() if qty>EPS])
                    penalty=sum(d["short"][p]*qty for p,qty in recipe.items())
                    like=clamp(.36+.52*possible+.12*int(d["partners"]>0)-.12*penalty,.08,1.)
                    push(econ_bias*(1.2+3.5*like+.35*(kind=="industrial")-.18*s.factories),3.6,s.id,"industry",k)
        if s.link<2:
            # Local underdelivery in presence of national surplus or trade shortage
            # makes a connection valuable; actual topology still controls effect.
            localshort=sum(max(0,g.demand[p]-g.got[p]) for p in GOODS)
            others=sum(max(0,d["prod"][p]-d["demand"][p]) for p in GOODS)
            v=1.1+.55*min(2,localshort)+.35*min(2,others)+.35*(kind=="commercial")+.15*len(w.adj[s.id])
            if s.coast and c.topology=="island":v+=.35
            push(econ_bias*v,2.6,s.id,"link")
        if c.reserves>0 and s.warehouse<2:
            overflow=sum(g.waste.values()); shortage=sum(d["short"].values())
            push(1.1+.35*min(3,overflow)+.6*n.last_pressure+.2*min(2,shortage)+.25*(kind=="logistical"),2.2,s.id,"warehouse")
        if pressure[s.id]:
            domain=next((x.domain for x in rivals if x.operation==s.id),"land")
            threat=max((attack_power(x,e["by"][x.id],domain) for x in rivals if x.operation==s.id),default=0)
            val=target_value(w,n,s,e)
            push(2.1+min(3,threat*.4)+.35*val,2.4,s.id,"guard",cash=.3)
            if s.fort<2:push(2.0+.4*val+.35*pressure[s.id],2.8,s.id,"fort")
        elif policy=="cautious" and s.fort<1 and any(w.sites[j].owner not in (-1,n.id) for j in w.adj[s.id]):
            push(2.0+.2*target_value(w,n,s,e),2.8,s.id,"fort")
    border=sorted({j for s in ls for j in w.adj[s.id] if w.sites[j].owner!=n.id})
    for j in border:
        t=w.sites[j]
        if t.owner<0:
            v=target_value(w,n,t,e)
            push(2.4+.65*v,3.3,j,"settle",cash=.8);continue
        if not c.war or r<3 or t.integration or (c.campaign=="limited" and r<n.cooldown):continue
        linked=[s for s in ls if j in w.adj[s.id]]
        domain="land" if any(w.edges[pair(s.id,j)][0]=="land" for s in linked) else "sea"
        power=attack_power(n,d,domain)
        de=defense_power(w,t,e,domain,guard=False)
        success=power/max(.1,power+de)
        val=target_value(w,n,t,e)
        # Acquisition/denial must be worth the investment and losses. This
        # heuristic remains imperfect and makes no game-theoretic claim.
        util=hawk*(.65*val*success+1.2*success-.9-.5*t.damage)
        if c.campaign=="limited":
            # Estimate a guarded target and discount by time left to exploit
            # it. Abandon failed campaigns and recover rather than looping.
            guarded=defense_power(w,t,e,domain,guard=True)
            p=power/max(.1,power+guarded)
            horizon=max(0,c.rounds-r-2)/max(1,c.rounds*.5)
            chance=p if n.breach==j else p*p
            projected=val*chance*min(1.4,horizon)*2.5
            acquisition=(.45*sum(min(2,d["short"][g])*t.geology[g] for g in GOODS))
            util=hawk*(projected+acquisition-1.0-.08*d["capacity"]-.65*n.failed)
        if n.operation==j and n.domain==domain and n.prep_round<r and power>=.9:
            push(util+1.2+1.15*(n.breach==j),3.6,j,"assault",domain,cash=.5)
        elif power>=1.1 and c.rounds-r>=3:
            push(util+.8,2.8,j,"prepare",domain,cash=.5)
        # Recruit to exploit scarce access or counter nearby threats, not direct VP.
        if n.army<5.5 and domain=="land":
            push(hawk*(1.5+.23*val+.4*len(rivals)+.4*max(0,de-power)),3.,-1,"muster","land")
        if n.fleet<4 and domain=="sea":
            push(hawk*(1.3+.25*val+.4*len(rivals)+.4*max(0,de-power)),3.2,-1,"muster","sea")
    return opts

def orders(w,n,e,r):
    d=e["by"][n.id];capacity=d["capacity"]
    opts=candidates(w,n,e,r);chosen=[];used=set()
    # Treasury can procure limited generic construction capacity at opportunity cost.
    cash=n.gold;procure=0.;remaining=capacity
    for slot in range(w.rules.order_slots):
        valid=[]
        for v,cost,gold,t,a,p in opts:
            if (t,a,p) in used:continue
            if a in ("settle","prepare","assault","muster") and any(x[4] in ("settle","prepare","assault","muster") for x in chosen):continue
            if a in ("industry","link","warehouse","fort","repair","stabilize","extract") and any(x[3]==t and x[4]==a for x in chosen):continue
            extra=max(0,cost-remaining)
            if extra>1.5-procure+EPS or gold+2*extra>cash+EPS:continue
            # If no remaining time to use projects, repair/protect/operate instead.
            if a=="industry" and r>=w.rules.rounds-1:continue
            if a=="prepare" and r>=w.rules.rounds-2:continue
            utility=v-.17*cost-.25*gold-.5*extra
            valid.append((utility,v,cost,gold,t,a,p,extra))
        if not valid:break
        z=max(valid,key=lambda x:(x[0],-x[4],x[5],x[6]))
        if z[0]<.4:break
        _,v,cost,gold,t,a,p,extra=z
        chosen.append((v,cost,gold,t,a,p));used.add((t,a,p))
        remaining=max(0,remaining-cost);procure+=extra;cash-=gold+2*extra
    return chosen,procure,max(0,remaining),cash

def apply_orders(w,e,r,detail=None):
    c=w.rules;plans=[orders(w,n,e,r) for n in w.nations]
    attacks=[];settles=[];guards=set();stats=Counter()
    if detail is not None:
        detail["plans"]=[{"actor":i,"actions":[{"action":x[4],"target":x[3],"item":x[5],"cost":x[1]} for x in plan]} for i,(plan,*_) in enumerate(plans)]
        detail["battles"]=[];detail["settlements"]=[]
    for n,(plan,procure,idle,cash) in zip(w.nations,plans):
        n.gold=max(0,cash);stats["idle"]+=idle;stats["procure"]+=procure
        for _,cost,gold,t,a,p in plan:
            stats[a]+=1;n.counts[a]+=1
            if a=="settle":settles.append((n.id,t))
            elif a=="guard":guards.add(t)
            elif a=="prepare":n.operation=t;n.domain=p;n.prep_round=r;n.breach=-1
            elif a=="assault":attacks.append((n.id,t,p))
            elif a=="muster":
                if p=="land":n.army=min(6.5,n.army+1.1)
                else:n.fleet=min(5,n.fleet+1.)
            elif t>=0:
                s=w.sites[t]
                if a=="repair":s.damage=max(0,s.damage-.45)
                elif a=="stabilize":s.will=min(1.,s.will+.2)
                elif a=="fort":s.fort+=1
                elif a=="industry":
                    s.factories+=1;s.pending+=1;s.timer=2
                    if c.recipe_mode!="single":
                        recipe=p or "standard";s.recipes[recipe]=s.recipes.get(recipe,0)+1;s.pending_recipe=recipe
                        n.counts["recipe_"+recipe]+=1
                elif a=="extract":s.extraction[p]=min(1.,s.extraction[p]+.30)
                elif a=="link":s.link+=1
                elif a=="warehouse":s.warehouse+=1
        if not any(x[4]=="assault" and x[3]==n.breach for x in plan):n.breach=-1
        if not any(x[4] in ("prepare","assault","muster","guard") for x in plan):
            n.army=max(.8,n.army-.12);n.fleet=max(.35,n.fleet-.08)
    rng=random.Random(c.seed*100003+r*7919);rng.shuffle(settles)
    for i,j in settles:
        t=w.sites[j]
        if t.owner==-1 and any(w.sites[k].owner==i and active(w.sites[k]) for k in w.adj[j]):
            t.owner=i;t.integration=2;t.will=.8;stats["settled"]+=1
            if detail is not None:detail["settlements"].append({"actor":i,"target":j})
    # Simultaneous plans, randomized tie resolution. Battles compare pre-order
    # readiness and local defenses; losses then reduce subsequent combat power.
    rng.shuffle(attacks);counts=Counter(j for _,j,_ in attacks)
    hit=set()
    for i,j,domain in attacks:
        t=w.sites[j];n=w.nations[i];q=t.owner
        if q in (-1,i) or t.integration or not any(w.sites[k].owner==i and active(w.sites[k]) for k in w.adj[j]) or n.operation!=j:continue
        if q not in range(c.actors):continue
        defender=w.nations[q]
        atk=attack_power(n,e["by"][i],domain)
        de=defense_power(w,t,e,domain,j in guards,counts[j])
        odds=atk/max(.1,atk+de)
        # Guard advantage steepens probability, not absolute immunity.
        prob=clamp(.5+(odds-.5)*1.45,.05,.95)
        win=rng.random()<prob
        stats["battles"]+=1;stats["sea_battles" if domain=="sea" else "land_battles"]+=1
        n.counts["battles"]+=1;defender.counts["defended"]+=1
        if win:stats["success"]+=1;n.counts["success"]+=1
        if j in guards:stats["guarded_battles"]+=1;stats["guarded_success"]+=int(win)
        if domain=="land":
            n.army=max(.5,n.army-(.35 if win else .65));defender.army=max(.5,defender.army-(.55 if win else .2))
        else:
            n.fleet=max(.25,n.fleet-(.3 if win else .55));defender.fleet=max(.25,defender.fleet-(.45 if win else .15))
        # Repeated fighting degrades the useful site even when capture fails.
        damage=.14 if win else .06
        t.damage=min(.85,t.damage+damage);stats["battle_damage"]+=damage
        w.hostile[pair(i,q)]=r;hit.add(j)
        capture=win and n.breach==j and (n.breach_round==r-1 or c.breach_rule=="persistent")
        if detail is not None:detail["battles"].append({"attacker":i,"defender":q,"target":j,"domain":domain,"guard":j in guards,"probability":round(prob,3),"success":win,"capture":capture,"damage":round(t.damage,3)})
        if capture:
            t.owner=i;t.integration=c.integration_rounds;t.will=max(.4,t.will-.25)
            n.operation=-1;n.breach=-1;n.failed=0;n.cooldown=r+3;stats["captures"]+=1;n.counts["captures"]+=1
            stats["capture_value"]+=target_value(w,n,t,e)
        elif win:n.breach=j;n.breach_round=r;n.failed=0
        else:
            if c.breach_rule!="persistent":n.breach=-1
            n.failed+=1
            if c.campaign=="limited" and n.failed>=2:
                n.operation=-1;n.cooldown=r+3;n.failed=0
    for n in w.nations:
        n.last_pressure=.65*n.last_pressure+.35*int(any(s.id in hit for s in owner_sites(w,n.id)))
    return stats

def entropy(xs):
    total=sum(xs)
    if not total:return 0.
    return -sum((x/total)*math.log(x/total) for x in xs if x>0)/math.log(len(xs)) if len(xs)>1 else 0.
def phenotype(w,n,s):
    # Observed investment shares, not preassigned archetypes.
    groups={
      "extractive":n.counts["extract"]+n.counts["settle"],
      "industrial":n.counts["industry"],
      "network":n.counts["link"],
      "resilient":n.counts["warehouse"]+n.counts["fort"]+n.counts["guard"]+n.counts["repair"]+n.counts["stabilize"],
      "military":n.counts["muster"]+n.counts["prepare"]+n.counts["assault"]}
    return max(groups,key=groups.get),entropy(list(groups.values()))

def simulate(c,trace=False):
    w=make_world(c);stats=Counter();series=[];first=0;affected=set();trades=0.;powers=[];food=[];util=[];dep=[];congest=[];pairs=[];waste=[];prev={}
    for r in range(1,c.rounds+1):
        settle_tick(w)
        e=economic(w,r);by=e["by"]
        trades+=e["trade"];powers.append(mean(x["power"] for x in by))
        food.append(mean(x["food"] for x in by));util.append(sum(x["power"] for x in by)/max(.1,sum(x["installed"] for x in by)))
        dep.append(mean(x["dep"] for x in by));congest.append(e["congestion"]);pairs.append(mean(x["partners"] for x in by));waste.append(sum(e["waste"].values()))
        if trace:series.append(dict(round=r,trade=e["trade"],scores=[round(x["score"],2) for x in by],powered=[round(x["power"],2) for x in by],owners=[s.owner for s in w.sites],imports=[x["imports"] for x in by],shortages=[x["short"] for x in by],capacity=[x["capacity"] for x in by],gold=[n.gold for n in w.nations]))
        if r==c.rounds:break
        detail={} if trace else None
        z=apply_orders(w,e,r,detail);stats.update(z)
        if z["battles"] and not first:first=r
        if trace:series[-1]["orders"]=dict(z);series[-1]["detail"]=detail
    by=e["by"];scores=[x["score"] for x in by];win=max(range(c.actors),key=lambda i:scores[i])
    attackers=tuple(n.id for n in w.nations if n.counts["battles"])
    phen=[phenotype(w,n,by[n.id]) for n in w.nations]
    result=dict(arch=c.arch,actors=c.actors,width=c.width,topology=c.topology,frontier=c.frontier,seed=c.seed,rounds=c.rounds,scarcity=c.scarcity,skew=c.skew,trade_policy=c.trade,reserves=c.reserves,reserve_rate=c.reserve_rate,utilization=c.utilization,labor=c.labor,logistics=c.logistics,price=c.price,aggression=c.aggression,guard=c.guard,substitution=c.substitution,priority=c.supply_priority,payoffs=c.payoffs,war_allowed=c.war,concentration=c.concentration,industry_cluster=c.industry_cluster,reserve_policy=c.reserve_policy,reserve_order=c.reserve_order,order_slots=c.order_slots,capacity_scale=c.capacity_scale,upkeep=c.upkeep,food_need=c.food_need,campaign=c.campaign,curve=c.curve,mobilized_only=c.mobilized_only,breach_rule=c.breach_rule,integration_rounds=c.integration_rounds,recipe_mode=c.recipe_mode,
    score=mean(scores),winning_score=max(scores),winner=win,winner_gap=max(scores)-sorted(scores)[-2],score_spread=(max(scores)-min(scores))/max(.1,mean(scores)),
    output=mean(powers),final_output=mean(x["power"] for x in by),util=mean(util),food=mean(food),dependency=mean(dep),congestion=mean(congest),partners=mean(pairs),trade=trades/c.actors/c.rounds,waste=mean(waste)/c.actors,
    first_war=first,war=int(bool(first)),battles=stats["battles"]/c.actors,captures=stats["captures"]/c.actors,sea_battles=stats["sea_battles"]/c.actors,guarded_battles=stats["guarded_battles"],guarded_success=stats["guarded_success"],attack_success=stats["success"],battle_count=stats["battles"],damage=stats["battle_damage"]/c.actors,
    attackers=len(attackers),winner_attacker=int(win in attackers),noncombatants=sum(not n.counts["battles"] and not n.counts["defended"] for n in w.nations),phenotypes=len(set(p[0] for p in phen)),investment_entropy=mean(p[1] for p in phen),winner_type=phen[win][0],
    final_stock=sum(sum(s.stock.values()) for s in w.sites)/c.actors,treasury=mean(n.gold for n in w.nations),
    idle=stats["idle"]/max(1,(c.rounds-1)*c.actors),procure=stats["procure"]/max(1,(c.rounds-1)*c.actors),
    **{f"orders_{k}":stats[k]/max(1,(c.rounds-1)*c.actors) for k in ("extract","industry","link","warehouse","fort","guard","muster","prepare","assault","settle","repair","stabilize")})
    builds={p:sum(n.counts["recipe_"+p] for n in w.nations) for p in ("standard","heavy","motor","agro")}
    if c.recipe_mode=="single":builds["standard"]=stats["industry"]
    total=sum(builds.values())
    for p,count in builds.items():result["recipe_share_"+p]=count/max(1,total)
    result["recipe_diversity"]=entropy(list(builds.values()))
    result["recipe_types"]=sum(x>0 for x in builds.values())
    result["scores"]=scores;result["attacker_ids"]=attackers;result["capturer_ids"]=tuple(n.id for n in w.nations if n.counts["captures"])
    result["neutral_ids"]=tuple(n.id for n in w.nations if not n.counts["battles"] and not n.counts["defended"])
    if trace:result["trace"]=series
    return result

def shock_targets(w,kind):
    own=owner_sites(w,0)
    if kind=="mine":return max(own,key=lambda s:s.geology["oil"]*s.extraction["oil"]).id
    if kind=="factory":return max(own,key=lambda s:s.factories).id
    if kind=="political":return max(own,key=lambda s:s.population).id
    if kind=="port":return max([s for s in own if s.coast],key=lambda s:(any(w.edges[pair(s.id,j)][0]=="sea" for j in w.adj[s.id]),s.link)).id
    if kind in ("link-targeted","port-targeted"):
        previous=w.rules;w.rules=replace(previous,arch="network")
        baseline=economic(w,0,apply=False);w.rules=previous
        traffic={pair(a[1],b[1]):used for (a,b),used in baseline["edge_used"].items()}
        if kind=="link-targeted":
            es=[k for k in w.edges if all(w.sites[i].owner==0 for i in k)]
            return max(es,key=lambda k:traffic.get(k,0.))
        es=[k for k,(domain,base) in w.edges.items() if domain=="sea" and any(w.sites[i].owner==0 for i in k)]
        if not es:return None
        return max(es,key=lambda k:traffic.get(k,0.))
    if kind=="link":
        # select high centrality physical edge by shortest-path traffic over
        # owner 0 territory graph, not by which architecture will be hurt.
        es=[k for k,v in w.edges.items() if all(w.sites[i].owner==0 for i in k)]
        return max(es,key=lambda k:(abs(w.sites[k[0]].x-w.sites[k[1]].x),sum(len(w.adj[i]) for i in k)))
    return None

def shock_run(c,kind="none",severity=.8,duration=3,pre=3,recovery=3,trace=False):
    c=replace(c,frontier=True,war=False)
    w=make_world(c);target=shock_targets(w,kind);records=[]
    # frozen investment, taxes/trade/stocks/will evolve. Exogenous shock removed
    # at end; actual player-led repair not modeled in this controlled experiment.
    for r in range(1,pre+duration+recovery+1):
        on=pre<r<=pre+duration
        if kind=="mine" and on:
            s=w.sites[target];saved=s.extraction["oil"];s.extraction["oil"]*=1-severity
        if kind=="factory":w.factory_factor[target]=1-severity if on else 1.
        if kind=="political":w.sites[target].disruption=severity if on else 0.
        if kind=="port":
            for key,(domain,base) in w.edges.items():
                if target in key and domain=="sea":w.edge_factor[key]=1-severity if on else 1.
        if kind=="port-targeted" and target is not None:w.edge_factor[target]=1-severity if on else 1.
        if kind in ("link","link-targeted"):
            if on:w.cut.add(target)
            else:w.cut.discard(target)
        if kind=="embargo":
            w.embargo={pair(0,j) for j in range(1,c.actors)} if on else set()
        if kind=="combined":
            w.factory_factor[shock_targets(w,"factory")]=1-severity if on else 1.
            w.embargo={pair(0,j) for j in range(1,c.actors)} if on else set()
        e=economic(w,r)
        if kind=="mine" and on:w.sites[target].extraction["oil"]=saved
        by=e["by"]
        records.append(dict(output=by[0]["power"],rivals=mean(x["power"] for x in by[1:]),ready=by[0]["ready"],food=by[0]["food"],score=by[0]["score"],trade=e["trade"],reserves=by[0]["stockdraw"],system_output=mean(x["power"] for x in by),congestion=e["congestion"]))
    return records
