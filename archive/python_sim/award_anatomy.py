import json,sys,os,collections,statistics
sys.path.insert(0,'/home/claude/kleinstaaten'); os.chdir('/home/claude/kleinstaaten')
import sim8
n=int(sys.argv[1]); seats=int(sys.argv[2]); seed0=int(sys.argv[3]); pf=sys.argv[4]; extra=json.loads(sys.argv[5]) if len(sys.argv)>5 else {}
p=json.load(open('v7final_0.json'))['params']; p.update(json.load(open(pf))); p['n_seats']=seats; p.update(extra)
R=dict(win=[],avg=[],margin=[],second=[],src=collections.defaultdict(list),srcw=collections.defaultdict(list),
       aw_focus=collections.Counter(),aw_n=collections.Counter(),aw_scorers=[],winner_aws=[],aw_by_name=collections.Counter(),aw_name_n=collections.Counter(),focus_n=collections.Counter())
for i in range(n):
    g=sim8.Game8(seed0+i,p); g.run()
    rank=sorted(g.players,key=lambda q:(q.vp,len(g.owned(q.pid))),reverse=True)
    w=rank[0]; R['win'].append(w.vp); R['second'].append(rank[1].vp); R['margin'].append(w.vp-rank[1].vp)
    R['avg'].append(statistics.mean(q.vp for q in g.players))
    keys=set(k for q in g.players for k in q.vp_src if not k.startswith('aw:'))
    for q in g.players:
        R['focus_n'][q.focus]+=1
        for k in keys: R['src'][k].append(q.vp_src.get(k,0))
        for k,v in q.vp_src.items():
            if k.startswith('aw:') and v>0: R['aw_focus'][q.focus]+=v; R['aw_by_name'][k[3:]]+=v
    for k in keys: R['srcw'][k].append(w.vp_src.get(k,0))
    R['aw_scorers'].append(sum(1 for q in g.players if q.vp_src.get('Awards',0)>0))
    R['winner_aws'].append(sum(1 for k,v in w.vp_src.items() if k.startswith('aw:') and v>0))
    for a in getattr(g,'award_set',[]): R['aw_name_n'][a]+=1
m=lambda x: round(statistics.mean(x),1) if x else 0
print(json.dumps(dict(seats=seats,n=n,win=m(R['win']),win_range=[min(R['win']),max(R['win'])],second=m(R['second']),avg=m(R['avg']),margin=m(R['margin']),
  src={k:(m(R['src'][k]),m(R['srcw'][k])) for k in sorted(R['src'])},
  award_vp_per_player_by_focus={f:round(R['aw_focus'][f]/R['focus_n'][f],2) for f in R['focus_n']},
  award_vp_per_game_by_name={a:round(R['aw_by_name'][a]/R['aw_name_n'][a],1) for a in R['aw_name_n']},
  players_scoring_awards=m(R['aw_scorers']),winner_awards=m(R['winner_aws']))))
