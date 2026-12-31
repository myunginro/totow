import json,glob,collections as C,sys
R=C.defaultdict(lambda:C.defaultdict(list)); acts=C.Counter(); ev=C.Counter(); src=C.defaultdict(list); win=[];rounds=[];actr=C.defaultdict(C.Counter); idle=C.defaultdict(list); starts=[]
fs=[f for f in sorted(glob.glob('/private/tmp/claude-501/s/017947861862/scratchpad/play_llm/log3/cpu_7*.jsonl'))]
for f in fs:
    last={};mx=0
    for l in open(f):
        d=json.loads(l)
        if d['t']=='round':
            r=d['r']; mx=max(mx,r['round'])
            last[r.get('pid',r.get('civ'))]=r
            for k in ('vp','gold','works','terr','regions','people','units','devs','rep','deck','issues','rail','forts','seats','hunger'):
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
    w=[x for a,x in v if a]; o=[x for a,x in v if not a]; print('src %-22s win %.1f  rest %.1f'%(k,sum(w)/max(1,len(w)),sum(o)/max(1,len(o))))
print(acts.most_common(70))

W=C.defaultdict(lambda:C.defaultdict(list)); H=C.defaultdict(list); ev=C.Counter(); taken=C.Counter(); wars=0; played=C.Counter(); held=C.Counter()
for f in fs:
    hands={}; own={}
    for l in open(f):
        d=json.loads(l)
        if d['t']=='world':
            n=d['nations']
            W['home free/nation'][d['round']].append(d['home']/n); W['touching a rival %'][d['round']].append(100*d['touch']/n)
            W['cities taken %'][d['round']].append(100*sum(v>=0 for v in d['cities'].values())/max(1,len(d['cities'])))
        elif d['t']=='hand': H[d['round']].append(d['hand']); hands[d['pid']]=d['hand']
        elif d['t']=='plan':
            pl=C.Counter(o['args'].get('card') for o in d['orders'] or [] if o['kind']=='play')
            for c in hands.get(d['pid'],[]):
                if c[:2]=='C:':
                    held[c]+=1
                    if pl[c]>0: played[c]+=1; pl[c]-=1
        elif d['t']=='event':
            e=d['e']; t=e.get('text','')
            for w in ('Homesteaders take','Settlers take','Colonists take','reaches ','annexes','takes ','occup','Claim','lays rail','raises a Fort','come to nothing'):
                if w in t: ev[w]+=1
            if e.get('kind')=='battle': ev['battle '+('nations' if isinstance(e.get('to'),(int,float)) and e.get('to')>=0 else 'other')]+=1
for k in W: print('%-20s'%k,' '.join('%5.1f'%(sum(W[k][t])/len(W[k][t])) for t in sorted(W[k])))
print('no region card %   ',' '.join('%5.0f'%(100*sum(not any(c[:2]=='R:' for c in h) for h in H[t])/len(H[t])) for t in sorted(H)))
print('events',ev.most_common())
print('court cards played when held: all %.2f'%(sum(played.values())/max(1,sum(held.values()))),[(c[2:],n,round(played[c]/n,2)) for c,n in held.most_common(45)])
