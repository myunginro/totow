import battle, statistics, json
WORKS = dict(Levy=0.5, Conscripts=4, Jager=2.5, Grenadiers=6, Cuirassiers=4, Uhlans=1.5, Artillery=2.5, Landship=15)
battle.cost = lambda u: WORKS[u]
names = list(battle.UNITS)
mx = battle.matrix(150, seed=99)
avg = {x: round(statistics.mean(mx[(x, y)] for y in names if y != x), 2) for x in names}
print('AVG', avg)
print('RANGE', min(mx.values()), max(mx.values()))
for x in names:
    print(f'{x:12s}' + ' '.join(f'{mx.get((x, y), 0.5):5.2f}' for y in names))
mix = battle.outcome_mix(3000)
print('MIX', mix)
sc = battle.size_curve(1500)
print('SIZE', sc)
sm = battle.stance_matrix(600)
json.dump(dict(works=WORKS, avg=avg, matrix={f'{a}|{b}': v for (a, b), v in mx.items()}, mix=mix, size=sc,
               stance={f'{a}|{b}': v for (a, b), v in sm.items()}, K=battle.K), open('battle_final.json', 'w'), indent=1)
print('STANCE')
for sa in battle.STANCES:
    print(f'{sa:16s}', ' '.join(f'{sm[(sa, sd)]:.2f}' for sd in battle.STANCES))
print('done')
