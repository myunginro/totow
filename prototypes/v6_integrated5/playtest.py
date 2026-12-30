"""Run a tested reference bundle, with optional counterfactual controls."""
import argparse,json
import adaptive # adds sibling integrated4 and transitive module paths
from holdout import one
from finalists import SCENARIOS
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--model',choices=list('ABC'),default='A')
    p.add_argument('--seed',type=int,default=711)
    p.add_argument('--map',choices=sorted(SCENARIOS),default='developed')
    p.add_argument('--variant',choices=['full','G','clock','legacy','cut','damage','baseline','marginal'],default='full')
    p.add_argument('--full-trace',action='store_true')
    a=p.parse_args()
    x=one((a.seed,a.map,a.model,a.variant))
    if not a.full_trace:
        x={k:x[k] for k in ('job','roles','clock','crisis','length','winner','scores','roster_error','cap_error','stock_error')}
    print(json.dumps(x,indent=2))
