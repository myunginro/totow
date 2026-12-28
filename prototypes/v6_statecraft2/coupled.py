"""Statecraft second pass: economic rights, specific services, goal-based war.
Fictional game systems; no production changes. Reuse the conserved solver."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_statecraft'))
from focused import *
from contextlib import contextmanager

@dataclass(frozen=True)
class CoupledConfig(StateConfig):
    carrier:str='legs' # source (old); legs (physical operator charge); tariff
    foreign:str='offtake' # none / royalty / offtake
    objectives:str='specific' # old / specific
    settlements:str='terms' # old / terms
    assets:str='cells' # old / cells
    target_assets:bool=False
    commitment:str='cooperation' # old / cooperation
    services:str='targeted' # old / targeted
    pressure:float=.5 # maximum additional procurement cash cost
    fee:float=.12
    commercial_rule:str='limit' # limit / friction
    license_length:int=9
    offtake_price:float=.35

@dataclass
class Right:
    investor:int;host:int;site:int;good:str;quantity:float;ready:int;end:int
    kind:str='offtake';delta:float=0.;built:bool=False;delivered:float=0.;royalty:float=0.

@dataclass
class Goal:
    actor:int;opponent:int;site:int;kind:str;start:int;progress:float=0.
    # Access only counts actual delivery; holding a site is not enough if unusable.
    delivered:float=0.;last:float=0.

class Coupled(Statecraft):
    def __init__(self,c,w):
        super().__init__(c,w)
        self.licenses=[];self.goals={};self.goal_delta=[0.]*c.actors
        self.asset_cells={};self.leg_revenue=Counter();self.carrier_by=Counter()
        self.service_use=Counter();self.commercial_history=defaultdict(list)
        self.last_delivery=Counter();self.settlement_round={};self.support=Counter();self.service_history=defaultdict(list)
        self.held_history=Counter()
        if hasattr(w,'territory_cells'):
            for t in w.sites:
                cells=self.cells(t.id);center=min(cells,key=lambda p:(sum(dist(p,x) for x in cells),p))
                rest=sorted(cells-{center})
                # Fixed distinct resource, industrial and transport locations;
                # no extra production. Port uses a boundary cell.
                self.asset_cells[t.id]={'industry':center,'oil':rest[0],'ore':rest[1],'food':rest[2],'link':rest[3],'port':rest[-1]}
    def select_attack_cell(self,i,j,candidates,center,e,r):
        if not self.c.target_assets:return min(candidates,key=lambda p:(dist(p,center),p))
        # Declared resource objective defines the local objective instead of
        # always routing the advance through the industrial center. No free move.
        g=self.goals.get((i,self.w.sites[j].owner))
        loc=self.asset_cells[j]
        desired=loc['oil'] if g and g.site==j and g.kind=='access' and loc['oil'] not in self.held(j) else center
        if desired!=center:self.stats['targeted_advances']+=1
        return min(candidates,key=lambda p:(dist(p,desired),dist(p,center),p))
    def held(self,sid):
        t=self.w.sites[sid]
        return set().union(*(cells for (i,j),cells in self.footholds.items() if j==sid and i!=t.owner))
    @contextmanager
    def economic_access(self,apply=False):
        # Preserve underlying improvements, ownership, stock, damage, etc.
        # Deny use only during economic evaluation of a contested asset.
        if self.c.assets!='cells':
            yield;return
        w=self.w;oldfact=w.factory_factor.copy();oldedge=w.edge_factor.copy();old={}
        try:
            for sid,locations in self.asset_cells.items():
                held=self.held(sid)
                if not held:continue
                t=w.sites[sid];old[sid]=t.extraction.copy()
                for p in GOODS:
                    if locations[p] in held:
                        t.extraction[p]=0.
                        if apply:self.stats['denied_'+p]+=1
                if locations['industry'] in held:
                    w.factory_factor[sid]=0.
                    if apply:self.stats['denied_factory']+=1
                for j in w.adj[sid]:
                    k=E.pair(sid,j);kind=w.edges[k][0]
                    cel=locations['port' if kind=='sea' else 'link']
                    if cel in held:
                        w.edge_factor[k]=w.edge_factor.get(k,1.)*.15
                        if apply:self.stats['denied_port' if kind=='sea' else 'denied_link']+=1
            yield
        finally:
            w.factory_factor=oldfact;w.edge_factor=oldedge
            for sid,ex in old.items():w.sites[sid].extraction=ex
    def tick(self,r):
        super().tick(r)
        for x in self.licenses:
            t=self.w.sites[x.site]
            if not x.built and r>=x.ready and t.owner==x.host and E.active(t):
                if x.delta:
                    x.delta=min(x.delta,1.-t.extraction[x.good])
                    t.extraction[x.good]+=x.delta
                x.built=True;self.stats['foreign_completed']+=int(x.delta>0)
    def route_quotes(self,route,src,dst,r):
        # Exact quoted bill, including per-transit-nation charge only once.
        # Dijkstra state includes visited operators so alternate routes compete
        # on actual delivered cost rather than distance alone.
        a,b=src[0],dst[0]
        if a==b or self.enemy_trade(a,b,r):return None
        if self.c.access=='rights' and E.pair(a,b) not in self.rights:return None
        owners={a,b}|{m for m in range(self.c.actors) if m not in (a,b)
            and self.transit_active(a,m,r) and self.transit_active(b,m,r)
            and not self.enemy_trade(a,m,r) and not self.enemy_trade(b,m,r)}
        pq=[(0.,src,(),())];seen=set()
        while pq:
            cost,x,mids,path=heapq.heappop(pq);state=(x,mids)
            if state in seen:continue
            seen.add(state)
            if x==dst:return list(path),cost,mids
            for y in route.adj[x]:
                k=E.pair(x,y)
                if k in path:continue
                if y[0] not in owners or route.res[k]<=EPS:continue
                if x[0]!=y[0] and self.enemy_trade(x[0],y[0],r):continue
                if (y[0]==a and x[0]!=a) or (x[0]==b and y[0]!=b):continue
                if x[0]!=y[0] and x[0] not in (a,b) and y[0] not in (a,b) and not self.transit_active(x[0],y[0],r):continue
                new=tuple(sorted(set(mids)|({y[0]}-{a,b})))
                if (y,new) in seen:continue
                charge=.14 if self.c.carrier=='tariff' else .10+.20/max(.25,route.original[k])
                if self.c.carrier!='source' and all(z[0]==b for z in k):charge=0.
                heapq.heappush(pq,(cost+charge+self.c.fee*(len(new)-len(mids)),y,new,path+(k,)))
        return None
    def freight(self,route,path,buyer,source,mids):
        # All charge is a transfer; each non-buyer leg endpoint receives
        # share for carrying freight, not seller receiving all transport money.
        bill=Counter()
        if self.c.carrier=='source':
            bill[source]=sum(.10+.20/max(.25,route.original[k]) for k in path)
        else:
            for k in path:
                operators=sorted({a[0] for a in k}-{buyer})
                if not operators:continue
                charge=.14 if self.c.carrier=='tariff' else .10+.20/max(.25,route.original[k])
                for op in operators:bill[op]+=charge/len(operators)
        for mid in mids:bill[mid]+=self.c.fee
        return bill
    def market(self,w,r,gs,route,order,gold,apply):
        if self.c.commerce!='regional':return super().market(w,r,gs,route,order,gold,apply)
        by=Counter();goods=Counter();partners=defaultdict(set);paid=0.
        if self.c.diplomacy=='closed':return by,goods,paid,0.,partners
        before=sum(gold);flow={p:sum(g.supply[p]+g.got[p] for g in gs.values()) for p in GOODS}
        deliveries=Counter();revenues=Counter();services=Counter();service_partners=defaultdict(set)
        # Actual regional surplus after domestic allocation. Offtake rights
        # receive priority on available output, never protected local demand.
        def ship(src,dst,p,q,price,bill,path,license=None):
            nonlocal paid
            seller,buyer=src[0],dst[0];a,b=gs[src],gs[dst]
            total=price+sum(bill.values());q=route.move(path,min(q,a.supply[p],max(0,b.demand[p]-b.got[p]),gold[buyer]/max(EPS,total)))
            if q<=EPS:return 0.
            a.supply[p]-=q;a.exported[p]+=q;b.got[p]+=q;b.imported[p]+=q
            gold[buyer]-=q*total;gold[seller]+=q*price
            for op,fee in bill.items():
                gold[op]+=q*fee
                if op not in (seller,buyer):revenues[op]+=q*fee
            by[seller]+=q;by[buyer]+=q;goods[p]+=q;paid+=q*total
            partners[seller].add(buyer);partners[buyer].add(seller)
            deliveries[seller,buyer,p]+=q
            if apply:
                self.stats['spot_volume']+=q;self.stats['regional_shipments']+=1
                self.market_volume[seller,buyer]+=q
                for op,fee in bill.items():
                    self.leg_revenue[op]+=q*fee
                    if op not in (seller,buyer):
                        self.carrier_by[op]+=q;self.stats['broker_fees']+=q*fee
                        services[op]+=q/max(1,sum(o not in (seller,buyer) for o in bill))
                        service_partners[op].update((seller,buyer))
                if any(op not in (seller,buyer) for op in bill):self.stats['spot_transit']+=q
                if license is not None:
                    license.delivered+=q;self.stats['right_delivered']+=q
            return q
        for x in sorted(self.licenses,key=lambda x:(x.ready,x.investor,x.site)):
            t=w.sites[x.site]
            if not x.ready<=r<=x.end or x.kind=='royalty':continue
            if apply:self.stats['right_entitled']+=x.quantity
            if not x.built or t.owner!=x.host or not E.active(t):continue
            if self.enemy_trade(x.investor,x.host,r):continue
            # Source is exact group containing the financed site; no title to
            # output belonging to unrelated regions.
            src=next((k for k,g in gs.items() if k[0]==x.host and any(s.id==x.site for s in g.sites)),None)
            if src is None:continue
            actual=t.geology[x.good]*t.extraction[x.good]*E.condition(t)*t.will
            cap=min(x.quantity,actual,gs[src].supply[x.good])
            for dst in [k for k in order if k[0]==x.investor]:
                if cap<=EPS:break
                routeq=self.route_quotes(route,src,dst,r)
                if not routeq:continue
                path,_,mids=routeq;bill=self.freight(route,path,dst[0],src[0],mids)
                cap-=ship(src,dst,x.good,cap,self.c.offtake_price,bill,path,x)
        for p in GOODS:
            while True:
                choices=[]
                for dst in order:
                    buyer=dst[0];need=max(0.,gs[dst].demand[p]-gs[dst].got[p])
                    if need<EPS or gold[buyer]<EPS:continue
                    for src in order:
                        seller=src[0];a=gs[src]
                        if seller==buyer or a.supply[p]<=EPS:continue
                        routeq=self.route_quotes(route,src,dst,r)
                        if not routeq:continue
                        path,_,mids=routeq;bill=self.freight(route,path,buyer,seller,mids)
                        ask=.85+.20/(.5+a.supply[p]);total=ask+sum(bill.values())
                        if total>(1.85 if p=='food' else 1.65):continue
                        q=min(need,a.supply[p],gold[buyer]/total,*(route.res[k] for k in path))
                        if q>EPS:choices.append((total,(buyer-r)%self.c.actors,src,dst,q,ask,path,bill))
                if not choices:break
                _,_,src,dst,q,ask,path,bill=min(choices,key=lambda x:x[:6])
                assert ship(src,dst,p,q,ask,bill,path)>EPS
        # Royalties transfer only on realized oil sold from the specific
        # concession's group, bounded by output and treasury; not new revenue.
        for x in self.licenses:
            t=w.sites[x.site]
            if x.kind!='royalty' or not x.built or not x.ready<=r<=x.end or t.owner!=x.host or not E.active(t) or self.enemy_trade(x.investor,x.host,r):continue
            g=next((g for k,g in gs.items() if k[0]==x.host and any(s.id==x.site for s in g.sites)),None)
            if g is None:continue
            actual=t.geology[x.good]*t.extraction[x.good]*E.condition(t)*t.will
            fraction=min(1.,actual/max(EPS,g.production[x.good]))
            amount=min(gold[x.host],.25*g.exported[x.good]*fraction)
            gold[x.host]-=amount;gold[x.investor]+=amount
            if apply:x.royalty+=amount;self.stats['royalty_paid']+=amount
        if apply:
            self.last_delivery=deliveries
            for i in range(self.c.actors):
                self.commercial_history[i].append(revenues[i]);self.service_history[i].append((services[i],len(service_partners[i])))
        assert abs(sum(gold)-before)<1e-6
        for p in GOODS:assert abs(sum(g.supply[p]+g.got[p] for g in gs.values())-flow[p])<1e-6
        return by,goods,paid,0.,partners
    def eligible_right(self,i,t,e,r):
        if not E.active(t) or t.owner in (-1,i) or t.extraction['oil']>.78 or t.geology['oil']<1.5:return False
        if self.enemy_trade(i,t.owner,r) or any(x.site==t.id and x.end>=r for x in self.licenses):return False
        # A host may retain all domestic needs and keeps permanent extraction
        # after the concession ends. Expected useful foreign investment.
        extra=t.geology['oil']*min(.30,1-t.extraction['oil'])*E.condition(t)*t.will
        return extra>.25 and e['by'][i]['short']['oil']>.25 and e['by'][t.owner]['food']>.65
    def institution_ready(self,i,domain,r):
        inst=self.institutions.get((i,domain))
        return bool(inst and inst[1]<=r and self.w.sites[inst[0]].owner==i and E.active(self.w.sites[inst[0]]))
    def options(self,i,e,r):
        out=super().options(i,e,r)
        inst=self.institutions.get((i,'commercial'))
        commercial_ready=bool(self.c.services=='targeted' and self.institution_ready(i,'commercial',r))
        live=sum(x.investor==i and x.end>=r for x in self.licenses)
        if self.c.foreign!='none' and r<=self.c.rounds-6 and (self.c.commercial_rule=='friction' or live<(2 if commercial_ready else 1)):
            route=E.Routing(self.w,e['groups'],e['keys'])
            for t in self.w.sites:
                if self.eligible_right(i,t,e,r) and t.id in e['keys'] and any(self.route_quotes(route,e['keys'][t.id],dst,r) for dst in e['groups'] if dst[0]==i):
                    v=2.2+1.1*min(2,e['by'][i]['short']['oil'])+.4*t.geology['oil']
                    out.append(Action(v,2.6,.9,'foreign-right',t.id,self.c.foreign))
        if self.c.services=='targeted':
            # Highly specific institutional service offerings; each project
            # competes with development. Never hard-block routine orders.
            for d in ('commercial','logistics'):
                if (i,d) not in self.institutions and self.c.investment!='none':
                    need=(sum(e['by'][i]['short'].values()) if d=='commercial' else sum(p.actor==i for p in self.deliveries))
                    out.append(Action(1.2+min(3.,need),2.6,.9,'academy',self.w.nations[i].capital,d))
        changed=[]
        for a in out:
            if self.c.commitment=='cooperation' and a.kind in ('mobilize','reinforce'):
                # Cost of new extraordinary commitment; existing resources,
                # units, factory operation and ordinary commands untouched.
                loss=clip((.70-self.will[i])/.5)
                land,industrial=self.alignment(i,e)
                extra=self.c.pressure*loss*(1-.45*land)
                a=replace(a,cash=a.cash+extra)
            changed.append(a)
        return changed
    def resolve_orders(self,e,r):
        plans=[self.choose(i,e,r) for i in range(self.c.actors)]
        clean=[];new=[];reserved=set();before={id(p) for p in self.deliveries}
        for i,(acts,idle,cash,procure) in enumerate(plans):
            kept=[]
            for a in acts:
                if a.kind=='foreign-right':
                    t=self.w.sites[a.target]
                    inst=self.institutions.get((i,'commercial'))
                    commercial_ready=bool(self.c.services=='targeted' and self.institution_ready(i,'commercial',r))
                    live=sum(x.investor==i and x.end>=r for x in self.licenses+new)
                    if a.target in reserved or (self.c.commercial_rule=='limit' and live>=(2 if commercial_ready else 1)) or not self.eligible_right(i,t,e,r):
                        # Refund refused project, including any marginal
                        # procurement reserved to fund this order.
                        # Conservative: full plan recomputation below.
                        self.stats['foreign_refused']+=1;continue
                    reserved.add(a.target)
                    inst=self.institutions.get((i,'commercial'))
                    accelerated=bool(self.c.services=='targeted' and self.institution_ready(i,'commercial',r))
                    delay=2-int(accelerated)
                    if self.c.commercial_rule=='friction':delay+=max(0,live-int(accelerated))
                    new.append(Right(i,t.owner,t.id,'oil',.65,r+delay,r+1+self.c.license_length,a.item,.30))
                    self.stats['commercial_saved']+=int(accelerated)
                    kept.append(a)
                else:kept.append(a)
            # Recompute budgets for rejected offers only, keeping actual paid
            # foreign projects in the budget (but not in base resolver).
            if len(kept)!=len(acts):
                idle=e['by'][i]['capacity'];cash=self.w.nations[i].gold;procure=0.
                for a in kept:
                    extra=max(0,a.cost-idle);idle=max(0,idle-a.cost);procure+=extra;cash-=a.cash+a.bid+2*extra
            clean.append(([a for a in kept if a.kind!='foreign-right'],idle,cash,procure))
        # Record explicit initial target, not invisible opponent state.
        if self.c.objectives=='specific':
            for i,(acts,*_) in enumerate(clean):
                for a in acts:
                    if a.kind not in ('prepare','attack','raid','blockade') or a.target<0:continue
                    t=self.w.sites[a.target];j=t.owner
                    if j in (-1,i) or (i,j) in self.goals:continue
                    kind='access' if e['by'][i]['short']['oil']>.35 and t.geology['oil']>1.5 else 'territory'
                    self.goals[i,j]=Goal(i,j,t.id,kind,r)
                    if (j,i) not in self.goals:self.goals[j,i]=Goal(j,i,t.id,'defense',r,1.,0.,1.)
        self.licenses.extend(new);self.stats['foreign_started']+=len(new)
        orig=self.choose;self.choose=lambda i,e,r:clean[i]
        try:ret=super().resolve_orders(e,r)
        finally:self.choose=orig
        # Costs of mobilization are real payments even if will is low.
        for i,(acts,*_) in enumerate(clean):
            if self.c.commitment=='cooperation':
                self.stats['cooperation_orders']+=sum(a.kind in ('mobilize','reinforce') and self.will[i]<.70 for a in acts)
        return ret
    def logistics_service(self,e,r):
        if self.c.services!='targeted':return
        # After civilian/market delivery use residual group-edge freight for
        # one extra physical step of prepared reinforcement. Original muster
        # still advances on its normal schedule; this extra step is accounted.
        for p in self.deliveries:
            if p.remaining>0:continue
            inst=self.institutions.get((p.actor,'logistics'))
            if not self.institution_ready(p.actor,'logistics',r):continue
            if not owned_path(self.w,p.actor,inst[0],p.site):continue
            path=owned_path(self.w,p.actor,p.site,p.target)
            if len(path)<2 or any(j not in e['keys'] for j in path[:2]):continue
            a,b=(e['keys'][j] for j in path[:2])
            if a==b:continue
            k=E.pair(a,b)
            if e['edge_limit'].get(k,0.)-e['edge_used'].get(k,0.)<.5:continue
            e['edge_used'][k]=e['edge_used'].get(k,0.)+.5
            p.site=path[1];self.stats['logistics_saved']+=1
    def goal_progress(self,g):
        t=self.w.sites[g.site]
        if g.kind=='access':
            # Only actual received oil under a concluded agreement counts,
            # or active physical access to the originally selected resource.
            physical=t.owner==g.actor and E.active(t) and self.asset_cells.get(t.id,{}).get('oil') not in self.held(t.id)
            return max(float(physical),clip(g.delivered/2.))
        if g.kind=='territory':
            return float(t.owner==g.actor) if t.owner==g.actor else .5*len(self.footholds.get((g.actor,g.site),()))/max(1,len(self.cells(g.site)))
        # Defenders can achieve a defensive aim without taking foreign land.
        return clip(1-len(self.held(t.id))/max(1,len(self.cells(g.site)))) if t.owner==g.actor else 0.
    def apply_politics(self,e,r):
        if self.c.objectives=='specific':
            self.goal_delta=[0.]*self.c.actors
            for g in self.goals.values():
                if g.kind=='access':
                    g.delivered=sum(x.delivered for x in self.licenses if x.investor==g.actor and x.host==g.opponent and x.site==g.site and x.ready<=r<=x.end and self.w.sites[x.site].owner==x.host)
                now=self.goal_progress(g)
                self.goal_delta[g.actor]+=now-g.last;g.last=now;g.progress=now
            # Preserve identical strain recurrence but feed actual goal
            # progress, not generic national territorial gains.
            gain=self.last_gain
            self.last_gain=[clip(x) if x>=0 else -clip(-x) for x in self.goal_delta]
            try:super().apply_politics(e,r)
            finally:self.last_gain=gain
        else:super().apply_politics(e,r)
    def negotiate(self,r,preview):
        if self.c.settlements!='terms':return super().negotiate(r,preview)
        # Retain regional access logic; suppress the two legacy automatic
        # peace paths in this variant, then evaluate explicit bilateral terms.
        original=self.c;self.c=replace(self.c,pact=False)
        try:super().negotiate(r,preview)
        finally:self.c=original
        if not self.c.pact:return
        for (a,b),last in sorted(self.w.hostile.items()):
            if self.pact_active(a,b,r) or r-last>3:continue
            if r-self.settlement_round.get((a,b),-99)<2:continue
            gs=[self.goals.get((a,b)),self.goals.get((b,a))]
            ps=[self.goal_progress(g) if g else 0. for g in gs]
            exhausted=[self.will[x]<.52 or preview['by'][x]['ready']<.6 for x in (a,b)]
            if not any(exhausted) and not any(p>=.95 and g and g.kind!='defense' for g,p in zip(gs,ps)):continue
            self.settlement_round[a,b]=r
            self.stats['term_offers']+=1
            # Defensive success alone does not make aggressor consent.
            costs=[(1-self.will[x])+.35*(1-preview['by'][x]['ready']) for x in (a,b)]
            continuation=[(1-p)*(.85 if g and g.kind!='defense' else .65)*preview['by'][x]['ready']*(.65+.35*self.will[x]) for x,g,p in zip((a,b),gs,ps)]
            # Option: retain current control and cease hostilities. Additional
            # alternative: conditional oil access at protected host surplus.
            choices=[]
            base=[costs[i]-continuation[i] for i in range(2)]
            if min(base)>=.05:choices.append((min(base),'status',None))
            for idx,g in enumerate(gs):
                if not g or g.kind!='access' or g.progress>=.95:continue
                t=self.w.sites[g.site];buyer=g.actor;host=g.opponent
                if t.owner!=host or not E.active(t) or self.w.nations[buyer].gold<.75:continue
                # Current surplus is protected, delivery still needs a real
                # route after the pact. Refusal if host cannot promise output.
                surplus=preview['by'][host]['surplus']['oil']
                if surplus<.45 or any(x.site==t.id and x.end>=r for x in self.licenses):continue
                src=preview['keys'].get(t.id)
                rt=E.Routing(self.w,preview['groups'],preview['keys'])
                # Temporarily evaluate peace's physical access, not a fictitious shipment.
                oldp=self.pacts.get((a,b));self.pacts[a,b]=r
                try:
                    possible=src is not None and any(self.route_quotes(rt,src,dst,r) for dst in preview['groups'] if dst[0]==buyer)
                finally:
                    if oldp is None:self.pacts.pop((a,b),None)
                    else:self.pacts[a,b]=oldp
                if not possible:continue
                values=base.copy();values[idx]+=.55;values[1-idx]+=.20-.12*min(1,surplus)
                if min(values)>=.05:choices.append((min(values),'access',(buyer,host,t.id)))
            for idx,g in enumerate(gs):
                if not g or g.kind!='defense':continue
                t=self.w.sites[g.site];receiver=g.actor;holder=g.opponent
                if t.owner!=holder:continue
                fallbacks=[j for j in self.w.adj[t.id] if self.w.sites[j].owner==holder and E.active(self.w.sites[j]) and self.w.edges[E.pair(t.id,j)][0]=='land']
                if any(u.site==t.id for u in self.alive(holder)) and not fallbacks:continue
                values=base.copy()
                values[idx]+=.55;values[1-idx]-=.20+.04*min(5.,self.public_value(holder,t,preview,r))
                if min(values)>=.05:choices.append((min(values),'return',(holder,receiver,t.id,tuple(fallbacks))))
            if not choices:self.stats['term_refused']+=1;continue
            _,term,arg=max(choices,key=lambda x:x[0])
            party=(a,b)
            if term=='access':
                buyer,host,sid=arg;self.w.nations[buyer].gold-=.75;self.w.nations[host].gold+=.75
                self.licenses.append(Right(buyer,host,sid,'oil',.65,r,r+5,'offtake',0.,True))
                self.stats['access_terms']+=1
            elif term=='return':
                holder,receiver,sid,fallbacks=arg;t=self.w.sites[sid]
                for u in self.alive(holder):
                    if u.site==sid:
                        u.site=fallbacks[0];u.ready_at=max(u.ready_at,r+1);u.objective=-1;u.task=''
                    if u.moving_to==sid:u.moving_to=-1
                t.owner=receiver;t.integration=1
                for k in list(self.footholds):
                    if k[1]==sid:self.footholds.pop(k)
                self.stats['return_terms']+=1;self.sync_forces()
            # Explicit mutual truce, longer than old cooldown; does not
            # create a settlement if opponent's continuation value is higher.
            self.pacts[party]=r+5;self.clear_pressure(a,b);self.clear_pressure(b,a)
            self.settlement_round[party]=r;self.stats['term_peaces']+=1
            self.event(r,'terms',a=a,b=b,term=term)

def run_coupled(c,w=None,s=None):
    w=w or make_hex_world(c);s=s or Coupled(c,w);history=[]
    for r in range(1,c.rounds+1):
        s.turn_events=[];s.tick(r)
        with s.economic_access():preview=E.economic(w,r,False,s)
        s.negotiate(r,preview)
        with s.economic_access(True):e=E.economic(w,r,True,s)
        s.logistics_service(e,r);s.apply_politics(e,r);s.last=e;d=e['by']
        history.append(dict(score=mean(x['score'] for x in d),trade=e['trade']/c.actors,food=mean(x['food'] for x in d),output=mean(x['power'] for x in d),scores=[x['score'] for x in d],powers=[x['power'] for x in d],gold=[n.gold for n in w.nations]))
        if r<c.rounds:s.resolve_orders(e,r)
    return history,s

def job_run(job):
    variant,actors,width,front,topology,seed=job
    mods=VARIANTS[variant]
    posture=tuple(('aggressive','defender','greed','mixed','aggressive','defender')[:actors])
    c=CoupledConfig(actors=actors,width=width,rounds=24,seed=seed,geography='hex',frontier=front,topology=topology,
        posture=posture,operations='reserve',reserve_selective=True,reserve_duration=99,reserve_lock=True,
        market_model='hybrid',firm_fraction=.35,claim_mode='conditional',expansion_slots=2,
        combat='footprint',activation='each',formation_posture='line',capture_fraction=.28,routine_discount=.5,
        screen=True,reclaim=True,asset_guard=True,retreat=True,recruiting='regional',commerce='regional',
        expertise='specialized',will_model='contextual',**mods)
    h,s=run_coupled(c);x=s.stats
    return dict(variant=variant,actors=actors,width=width,frontier=front,topology=topology,seed=seed,
         score=h[-1]['score'],trade=mean(z['trade'] for z in h),food=mean(z['food'] for z in h),output=mean(z['output'] for z in h),
         battles=x['battles'],captures=x['captures'],peaces=x['term_peaces']+x['will_peaces']+x['ceasefires'],terms=x['term_peaces'],refused=x['term_refused'],access_terms=x['access_terms'],return_terms=x['return_terms'],
         objectives=len(s.goals),goal_success=sum(g.progress>=.95 for g in s.goals.values() if g.kind!='defense'),low_will=mean(t[0]<.48 for hist in s.history.values() for t in hist),
         strain=mean(s.strain),projects=x['academy_projects'],arrivals=x['queue_arrived'],logistics_saved=x['logistics_saved'],commercial_saved=x['commercial_saved'],training_saved=x['training_days_saved'],cooperation_orders=x['cooperation_orders'],
         foreign_started=x['foreign_started'],foreign_completed=x['foreign_completed'],rights_delivery=x['right_delivered'],rights_promised=x['right_entitled'],royalties=x['royalty_paid'],
         carrier_fees=x['broker_fees'],carrier_volume=sum(s.carrier_by.values()),mature_service=sum(len(h)>=3 and all(v>=.5 and p>=2 for v,p in h[-3:]) for h in s.service_history.values()),denied_oil=x['denied_oil'],denied_food=x['denied_food'],denied_factory=x['denied_factory'],denied_link=x['denied_link'],denied_port=x['denied_port'],targeted_advances=x['targeted_advances'],blockade=x['blockade_turns'],gold=mean(h[-1]['gold']))
VARIANTS={
 'control':dict(carrier='source',foreign='none',objectives='old',settlements='old',assets='old',commitment='old',services='old'),
 'carrier':dict(foreign='none',objectives='old',settlements='old',assets='old',commitment='old',services='old'),
 'rights':dict(objectives='old',settlements='old',assets='old',commitment='old',services='old'),
 'royalty':dict(foreign='royalty',objectives='old',settlements='old',assets='old',commitment='old',services='old'),
 'goal':dict(carrier='source',foreign='none',settlements='old',assets='old',commitment='old',services='old'),
 'terms':dict(carrier='source',foreign='none',assets='old',commitment='old',services='old'),
 'assets':dict(carrier='source',foreign='none',objectives='old',settlements='old',commitment='old',services='old'),
 'cooperation':dict(carrier='source',foreign='none',objectives='old',settlements='old',assets='old',services='old'),
 'services':dict(carrier='source',foreign='none',objectives='old',settlements='old',assets='old',commitment='old'),
 'coupled':{},
 'targeted':{'target_assets':True},
}
def write(name,rows):
    with open(Path(__file__).parent/name,'w',newline='') as f:
        writer=csv.DictWriter(f,fieldnames=list(rows[0]));writer.writeheader();writer.writerows(rows)
def summarize(rows,keys,name):
    buckets=defaultdict(list)
    for x in rows:buckets[tuple(x[k] for k in keys)].append(x)
    write(name,[dict(zip(keys,k))|{'runs':len(v)}|{q:round(mean(x[q] for x in v),4) for q in v[0] if q not in keys and q!='seed' and isinstance(v[0][q],(float,int))} for k,v in sorted(buckets.items())])
def main():
    worlds=((2,3,True,'continental'),(4,3,False,'continental'),(4,3,True,'island'),(6,2,False,'island'))
    jobs=[(v,*w,seed) for v,w,seed in product(VARIANTS,worlds,range(9100,9106))]
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(job_run,jobs,chunksize=2))
    write('campaign_raw.csv',rows);summarize(rows,['variant','actors','width','frontier','topology'],'campaign_summary.csv');summarize(rows,['variant'],'campaign_overall.csv')
    print(len(rows),'campaigns')
if __name__=='__main__':main()
