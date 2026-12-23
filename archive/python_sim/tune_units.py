import battle, statistics, json
names = list(battle.UNITS)
adj = {u: 1.0 for u in names}
base_cost = {u: battle.cost(u) for u in names}
battle.cost = lambda u: base_cost[u] * adj[u]
hist = []
for it in range(6):
    mx = battle.matrix(90, seed=20 + it)
    avg = {x: statistics.mean(mx[(x, y)] for y in names if y != x) for x in names}
    hist.append({u: (round(base_cost[u] * adj[u], 2), round(avg[u], 2)) for u in names})
    print(it, hist[-1], flush=True)
    for u in names:
        adj[u] *= (max(avg[u], 0.03) / 0.5) ** 0.4
    # renormalize so Conscripts stay at their base cost
    c = adj['Conscripts']
    for u in names: adj[u] /= c
json.dump(dict(final_cost={u: round(base_cost[u] * adj[u], 2) for u in names}, hist=hist), open('unit_tune.json', 'w'), indent=1)
print('final', {u: round(base_cost[u] * adj[u], 2) for u in names})
