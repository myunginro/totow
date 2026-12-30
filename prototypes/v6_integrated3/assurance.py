from reliability import *
def one(j):
    seed,mp,m,assurance=j;n=F.SCENARIOS[mp][0]
    s=build(seed,mp,['A']*n,seed%4,'none',rounds=26,cls=Reliability,
            model=m,assurance=assurance,roster=True,politics=True,firm=True,unified=True,
            compact=True)
    s.c=replace(s.c,end_mode='crisis')
    R.FinalCrisis=Collective if m=='B' else Scheduled if m=='C' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h)
    return dict(job=j,history=h,facts=s.facts,scores=z['scores'],winner=winner(z['scores']),length=len(h),
      stats=dict(s.stats),compacts=s.compact_trace,compact_ids=s.compact_ids,delivery=s.delivery_rows,assurance=s.assurance_rows,trial=s.provisional,
      firm_log=s.firm_log,contracts=[vars(x) for x in s.contracts],
      roster_error=s.roster_audit(),cap_error=z['cap_error'],stock_error=z['stock_error'])
if __name__=='__main__':
    js=[(seed,mp,m,a) for seed,mp in ((651,'developed'),(652,'island_asym'),(653,'maritime'),(654,'eight')) for m in ('A','B','C') for a in ('priority','certified','trial')]
    p=Path(__file__).parent
    with (p/'assurance.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
      for n,x in enumerate(pool.map(one,js),1):
        f.write(json.dumps(x)+'\n');f.flush();print(n,len(js),x['job'],flush=True)
