"""Same previous actual agent decisions; change one response then automate.
Do not use final standing to retrospectively grade player choices."""
from case import *
import case as AgentCase
def prefix(z,key,answer):
    d={}
    for rq in z['requests']:
        k=rq['key']
        d[k]=z['answers'][k] if k!=key else answer
        if k==key:return d
    raise ValueError(key)
def get(z,key):return next(q for q in z['requests'] if q['key']==key)
def branch(z,key,alt):
    r=int(key.split('-')[0]);before=AgentCase.ROUNDS
    try:
        AgentCase.ROUNDS=tuple(q for q in before if q<=r)
        old=AgentCase.run(z['case'],z['mode'],prefix(z,key,z['answers'][key]))
        new=AgentCase.run(z['case'],z['mode'],prefix(z,key,alt))
        assert old['status']==new['status']=='finished'
        def pack(x):
            return {k:x[k] for k in ('score','rank','power','readiness','known','assets','sites','history','verified','cap_error','stock_error')}
        return dict(case=z['case'],mode=z['mode'],key=key,original=z['answers'][key],alternative=alt,original_outcome=pack(old),alternative_outcome=pack(new))
    finally:AgentCase.ROUNDS=before
def next_offer(z,key,alt):
    before=AgentCase.ROUNDS
    try:
        old=AgentCase.run(z['case'],z['mode'],prefix(z,key,z['answers'][key]))
        new=AgentCase.run(z['case'],z['mode'],prefix(z,key,alt))
        def pack(x):
            q=x['request'];return dict(key=q['key'],offers=[d['name'] for d in q['state'].get('offers',[])],carried=q['state'].get('carried'),portfolio=q['state'].get('portfolio',[]),temporaries=[(d['kind'],d['design'],d['site']) for d in q.get('menu',[]) if d['temp']])
        return dict(case=z['case'],mode=z['mode'],key=key,original=z['answers'][key],alternative=alt,original_next=pack(old),alternative_next=pack(new))
    finally:AgentCase.ROUNDS=before
def load(n):return json.loads((ROOT/'runs'/n/'outcome.json').read_text())
def main():
    rows=[];draws=[]
    z=load('b_importer_V')
    # Agent held and commissioned precision. Compare direct research at same
    # state, same remaining cash/work; don't assume prior knowledge.
    key='2-order';q=get(z,key);sel=next(x for x in q['menu'] if x['research'] and x['k']==3)
    rows.append(branch(z,key,z['answers'][key]|dict(order=sel['id'],why='counterfactual: learn design instead of commission')))
    # Test menu-ID mismatch separately; no retrospective correction of agent run.
    key='10-order';q=get(z,key);sel=next(x for x in q['menu'] if x['kind']=='repair' and x['site']==33)
    rows.append(branch(z,key,z['answers'][key]|dict(order=sel['id'],why='counterfactual: repair as stated instead of port research')))
    draws.append(next_offer(z,'1-order',z['answers']['1-order']|dict(hold=None)))
    draws.append(next_offer(z,'4-swap',dict(out=None,**{'in':None},why='counterfactual: keep portfolio intact')))
    z=load('c_importer_C');key='7-order';q=get(z,key)
    actual=next(x for x in q['menu'] if x['id']==z['answers'][key]['order'])
    sel=next((x for x in q['menu'] if x['research'] and x['k']==actual['k']),None)
    if sel:rows.append(branch(z,key,z['answers'][key]|dict(order=sel['id'],why='counterfactual: learn modular process instead')))
    draws.append(next_offer(z,'1-order',z['answers']['1-order']|dict(hold=None)))
    z=load('a_importer_G');key='7-order';q=get(z,key)
    sel=next((x for x in q['menu'] if x['kind']=='mobilize'),None)
    if sel:rows.append(branch(z,key,z['answers'][key]|dict(order=sel['id'],why='counterfactual: mobilize instead of learn assembly')))
    # Three additional explicit rationale/selected-ID mismatches.
    for folder,key,kind,item,site in [('b_hub_C','7-order','extract','oil',6),('b_hub_C','9-order','extract','oil',6),('c_hub_G','10-order','facility','terminal',6)]:
        z=load(folder);q=get(z,key)
        sel=next(x for x in q['menu'] if x['kind']==kind and x['item']==item and x['site']==site)
        rows.append(branch(z,key,z['answers'][key]|dict(order=sel['id'],why='counterfactual: enact stated intent not menu-ID error')))
    z=load('a_hub_V')
    draws.append(next_offer(z,'1-order',z['answers']['1-order']|dict(hold=None)))
    draws.append(next_offer(z,'4-swap',dict(out=None,**{'in':None},why='counterfactual: decline swap')))
    (ROOT/'counterfactuals.json').write_text(json.dumps(dict(branches=rows,draws=draws),indent=1))
    for a in rows:print(a['case'],a['mode'],a['key'],a['original_outcome']['score'],a['alternative_outcome']['score'],a['original_outcome']['power'],a['alternative_outcome']['power'])
    for a in draws:print(a['mode'],a['key'],a['original_next']['offers'],a['alternative_next']['offers'])
if __name__=='__main__':main()
