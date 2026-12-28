"""V6 applied expertise and estate commitments. No separate science/culture scores."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_statecraft2'))
from coupled import *

FAMILIES={'precision':'heavy','modular':'motor','bioprocess':'agro'}
@dataclass(frozen=True)
class DevelopmentConfig(CoupledConfig):
    recipe:str='expertise'
    knowledge:str='hybrid' # free, practice, research, hybrid, diffusion, basic
    estates:str='none' # none, general, conditional, service, general-service
    learning:float=4.
    research_delay:int=3
    estate_share:float=.22

class Development(Coupled):
    def __init__(self,c,w):
        w.rules=replace(w.rules,recipe_mode=c.recipe,commerce_standing=False)
        super().__init__(c,w)
        self.know=set();self.practice=Counter();self.research={};self.funds=Counter()
        self.estate_in=0.;self.estate_out=0.;self.offers={};self.licenses_paid=0.
        self.acquired={};self.advanced_output=Counter();self.estate_used=Counter()
        if c.knowledge=='free':
            self.know={(i,k) for i in range(c.actors) for k in FAMILIES}
    def acquire(self,i,k,r,method):
        if (i,k) not in self.know:
            self.know.add((i,k));self.acquired[i,k]=(r,method);self.stats['learn_'+method]+=1
    def tick(self,r):
        super().tick(r)
        for (i,k),(site,ready,method) in list(self.research.items()):
            t=self.w.sites[site]
            if t.owner!=i:
                del self.research[i,k];self.stats['research_lost']+=1
            elif r>=ready and E.active(t) and E.condition(t)>.5 and self.asset_cells.get(site,{}).get('industry') not in self.held(site):
                self.acquire(i,k,r,method);del self.research[i,k]
    def observe(self,e,r):
        for g in e['groups'].values():
            i=g.key[0]
            for k,base in FAMILIES.items():
                self.practice[i,k]+=g.recipe_output.get(base,0.)
                self.advanced_output[i,k]+=g.recipe_output.get(k,0.)
        if self.c.knowledge in ('practice','hybrid','diffusion'):
            for (i,k),qty in self.practice.items():
                if qty>=self.c.learning:self.acquire(i,k,r,'practice')
        if self.c.estates in ('general','conditional'):
            for i,d in enumerate(e['by']):
                # Reallocate actual tax receipts, not new income. Accounts
                # accumulate and are spent only against accepted orders.
                pay=min(self.w.nations[i].gold,self.c.estate_share*(.22*d['sites']+.32*d['power']))
                self.w.nations[i].gold-=pay
                for estate in ('industrial','land'):self.funds[i,estate]+=.5*pay
                self.estate_in+=pay
    @staticmethod
    def key_action(a):return (a.kind,a.target,a.item,a.unit)
    def eligible(self,i,estate,a,e):
        if self.c.estates in ('general','general-service'):
            return a.kind in ('industry','extract','link','repair','mobilize','reinforce','administer','settle','charter','survey')
        t=self.w.sites[a.target] if a.target>=0 else None
        if estate=='industrial':
            # Industrialists want to develop throughput in an established
            # manufacturing district, rather than fund unrelated orders.
            return bool(t and t.owner==i and t.factories>0 and a.kind in ('industry','repair','link','extract'))
        # Landed interests prioritize consolidating historic home regions
        # and supporting recruitment there, not every war or expansion.
        home_regions={x.region for x in self.w.sites if x.home==i and x.owner==i}
        return bool(t and t.region in home_regions and a.kind in ('administer','mobilize','reinforce','settle','charter','survey','fort'))
    def options(self,i,e,r):
        out=[a for a in super().options(i,e,r) if a.kind!='industry' or a.item not in FAMILIES or (i,a.item) in self.know]
        if self.c.knowledge in ('research','hybrid','diffusion') and r<=self.c.rounds-5:
            d=e['by'][i];cap=self.w.nations[i].capital
            if cap in e['keys'] and self.w.sites[cap].owner==i:
                for k,base in FAMILIES.items():
                    if (i,k) in self.know or (i,k) in self.research:continue
                    # Value explicit input constraints, not an abstract tech level.
                    rec=E.recipes(self.w.rules)[k];std=E.recipes(self.w.rules)['standard']
                    shortage=sum(min(2.,d['short'][p])*(std[p]-rec[p]) for p in GOODS)
                    bias=.22*min(5.,self.practice[i,k])
                    v=2.1+1.5*shortage+bias
                    if self.c.knowledge=='diffusion':
                        sellers=[j for j in range(self.c.actors) if j!=i and (j,k) in self.know
                            and not self.enemy_trade(i,j,r) and (self.market_volume[i,j]+self.market_volume[j,i]>.2)]
                        if sellers:
                            j=min(sellers);out.append(Action(v+.25,1.7,1.7,'license-tech',cap,f'{k}:{j}'))
                    out.append(Action(v,2.6,.9,'research-tech',cap,k))
        self.offers[i]={}
        if self.c.estates in ('service','general-service'):
            # Existing estate networks offer one slot of preparation support,
            # not money or a permanent multiplier. Conditional support also
            # needs sufficient national will to cooperate.
            for estate,kinds in (('industrial',('industry',)),('land',('mobilize',))):
                if self.c.estates=='service' and self.will[i]<.55:continue
                choices=[a for a in out if a.kind in kinds and self.eligible(i,estate,a,e)]
                if choices:
                    a=max(choices,key=lambda a:(a.value,-a.target,a.item))
                    self.offers[i][self.key_action(a)]=(estate,0.)
                    out=[replace(x,value=x.value+.45) if self.key_action(x)==self.key_action(a) else x for x in out]
        if self.c.estates in ('general','conditional'):
            for estate in ('industrial','land'):
                choices=[a for a in out if self.eligible(i,estate,a,e) and self.key_action(a) not in self.offers[i] and a.cash>.15]
                if not choices:continue
                a=max(choices,key=lambda a:(a.value,-a.target,a.kind,a.item))
                sub=min(.65,self.funds[i,estate],a.cash*.55)
                if sub<.08:continue
                self.offers[i][self.key_action(a)]=(estate,sub)
                out=[replace(x,cash=x.cash-sub) if self.key_action(x)==self.key_action(a) else x for x in out]
        return out
    def resolve_orders(self,e,r):
        plans=[self.choose(i,e,r) for i in range(self.c.actors)]
        clean=[];transfers=[];services=[];prior_jobs={id(p) for p in self.deliveries}
        for i,(acts,*_) in enumerate(plans):
            kept=[];seen_sites=set();seen_tech=set()
            for a in acts:
                # Activation-each legacy permits incompatible same-site
                # construction choices; avoid consuming funds twice.
                if a.kind=='industry':
                    if a.target in seen_sites:continue
                    seen_sites.add(a.target)
                if a.kind in ('research-tech','license-tech'):
                    k=a.item.split(':')[0]
                    if k in seen_tech or (i,k) in self.know or (i,k) in self.research:continue
                    seen_tech.add(k)
                    method='license' if a.kind=='license-tech' else 'research'
                    if method=='license':
                        seller=int(a.item.split(':')[1])
                        if self.enemy_trade(i,seller,r) or (seller,k) not in self.know:continue
                        # License fee is part of the already reserved cash.
                        transfers.append((seller,1.25));self.licenses_paid+=1.25
                    self.research[i,k]=(a.target,r+(2 if method=='license' else self.c.research_delay),method)
                    self.stats['project_'+method]+=1
                offer=self.offers.get(i,{}).get(self.key_action(a))
                if offer:
                    estate,sub=offer;assert self.funds[i,estate]+EPS>=sub
                    if sub:
                        self.funds[i,estate]-=sub;self.estate_out+=sub;self.estate_used[estate,a.kind]+=1
                    else:services.append((i,estate,a))
                kept.append(a)
            idle=e['by'][i]['capacity'];cash=self.w.nations[i].gold;procure=0.
            for a in kept:
                extra=max(0,a.cost-idle);idle=max(0,idle-a.cost);procure+=extra;cash-=a.cash+a.bid+2*extra
            assert cash>=-EPS
            clean.append(([a for a in kept if a.kind not in ('research-tech','license-tech')],idle,cash,procure))
        orig=self.choose;self.choose=lambda i,e,r:clean[i]
        try:ret=super().resolve_orders(e,r)
        finally:self.choose=orig
        for seller,fee in transfers:self.w.nations[seller].gold+=fee
        for i,estate,a in services:
            t=self.w.sites[a.target]
            if a.kind=='industry' and t.owner==i and t.pending and t.timer>1:
                t.timer-=1;self.estate_used[estate,a.kind]+=1
            elif a.kind=='mobilize':
                p=next((p for p in self.deliveries if id(p) not in prior_jobs and p.actor==i and p.target==a.target and p.unit<0 and p.component==a.item and p.remaining>1),None)
                if p:
                    p.remaining-=1;self.estate_used[estate,a.kind]+=1
        assert abs(sum(self.funds.values())+self.estate_out-self.estate_in)<1e-6
        return ret

def run(c,w=None,s=None):
    w=w or make_hex_world(c);s=s or Development(c,w);h=[]
    for r in range(1,c.rounds+1):
        s.turn_events=[];s.tick(r)
        with s.economic_access():preview=E.economic(w,r,False,s)
        s.negotiate(r,preview)
        with s.economic_access(True):e=E.economic(w,r,True,s)
        s.logistics_service(e,r);s.apply_politics(e,r);s.observe(e,r);s.last=e
        h.append(dict(scores=[d['score'] for d in e['by']],powers=[d['power'] for d in e['by']],food=mean(d['food'] for d in e['by']),trade=e['trade'],gold=[n.gold for n in w.nations],oil=sum(g.use['oil'] for g in e['groups'].values())))
        if r<c.rounds:s.resolve_orders(e,r)
    return h,s
