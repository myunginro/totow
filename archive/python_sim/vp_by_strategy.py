import json,sys,os,collections
sys.path.insert(0,'/home/claude/kleinstaaten'); os.chdir('/home/claude/kleinstaaten')
import sim8
n=int(sys.argv[1]); seats=int(sys.argv[2]); pf=sys.argv[3]
p=json.load(open('v7final_0.json'))['params']; p.update(json.load(open(pf))); p['n_seats']=seats
S=collections.defaultdict(collections.Counter); N=collections.Counter(); W=collections.Counter()
for i in range(n):
    g=sim8.Game8(9000+i,p); g.run()
    w=max(g.players,key=lambda q:(q.vp,len(g.owned(q.pid))))
    W[w.focus]+=1
    for q in g.players:
        N[q.focus]+=1
        for k,v in q.vp_src.items():
            if not k.startswith('aw:'): S[q.focus][k]+=v
        S[q.focus]['TOTAL']+=q.vp
keys=sorted({k for f in S for k in S[f]})
print('src'.ljust(10),' '.join(f.rjust(8) for f in sorted(S)))
for k in keys: print(k[:10].ljust(10),' '.join(f'{S[f][k]/N[f]:8.1f}' for f in sorted(S)))
print('win rate*', {f: round(W[f]/N[f]*seats/4,2) for f in sorted(N)})
