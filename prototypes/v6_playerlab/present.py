"""Project-first decision packet: same options, nested by intention then site.
No heuristic ranking, no hidden future info. Counts are not click estimates.
"""
from play import *
from collections import defaultdict
def group(snap):
    groups={}
    for o in snap['options']:
        # A specialist bundle is an alternative to the underlying project,
        # not an unrelated top-level menu. Standalone specialists remain distinct.
        kind,item=o['kind'],o['item']
        if kind=='facility':
            p=item.split('|')
            if len(p)==3:kind,item=p[1:]
            else:kind,item='specialize',p[0]
        if kind=='research-cap':kind,item='research',''
        key=(kind,item)
        groups.setdefault(key,defaultdict(list))[o['target']].append(o)
    return [dict(kind=k,item=i,sites=[dict(target=t,variants=v) for t,v in sorted(g.items())]) for (k,i),g in sorted(groups.items())]
def report():
    rows=[]
    for case in ('land','sea'):
        for mode in MODE:
            choices={int(k):v for k,v in json.loads((ROOT/(case+'_'+mode+'.json')).read_text()).items()}
            for r in CHECKPOINTS:
                snap=run(case,mode,{k:v for k,v in choices.items() if k<r},r)
                g=group(snap)
                assert sum(len(t['variants']) for h in g for t in h['sites'])==len(snap['options'])
                cards=snap['temporary']+snap['contracts']
                rows.append(dict(scenario=case,mode=mode,round=r,raw=len(snap['options']),project_groups=len(g),site_groups=sum(len(h['sites']) for h in g),rd_options=sum(o['kind']=='research-cap' for o in snap['options']),empty_cards=';'.join(c for c in cards if not any(o['card']==c for o in snap['options']))))
                if case=='land' and mode=='H' and r==9:
                    packet={k:v for k,v in snap.items() if k!='options'};packet['projects']=g
                    (ROOT/'grouped_example.json').write_text(json.dumps(packet,indent=1))
    with open(ROOT/'menu_counts.csv','w',newline='') as f:w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
    print('raw',min(x['raw'] for x in rows),max(x['raw'] for x in rows),'project groups',min(x['project_groups'] for x in rows),max(x['project_groups'] for x in rows))
if __name__=='__main__':report()
