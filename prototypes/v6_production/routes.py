from sweep import *
for a,o in product(('A2','G'),('stock','split')):
    MODES[f'{a}_elastic_{o}_route']=config_rule(a,'elastic',o,route_projects=True)
    MODES[f'{a}_elastic_{o}_route_trade']=config_rule(a,'elastic',o,route_projects=True,trade_stock=True)
    MODES[f'{a}_elastic_{o}_route_adapt']=config_rule(a,'elastic',o,route_projects=True,hand_fix='adapt' if a=='A2' else 'none',civil=True)
def main():
    modes=['baseline','A2_elastic_stock','G_elastic_stock','A2_elastic_split','G_elastic_split']+[k for k in MODES if '_route' in k]
    with ProcessPoolExecutor(max_workers=4) as pool:
        batch(pool,'routes',[(s,m,k,False,False,False) for s,m,k in product(range(4),('developed','maritime'),modes)],['mode'])
if __name__=='__main__':main()
