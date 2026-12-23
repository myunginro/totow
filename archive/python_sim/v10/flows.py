"""Resource flow audit: python -m v7.flows N SEATS [params] [seed0]
Per good, per nation-round: produced, looted, used by passive demand, spent on development and deliveries,
exported, spoiled, and demand that went unmet; plus average clearing price."""
import sys, json, collections, os
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from v10.game import Game
from v10.data import PRICE


def one(a):
    seed, n, params = a
    pr = dict(params); pr['n_seats'] = n
    g = Game(seed, pr)
    prices = collections.defaultdict(list)
    orig = g.market_clear
    def mc():
        orig()
        for gd, v in g.clearing.items(): prices[gd].append(v)
    g.market_clear = mc
    g.run()
    return dict(g.stats), {k: sum(v) / len(v) for k, v in prices.items()}


if __name__ == '__main__':
    N, n = int(sys.argv[1]), int(sys.argv[2])
    params = json.loads(sys.argv[3]) if len(sys.argv) > 3 else {}
    s0 = int(sys.argv[4]) if len(sys.argv) > 4 else 6000
    with Pool(2) as pool: res = pool.map(one, [(s0 + i, n, params) for i in range(N)])
    S = collections.Counter(); P = collections.defaultdict(list)
    for s, pr in res:
        S.update(s)
        for k, v in pr.items(): P[k].append(v)
    nr = N * n * 18
    cols = ('in', 'loot', 'use', 'dev', 'deliver', 'export', 'spoil', 'lack', 'wanted')
    print('per nation-round        ' + ''.join(f'{c:>8s}' for c in cols) + '   price(base)')
    for gd in sorted(PRICE):
        row = [S[f'{c}_{gd}'] / nr for c in cols[:-1]] + [S[f'wanted_{gd}'] / (N * 18)]
        pr = sum(P[gd]) / len(P[gd]) if P[gd] else 0
        print(f'{gd:22s}  ' + ''.join(f'{x:8.2f}' for x in row) + f'   {pr:4.1f} ({PRICE[gd]})')
    print('export gold per nation-round %.2f, exports %.2f, shocks per game %.1f' % (S['export_gold'] / nr, S['exports'] / nr, S['market_shock'] / N))
