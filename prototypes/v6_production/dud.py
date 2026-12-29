"""Directed opening stress: actor 0 has no operating factories; compare access
and useful capacity spending rather than auto-rewarding cards."""
from sweep import *
for cap in ('hard','elastic'):
    for out in ('none','stock','split'):
        for hand in ('base','adapt','large'):
            MODES[f'A2_{cap}_{out}_{hand}']=config_rule('A2',cap,out,hand=5 if hand=='large' else 3,hand_fix='adapt' if hand=='adapt' else 'none')
    for out in ('none','stock','split'):
        MODES[f'G_{cap}_{out}_base']=config_rule('G',cap,out)
def execute_dud(job):
    seed,m,mode,poor=job
    a,w,t,f=MAPS[m];roles=('industrial',)+tuple(ROLES[(seed+i)%len(ROLES)] for i in range(1,a));c=minimal_config(seed,a,w,t,f,roles,fixed=True)
    ww=make_hex_world(c)
    if poor:
        # Remove physical assets, not abstract points. Basic resource and
        # population remain. No extra cards/capacity/cash gifted.
        for t in E.owner_sites(ww,0):t.factories=0;t.pending=0;t.recipes={};t.timer=0
    s=Trial(c,ww,MODES[mode]);h,s,cr=run_reference(c,ww,s);st=s.stats_by[0];ph=max(1,st['phase'])
    return dict(seed=seed,map=m,mode=mode,poor=poor,score=h[-1]['scores'][0],early_output=mean(x['powers'][0] for x in h[:8]),
      output=mean(x['powers'][0] for x in h),dud=st['no_specialist']/ph,dud_after=st['no_specialist_after']/ph,available=st['available_specialist']/max(1,st['hand_slots']),adapted=st['adapted']/ph,
      idle=st['idle']/max(EPS,st['gross']),no_project=st['no_project']/ph,all_idle=st['all_idle']/ph,starts=st['card_started']/ph,stock=st['stock_produced']/ph,credits=st['credits']/ph)
def main():
    modes=['A2_elastic_none_base','A2_elastic_stock_base','A2_elastic_stock_adapt','A2_elastic_stock_large','A2_elastic_split_base','A2_elastic_split_adapt','A2_hard_none_base','A2_hard_stock_base','A2_hard_stock_adapt','A2_hard_stock_large','A2_hard_split_base','A2_hard_split_adapt','G_hard_stock_base','G_elastic_stock_base']
    with ProcessPoolExecutor(max_workers=4) as pool:
        rows=list(pool.map(execute_dud,product(range(4),('frontier','developed'),modes,(False,True)),chunksize=3));write('dud_raw.csv',rows);summary(rows,['mode','poor'],'dud_summary.csv');print('dud',len(rows),flush=True)
if __name__=='__main__':main()
