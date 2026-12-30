"""Same cases, all national decisions automated, no agent traces consumed."""
from case import *
def baseline(case,mode):
    seed,rot,mapname,shock=CASES[case];n,width,topo,dev=F.SCENARIOS[mapname]
    N.JOB=('control',seed,mapname,MODES[mode],'',False,'physical',shock,0,'balanced',16,False,rot,'focused','native')
    c=minimal_config(seed,n,width,topo,dev,tuple(ROLES[(seed+i)%len(ROLES)] for i in range(n)),fixed=True,rounds=16,slots=1)
    ru=tuple(replace(F.MODES[MODES[mode] if i==0 else 'G_continuous'],composition=True,rd_period=1) for i in range(n))
    s=N.Nations(c,make_hex_world(c),ru,mapname,'physical',shock)
    h,s,_=run_reference(c,s.w,s)
    cap=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit)
    stock=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS)
    assert max(cap,stock)<1e-6
    return dict(case=case,mode=mode,score=rnd(h[-1]['scores'][0]),rank=1+sum(z>h[-1]['scores'][0] for z in h[-1]['scores']),power=rnd(mean(z['powers'][0] for z in h)),readiness=rnd(mean(z['operational'][0] for z in h)),known=[CAT[k].name for k in sorted(s.known[0])],sites=h[-1]['sites'][0],assets={str(t.id):sorted(s.installations[t.id]) for t in E.owner_sites(s.w,0) if s.installations[t.id]},selected=[y for y in s.selected if y['i']==0],history=[dict(r=z['round'],score=rnd(z['scores'][0]),power=rnd(z['powers'][0]),readiness=rnd(z['operational'][0]),sites=z['sites'][0]) for z in h],cap_error=cap,stock_error=stock)
if __name__=='__main__':
    rows=[baseline(c,m) for c in CASES for m in MODES]
    (ROOT/'controls.json').write_text(json.dumps(rows,indent=1))
    for z in rows:print(z['case'],z['mode'],z['score'],z['power'],z['readiness'],z['known'])
