"""Seat-swapped finalists with and without preference for deferred payment."""
from refinements import *
from stress import long
EXTRA={
 'C_neutral_special':replace(ADD['C_living_upgrade'],smoothing_value=0.),
 'C_neutral_fullcost':replace(ADD['C_living_upgrade'],smoothing_value=0.,efficiency=1.),
 'B_neutral_staged':replace(ADD['B_staged'],smoothing_value=0.),
}
MODES.update(ADD);MODES.update(EXTRA)
def duel(job):
    seed,other,swap,developed=job
    mode='C_living_upgrade'
    modes=(other,mode) if swap else (mode,other)
    c=minimal_config(seed,2,3,'continental',developed,roles=('mixed','mixed'),fixed=True)
    w=make_hex_world(c);s=CardGame(c,w,[MODES[k] for k in modes]);h,s,cr=run_reference(c,w,s)
    i=modes.index(mode);j=1-i;scores=h[-1]['scores'];d=s.decks[i];e=s.decks[j]
    advanced=lambda actor:sum(k>=12 for _,a,k,_,_,_ in s.play_trace if a==actor)
    return dict(seed=seed,other=other,swap=swap,developed=developed,margin=scores[i]-scores[j],
      win=float(scores[i]>scores[j])+0.5*float(abs(scores[i]-scores[j])<EPS),
      starts=d.stats['started'],other_starts=e.stats['started'],advanced=advanced(i),other_advanced=advanced(j),
      battles=s.stats['battles'])
def neutral(job):
    seed,m,mode=job
    a,w,t,f=MAPS[m];c=minimal_config(seed,a,w,t,f,role_for(seed,a),fixed=True)
    ww=make_hex_world(c);s=CardGame(c,ww,MODES[mode]);h,s,cr=run_reference(c,ww,s)
    z,_=result(h,s,cr,seed,m,mode);z['advanced_starts']=sum(k>=12 for _,_,k,_,_,_ in s.play_trace)/(a*(len(h)-1))
    return z
def main():
    with ProcessPoolExecutor(max_workers=4) as pool:
        rows=list(pool.map(duel,product(range(6),('A_advanced','B_advanced','F_advanced'),(False,True),(False,True)),chunksize=3))
        write('finalist_raw.csv',rows);summary(rows,['other','developed'],'finalist_summary.csv');print('duels',len(rows),flush=True)
        rows=list(pool.map(neutral,product(range(6),('duel','frontier'),tuple(EXTRA)+('C_living_upgrade','A_advanced','B_advanced')),chunksize=3))
        write('neutral_raw.csv',rows);summary(rows,['mode'],'neutral_summary.csv');print('neutral',len(rows),flush=True)
        rows=list(pool.map(long,[(seed,m,mode,'exploit',True) for seed,m,mode in product(range(4),('duel','developed'),('C_living_upgrade','C_neutral_special','A_advanced','B_advanced','F_advanced'))],chunksize=2))
        write('advanced_long_raw.csv',rows);summary(rows,['mode'],'advanced_long_summary.csv');print('advanced long',len(rows),flush=True)
if __name__=='__main__':main()
