"""Physical output lab. Same existing input economy and simultaneous campaign.
Manufacturing converts paid capacity into tangible stored or delivered work.
No free output, credit above original action cost, or same-phase stock reuse.
"""
from pathlib import Path
import sys,math
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_capabilities'))
from capabilities import *
PRODUCTS=('works','arms','naval')
@dataclass(frozen=True)
class ProductionRules(Rules):
    output:str='stock' # none, flow, stock, split
    trade_stock:bool=False
    priority:float=0. # share deliberately reserved for inventory before orders
    buffer:float=1. # target stock per capacity/warehouse proxy
    hand_fix:str='none' # none / adapt (replace one unusable slot)
    maintenance:bool=True
    procurement_cost:float=1.2
    shipyard:bool=True
    civil:bool=False
    route_projects:bool=False
    foundation:bool=False
    def __post_init__(self):
        super().__post_init__()
        assert self.output in ('none','flow','stock','dual','split') and 0<=self.priority<=.5
        assert self.procurement_cost>=1 and self.buffer>0

def product(a,s):
    if a.kind in ('mobilize','reinforce'):
        return 'naval' if sector(a,s)=='naval' else 'arms'
    if a.kind in BUILD|{'retrofit','shipyard'}:return 'works'
    return None

class ProductionGame(CapabilityGame):
    def __init__(self,c,w,rules):
        super().__init__(c,w,rules)
        self.bins={t.id:Counter() for t in w.sites};self.yards=set()
        self.manufactured=Counter();self.consumed=Counter();self.discarded=Counter();self.traded=Counter()
        self.costs=Counter();self.supply={};self.stocklog=[];self.fallbacklog=[];self.sparelog=[]
        self.production_limit={};self.stockplan={};self.shipyard_done=[];self.civilplan={}
        self.prior_owner={t.id:t.owner for t in w.sites};self.prior_condition={t.id:E.condition(t) for t in w.sites}
        self.rd_trace=[];self.maintenance_rows=[];self.mfg_turn={};self.next_need=defaultdict(Counter)
        self.project_need=defaultdict(Counter)
    def good(self,i,p):return p if self.rule(i).output=='split' or self.rule(i).output=='dual' and p=='naval' else 'works'
    def room(self,t):
        return max(0.,self.rule(t.owner).buffer*(.45*t.factories+.8*t.warehouse+.25*t.link)*E.condition(t)-sum(self.bins[t.id].values())) if t.owner>=0 else 0.
    def tick(self,r):
        super().tick(r)
        for t in self.w.sites:
            # no teleporting inventory; occupation destroys part, remainder is captured.
            old=self.prior_owner[t.id];cond=E.condition(t)
            loss= (0.45 if old!=t.owner else 0.) + .50*max(0.,self.prior_condition[t.id]-cond)
            if t.owner<0:loss=1.
            for p,q in list(self.bins[t.id].items()):
                lost=min(q,q*loss);self.bins[t.id][p]-=lost;self.discarded[p]+=lost
                if old!=t.owner and t.owner>=0:self.traded['captured']+=self.bins[t.id][p]
            if old!=t.owner and t.id in self.yards and t.owner<0:self.yards.remove(t.id)
            self.prior_owner[t.id]=t.owner;self.prior_condition[t.id]=cond
    def raw(self,i,e,r):
        out=super().raw(i,e,r);ru=self.rule(i)
        if ru.output in ('split','dual') and ru.shipyard:
            for t in E.owner_sites(self.w,i):
                if t.coast and t.factories>t.pending and t.link and t.id not in self.yards:
                    use=sum(u.size for u in self.alive(i) if u.domain=='sea')
                    val=2.0+.65*min(2.,use)+.35*(self.c.roles[i]=='commercial')
                    out.append(Action(val,3.6,.9,'shipyard',t.id))
        return out
    def valid(self,i,j,raw,r):
        if j.action.kind=='shipyard':
            t=self.w.sites[j.action.target]
            return t.owner==i and E.active(t) and t.coast and t.factories>t.pending and t.link and t.id not in self.yards and E.condition(t)>.2
        return super().valid(i,j,raw,r)
    def duration(self,a,ru,rd=False,k=-1):
        return 2 if a.kind=='shipyard' and ru.schedule else super().duration(a,ru,rd,k)
    def readiness(self,u,e,r):
        base=super().readiness(u,e,r)
        ru=self.rule(u.owner)
        # A real delivered equipment share matters, alongside inherited fuel/food.
        if ru.output=='none' or not ru.maintenance:return base
        return base*(.55+.45*self.supply.get(u.id,1.))
    def limit_sites(self,i,e):
        # Allocate realized GROUP output to working individual sites once. Native
        # materials have already funded that output. No spending installed idle plants.
        result={}
        for g in e['groups'].values():
            if g.key[0]!=i:continue
            weights={t.id:max(0.,t.factories-t.pending)*E.condition(t) for t in g.sites if t.owner==i and E.active(t) and self.asset_cells.get(t.id,{}).get('industry') not in self.held(t.id)}
            total=sum(weights.values())
            for j,v in weights.items():
                result[j]=1.6*g.power*v/max(EPS,total)
        return result
    def make_cost(self,i,t,p,e):
        ru=self.rule(i);g=e['groups'][e['keys'][t.id]]
        typ=p
        # Existing physical recipes improve corresponding manufactured output,
        # but every kit has real capacity cost >= one credit.
        weights={'works':('heavy','precision','standard'),'arms':('motor','modular','heavy'),'naval':('heavy','precision','motor')}[typ]
        fit=sum(g.recipe_output.get(k,0.) for k in weights)/max(EPS,g.power)
        return max(1.,ru.procurement_cost+.20*(1-fit)+(.25 if p=='naval' and t.id not in self.yards else 0.))
    def manufacturing_sector(self,p):
        return {'works':'heavy','arms':'light','naval':'naval'}[p]
    def site_allowed(self,i,t,p,e):
        if t.owner!=i or t.id not in e['keys'] or not E.active(t) or E.condition(t)<.2:return False
        if p=='naval' and (not t.coast or not t.link):return False
        return self.production_limit.get(t.id,0.)>EPS
    def route(self,e):
        z=E.Routing(self.w,e['groups'],e['keys'])
        z.res={k:max(0.,e['edge_limit'].get(k,0.)-e['edge_used'].get(k,0.)) for k in z.res}
        return z
    def draw_supply(self,i,p,target,need,e,r,foreign=False):
        # Only physically available inventory, route and cash. Existing freight
        # allocated first. No foreign transit when access unavailable.
        route=self.route(e);dst=e['keys'].get(target);got=0.
        if dst is None:return 0.
        srcs=[]
        for t in self.w.sites:
            if t.id not in e['keys'] or t.owner<0 or self.bins[t.id][p]<EPS:continue
            if foreign:
                if t.owner==i or not self.rule(t.owner).trade_stock or self.enemy_trade(i,t.owner,r):continue
                # existing accepted market partner/right, no free embargo bypass.
                if self.market_volume[i,t.owner]+self.market_volume[t.owner,i]<.10:continue
                reserve=.6
            else:
                if t.owner!=i:continue
                reserve=0.
            src=e['keys'][t.id];path=route.path(src,dst,foreign=foreign)
            if path is None:continue
            qty=max(0.,self.bins[t.id][p]-reserve)
            if qty>EPS:srcs.append((len(path),t.id,path,qty))
        for _,j,path,qty in sorted(srcs):
            if got+EPS>=need:break
            t=self.w.sites[j];q=min(need-got,qty)
            if foreign:q=min(q,self.w.nations[i].gold/1.25)
            q=route.move(path,q)
            if q<EPS:continue
            for k in path:e['edge_used'][k]=e['edge_used'].get(k,0.)+q;assert e['edge_used'][k]<=e['edge_limit'][k]+EPS
            self.bins[j][p]-=q;got+=q;self.consumed[p]+=q
            if foreign:
                pay=q*1.25;self.w.nations[i].gold-=pay;self.w.nations[t.owner].gold+=pay;self.traded[p]+=q
            self.costs['routed']+=q*len(path)
        return got
    def logistics_service(self,e,r):
        super().logistics_service(e,r)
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
                need=demand*u.size/total;p=self.good(i,'naval' if u.domain=='sea' else 'arms')
                # same type inventories, then direct manufacture with current
                # reallocated capacity. No output synthesized when industry is idle.
                got=0.
                if ru.output in ('stock','dual','split'):
                    got=self.draw_supply(i,p,u.site,need,e,r)
                    if ru.trade_stock and got+EPS<need:got+=self.draw_supply(i,p,u.site,need-got,e,r,True)
                if got+EPS<need:
                    route=self.route(e);dst=e['keys'].get(u.site)
                    candidates=[]
                    typ=self.good(i,'naval' if u.domain=='sea' else 'arms')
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
                self.supply[u.id]=min(1.,got/max(EPS,need));delivered+=got
            d['capacity']-=spent
            self.maintenance_rows.append((r,i,demand,delivered,rebate,spent))
            self.stats_by[i]['maint_need']+=demand;self.stats_by[i]['maint_delivered']+=delivered
            self.stats_by[i]['maint_rebate']+=rebate;self.stats_by[i]['maint_spent']+=spent
        if any(self.rule(i).route_projects for i in range(self.c.actors)):
            self.route_project_stocks(e,r)
        self.project_need=self.next_need;self.next_need=defaultdict(Counter)
    def route_project_stocks(self,e,r):
        # Previous selected projects expose regional demand without looking
        # into opponents' new plans. Snapshot offers; no same-phase re-export.
        avail={(j,p):q for j,b in self.bins.items() for p,q in b.items()}
        route=self.route(e)
        requests=[]
        for (i,j),needs in self.next_need.items():
            if not self.rule(i).route_projects or j not in e['keys'] or self.w.sites[j].owner!=i:continue
            for p,n in needs.items():
                key=e['keys'][j];local=sum(self.bins[t.id][p] for t in e['groups'][key].sites)
                if n>local+EPS:requests.append((-(n-local),i,j,p,min(.8,n-local)))
        # Deterministic proportional priority by shortage; equal requests rotate
        # seat tie-break by checkpoint. No player gains an extra order.
        requests.sort(key=lambda x:(x[0],(x[1]-r)%self.c.actors,x[2],x[3]))
        for _,i,j,p,need in requests:
            t=self.w.sites[j];dst=e['keys'][j];need=min(need,self.room(t));sources=[]
            if need<=EPS:continue
            for (a,k),q in avail.items():
                if k!=p or q<=EPS or a not in e['keys'] or e['keys'][a]==dst:continue
                src=self.w.sites[a];foreign=src.owner!=i
                if src.owner<0:continue
                if foreign and (not self.rule(i).trade_stock or not self.rule(src.owner).trade_stock or self.enemy_trade(i,src.owner,r) or self.market_volume[i,src.owner]+self.market_volume[src.owner,i]<.1):continue
                path=route.path(e['keys'][a],dst,foreign=foreign)
                if path is not None:sources.append((foreign,len(path),a,path))
            for foreign,_,a,path in sorted(sources):
                if need<=EPS:break
                src=self.w.sites[a];room=self.room(t)
                q=min(need,room,max(0.,avail[a,p]-(.6 if foreign else .25)),self.bins[a][p])
                if foreign:q=min(q,self.w.nations[i].gold/1.25)
                q=route.move(path,q)
                if q<=EPS:continue
                for k in path:e['edge_used'][k]=e['edge_used'].get(k,0.)+q;assert e['edge_used'][k]<=e['edge_limit'][k]+EPS
                avail[a,p]-=q;self.bins[a][p]-=q;self.bins[j][p]+=q;need-=q
                self.costs['project_routed']+=q;self.costs['routed']+=q*len(path)
                if foreign:
                    pay=1.25*q;self.w.nations[i].gold-=pay;self.w.nations[src.owner].gold+=pay;self.traded[p]+=q
        self.ledger()
    def local_credit(self,i,a,e,reserved):
        ru=self.rule(i)
        if ru.output not in ('stock','dual','split') or not product(a,self) or a.target<0:return 0.,[]
        p=self.good(i,product(a,self));key=e['keys'].get(a.target)
        if key is None or key[0]!=i:return 0.,[]
        # Credits from actual local economic group only; no invisible national
        # teleport. Up to 40% of action cost, regardless of buffered stock.
        left=.40*a.cost;used=[]
        for t in sorted(e['groups'][key].sites,key=lambda t:t.id):
            if t.owner!=i or not E.active(t):continue
            q=min(left,max(0.,self.bins[t.id][p]-reserved[t.id,p]))
            if q>EPS:used.append((t.id,p,q));left-=q
        return sum(q for _,_,q in used),used
    def plan_manufacturing(self,i,e,r,wallet,limit,reserved,orders,priority=False):
        ru=self.rule(i)
        if ru.output not in ('stock','dual','split') or limit<EPS:return 0.
        spent=0.;choices=[]
        # Demand-weighted targets; stock is not score, cash, or uncapped sink.
        types=PRODUCTS if ru.output=='split' else ('works','naval') if ru.output=='dual' else ('works',)
        for t in E.owner_sites(self.w,i):
            if t.id not in e['keys']:continue
            for p in types:
                if not self.site_allowed(i,t,p,e):continue
                g=e['groups'][e['keys'][t.id]]
                group_stock=sum(max(0,self.bins[x.id][p]-reserved[x.id,p]) for x in g.sites if x.owner==i)
                need=1.0 if p=='works' else .4+sum(u.size*.12 for u in self.alive(i) if (u.domain=='sea')==(p=='naval'))
                if ru.trade_stock:need+=.3
                score=need-group_stock
                if score>EPS:choices.append((-score,t.id,p,need))
        for _,j,p,need in sorted(choices):
            if spent+EPS>=limit:break
            t=self.w.sites[j];price=self.make_cost(i,t,p,e)
            room=max(0.,self.room(t)-sum(q for sid,_,q,_ in orders if sid==j))
            key=e['keys'][j];g=e['groups'][key]
            target=max(0.,need-sum(max(0,self.bins[x.id][p]-reserved[x.id,p]) for x in g.sites if x.owner==i)-sum(q for sid,typ,q,_ in orders if typ==p and e['keys'][sid]==key))
            qty=min(room,target,self.production_limit[j],(limit-spent)/price,sum(wallet.left.values())/price)
            if qty<EPS:continue
            sec=self.manufacturing_sector(p)
            # Generic output can be manufactured flexibly; split output uses
            # sector-specific capacity with the same elastic conversion rules.
            if ru.output=='stock' or ru.output=='dual' and p=='works':sec='flex'
            for _ in range(10):
                q=wallet.quote(sec,qty*price)
                if q is not None and spent+qty*price+q[2]<=limit+EPS:break
                qty*=.7
            else:continue
            if qty<.02:continue
            wallet.pay(q);cost=qty*price+q[2];self.production_limit[j]-=qty;spent+=cost
            orders.append((j,p,qty,cost));self.costs['conversion']+=q[2]
        return spent
    def ledger(self):
        for p in PRODUCTS:
            assert abs(self.manufactured[p]-self.consumed[p]-self.discarded[p]-sum(b[p] for b in self.bins.values()))<1e-5,(p,self.manufactured,self.consumed,self.discarded)
    def resolve_orders(self,e,r):
        self.stockplan={};self.shipyard_done=[];self.civilplan={}
        super().resolve_orders(e,r)
        for i,(reserved,orders) in self.stockplan.items():
            for (j,p),q in reserved.items():
                assert self.bins[j][p]+EPS>=q;self.bins[j][p]-=q;self.consumed[p]+=q
                self.stats_by[i]['credits']+=q
            for j,p,q,cost in orders:
                self.manufactured[p]+=q;self.costs['stock']+=cost
                if self.w.sites[j].owner!=i or not E.active(self.w.sites[j]):self.discarded[p]+=q
                else:self.bins[j][p]+=q
                self.stats_by[i]['stock_produced']+=q
        for i,j in self.shipyard_done:
            t=self.w.sites[j]
            if t.owner==i and E.active(t):self.yards.add(j);self.stats_by[i]['yards']+=1
        for i,orders in self.civilplan.items():
            for j,q in orders:
                t=self.w.sites[j]
                if t.owner==i and E.active(t):
                    gain=min(1.-t.will,.05*q);t.will+=gain;self.stats_by[i]['civil_delivered']+=q;self.stats_by[i]['civil_will']+=gain
                else:self.stats_by[i]['civil_lost']+=q
        self.ledger()

    def _plan(self,i,e,r,raw):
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
                credit,credits=self.local_credit(i,a,e,reserved) if not rd else (0.,[])
                a=replace(a,cost=a.cost-credit)
                dur=self.duration(a,ru,rd,k)
                if dur>1 and r+dur-1>=self.c.rounds:continue
                first=a.cost/dur;sec='naval' if a.kind=='shipyard' else sector(a,self)
                if sec=='rd' and ru.capacity not in ('science','elastic_science'):sec='flex'
                if rd:sec='rd' if ru.capacity in ('science','elastic_science') else 'flex'
                allowance=1.5-procure if dur==1 and not rd and k<0 and a.kind!='shipyard' else 0.
                q=wallet.quote(sec,first,allowance)
                # Ordinary foundational work is never restricted by the sector
                # label alone: mobilize generic effort, with a bounded penalty.
                # Specialist projects still need suitable capacity.
                if q is None and ru.foundation and k<0 and not rd and (a.kind in BUILD|CLAIMS or a.kind=='mobilize' and a.item in ('line','rifles','balanced','cavalry')):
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
            if k>=0 and not rd:used.add(k)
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
        return chosen,starts,done,paid,pre_cash
