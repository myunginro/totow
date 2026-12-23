"""Batch runner: python -m v10.run N SEATS [params-json] [seed0]"""
import sys, json, collections, statistics, os, time
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from v10.game import Game


def one(args):
    seed, n, params = args
    pr = dict(params); pr['n_seats'] = n
    g = Game(seed, pr).run()
    ps = sorted(g.players, key=lambda p: -p.vp)
    rows = [dict(dev=g.dev_points(p), civ=p.civ, plan=p.plan, sec=p.secondary, focus=p.focus, vp=p.vp, src=dict(p.vp_src), regions=round(g.land(p.pid), 1), holdings=len(g.owned(p.pid)), overseas=len(g.overseas(p)), four=p.first_four,
                 issues=p.issue_log, enh=sum(len(r['enh']) for r in g.owned(p.pid)), covert=p.covert_log['wins'],
                 win=p is ps[0]) for p in g.players]
    return dict(shared=sum(1 for geo, c in collections.Counter(h.get('geo', h['name']) for h in g.R.values() if h['owner'] is not None and h['owner'] >= 0).items() if c > 1), firsts=dict(g.firsts), contact=[(p.contact_t, p.sea_contact_t) for p in g.players], rows=rows, stats=dict(g.stats), margin=ps[0].vp - ps[1].vp, n=n)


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
    print('growth per game: expand %.1f (overseas-side %.1f), organic %.1f, army claims %.1f, voyages launched %.1f / landed %.1f (+2nd %.1f, redirected %.1f, failed %.1f, lost %.1f, avg steps %.1f), annexed city-states %.1f (%.1f regions), colony finds %.1f, conquests %.1f' % (
        S['grow_expand'] / G, S['grow_expand_overseas'] / G, S['grow_organic'] / G, S['grow_claim'] / G, S['voyage_launched'] / G, S['voyage_landed'] / G, S['voyage_second'] / G, S['voyage_redirected'] / G,
        S['voyage_failed'] / G, S['voyage_lost'] / G, S['voyage_steps'] / max(1, S['voyage_launched']), S['cs_annexed'] / G, S['cs_annexed_regions'] / G, S['enc_colony'] / G, S['conquests'] / G))
    print('development points at end: mean %.1f, by plan ' % statistics.mean(r['dev'] for r in rows) + ', '.join(f"{pl} {statistics.mean(r['dev'] for r in rows if r['plan'] == pl):.1f}" for pl in ('build', 'explore', 'trade', 'war', 'subvert') if any(r['plan'] == pl for r in rows)))
    def fr(k):
        v = [x['firsts'].get(k, 19) for x in res]; return '%.1f (%d%% never)' % (statistics.mean(v), 100 * sum(1 for x in v if x == 19) / G)
    cl = [c for x in res for c in x['contact']]
    print('contact: nation first borders a rival round %.1f (never %d%%), first shares a sea %.1f; nations at a land border r6 %.0f%% r12 %.0f%% r18 %.0f%%' % (
        statistics.mean(c[0] or 19 for c in cl), 100 * sum(1 for c in cl if c[0] is None) / len(cl), statistics.mean(c[1] or 19 for c in cl),
        100 * S['contact_r6'] / len(cl), 100 * S['contact_r12'] / len(cl), 100 * S['contact_r18'] / len(cl)))
    print('first in game: land contact %s, war %s, covert vs rival %s, route into rival land %s, colonies touching %s' % (fr('land_contact'), fr('war'), fr('covert_vs_rival'), fr('route_into_rival'), fr('colonies_touch')))
    print('pirates: lane wealth %.1f per round, brigs at sea %.1f per round (r4 %.1f, r10 %.1f, r16 %.1f), skim %.2f route-rounds lost per game' % (S['lane_wealth'] / (G * 18), S['pirate_brigs'] / (G * 18), S['brigs_r4'] / G, S['brigs_r10'] / G, S['brigs_r16'] / G, S['pirate_skim'] / G))
    print('holdings (cards from land) at end: mean %.1f; shared regions at end %d per game; territories changed hands %.1f per game' % (statistics.mean(r['holdings'] for r in rows), sum(x['shared'] for x in res) / G, S['territories_taken'] / G))
    if S.get('rivers') or S.get('terr_plains'):
        tot = sum(S.get('terr_' + k, 0) for k in ('plains', 'steppe', 'urban', 'forest', 'hills', 'marsh', 'jungle', 'mountains', 'lake')) or 1
        print('terrain: ' + ', '.join('%s %.0f%%' % (k, 100 * S.get('terr_' + k, 0) / tot) for k in ('plains', 'steppe', 'urban', 'forest', 'hills', 'marsh', 'jungle', 'mountains', 'lake')) +
              '; rivers %.1f (%.1f edges), passes %.1f (%.1f opened for connectivity), lakes %.1f, bays %.1f per game' % (S['rivers'] / G, S['river_edges'] / G, S['passes'] / G, S['passes_opened'] / G, S['lakes'] / G, S['bays'] / G))
        bt = {k[12:]: v for k, v in S.items() if k.startswith('battle_terr_')}; bn = sum(bt.values()) or 1
        print('battles by terrain: ' + ', '.join('%s %.0f%%' % (k, 100 * v / bn) for k, v in sorted(bt.items(), key=lambda x: -x[1])) +
              '; river assaults %.1f, zone-of-control stops %.1f, moves blocked %.1f, out of move points %.1f, march-then-attack %.1f, attrition %.1f hp per game' % (
              S['river_assaults'] / G, S['zoc_stops'] / G, S['moves_blocked'] / G, S['moves_out_of_mp'] / G, S['march_attacks'] / G, S['attrition_hp'] / G))
        print('campaigns: defend moves %.1f, zone-of-control stops %.1f, pontoons %.1f, river assaults %.1f per game' % (S['defend_moves'] / G, S['zoc_stops'] / G, S['pontoons'] / G, S['river_assaults'] / G))
        print('terrain play: move points spent %.0f, river crossings %.1f, expand rough surcharge %.1f Industry, roads %.1f, pontoons %.1f, alpine %.1f per game' % (
              S['mp_spent'] / G, S['river_crossings'] / G, S['expand_terrain_extra'] / G, S['roads'] / G, S['pontoons'] / G, S['alpine'] / G))
    if S.get('land_r4'):
        npl = len(rows)
        print('land per nation (region-equivalents): r4 %.1f, r8 %.1f, r12 %.1f, r16 %.1f' % tuple(S.get(f'land_r{t}', 0) / npl for t in (4, 8, 12, 16)))
    print('regions at end: mean %.1f (min %d, max %d), overseas %.1f; overseas upkeep %.1f Gold/game, cut-off region-rounds %.1f, goods lost in shipping %.1f' % (
        statistics.mean(r['regions'] for r in rows), min(r['regions'] for r in rows), max(r['regions'] for r in rows), statistics.mean(r['overseas'] for r in rows),
        S['colony_gold'] / G, S['colony_cut_off'] / G, S['overseas_lost'] / G))
    print('front: hungry %.1f, unpaid %.1f, no steel %.1f, no fuel %.1f, deserted %.1f, mutinied %.1f per game; raids %.1f (grain %.1f)' % (S['front_hungry'] / G, S['front_unpaid'] / G, S['front_no_steel'] / G, S['front_no_fuel'] / G, S['deserted'] / G, S['mutinied'] / G, S['raids'] / G, S['raid_grain'] / G))
    print('navy: ships built %.1f, sea battles %.1f, sunk %.1f, taken %.1f, landings %.1f, pirates sunk %.1f/spawned %.1f; routes rerouted %.1f, blocked %.1f, blockaded nation-rounds %.1f per game' % (S['ships_built'] / G, S['sea_battles'] / G, S['ships_sunk'] / G, S['ships_taken'] / G, S['landings'] / G, S['pirates_sunk'] / G, S['pirates_spawned'] / G, S['route_rerouted'] / G, S['route_blocked'] / G, S['blockaded_rounds'] / G))
    ships = sorted(((k[5:], v / G) for k, v in S.items() if k.startswith('ship_')), key=lambda x: -x[1])
    nat = sorted(((k[9:], v / G) for k, v in S.items() if k.startswith('mustered_')), key=lambda x: -x[1])
    print('ships: ' + ', '.join(f'{k} {v:.2f}' for k, v in ships))
    print('units mustered: ' + ', '.join(f'{k} {v:.2f}' for k, v in nat[:20]))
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
