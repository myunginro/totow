"""Blinded actual agent decisions at live integrated checkpoints.
Replay from seed with recorded answers, stop at next unanswered request.
No model API, no policy valuations exposed. One national project slot.
"""
from pathlib import Path
import sys,json,argparse
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'v6_nations'))
import nations as N
from nations import *
from play import label
ROOT=Path(__file__).parent
MODES={'G':'G_continuous','V':'V_plan','C':'fresh3'}
# Focal nation: industrial importer, transport hub. Same seed/seat across rules.
# All opponents use directed knowledge control regardless of focal architecture.
CASES={'importer':(542,2,'developed','damage'), 'hub':(543,3,'island_asym','cut')}
ROUNDS=(1,2,4,5,7,9,10,12)
class Halt(Exception):pass
def rnd(x):return round(x,3)
def vec(x):return {k:rnd(v) for k,v in x.items()}
def catalog_entry(k):
    cap=CAT[k];desc=''
    if k>=len(BASE):desc=BY[cap.item].detail
    elif cap.kind=='industry':desc='Alternative industrial recipe; inputs per unit output.'
    else:desc={'link':'Bulk transport link improvement','warehouse':'Bulk reserve storage','extract':'Bulk extraction improvement','office':'Commercial office capacity'}.get(cap.kind,'')
    return dict(id=k,name=cap.name,family=cap.family,type=cap.kind,item=cap.item,effect=desc)

class Live(N.Nations):
    def __init__(self,c,w,ru,name,shock,mode,case,answers):
        super().__init__(c,w,ru,name,'physical',shock);self.mode=mode;self.case=case
        self.answers=answers;self.requests=[];self.steps=[];self.actual={};self.manual_holds={};self.before=[]
        self.pending_request=None;self.focus=0;self.trace_real=[];self.funding={};self.turn_access={}
    def ask(self,key,data,validate):
        payload=dict(key=key,case=self.case,mode=self.mode,**data)
        self.requests.append(payload)
        if key not in self.answers:
            self.pending_request=payload;raise Halt
        a=self.answers[key];err=validate(a)
        if err:raise ValueError(f'{key}: {err}')
        return a
    def public(self,i,e,r):
        d=e['by'][i];own=E.owner_sites(self.w,i)
        # Own sites and public border contacts, no hidden opponent orders.
        sites=[dict(id=t.id,region=t.region,plant=t.factories,recipes=t.recipes.copy(),oil=rnd(t.geology['oil']),food=rnd(t.geology['food']),ore=rnd(t.geology['ore']),extraction=vec(t.extraction),link=t.link,depot=t.warehouse,fort=t.fort,damage=rnd(t.damage),coast=t.coast,assets=sorted(self.installations[t.id]),stock=vec(t.stock),equip=vec(self.bins[t.id])) for t in own]
        trade=[]
        for (a,b),v in self.market_volume.items():
            if i in (a,b) and v>.01:trade.append([a,b,rnd(v)])
        rivals=[dict(nation=j,public_standing=rnd(x['score']),territories=x['sites']) for j,x in enumerate(e['by']) if j!=i]
        return dict(round=r,nation=N.NAMES[self.types[i]],capital=self.w.nations[i].capital,cash=rnd(self.w.nations[i].gold),power=rnd(d['power']),food=rnd(d['food']),short=vec(d['short']),imports=vec(d['imports']),exports=vec(d['exports']),will=rnd(self.will[i]),standing=rnd(d['score']),readiness=rnd(sum(u.size*self.readiness(u,e,r) for u in self.alive(i))),known=[catalog_entry(k) for k in sorted(self.known[i])],sites=sites,trade_cumulative=trade,public_rivals=rivals,
                    shock_observed=('Industrial damage is now visible at your factories.' if self.shock_event=='damage' and r==9 else 'External routes have been interrupted.' if self.shock_event=='cut' and r==9 else None))
    def refresh(self,i,raw,e,r):
        if i!=0 or self.mode!='V':
            super().refresh(i,raw,e,r);return
        ru=self.rule(i);rng=self.offer_rng[i];pool=self.catalog(i)-self.known[i];deck=self.temp_deck[i]
        deck.intersection_update(pool)
        def draw(q,n):
            q=sorted(q);out=[]
            while q and len(out)<n:
                k=rng.choices(q,weights=[1+max(0,self.offer_value(i,z,raw,e)) for z in q],k=1)[0];q.remove(k);out.append(k)
            return out
        needed=min(6,len(pool))-len(deck)
        if needed>0:
            available=pool-deck
            if r in ROUNDS:
                a=self.ask(f'{r}-deck',dict(kind='choose portfolio' if r==1 else 'refill portfolio',state=self.public(i,e,r),deck=sorted(deck),need=needed,choices=[catalog_entry(k) for k in sorted(available)]),
                    lambda a:None if isinstance(a.get('add'),list) and len(a['add'])==needed==len(set(a['add'])) and set(a['add'])<=available else 'choose exact distinct legal ids')
                deck.update(a['add'])
            else:
                deck.update(draw(available,needed))
        if r>1 and r%3==1 and pool-deck and deck:
            opts=draw(pool-deck,3)
            if r in ROUNDS:
                a=self.ask(f'{r}-swap',dict(kind='optional exchange before draw',state=self.public(i,e,r),deck=[catalog_entry(k) for k in sorted(deck)],choices=[catalog_entry(k) for k in opts]),
                    lambda a:None if (a.get('out') is None and a.get('in') is None) or (a.get('out') in deck and a.get('in') in opts) else 'swap one legal pair or both null')
                if a.get('out') is not None:deck.remove(a['out']);deck.add(a['in'])
        self.temp[i]=set();self.offer_hand[i]=[];self.carried[i]=None
        self.temp_cycle[i]=[k for k in self.temp_cycle[i] if k in deck]
        if self.carry[i] in deck:
            k=self.carry[i];self.temp[i].add(k);self.carried[i]=k
            self.temp_cycle[i]=[z for z in self.temp_cycle[i] if z!=k]
        while len(self.temp[i])<min(3,len(deck)):
            if not self.temp_cycle[i]:self.temp_cycle[i]=sorted(deck-self.temp[i])
            if not self.temp_cycle[i]:break
            k=draw(self.temp_cycle[i],1)[0];self.temp_cycle[i].remove(k);self.temp[i].add(k)
        assert self.temp[i]<=deck and not self.temp[i]&self.known[i]
        self.selection[i]=[]
        self.portfolio_history.append(dict(r=r,i=i,offers=sorted(self.temp[i]),deck=sorted(deck),known=sorted(self.known[i]),carried=self.carried[i]))
    def _plan(self,i,e,r,raw):
        if i==0:self.before=[j for j in self.jobs[i] if self.valid(i,j,raw,r)]
        result=super()._plan(i,e,r,raw)
        if i==0 and r in ROUNDS and self.mode!='G':
            # Actual selected start, not nominal request, determines used offer.
            used={x['k'] for x in self.trace_real if x['round']==r and not x['research']}
            allowed=self.temp[i]-used-{self.carried[i]}
            h=self.manual_holds.get(r)
            self.carry[i]=h if h in allowed else None
            self.steps.append(dict(round=r,retained=self.carry[i],requested_hold=h,allowed_hold=sorted(allowed)))
        return result
    def phase_metrics(self,i,e,r,raw,v,wallet,cash,reserved,eligible):
        if i!=0 or r not in ROUNDS:return super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
        ru=self.rule(i);opts={};locked=[j.action for j in self.before if not j.research]
        for a,k,rd in v:
            if a.kind in OPERATIONS:continue
            if any(self.key_action(a)==self.key_action(b) or (('industry' if a.kind=='retrofit' else a.kind,a.target)==('industry' if b.kind=='retrofit' else b.kind,b.target) and a.kind in BUILD|{'retrofit','administer','shipyard'}) for b in locked):continue
            if rd and any(j.research for j in self.before):continue
            credit,_=self.local_credit(i,a,e,reserved) if not rd else (0.,[])
            dur=self.duration(a,ru,rd,k)
            if dur>1 and r+dur-1>=self.c.rounds:continue
            cost=a.cost-credit;first=cost/dur;sec='flex' if rd else 'naval' if a.kind=='shipyard' else sector(a,self)
            allowance=1.5 if dur==1 and not rd and k==-1 and a.kind!='shipyard' else 0.
            q=wallet.quote(sec,first,allowance)
            if q is None and ru.foundation and k==-1 and not rd and (a.kind in BUILD|CLAIMS or a.kind=='mobilize' and a.item in ('line','rifles','balanced','cavalry')):
                q=wallet.quote('flex',first*1.1,allowance)
                if q is not None:cost*=1.1;first*=1.1;sec='flex'
            if q is None or a.cash+a.bid+2*q[1]>cash+EPS:continue
            z=dict(kind=a.kind,item=a.item,site=a.target,design=label(a,k,rd),k=k,research=rd,temp=not rd and k in self.temp[i],cost=rnd(cost),first=rnd(first),cash=rnd(a.cash+a.bid+2*q[1]),rounds=dur,sector=sec)
            # Group by semantic action / design and show representative sites.
            # Never rank by policy utility; use public physical suitability.
            ident=(a.kind,a.item,k,rd)
            opts.setdefault(ident,[]).append((a,k,rd,z))
        # Limit repeated site rows but allow any listed legal alternative via
        # exact action ID. Basis for representatives = physical traits only.
        menu=[];mapping={}
        def site_score(row):
            a,k,rd,z=row
            if rd:return 0.
            t=self.w.sites[a.target] if a.target>=0 else None
            if not t:return 0.
            if a.kind=='extract':return t.geology.get(a.item,0)
            if a.kind=='facility':
                item=facility_item(a.item)
                if item in F.GOODS_FOR:return t.geology[F.GOODS_FOR[item]]
                if item in F.KITS_FOR:return t.factories
                if item=='depot':return sum(t.stock.values())
                return t.link+sum(self.w.edges[E.pair(t.id,j)][1] for j in self.w.adj[t.id])
            if a.kind=='link':return sum(self.w.edges[E.pair(t.id,j)][1] for j in self.w.adj[t.id])
            if a.kind=='warehouse':return sum(t.stock.values())
            if a.kind in ('industry','retrofit'):return t.factories
            if a.kind in CLAIMS:return sum(t.geology.values())
            if a.kind in ('repair','rebuild'):return t.damage
            return 0.
        for ident,rows in sorted(opts.items(),key=lambda x:str(x[0])):
            # max 2 representative legal sites per group; include capital if
            # possible; other eligible site IDs exposed as count, not hidden ranking.
            rows=sorted(rows,key=lambda x:(-site_score(x),x[0].target,x[0].unit))
            candidates=rows[:1]
            cp=next((x for x in rows if x[0].target==self.w.nations[i].capital),None)
            if cp and cp not in candidates:candidates.append(cp)
            elif len(rows)>1:candidates.append(rows[1])
            for a,k,rd,z in candidates:
                idx=len(menu)+1;z['id']=idx;z['alternatives']=len(rows)
                if a.kind=='facility':z['effect']=BY[facility_item(a.item)].detail
                menu.append(z);mapping[idx]=(a,k,rd)
        state=self.public(i,e,r);state['cash']=rnd(cash);state['wallet']=vec(wallet.left)
        state['ongoing']=[dict(kind=j.action.kind,item=j.action.item,site=j.action.target,research=j.research,paid=rnd(j.paid),total=rnd(j.total),ticks=j.ticks,duration=j.duration) for j in self.jobs[i]]
        state['offers']=[catalog_entry(k) for k in sorted(self.temp[i])]
        state['carried']=self.carried[i];state['portfolio']=sorted(self.temp_deck[i]) if self.mode=='V' else []
        state['previous_realized']=self.trace_real[-5:]
        state['recent_metrics']=[dict(r=x['r'],power=rnd(x['power']),short_oil=rnd(x['short_oil']),imports=rnd(x['imports'])) for x in self.metrics if x['i']==0][-4:]
        can_hold=self.temp[i]-{self.carried[i]}
        def validate(a):
            x=a.get('order');h=a.get('hold')
            if x is not None and x not in mapping:return 'invalid order ID'
            if h is not None and (self.mode=='G' or h not in can_hold or (x is not None and not mapping[x][2] and mapping[x][1]==h)):return 'invalid hold (used or already carried)'
            return None
        a=self.ask(f'{r}-order',dict(kind='national planning',state=state,menu=menu,may_hold=sorted(can_hold) if self.mode!='G' else [],note='One national start or pass. Existing jobs funded first; military operations and remaining production automated. Two representative legal sites per action/design; choose based on visible conditions, no policy rankings.'),validate)
        self.manual_holds[r]=a.get('hold')
        sel=[] if a.get('order') is None else [mapping[a['order']]]
        v[:]=[(a,k,rd) for a,k,rd in v if a.kind in OPERATIONS]+sel
        self.manual[i,r]=[dict(kind=a.kind,item=a.item,target=a.target,card=label(a,k,rd)) for a,k,rd in sel]
        # Preserve request identity for verification after selection.
        self.actual[r]=None if not sel else dict(kind=sel[0][0].kind,item=sel[0][0].item,site=sel[0][0].target,k=sel[0][1],research=sel[0][2])
        super().phase_metrics(i,e,r,raw,v,wallet,cash,reserved,eligible)
    def picked(self,i,r,a,k,rd):
        super().picked(i,r,a,k,rd)
        if i==0 and a.kind not in OPERATIONS:
            self.trace_real.append(dict(round=r,kind=a.kind,item=a.item,site=a.target,k=k,design=label(a,k,rd),research=rd,temporary=not rd and k in self.temp[i],cost=rnd(a.cost),cash=rnd(a.cash+a.bid)))

def run(case,mode,answers):
    seed,rot,mapname,shock=CASES[case];n,width,topo,dev=F.SCENARIOS[mapname]
    N.JOB=('agent',seed,mapname,MODES[mode],'',False,'physical',shock,0,'balanced',16,False,rot,'focused','native')
    c=minimal_config(seed,n,width,topo,dev,tuple(ROLES[(seed+i)%len(ROLES)] for i in range(n)),fixed=True,rounds=16,slots=1)
    ru=tuple(replace(F.MODES[MODES[mode] if i==0 else 'G_continuous'],composition=True,rd_period=1) for i in range(n))
    s=Live(c,make_hex_world(c),ru,mapname,shock,mode,case,answers)
    try:h,s,_=run_reference(c,s.w,s)
    except Halt:return dict(status='request',request=s.pending_request)
    cap=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit)
    stock=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS)
    assert max(cap,stock)<1e-6
    match={}
    for r,x in s.actual.items():
        realized=[z for z in s.trace_real if z['round']==r]
        match[r]=(not realized) if x is None else any(all(z[k]==v for k,v in x.items()) for z in realized)
    state=dict(status='finished',case=case,mode=mode,score=rnd(h[-1]['scores'][0]),rank=1+sum(z>h[-1]['scores'][0] for z in h[-1]['scores']),power=rnd(mean(z['powers'][0] for z in h)),readiness=rnd(mean(z['operational'][0] for z in h)),known=[CAT[k].name for k in sorted(s.known[0])],assets={str(t.id):sorted(s.installations[t.id]) for t in E.owner_sites(s.w,0) if s.installations[t.id]},sites=h[-1]['sites'][0],realized=s.trace_real,verified=match,holds=s.steps,history=[dict(r=z['round'],score=rnd(z['scores'][0]),power=rnd(z['powers'][0]),readiness=rnd(z['operational'][0]),sites=z['sites'][0]) for z in h],cap_error=cap,stock_error=stock)
    return state|{'requests':s.requests,'answers':answers}
def main():
    p=argparse.ArgumentParser();p.add_argument('case',choices=CASES);p.add_argument('mode',choices=MODES);p.add_argument('dir',type=Path);p.add_argument('--reply');p.add_argument('--full',action='store_true');a=p.parse_args()
    a.dir.mkdir(parents=True,exist_ok=True);f=a.dir/'answers.json';answers=json.loads(f.read_text()) if f.exists() else {}
    if a.reply:
        req=json.loads((a.dir/'request.json').read_text())
        assert req['key'] not in answers
        candidate=answers|{req['key']:json.loads(a.reply)}
        z=run(a.case,a.mode,candidate)
        answers=candidate;f.write_text(json.dumps(answers,indent=1))
    else:z=run(a.case,a.mode,answers)
    if z['status']=='request':
        rq=z['request'];(a.dir/'request.json').write_text(json.dumps(rq,indent=1))
        # Compact output; full JSON is available only for CURRENT snapshot.
        state=rq['state'];sites=state.pop('sites');known=state.pop('known')
        state['known']=[(k['id'],k['name']) for k in known]
        print(json.dumps({k:v for k,v in rq.items() if k!='menu'},separators=(',',':')))
        if 'menu' in rq:
            for x in rq['menu']:
                print(x['id'],x['kind'],x['item'],x['site'],x['design'] or '-',f"{x['cost']}/{x['first']}/{x['cash']}/{x['rounds']}",'TEMP' if x['temp'] else '',sep=' | ')
        print('Own sites (id,plants,oil,food,ore,link,depot,damage):')
        for t in sites:print(t['id'],t['plant'],t['oil'],t['food'],t['ore'],t['link'],t['depot'],t['damage'],sep=' ')
    else:
        (a.dir/'outcome.json').write_text(json.dumps(z,indent=1));print(json.dumps({k:v for k,v in z.items() if k not in ('requests','answers','history','realized')},indent=1))
if __name__=='__main__':main()
