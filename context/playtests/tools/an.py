import json,glob,collections as C,sys
R=C.defaultdict(lambda:C.defaultdict(list)); acts=C.Counter(); ev=C.Counter(); src=C.defaultdict(list); win=[];rounds=[];actr=C.defaultdict(C.Counter); idle=C.defaultdict(list); starts=[]
fs=[f for f in sorted(glob.glob('/private/tmp/claude-501/s/017947861862/scratchpad/play_llm/log/cpu_7*.jsonl'))]
for f in fs:
    last={};mx=0
    for l in open(f):
        d=json.loads(l)
        if d['t']=='round':
            r=d['r']; mx=max(mx,r['round'])
            last[r.get('pid',r.get('civ'))]=r
            for k in ('vp','gold','works','terr','regions','people','units','devs','rep','deck','issues'):
                if k in r: R[k][r['round']].append(r[k] if not isinstance(r[k],(list,dict)) else (len(r[k]) if isinstance(r[k],list) else sum(r[k].values())))
            for g,v in r['stock'].items(): R[g][r['round']].append(v)
        elif d['t']=='plan':
            for o in d.get('orders') or []:
                k=o.get('kind',o.get('k','?')) if isinstance(o,dict) else str(o[0]); a=(o.get('args') if isinstance(o,dict) else (o[1] if len(o)>1 else {})) or {}
                nm=k+(':'+str(a.get('action')) if k=='play' and isinstance(a,dict) else '')
                if nm=='play:card' : nm='card '+str(a.get('card'))
                acts[nm]+=1; actr[nm][d.get('round')]+=1
    fin=sorted(last.values(),key=lambda r:-r['vp']); win.append(fin[0]['vp']); rounds.append(mx)
    for i,r in enumerate(fin):
        for k,v in r['src'].items(): src[k].append((i==0,v))
print(len(fs),'games; winners',win,'rounds',rounds)
for k in R: print('%-10s'%k,' '.join('%5.1f'%(sum(R[k][t])/len(R[k][t])) for t in sorted(R[k])))
for k,v in src.items():
    w=[x for a,x in v if a]; o=[x for a,x in v if not a]; print('src %-22s win %.1f  rest %.1f'%(k,sum(w)/len(w),sum(o)/max(1,len(o))))
print(acts.most_common(70))
