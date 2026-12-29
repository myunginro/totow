from sweep import *
def main():
    modes=[]
    for a,o in product(('A2','G'),('stock','dual','split')):
        k=f'{a}_elastic_{o}_foundation';MODES[k]=config_rule(a,'elastic',o,foundation=True,route_projects=True,trade_stock=True);modes.append(k)
    with ProcessPoolExecutor(max_workers=4) as pool:
        batch(pool,'dual',[(s,m,k,False,False,False) for s,m,k in product(range(10,14),MAPS,modes)],['mode'])
if __name__=='__main__':main()
