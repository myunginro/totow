from vertical import *
from itertools import product as cart
from concurrent.futures import ProcessPoolExecutor
from statistics import mean
import csv,gzip,json,sys
MAPS={'duel':(2,3,'continental',True),'frontier':(3,3,'continental',False),'developed':(4,4,'corridor',True),'maritime':(6,3,'island',False)}
MODES={
'none':rules('none',catalogue='legacy'),
'ordinary':rules('none',catalogue='ordinary'),
'G_old':rules('G',catalogue='legacy'),
'V_old':rules('V',catalogue='legacy'),
'G':rules('G'),
'J':rules('J',prune=True),
'V':rules('V'),
'V_relief':rules('V',relief=True),
'V_bound':rules('V',directed_rd=False),
'V_all':rules('G',all_known=True),
'V_gate':rules('V',family_gate='local'),
'V_practice':rules('V',practice=.30),
'V_rare':rules('V',rarity=True),
'V_flat':rules('V',living=False,context_weight=0.),
'V_five':rules('V',offer_hand=5,offer_deck=8),
'V_two':rules('V',offer_hand=2),
'V_wide':rules('V',offer_deck=9),
'V_fixed':rules('V',draft_every=100),
'V_cheap':rules('V',asset_cost=.75),
'V_strong':rules('V',strength=1.5),
'V_weak':rules('V',strength=.65),
'V_bias':rules('V',asset_bias=.6),
'V_skeptic':rules('V',asset_bias=-.4),
'V_rd_discount':rules('V',rd_offer_cost=.8),
'V_rd_fast':rules('V',rd_cost=1.6,rd_period=1),
'V_single':rules('V',output='stock'),
'V_dual':rules('V',output='dual'),
'V_one_site':rules('V',slots_per_site=1),
'V_three_site':rules('V',slots_per_site=3),
'V_upkeep':rules('V',maintenance_cash=.25),
'V_no_fee':rules('V',maintenance_cash=0.),
'V_premium':rules('V',contract_fee=1.3,contract_cash=1.5),
'V_equal':rules('V',contract_fee=1.,contract_cash=1.),
'V_combo':rules('V',family_gate='local',relief=True,practice=.3,rd_offer_cost=.8),
'V_combo_cheap':rules('V',family_gate='local',relief=True,practice=.3,rd_offer_cost=.8,asset_cost=.75),
'V_bundle':rules('V',bundles=True),
'V_bundle_combo':rules('V',bundles=True,family_gate='local',relief=True,practice=.3,rd_offer_cost=.8),
'V_bundle_cheap':rules('V',bundles=True,bundle_cost=.8),
'V_bundle_low':rules('V',bundles=True,bundle_bias=.35),
'V_bundle_high':rules('V',bundles=True,bundle_bias=.9),
'G_bundle':rules('G',bundles=True),
'J_bundle':rules('J',prune=True,bundles=True),
'ordinary_bundle':rules('none',catalogue='ordinary',bundles=True),
'all_bundle':rules('G',all_known=True,bundles=True),
'V_bundle_mil':rules('V',bundles=True,composition=True),
'V_combo_mil':rules('V',bundles=True,composition=True,family_gate='local',relief=True,practice=.3,rd_offer_cost=.8),
'ordinary_mil':rules('none',catalogue='ordinary',bundles=True,composition=True),
'G_mil':rules('G',bundles=True,composition=True),
'V_mil':rules('V',composition=True),
'V_slice':rules('V',bundles=True,composition=True,institute_service=True,prune_facilities=True,family_gate='local',relief=True,practice=.3,rd_offer_cost=.8),
'V_slice_direct':rules('V',bundles=True,composition=True,institute_service=True,prune_facilities=True,family_gate='local',relief=True),
'V_slice_gate':rules('V',bundles=True,composition=True,institute_service=True,prune_facilities=True,family_gate='local',relief=True,directed_rd=False),
'V_slice_cheap':rules('V',bundles=True,composition=True,institute_service=True,prune_facilities=True,family_gate='local',relief=True,asset_cost=.8),
'V_slice_dual':rules('V',bundles=True,composition=True,institute_service=True,prune_facilities=True,family_gate='local',relief=True,output='dual'),
'V_slice_single':rules('V',bundles=True,composition=True,institute_service=True,prune_facilities=True,family_gate='local',relief=True,output='stock'),
}
def difference(xs):
    ds=[]
    for i,a in enumerate(xs):
        for b in xs[i+1:]:
            sa=sum(a.values());sb=sum(b.values())
            if sa*sb>0:ds.append(sum(abs(a[k]/sa-b[k]/sb) for k in a.keys()|b.keys())/2)
    return mean(ds) if ds else 0.
def execute(job):
    seed,m,mode,shock,rounds,crisis,salt=job
    a,w,t,f=MAPS[m];roles=tuple(ROLES[(seed+i)%len(ROLES)] for i in range(a))
    c=minimal_config(seed,a,w,t,f,roles,fixed=not crisis,rounds=rounds)
    ru=MODES[mode]
    if rounds==50:ru=replace(ru,rd_cost=.6,rd_period=1,rd_time=1,policy='exploit',upgrade=True,agent='opportunist')
    s=VerticalGame(c,make_hex_world(c),ru,shock,deck_salt=salt);h,s,cr=run_reference(c,s.w,s)
    st=sum(s.stats_by,Counter());os=sum(s.offer_stats,Counter());ph=max(1,os['phases'])
    tot=sum(s.paid_assets.values());picks=sum(s.offer_uses,Counter());scores=h[-1]['scores']
    mixes=[Counter({k:sum(g.recipe_output.get(k,0.) for g in s.last['groups'].values() if g.key[0]==i) for k in E.recipes(s.w.rules)}) for i in range(a)]
    local=[Counter(x for t in E.owner_sites(s.w,i) for x in s.installations[t.id]) for i in range(a)]
    out=dict(seed=seed,map=m,mode=mode,shock=shock,rounds=rounds,crisis=crisis,salt=salt,actors=a,played=len(h),
     score=mean(scores),actor0=scores[0],power=mean(mean(x['powers']) for x in h),operational=mean(mean(x['operational']) for x in h),trade=mean(x['trade']/a for x in h),will=mean(h[-1]['will']),captures=s.stats['captures'],battles=s.stats['battles'],settled=s.stats['settled'],declared=int(bool(cr.declarations)),
     bundles=sum(s.stats['bundle_'+k] for k in ('industry','extract','link','warehouse'))/a,assets=tot/a,assets_live=len(s.operating)/a,asset_types=len(s.paid_assets),asset_uses=sum(s.operated.values())/ph,asset_share=max(s.paid_assets.values(),default=0)/max(1,tot),asset_diversity=difference(local),recipes=difference(mixes),know_diversity=difference([Counter({k:1 for k in ks}) for ks in s.known]),rd=st['rd_completed']/a,
     asset_started=sum(s.facility_started.values())/ph,temp_assets=sum(s.temp_used.values())/ph,card_starts=sum(picks.values())/ph,physical_options=os['physical_options']/ph,physical_groups=os['physical_groups']/ph,choices=os['actions']/ph,near_best=os['near_best']/ph,dud=os['dead_phase']/ph,dud0=s.offer_stats[0]['dead_phase']/max(1,s.offer_stats[0]['phases']),no_offered=os['no_offered']/ph,no_project=st['no_project']/ph,idle=st['idle']/max(EPS,st['gross']),
     works_need=s.asset_effect['need_works']/ph,works_fill=s.asset_effect['delivered_works']/max(EPS,s.asset_effect['need_works']),arms_fill=s.asset_effect['delivered_arms']/max(EPS,s.asset_effect['need_arms']),maintenance=st['maint_delivered']/max(EPS,st['maint_need']),kit_trade=sum(s.traded[p] for p in PRODUCTS)/ph,upkeep=s.asset_spend['upkeep']/ph,extra_freight=s.asset_effect['extra_freight_used']/ph,kit_savings=s.asset_effect['kit_savings']/ph,specialized_kits=s.asset_effect['kits_specialized']/ph,extra_storage=s.asset_effect['extra_raw_stored']/ph,extra_raw=sum(s.asset_effect[x] for x in ('irrigation','drilling','oreworks'))/ph,bureau=s.asset_effect['bureau']/ph,institute=s.asset_effect['institute_accelerated']/a,captured_assets=s.asset_loss['captured'],lost_assets=s.asset_loss['abandoned']+s.asset_loss['failed_completion'],
     early0=mean(x['powers'][0] for x in h if x['round']<=8),mid0=mean(x['powers'][0] for x in h if 9<=x['round']<=14),late0=mean(x['powers'][0] for x in h if x['round']>=15) if len(h)>=15 else 0,
     peak_cap=max(x['gross'] for x in s.audit),cap_violation=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit),stock_violation=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS),assets_by_type=json.dumps(s.paid_assets),effects=json.dumps(s.asset_effect),actor0mix=json.dumps(mixes[0]),actor0assets=json.dumps(local[0]),actor0known=json.dumps(sorted(s.known[0])))
    return out
def write(name,rows):
    root=Path(__file__).parent
    with gzip.open(root/(name+'_raw.csv.gz'),'wt',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
    for key in (('mode','shock','rounds','crisis'),('mode','map','shock','rounds','crisis')):
        groups=defaultdict(list)
        for r in rows:groups[tuple(r[k] for k in key)].append(r)
        grouped=[dict(zip(key,g))|dict(n=len(rs))|{k:round(mean(float(r[k]) for r in rs),6) for k in rs[0] if k not in key and k not in ('seed','salt') and isinstance(rs[0][k],(int,float))} for g,rs in sorted(groups.items())]
        with open(root/(name+('_map' if 'map' in key else '_summary')+'.csv'),'w',newline='') as f:
            w=csv.DictWriter(f,fieldnames=list(grouped[0]));w.writeheader();w.writerows(grouped)
def batch(name,jobs):
    print(name,len(jobs),flush=True);rows=[]
    with ProcessPoolExecutor(max_workers=6) as pool:
        for r in pool.map(execute,jobs,chunksize=1):
            rows.append(r)
            if len(rows)%24==0:print(name,len(rows),flush=True)
    write(name,rows);print(name,'done',flush=True)
def jobs(seeds,maps,modes,shocks=('none',),rounds=26,crisis=False,salts=(0,)):
    return [(s,m,k,z,rounds,crisis,ss) for s,m,k,z,ss in cart(seeds,maps,modes,shocks,salts)]
if __name__=='__main__':
    stage=sys.argv[1]
    if stage=='core':batch(stage,jobs(range(3),MAPS,('none','ordinary','G_old','V_old','G','J','V','V_relief','V_bound','V_all')))
    elif stage=='tuning':batch(stage,jobs(range(3,6),('developed','maritime'),('G','V','V_gate','V_practice','V_rare','V_flat','V_five','V_two','V_wide','V_fixed','V_cheap','V_strong','V_weak','V_bias','V_skeptic','V_rd_discount','V_rd_fast','V_single','V_dual','V_one_site','V_three_site','V_upkeep','V_no_fee','V_premium','V_equal','V_combo','V_combo_cheap')))
    elif stage=='bundle':batch(stage,jobs(range(3,6),MAPS,('ordinary','ordinary_bundle','G','G_bundle','J_bundle','V','V_bundle','V_bundle_combo','V_bundle_cheap','V_bundle_low','V_bundle_high','all_bundle')))
    elif stage=='mil':batch(stage,jobs(range(7,10),MAPS,('ordinary_bundle','ordinary_mil','G_bundle','G_mil','V','V_mil','V_bundle','V_bundle_mil','V_combo_mil')))
    elif stage=='services':batch(stage,jobs(range(10,13),MAPS,('V_bundle','V_bundle_mil','V_combo_mil','V_slice','V_slice_direct','V_slice_gate','V_slice_cheap','V_slice_dual','V_slice_single')))
    elif stage=='stress':batch(stage,jobs(range(6,9),('developed','maritime'),('ordinary_bundle','G_bundle','J_bundle','V_bundle','V_combo_mil','V_slice','V_slice_direct'),('none','poor','oil','damage','port','trade')))
    elif stage=='final':batch(stage,jobs(range(10,14),MAPS,('none','ordinary','ordinary_bundle','G_bundle','J_bundle','V','V_bundle','V_bundle_combo','V_slice','V_slice_direct','all_bundle'),crisis=True))
    elif stage=='long':batch(stage,jobs(range(14,17),('duel','developed'),('none','ordinary_bundle','G_bundle','V','V_bundle','V_slice','all_bundle'),rounds=50))
    elif stage=='replay':batch(stage,jobs(range(18,20),('frontier','developed','maritime'),('G_bundle','V','V_bundle','V_slice','V_slice_direct'),salts=(0,1,2)))
