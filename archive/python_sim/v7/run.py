"""Batch runner: python -m v7.run N SEATS [params-json] [seed0]"""
import sys, json, collections, statistics, os, time
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from v7.game import Game


def one(args):
    seed, n, params = args
    pr = dict(params); pr['n_seats'] = n
    g = Game(seed, pr).run()
    ps = sorted(g.players, key=lambda p: -p.vp)
    rows = [dict(civ=p.civ, plan=p.plan, sec=p.secondary, focus=p.focus, strain=p.strain, vp=p.vp, src=dict(p.vp_src), regions=len(g.owned(p.pid)), four=p.first_four,
                 issues=p.issue_log, enh=sum(len(r['enh']) for r in g.owned(p.pid)), covert=p.covert_log['wins'],
                 win=p is ps[0]) for p in g.players]
    return dict(rows=rows, stats=dict(g.stats), margin=ps[0].vp - ps[1].vp, n=n)


def summarise(res):
    S = collections.Counter(); rows = []
    for r in res:
        S.update(r['stats']); rows += r['rows']
    G = len(res); n = res[0]['n']
    print(f'games {G} seats {n}')
    win = [r for r in rows if r['win']]
    print('winner VP mean %.1f  all VP mean %.1f  close (<=3) %.0f%%' % (statistics.mean(r['vp'] for r in win), statistics.mean(r['vp'] for r in rows),
                                                                        100 * sum(1 for r in res if r['margin'] <= 3) / G))
    for plan in ('build', 'explore', 'trade', 'war', 'subvert'):
        rs = [r for r in rows if r['plan'] == plan]
        if rs: print(f'  {plan:8s} n={len(rs):4d} win {100 * sum(r["win"] for r in rs) / len(rs) * n / 100:5.2f}x  vp {statistics.mean(r["vp"] for r in rs):.1f}')
    civ = collections.defaultdict(list)
    for r in rows: civ[r['civ']].append(r)
    print('  civs: ' + ', '.join(f'{c} {sum(x["win"] for x in v) / len(v) * n:.2f}' for c, v in sorted(civ.items(), key=lambda kv: -sum(x['win'] for x in kv[1]) / len(kv[1]))))
    fours = [r['four'] for r in rows if r['four']]
    print('4th energy: %.0f%% of nations, median round %s' % (100 * len(fours) / len(rows), statistics.median(fours) if fours else '-'))
    pr = G * n * 18
    print('per nation-round: issues %.2f  covert %.2f  plays %.2f  energy wasted %.2f' % (S['issues'] / pr, S['covert'] / pr, sum(v for k, v in S.items() if k.startswith('play_')) / pr, S['energy_wasted'] / pr))
    print('per game: ' + ', '.join(f'{k} {S[k] / G:.2f}' for k in ('wars_declared', 'peace', 'battles', 'conquests', 'defections', 'riots', 'settled', 'routes_opened',
                                                               'expeditions', 'wonders_built', 'enh_drafted', 'enh_t2', 'surge', 'free_plays', 'covert_exposed',
                                                               'cs_alliances', 'tree_t3', 'hungry', 'famine_unrest', 'admin_paid', 'admin_unpaid', 'colony_gold', 'colony_cut_off', 'spoils', 'spoiled', 'short_people', 'short_army', 'short_regions', 'short_colonies', 'want_restless', 'lean_strain', 'subs_used', 'petition_met', 'issue_cured', 'purged', 'renown_cure', 'units_raised', 'fieldworks')))
    print('content share %.2f  distinct wants per empire %.1f  wants unmet %.0f%%  dormant enh-plays %.1f/game  deliveries %.1f/game' % (S['content_share'] / max(1, S['content_obs']), S['want_kinds'] / max(1, S['want_kinds_obs']), 100 * S['wants_unmet'] / max(1, S['wants_total']), S['enh_dormant_play'] / G, S['deliver_met'] / G))
    print('magic: circles in world %.1f (public %.1f), found by enhance %.1f / develop %.1f / search %.1f, allied %.1f per game; users spent %.1f per nation-game (enhancements %.1f, wizards %.1f, rites %.1f)' % (
        S['circles_total'] / G, S['circles_public'] / G, S['circle_found_enhance'] / G, S['circle_found_develop'] / G, S['circle_found_search'] / G,
        S['circles_allied'] / G, S['mages_spent'] / (G * n), S['mages_enh'] / (G * n), S['mages_wizards'] / (G * n), 2 * S['rites'] / (G * n)))
    print('warehousing: overflow %.1f per nation-game, policies %.2f, temp %.2f, storage enh %.2f per nation' % (S['overflow'] / (G * n), S['policies'] / (G * n), S['temp_store'] / (G * n), S['enh_storage'] / (G * n)))
    print('veil: turbulence added %.1f per game, incidents %.1f, breaches %.1f (mishap %.1f, world %.1f, banished %.1f), warded %.1f' % (S['turb_added'] / G, S['incidents'] / G, S['breaches'] / G, S['breach_mishap'] / G, S['breach_world'] / G, S['breach_banished'] / G, S['veil_warded'] / G))
    print('spies: gained %.1f, bought %.1f per game; covert %.2f per nation-round; city-state offers: deal %.1f, mercs %.1f, quest %.1f, quests done %.1f' % (S['spies_gained'] / G, S['spies_bought'] / G, S['covert'] / (G * n * 18), S['cs_offer_trade_deal'] / G, S['cs_offer_mercenaries'] / G, S['cs_offer_quest'] / G, S['cs_quest_done'] / G))
    print('strain: mean %.2f, share of nation-rounds at 4+ %.0f%%, sullen regions %.1f per game' % (S['strain_sum'] / max(1, S['strain_obs']), 100 * S['strained_rounds'] / max(1, S['strain_obs']), S['strain_restless'] / G))
    wm = sorted((k[3:], v / G) for k, v in S.items() if k.startswith('wm_'))
    print('war measures: offers %.1f, taken %.1f, declined %.1f per game; ' % (S['war_offers'] / G, S['war_measures_taken'] / G, S['war_measures_declined'] / G) + ', '.join(f'{k} {v:.2f}' for k, v in sorted(wm, key=lambda x: -x[1])))
    print('covert bands: ' + ', '.join(f'{b} {S["covert_band_" + b] / max(1, S["covert"]):.0%}' for b in ('great', 'success', 'nothing', 'fail', 'discovered')))
    print('issues: ' + ', '.join(f'{k[6:]} {v / G:.1f}' for k, v in sorted(S.items()) if k.startswith('issue_') and k[6:7].isupper()))
    src = collections.Counter()
    for r in rows:
        for k, v in r['src'].items():
            if not k.startswith('aw:'): src[k] += v
    print('VP sources per nation: ' + ', '.join(f'{k} {v / len(rows):.1f}' for k, v in src.most_common()))
    for plan in ('build', 'explore', 'trade', 'war', 'subvert'):
        rs = [r for r in rows if r['plan'] == plan]
        if not rs: continue
        c = collections.Counter()
        for r in rs:
            for k, v in r['src'].items():
                if not k.startswith('aw:'): c[k] += v
        print(f'  {plan:8s} regions {statistics.mean(r["regions"] for r in rs):.1f} ' + ', '.join(f'{k} {v / len(rs):.1f}' for k, v in c.most_common()))
    if any(r['sec'] for r in rows):
        print('hybrids (win vs fair share by number of secondary interests):')
        for plan in ('build', 'explore', 'trade', 'war'):
            out = []
            for k in range(4):
                rs = [r for r in rows if r['plan'] == plan and len(r['sec']) == k]
                if rs: out.append(f'{k}: {sum(r["win"] for r in rs) / len(rs) * n:.2f} (n={len(rs)})')
            print(f'  {plan:8s} ' + '  '.join(out))
        pair = collections.defaultdict(list)
        for r in rows:
            if r['plan'] == 'subvert': continue
            for s in r['sec']: pair[(r['plan'], s)].append(r['win'])
        print('  pairs: ' + ', '.join(f'{a}+{b} {sum(v) / len(v) * n:.2f}' for (a, b), v in sorted(pair.items(), key=lambda kv: -sum(kv[1]) / len(kv[1]))))
    print('modes: ' + ', '.join(f'{k[5:]} {v / pr:.2f}' for k, v in sorted(S.items()) if k.startswith('play_')))


if __name__ == '__main__':
    N = int(sys.argv[1]); n = int(sys.argv[2]); params = json.loads(sys.argv[3]) if len(sys.argv) > 3 else {}
    s0 = int(sys.argv[4]) if len(sys.argv) > 4 else 1000
    t = time.time()
    with Pool(2) as pool: res = pool.map(one, [(s0 + i, n, params) for i in range(N)])
    summarise(res)
    print('%.1fs' % (time.time() - t))
