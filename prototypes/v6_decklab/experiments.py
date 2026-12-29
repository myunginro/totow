from lab import *
from concurrent.futures import ProcessPoolExecutor
from itertools import product as cart
from statistics import mean
import csv,json,sys,gzip
MAPS={'duel':(2,3,'continental',True),'frontier':(3,3,'continental',False),'developed':(4,4,'corridor',True),'maritime':(6,3,'island',False)}
MODES={m:rules(m) for m in ('none','A2','C2','G','H','I','J','K','L','open')}
MODES['T']=rules('T')
MODES['U']=rules('U')
MODES['V']=rules('V')
MODES['V_five']=rules('V',offer_hand=5)
MODES['V_keep']=rules('V',retain=True)
MODES['V_direct']=rules('V',directed_rd=True)
MODES['V_premium']=rules('V',contract_fee=1.3,contract_cash=1.5)
MODES['V_equal']=rules('V',contract_fee=1,contract_cash=1)
MODES['V_living']=rules('V',living=True)
MODES['V_living_keep']=rules('V',living=True,retain=True)
MODES['V_open_rd']=rules('V',living=True,retain=True,directed_rd=True)
MODES['V_relief']=rules('V',living=True,retain=True,relief=True)
MODES['V_relief_open']=rules('V',living=True,retain=True,relief=True,directed_rd=True)
MODES['V_rd_offer']=rules('V',living=True,retain=True,directed_rd=True,rd_offer_cost=.8)
MODES['V_rd_relief']=rules('V',living=True,retain=True,directed_rd=True,rd_offer_cost=.8,relief=True)
MODES['V_fixed']=rules('V',living=True,retain=True,draft_every=100)
MODES['G_all']=rules('G',all_known=True)
MODES['J_prune']=rules('J',prune=True)
MODES['J_two']=rules('J',offer_hand=2,prune=True)
MODES['J_one']=rules('J',one_offer=True,prune=True)
MODES['H_two']=rules('H',offer_hand=2,prune=True)
MODES['U_cheap']=rules('U',rd_cost=1.2)
MODES['V_cheap']=rules('V',rd_cost=1.2)
MODES['T_trade']=rules('T',licensed=True)
MODES['T_random']=rules('T',context='random')
MODES['A2_fix']=rules('A2',hand_fix='adapt')
MODES['A2_five']=rules('A2',hand=5)
MODES['H_five']=rules('H',offer_hand=5)
MODES['H_random']=rules('H',context='random')
MODES['J_random']=rules('J',context='random')
MODES['L_random']=rules('L',context='random')
MODES['L_keep']=rules('L',retain=True)
MODES['H_weak']=rules('H',premium=.5)
MODES['J_weak']=rules('J',premium=.5)
MODES['L_weak']=rules('L',premium=.5)
MODES['H_strong']=rules('H',premium=1.5)
MODES['J_strong']=rules('J',premium=1.5)
MODES['L_strong']=rules('L',premium=1.5)
MODES['H_uncertain']=rules('H',acquisition='uncertain')
MODES['J_uncertain']=rules('J',acquisition='uncertain')
MODES['L_uncertain']=rules('L',acquisition='uncertain')
MODES['H_skeptic']=rules('H',agent='skeptical')
MODES['J_skeptic']=rules('J',agent='skeptical')
MODES['L_skeptic']=rules('L',agent='skeptical')
MODES['H_opportunist']=rules('H',agent='opportunist')
MODES['J_opportunist']=rules('J',agent='opportunist')
MODES['L_opportunist']=rules('L',agent='opportunist')

def difference(xs):
    ds=[]
    for i,a in enumerate(xs):
        for b in xs[i+1:]:
            den=sum(a.values())*sum(b.values())
            if den:ds.append(sum(abs(a[k]/sum(a.values())-b[k]/sum(b.values())) for k in a.keys()|b.keys())/2)
    return mean(ds) if ds else 0.

def execute(job):
    seed,m,mode,shock,rounds,crisis=job
    a,w,t,f=MAPS[m];roles=tuple(ROLES[(seed+i)%len(ROLES)] for i in range(a))
    c=minimal_config(seed,a,w,t,f,roles,fixed=not crisis,rounds=rounds)
    ru=MODES[mode]
    if rounds==50:ru=replace(ru,rd_cost=.6,rd_period=1,rd_time=1,policy='exploit',upgrade=True,agent='opportunist')
    s=LabGame(c,make_hex_world(c),ru,shock);h,s,cr=run_reference(c,s.w,s)
    st=sum(s.stats_by,Counter());os=sum(s.offer_stats,Counter());ph=max(1,os['phases'])
    picks=sum(s.offer_uses,Counter());total=sum(picks.values());ratings=h[-1]['scores']
    mixes=[Counter({k:sum(g.recipe_output.get(k,0.) for g in s.last['groups'].values() if g.key[0]==i) for k in ('standard','heavy','motor','agro','precision','modular','bioprocess')}) for i in range(a)]
    known=[Counter({k:1 for k in ks}) for ks in s.known]
    final=dict(seed=seed,map=m,mode=mode,shock=shock,rounds=rounds,crisis=crisis,actors=a,played=len(h),
        score=mean(ratings),spread=max(ratings)-min(ratings),output=mean(mean(x['powers']) for x in h),operational=mean(mean(x['operational']) for x in h),
        trade=mean(x['trade']/a for x in h),will=mean(h[-1]['will']),battles=s.stats['battles'],captures=s.stats['captures'],settled=s.stats['settled'],declared=int(bool(cr.declarations)),
        recipes=difference(mixes),knowledge=difference(known),offer_diversity=difference(s.offer_uses),offer_types=len(picks),top_offer=max(picks.values(),default=0)/max(1,total),
        starts=st['card_started']/ph,offer_starts=total/ph,offer_share=total/max(1,os['picks']),rd=st['rd_completed']/a,deck_swaps=os['swaps']/a,
        no_offered=os['no_offered']/ph,dud=os['dead_phase']/ph,empty=os['empty_phase']/ph,live=os['live']/max(1,os['visible']),no_project=st['no_project']/ph,idle=st['idle']/max(EPS,st['gross']),
        groups=os['groups']/ph,options=os['actions']/ph,near_best=os['near_best']/ph,card_near=os['card_near_best']/ph,tradeoff=os['choice_tradeoff']/ph,blocked_best=os['blocked_best']/ph,
        paused=(st['paused']+st['paused_rd'])/ph,maint=st['maint_delivered']/max(EPS,st['maint_need']),kit_trade=sum(s.traded[p] for p in PRODUCTS)/ph,
        peak_cap=max(x['gross'] for x in s.audit),peak_power=max(max(x['powers']) for x in h),
        cap_violation=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit), stock_violation=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS),
        actor0=ratings[0],early0=mean(x['powers'][0] for x in h if x['round']<=8),mid0=mean(x['powers'][0] for x in h if 9<=x['round']<=14),late0=mean(x['powers'][0] for x in h if x['round']>=15) if len(h)>=15 else 0,
        dud0=s.offer_stats[0]['dead_phase']/max(1,s.offer_stats[0]['phases']),uses=json.dumps({(OFFERS[oi(k)].name if is_offer(k) else CAT[k].name if ru.lifecycle in ('T','U','V') else OFFERS[k].name):v for k,v in picks.items()}),
        kinds=json.dumps({k[6:]:v for k,v in os.items() if k.startswith('offer_') and k!='offer_picks'}))
    return final

def write(name,rows):
    root=Path(__file__).parent
    with gzip.open(root/(name+'_raw.csv.gz'),'wt',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
    for key in (('mode','shock','rounds','crisis'),('mode','map','shock','rounds','crisis')):
        groups=defaultdict(list)
        for r in rows:groups[tuple(r[k] for k in key)].append(r)
        grouped=[dict(zip(key,g))|dict(n=len(rs))|{k:round(mean(float(r[k]) for r in rs),6) for k in rs[0] if k not in key and k!='seed' and isinstance(rs[0][k],(float,int))} for g,rs in sorted(groups.items())]
        with open(root/(name+('_map' if 'map' in key else '_summary')+'.csv'),'w',newline='') as f:
            w=csv.DictWriter(f,fieldnames=list(grouped[0]));w.writeheader();w.writerows(grouped)

def batch(name,jobs):
    print(name,len(jobs),flush=True)
    rows=[]
    with ProcessPoolExecutor(max_workers=6) as pool:
        for r in pool.map(execute,jobs,chunksize=1):
            rows.append(r)
            if len(rows)%24==0:print(name,len(rows),flush=True)
    write(name,rows)
    print(name,'done',flush=True)

if __name__=='__main__':
    stage=sys.argv[1] if len(sys.argv)>1 else 'core'
    if stage=='core':
        batch(stage,[(s,m,k,'none',26,False) for s,m,k in cart(range(4),MAPS,('none','A2','A2_fix','C2','G','H','I','J','K','L','open'))])
    elif stage=='refine':
        batch(stage,[(s,m,k,'none',26,False) for s,m,k in cart(range(4,7),('frontier','developed'),('G','A2_fix','A2_five','H','H_five','H_weak','H_strong','H_uncertain','J','J_random','J_weak','J_strong','J_uncertain','L','L_random','L_keep','L_weak','L_strong','L_uncertain','H_skeptic','J_skeptic','L_skeptic','H_opportunist','J_opportunist','L_opportunist'))])
    elif stage=='stress':
        batch(stage,[(s,m,k,z,26,False) for s,m,k,z in cart(range(7,10),('developed','maritime'),('none','A2_fix','C2','G','H','J','L','L_keep'),('none','oil','poor'))])
    elif stage=='final':
        batch(stage,[(s,m,k,'none',26,True) for s,m,k in cart(range(10,14),MAPS,('none','A2_fix','C2','G','H','J','T','U','V'))])
    elif stage=='temporary':
        batch(stage,[(s,m,k,'none',26,False) for s,m,k in cart(range(4,8),MAPS,('G','H','J','L','T','T_trade','T_random'))])
    elif stage=='draft':
        batch(stage,[(s,m,k,'none',26,False) for s,m,k in cart(range(8,11),MAPS,('G','T','U','V','V_five','U_cheap','V_cheap'))])
    elif stage=='stress2':
        batch(stage,[(s,m,k,z,26,False) for s,m,k,z in cart(range(11,14),('developed','maritime'),('G','T','U','V'),('none','oil','poor'))])
    elif stage=='polish':
        batch(stage,[(s,m,k,'none',26,True) for s,m,k in cart(range(14,17),MAPS,('A2_fix','G','J','J_prune','J_two','J_one','H_two','V','V_keep','V_direct','V_premium','V_equal','V_living','V_living_keep'))])
    elif stage=='recovery':
        batch(stage,[(s,m,k,z,26,False) for s,m,k,z in cart(range(20,23),('developed','maritime'),('none','A2_fix','G','G_all','J_prune','V_living_keep','V_open_rd','V_fixed'),('none','poor'))])
    elif stage=='hybrid':
        batch(stage,[(s,m,k,z,26,False) for s,m,k,z in cart(range(23,26),('developed','maritime'),('G','J_prune','V_living_keep','V_open_rd','V_relief','V_relief_open'),('none','poor','oil'))])
    elif stage=='rd':
        batch(stage,[(s,m,k,z,26,False) for s,m,k,z in cart(range(26,29),('frontier','maritime'),('V_living_keep','V_open_rd','V_rd_offer','V_relief_open','V_rd_relief'),('none','poor'))])
    elif stage=='long':
        batch(stage,[(s,m,k,'none',50,False) for s,m,k in cart(range(10,13),('duel','developed'),('none','A2_fix','G','H_strong','J_strong','T','U','V','open'))])
