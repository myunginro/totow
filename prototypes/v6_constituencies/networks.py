"""V6 constituencies: functional, local organizational networks, not VP or
loyalty resources. Inherited economic and command resolution stays intact."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_agendas'))
from agendas import *

# Different physical units, diagnostic conversion constants, not population
# shares. The same population can participate in several networks.
SCALE={'industrial':2.,'land':4.,'commercial':2.,'civic':5.}
DOMAINS={'industry':('industrial',),'extract':('industrial','land'),
    'repair':('industrial','civic'),'mobilize':('land',),'reinforce':('land',),
    'fort':('land',),'foreign-right':('commercial',),'license-tech':('commercial',),
    'link':('commercial',),'office':('commercial',),'administer':('civic',),
    'stabilize':('civic',)}
PUBLIC={'industrial':'civil','land':'military','commercial':'commercial','civic':'civil'}

@dataclass(frozen=True)
class NetworkConfig(AgendaConfig):
    politics_model:str='none' # no rotating agendas in this prototype
    basis:str='hybrid' # fixed, stock, flow, hybrid
    support_mode:str='automatic' # none, automatic, compact
    locality:bool=True
    public_bridge:bool=False
    interest:bool=True
    cooperation:str='activity' # activity, relationship
    retain:float=.35 # useful organizational experience retained while idle
    smoothing:float=.5 # applied checkpoints only
    max_saving:float=.45
    land_basis:str='home' # home or incorporated
    effect:str='coordination' # coordination or time
    service_curve:str='cap' # cap or diminishing
    bottleneck:bool=False

class Networks(Agendas):
    def __init__(self,c,w):
        super().__init__(c,w)
        self.stock={};self.flow={};self.memory={};self.potential={}
        self.strengths={};self.components={};self.net_history=[];self.net_stats=Counter()
        self.service_offer={};self.interests={};self.trade_memory=Counter()
        self.partner={};self.withdrawn={};self.recovery=Counter()
        self.compact={};self.compact_absent=Counter();self.switch_at={}
    def usable(self,t,asset=None):
        if not E.active(t) or E.condition(t)<=.15:return 0.
        if asset and self.c.assets=='cells' and self.asset_cells.get(t.id,{}).get(asset) in self.held(t.id):return 0.
        return E.condition(t)
    def derive(self,e,r):
        stocks={};flows={}
        for g in e['groups'].values():
            # Actual economic group accounting; proportional attribution of
            # group output to active factory contributions, not exact provenance.
            i=g.key[0]
            fac={t.id:max(0,t.factories-t.pending)*self.usable(t,'industry') for t in g.sites}
            agr={t.id:t.population*.45*self.usable(t,'food')+t.geology['food']*t.extraction['food']*self.usable(t,'food') for t in g.sites if t.home==i or self.c.land_basis=='incorporated'}
            port={t.id:(t.link+.35*int(t.coast))*self.usable(t,'link' if not t.coast else 'port') for t in g.sites}
            sf=sum(fac.values());sa=sum(agr.values());sp=sum(port.values())
            # Food output useful locally or exported, not all nominal fields.
            food=min(g.production['food'],g.use['food']+g.exported['food'])
            trade=sum(g.imported.values())+sum(g.exported.values())
            # Actual paid intermediary service can also sustain a shipping
            # constituency, allocated across active groups by link base.
            transit=self.service_history[i][-1][0] if self.service_history[i] else 0.
            allport=sum((t.link+.35*int(t.coast))*self.usable(t,'link' if not t.coast else 'port') for t in E.owner_sites(self.w,i))
            trade+=transit*sp/max(EPS,allport)
            for t in g.sites:
                v={'industrial':fac[t.id],
                   'land':agr.get(t.id,0.),
                   'commercial':port[t.id],
                   'civic':t.population*self.usable(t)*t.will}
                f={'industrial':min(v['industrial'],g.power*fac[t.id]/max(EPS,sf)),
                   'land':min(v['land'],food*agr.get(t.id,0.)/max(EPS,sa)),
                   'commercial':min(v['commercial'],trade*port[t.id]/max(EPS,sp)),
                   'civic':v['civic']*g.food}
                for k in ESTATES:
                    key=(i,t.id,k);stocks[key]=v[k];flows[key]=f[k]
        self.stock=stocks;self.flow=flows
        # No stale know-how from a lost/captured/unintegrated asset. Ownership
        # changing restarts the local experience proxy; no transfer of loyalty.
        self.memory={key: self.memory.get(key,flows[key])*self.c.smoothing+flows[key]*(1-self.c.smoothing)
                    for key in stocks if stocks[key]>EPS}
        self.potential={}
        for key,stock in stocks.items():
            flow=flows[key]
            if self.c.basis=='fixed':
                # Equal abstract interests; use any functioning capital
                # as baseline for the service comparison.
                val=1. if key[1]==self.w.nations[key[0]].capital and self.usable(self.w.sites[key[1]]) else 0.
            elif self.c.basis=='stock':val=stock
            elif self.c.basis=='flow':val=flow
            else:val=self.c.retain*stock+(1-self.c.retain)*min(stock,self.memory.get(key,0.))
            self.potential[key]=val
        # Not shares of a fixed pie: a new factory does not take resources or
        # political ability away from a farm. Relative political salience can
        # change naturally as capabilities grow.
        for i in range(self.c.actors):
            self.strengths[i]={k:(1. if self.c.basis=='fixed' else
                2*sum(v for (j,_,a),v in self.potential.items() if i==j and a==k)/
                (SCALE[k]+sum(v for (j,_,a),v in self.potential.items() if i==j and a==k))) for k in ESTATES}
        self.components={}
        for i in range(self.c.actors):
            unseen={t.id for t in E.owner_sites(self.w,i)}
            while unseen:
                start=min(unseen);unseen.remove(start);q=[start];members=[start]
                while q:
                    a=q.pop()
                    for b in self.w.adj[a]:
                        if b not in unseen:continue
                        edge=E.pair(a,b);kind,base=self.w.edges[edge];asset='port' if kind=='sea' else 'link'
                        cap=E.edge_cap(self.w,*edge,kind,base)
                        if not self.usable(self.w.sites[a],asset) or not self.usable(self.w.sites[b],asset):cap*=.15
                        if cap<.25:continue
                        unseen.remove(b);members.append(b);q.append(b)
                for sid in members:self.components[i,sid]=start
    def observe(self,e,r):
        super().observe(e,r) # politics_model none: no agendas/tokens/reviews
        self.derive(e,r)
        for i in range(self.c.actors):
            for j in range(self.c.actors):
                if i==j:continue
                flow=self.trade_with(i,j)
                self.trade_memory[i,j]=.65*self.trade_memory[i,j]+.35*flow
            best=max((j for j in range(self.c.actors) if j!=i),key=lambda j:self.trade_memory[i,j],default=None)
            if best is not None and self.trade_memory[i,best]>=.15:
                if i not in self.partner or (self.trade_memory[i,best]>1.5*self.trade_memory[i,self.partner[i]] and not self.enemy_trade(i,best,r)):
                    if i in self.partner and self.partner[i]!=best:self.net_stats['partner_switch']+=1
                    self.partner[i]=best
            if i in self.withdrawn:
                # Real alternative/resumed commercial activity, not a timer
                # or spending loyalty points, restores cooperation.
                viable=any(self.trade_with(i,j)>=.25 and not self.enemy_trade(i,j,r) for j in range(self.c.actors) if j!=i)
                self.recovery[i]=self.recovery[i]+1 if viable else 0
                if self.recovery[i]>=2:
                    self.withdrawn.pop(i);self.recovery[i]=0;self.net_stats['restored']+=1
            ideas={a.estate:a for a in self.propose(i,e,r)}
            # Preserve prior partner interest through an outage. No new
            # 'complete trade' objective or repeated offer. 
            if i in self.partner:
                j=self.partner[i]
                ideas['commercial']=Agenda(i,'commercial','trade',j,0,r,r)
            self.interests[i]=ideas
            s=self.strengths[i]
            self.net_history.append(dict(round=r,actor=i,**s,dominant=max(ESTATES,key=lambda k:(s[k],k)),withdrawn=int(i in self.withdrawn),
                  **{k+'_base':sum(v for (j,_,a),v in self.potential.items() if i==j and a==k) for k in ESTATES}))
    def reach(self,i,hub,target,x):
        if not self.c.locality:return True
        if x.kind in ('foreign-right','license-tech'):target=self.w.nations[i].capital
        if target==hub:return True
        h=self.components.get((i,hub));t=self.components.get((i,target))
        if h is not None and h==t:return True
        if x.kind=='administer' and target>=0 and self.w.sites[target].owner==i and h is not None:
            return any(self.components.get((i,j))==h and E.edge_cap(self.w,*E.pair(j,target),*self.w.edges[E.pair(j,target)])>=.25 for j in self.w.adj[target])
        return False
    def domains(self,x):
        if x.kind=='extract' and x.item=='food':return ('land',)
        if x.kind=='extract':return ('industrial',)
        return DOMAINS.get(x.kind,())
    def candidates(self,i,x,r):
        if x.cost<1:return []
        if self.c.effect=='time':
            if x.kind not in ('industry','mobilize','foreign-right','license-tech','administer','repair'):return []
            t=self.w.sites[x.target]
            if x.kind=='repair' and t.damage<=.45:return []
            if x.kind=='administer' and t.integration<=2:return []
            if x.kind=='mobilize' and self.c.recruiting!='regional':return []
        opts=[]
        for k in self.domains(x):
            if not (k=='commercial' and i in self.withdrawn and self.c.cooperation=='relationship'):
                # A local network must physically reach the work. National
                # value may reflect more constituencies, but no remote benefit.
                hubs=[(v,sid) for (j,sid,a),v in self.potential.items()
                    if j==i and a==k and v>EPS and self.reach(i,sid,x.target,x)]
                if hubs:
                    v,sid=max(hubs);factor=(v/(v+.55*SCALE[k]) if self.c.service_curve=='diminishing' else min(1.,v/(.55*SCALE[k])))
                    saving=min(self.c.max_saving,.18*x.cost)*factor
                    if saving>=.06 and (self.c.effect!='time' or factor>=.45):opts.append((saving,k,sid,'estate'))
            if self.c.public_bridge:
                inst=self.institutions.get((i,PUBLIC[k]))
                if inst and inst[1]<=r:
                    sid=inst[0];t=self.w.sites[sid]
                    if t.owner==i and self.usable(t,'industry')>.5 and self.reach(i,sid,x.target,x):
                        opts.append((min(self.c.max_saving,.18*x.cost)*.7,k,sid,'public'))
        return opts
    def legal_options(self,i,e,r):return super().options(i,e,r)
    def options(self,i,e,r):
        out=self.legal_options(i,e,r)
        if self.c.interest:
            # Decision policy only, not a constraint or automatic action.
            # No agenda or pledge is instantiated as game state.
            out=[replace(x,value=x.value+.35*max(-1.,min(1.,sum(
                self.relevance(a,x,e)*self.strengths.get(i,{}).get(k,1.)
                for k,a in self.interests.get(i,{}).items())))) for x in out]
        self.service_offer[i]=None
        if self.c.support_mode=='none':return out
        candidates=[]
        for x in out:
            if self.c.bottleneck and x.cost-e['by'][i]['capacity']<.10:continue
            for saving,k,hub,source in self.candidates(i,x,r):
                candidates.append((x.value+.2*saving,x,saving,k,hub,source))
        if self.c.support_mode=='compact':
            compact=self.compact.get(i)
            candidates=[z for z in candidates if z[3]==compact or z[5]=='public'] if self.switch_at.get(i)!=r else []
        if not candidates:return out
        _,x,saving,k,hub,source=max(candidates,key=lambda z:(z[0],z[3],-z[1].target,z[1].kind,z[1].item))
        self.service_offer[i]=(self.key_action(x),saving,k,hub,source)
        return [replace(a,cost=a.cost-saving if self.c.effect=='coordination' else a.cost,value=a.value+.2) if self.key_action(a)==self.key_action(x) else a for a in out]
    def track_relationships(self,r,prior_hostile):
        if self.c.cooperation!='relationship':return
        for i,j in list(self.partner.items()):
            if i in self.withdrawn:continue
            first=next((ev for ev in self.turn_events if ev.get('event') in ('battle','raid','blockade','sanction') and
                  {ev.get('actor'),ev.get('defender',ev.get('target'))}=={i,j}),None)
            if first and first.get('actor')==i and (r-prior_hostile.get(E.pair(i,j),-99)>3 or first.get('event')=='sanction'):
                self.withdrawn[i]=j;self.recovery[i]=0;self.net_stats['withdrawals']+=1
    def update_compacts(self,e,r):
        if self.c.support_mode!='compact':return
        for i in range(self.c.actors):
            # Only actual planning updates the recognized relationship;
            # inspecting possible orders cannot advance the state.
            possible=[(x.value+.2*saving,k) for x in self.legal_options(i,e,r)
                        for saving,k,hub,source in self.candidates(i,x,r) if source=='estate']
            current=self.compact.get(i)
            if current is None and possible:
                self.compact[i]=max(possible)[1];self.net_stats['compact_started']+=1
            elif not any(k==current for _,k in possible) and possible:
                self.compact_absent[i]+=1
                if self.compact_absent[i]>=2:
                    self.compact[i]=max(possible)[1];self.switch_at[i]=r;self.net_stats['compact_changed']+=1
                    self.compact_absent[i]=0
            else:self.compact_absent[i]=0
    def resolve_orders(self,e,r):
        self.update_compacts(e,r)
        plans=[self.choose(i,e,r) for i in range(self.c.actors)]
        # Parent Development rechecks duplicate industry/knowledge orders.
        # Select only retained matching order when counting preparation.
        used=[]
        for i,(acts,*_) in enumerate(plans):
            seen=set();tech=set()
            for x in acts:
                if x.kind=='industry':
                    if x.target in seen:continue
                    seen.add(x.target)
                if x.kind in ('research-tech','license-tech'):
                    key=x.item.split(':')[0]
                    if key in tech or (i,key) in self.know or (i,key) in self.research:continue
                    tech.add(key)
                offer=self.service_offer.get(i)
                if offer and offer[0]==self.key_action(x):used.append((i,x,offer))
        rights={id(x) for x in self.licenses};research=set(self.research);prior=self.w.hostile.copy()
        jobs={id(x) for x in self.deliveries};before={t.id:(t.owner,t.factories,t.pending,t.integration,t.damage) for t in self.w.sites}
        orig=self.choose;self.choose=lambda i,e,r:plans[i]
        try:ret=Development.resolve_orders(self,e,r)
        finally:self.choose=orig
        for i,x,(_,saving,k,hub,source) in used:
            if x.kind=='foreign-right' and not any(id(a) not in rights and a.investor==i and a.site==x.target for a in self.licenses):continue
            if x.kind=='license-tech':
                key=(i,x.item.split(':')[0]);proj=self.research.get(key)
                if key in research or not proj or proj[2]!='license':continue
            if self.c.effect=='time':
                t=self.w.sites[x.target];owner,fac,pend,integ,damage=before[x.target]
                saved=False
                if x.kind=='industry' and t.owner==i and t.factories>fac and t.pending>pend and t.timer>1:
                    t.timer-=1;saved=True
                elif x.kind=='mobilize':
                    p=next((p for p in self.deliveries if id(p) not in jobs and p.actor==i and p.target==x.target and p.component==x.item and p.unit<0 and p.remaining>1),None)
                    if p:p.remaining-=1;saved=True
                elif x.kind=='foreign-right':
                    a=next((a for a in self.licenses if id(a) not in rights and a.investor==i and a.site==x.target and a.ready>r+1),None)
                    if a:a.ready-=1;a.end-=1;saved=True
                elif x.kind=='license-tech':
                    key=(i,x.item.split(':')[0]);proj=self.research.get(key)
                    if key not in research and proj and proj[1]>r+1:self.research[key]=(proj[0],proj[1]-1,proj[2]);saved=True
                elif x.kind=='administer' and owner==t.owner==i and t.integration>1 and t.integration<integ and self.connected(i,t.id,r,False):
                    t.integration-=1;saved=True
                elif x.kind=='repair' and owner==t.owner==i and t.damage<damage-EPS and t.damage>EPS:
                    t.damage=max(0,t.damage-.15);saved=True
                if not saved:continue
                self.net_stats['time_services']+=1
            else:self.net_stats['saved']+=saving
            self.net_stats['services']+=1
            self.net_stats['service_'+k]+=1;self.net_stats['source_'+source]+=1
        self.track_relationships(r,prior)
        return ret
