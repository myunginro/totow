"""Export bounded decision snapshots and replay the agent's preferences on the
same real engine. Nonchosen decisions still use the common heuristic."""
from experiments import *
ROOT=Path(__file__).parent
CASES={'a':'A2_fix','b':'J','c':'V'}
def run(m,choices=None,shock='oil',trace=True):
    c=minimal_config(12,4,4,'corridor',True,roles=('industrial','fortress','maneuver','commercial'),fixed=True,rounds=26)
    s=LabGame(c,make_hex_world(c),MODES[m],shock,trace)
    if choices:s.manual={(0,int(r)):v for r,v in choices.items()}
    h,s,cr=run_reference(c,s.w,s)
    return h,s
def generate():
    for key,m in CASES.items():
        h,s=run(m)
        ds=[d for d in s.decision if d['round'] in (8,10,15)]
        (ROOT/f'case_{key}_reference.json').write_text(json.dumps(ds,indent=2))
        for d in ds:
            d.pop('selected')
            for opt in d['options']:opt.pop('value',None)
        (ROOT/f'case_{key}.json').write_text(json.dumps(ds,indent=2))
def replay():
    for key,m in CASES.items():
        f=ROOT/f'case_{key}_choices.json'
        if not f.exists():continue
        choices=json.loads(f.read_text())
        # Only checkpoint 8 is replayed. Subsequent snapshots diverge after
        # intervention; cannot apply choices from the old timeline blindly.
        h,s=run(m,{'8':choices.get('8',[])})
        h0,s0=run(m)
        report=dict(model=m,original=h0[-1]['scores'][0],intervention=h[-1]['scores'][0],original_power=h0[9]['powers'][0],intervention_power=h[9]['powers'][0],original_actions=next(d['selected'] for d in s0.decision if d['round']==8),intervention_actions=next(d['selected'] for d in s.decision if d['round']==8))
        (ROOT/f'case_{key}_replay.json').write_text(json.dumps(report,indent=2))
        print(key,report['original'],report['intervention'])
if __name__=='__main__':
    replay() if '--replay' in sys.argv else generate()
