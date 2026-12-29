from production import *
from concurrent.futures import ProcessPoolExecutor
from itertools import product
import csv,math
MAPS={'duel':(2,3,'continental',True),'frontier':(3,3,'continental',False),'developed':(4,4,'corridor',True),'maritime':(6,3,'island',False)}
def write(name,rows):
    with open(Path(__file__).parent/name,'w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def summary(rows,keys,name):
    buckets=defaultdict(list)
    for a in rows:buckets[tuple(a[k] for k in keys)].append(a)
    write(name,[dict(zip(keys,k))|dict(runs=len(v))|{q:round(mean(z[q] for z in v),5) for q in v[0] if q not in keys and q!='seed' and isinstance(v[0][q],(float,int))} for k,v in sorted(buckets.items())])
class Trial(ProductionGame):
    def __init__(self,c,w,rules,shock=False):
        super().__init__(c,w,rules);self.shock=shock;self.orig={}
    def tick(self,r):
        super().tick(r)
        if self.shock and r==9:
            self.orig={t.id:t.extraction['oil'] for t in self.w.sites if t.home==0}
            for j in self.orig:self.w.sites[j].extraction['oil']=0.
        if self.shock and r==15:
            for j,v in self.orig.items():self.w.sites[j].extraction['oil']=max(v,self.w.sites[j].extraction['oil'])
def config_rule(arch='G',cap='elastic',out='stock',**kw):
    return ProductionRules(arch,cap,output=out,major_only=True,implicit_retrofit=True,**kw)
MODES={'baseline':ProductionRules('none','generic','free',False,output='none',retrofit=False)}
for a,c,o in product(('A2','C2','G'),('generic','elastic','soft'),('none','flow','stock','split')):
    MODES[f'{a}_{c}_{o}']=config_rule(a,c,o)
for c in ('generic','elastic','soft','hard'):
    for o in ('stock','split'):
        MODES[f'A2_{c}_{o}_adapt']=config_rule('A2',c,o,hand_fix='adapt')
        MODES[f'A2_{c}_{o}_hand5']=config_rule('A2',c,o,hand=5)
for a in ('A2','G'):
    for o in ('stock','split'):
        MODES[f'{a}_elastic_{o}_priority']=config_rule(a,'elastic',o,priority=.15)
        MODES[f'{a}_elastic_{o}_trade']=config_rule(a,'elastic',o,trade_stock=True)
        MODES[f'{a}_elastic_{o}_civil']=config_rule(a,'elastic',o,civil=True)
        MODES[f'{a}_elastic_{o}_big']=config_rule(a,'elastic',o,buffer=2.)
        MODES[f'{a}_elastic_{o}_small']=config_rule(a,'elastic',o,buffer=.5)
        MODES[f'{a}_elastic_{o}_no_maint']=config_rule(a,'elastic',o,maintenance=False)
MODES['G_hard_none']=config_rule('G','hard','none')
MODES['G_hard_stock']=config_rule('G','hard','stock')
MODES['G_hard_split']=config_rule('G','hard','split')
def execute(job):
    seed,m,mode,shock,long,crisis=job
    a,w,t,f=MAPS[m];roles=tuple(ROLES[(seed+i)%len(ROLES)] for i in range(a));c=minimal_config(seed,a,w,t,f,roles,fixed=not crisis,rounds=50 if long else 26)
    ru=MODES[mode]
    if long and ru.architecture!='none':ru=replace(ru,rd_cost=.6,rd_time=1,rd_period=1,upgrade=True,policy='exploit',rd_bias=.6)
    s=Trial(c,make_hex_world(c),ru,shock);h,s,cr=run_reference(c,s.w,s);st=sum(s.stats_by,Counter());ph=max(1,st['phase']);gross=max(EPS,st['gross']);scores=h[-1]['scores'];stocks=sum(sum(b.values()) for b in s.bins.values())
    z=dict(seed=seed,map=m,mode=mode,shock=shock,long=long,crisis=crisis,actors=a,rounds=len(h),score=mean(scores),output=mean(mean(x['powers']) for x in h),operational=mean(mean(x['operational']) for x in h),trade=mean(x['trade']/a for x in h),will=mean(h[-1]['will']),battles=s.stats['battles'],captures=s.stats['captures'],settled=s.stats['settled'],
      card_starts=st['card_started']/ph,available=st['available_specialist']/max(1,st['hand_slots']),dud=st['no_specialist']/ph,dud_after=st['no_specialist_after']/ph,adapted=st['adapted']/ph,no_project=st['no_project']/ph,all_idle=st['all_idle']/ph,
      idle=st['idle']/gross,idle_before_buffer=st['idle_before_buffer']/gross,buffer_spend=st['manufacturing_paid']/gross,typed_idle=st['typed_idle']/max(EPS,st['typed_total']),blocked=st['blocked_sector']/ph,options=st['options']/ph,
      production=sum(s.manufactured.values())/ph,stock_produced=st['stock_produced']/ph,used=sum(s.consumed.values())/ph,stock_credit=st['credits']/ph,stock_end=stocks/a,loss=sum(s.discarded.values())/ph,utilization=sum(s.consumed.values())/max(EPS,sum(s.manufactured.values())),trade_kit=sum(s.traded[p] for p in PRODUCTS)/ph,routed=s.costs['routed']/ph,yards=len(s.yards)/a,civil=st['civil_delivered']/ph,
      maint_need=st['maint_need']/max(1,a*len(h)),maint_fill=st['maint_delivered']/max(EPS,st['maint_need']),maint_spend=st['maint_spent']/gross,maint_rebate=st['maint_rebate']/gross,
      peak_cap=max(x['gross'] for x in s.audit),peak_power=max(max(x['powers']) for x in h),growth=mean(scores)/max(.1,mean(h[len(h)//2-1]['scores'])),cap_violation=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit),stock_violation=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS),
      declared=int(bool(cr.declarations)),pre=mean(x['powers'][0] for x in h if x['round']<=8),during=mean(x['powers'][0] for x in h if 9<=x['round']<=14),post=mean(x['powers'][0] for x in h if 15<=x['round']))
    return z
def batch(pool,name,jobs,keys):
    rows=list(pool.map(execute,jobs,chunksize=3));write(name+'_raw.csv',rows);summary(rows,keys,name+'_summary.csv');summary(rows,keys+['map'],name+'_map.csv');print(name,len(rows),flush=True)
def main():
    import argparse
    p=argparse.ArgumentParser();p.add_argument('--stage',choices=('core','refine','stress','all'),default='all');args=p.parse_args()
    with ProcessPoolExecutor(max_workers=4) as pool:
        if args.stage in ('core','all'):
            core=['baseline']+[f'{a}_{c}_{o}' for a,c,o in product(('A2','C2','G'),('generic','elastic','soft'),('none','flow','stock','split'))]
            batch(pool,'core',[(s,m,k,False,False,False) for s,m,k in product(range(4),MAPS,core)],['mode'])
        if args.stage in ('refine','all'):
            modes=['baseline','A2_elastic_stock','A2_elastic_split','G_elastic_stock','G_elastic_split','A2_generic_stock','A2_soft_stock','G_hard_none','G_hard_stock','G_hard_split']+[k for k in MODES if k.endswith(('_adapt','_hand5','_priority','_trade','_civil','_big','_small','_no_maint'))]
            batch(pool,'refine',[(s,m,k,False,False,False) for s,m,k in product(range(3),('frontier','developed'),modes)],['mode'])
        if args.stage in ('stress','all'):
            modes=['baseline','A2_elastic_none','A2_elastic_stock','A2_elastic_split','A2_elastic_stock_adapt','A2_elastic_stock_hand5','C2_elastic_stock','G_elastic_none','G_elastic_flow','G_elastic_stock','G_elastic_split','G_elastic_split_trade','G_elastic_stock_civil']
            batch(pool,'shock',[(s,'developed',k,z,False,False) for s,k,z in product(range(4),modes,(False,True))],['mode','shock'])
            batch(pool,'long',[(s,m,k,False,True,False) for s,m,k in product(range(3),('duel','developed'),modes)],['mode'])
            batch(pool,'holdout',[(s,m,k,False,False,False) for s,m,k in product(range(10,13),MAPS,modes)],['mode'])
if __name__=='__main__':main()
