import json, sys, sim7, collections
ov = json.loads(sys.argv[2]); n=int(sys.argv[1])
params = json.load(open('v7final_0.json'))['params']; params['alden_every'] = 3; params.update(ov)
src = collections.defaultdict(collections.Counter); reg=collections.Counter(); war=collections.Counter()
for i in range(n):
    g = sim7.Game7(80000 + i, params); g.run()
    for p in g.players:
        src[p.focus].update(p.vp_src); reg[p.focus]+=len(g.owned(p.pid)); war[p.focus]+=p.at_war_turns/g.turn
for f in sorted(src):
    print(f, {k: round(v/n,1) for k,v in sorted(src[f].items())}, 'tot', round(sum(src[f].values())/n,1), 'regions', round(reg[f]/n,1), 'war', round(war[f]/n,2))
