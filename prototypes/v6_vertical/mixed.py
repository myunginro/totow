from experiments import *
def run(job):
    seed,topo,pair,flip=job
    a,b=pair
    c=minimal_config(seed,2,4 if topo=='corridor' else 3,topo,topo=='corridor',roles=('industrial','maneuver'),fixed=False,rounds=26)
    rs=(MODES[b],MODES[a]) if flip else (MODES[a],MODES[b])
    s=VerticalGame(c,make_hex_world(c),rs);h,s,cr=run_reference(c,s.w,s)
    aa,bb=h[-1]['scores'];margin=bb-aa if flip else aa-bb
    return dict(seed=seed,map=topo,mode=a+' vs '+b,shock='none',rounds=26,crisis=True,flip=flip,margin=margin,win=1 if margin>EPS else .5 if abs(margin)<EPS else 0,battles=s.stats['battles'],captures=s.stats['captures'],assets=sum(s.paid_assets.values()),played=len(h))
if __name__=='__main__':
    jobs=list(cart(range(20,24),('continental','corridor'),(('V_slice','G_bundle'),('V_slice','J_bundle'),('V_slice','ordinary_bundle'),('V_bundle','V_slice'),('V_slice_direct','V_slice')),(False,True)))
    with ProcessPoolExecutor(max_workers=6) as p:rows=list(p.map(run,jobs))
    write('mixed',rows);print('mixed',len(rows),flush=True)
