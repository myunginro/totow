import unittest
from engine import *

class TestEconomy(unittest.TestCase):
    def test_common_world(self):
        a=make_world(Rules(arch="national",seed=19))
        b=make_world(Rules(arch="network",seed=19))
        self.assertEqual(a.sites,b.sites);self.assertEqual(a.edges,b.edges)
    def test_balance_matrix(self):
        for arch in ("national","regional","network"):
            for topo in ("continental","corridor","island"):
                for priority in ("military","industry"):
                    w=make_world(Rules(arch=arch,topology=topo,frontier=True,supply_priority=priority,seed=8))
                    for r in range(1,5):
                        e=economic(w,r)
                        for p in GOODS:self.assertAlmostEqual(e["stock_before"][p]+e["raw"][p],e["consumed"][p]+e["stock_after"][p]+e["waste"][p])
                        self.assertAlmostEqual(e["gold_before"],e["gold_after_trade"])
                        for k,v in e["edge_used"].items():self.assertLessEqual(v,e["edge_limit"][k]+EPS)
    def test_closed_trade(self):
        w=make_world(Rules(trade="closed",frontier=True))
        self.assertEqual(economic(w,1)["trade"],0.)
    def test_embargo(self):
        w=make_world(Rules(frontier=True))
        w.embargo={pair(0,i) for i in range(1,w.rules.actors)}
        e=economic(w,1)
        self.assertAlmostEqual(e["by"][0]["trade"],0.)
    def test_no_reserves(self):
        w=make_world(Rules(reserves=0,frontier=True))
        e=economic(w,1)
        self.assertEqual(sum(e["stock_after"].values()),0.)
        self.assertEqual(sum(x["stockdraw"] for x in e["by"]),0.)
    def test_reserve_withdrawal_limit(self):
        w=make_world(Rules(reserves=5,reserve_rate=.25,trade="closed"))
        for s in w.sites:
            if active(s):
                s.extraction=vec();s.stock=dict.fromkeys(GOODS,3.)
        e=economic(w,1)
        for g in e["groups"].values():
            for p in GOODS:self.assertLessEqual(g.stock_draw[p],sum(.25*s.warehouse for s in g.sites)+EPS)
        self.assertGreater(sum(x["stockdraw"] for x in e["by"]),0)
    def test_no_transit_through_third_party(self):
        w=make_world(Rules(arch="network",actors=3,width=2,frontier=True))
        g={group_key(s,w.rules):Group(group_key(s,w.rules),[s]) for s in w.sites}
        route=Routing(w,g,{s.id:group_key(s,w.rules) for s in w.sites})
        self.assertIsNone(route.path((0,0),(2,8),True))
    def test_internal_cut(self):
        # Two impoverished disconnected territories: ore+oil in one, factory in other.
        for arch in ("national","regional","network"):
            w=make_world(Rules(arch=arch,actors=2,width=2,trade="closed",reserves=0,labor="none"))
            for s in w.sites:
                if s.owner==0:
                    s.extraction=vec();s.geology=vec();s.factories=0
            a,b=w.sites[:2];a.factories=2;a.geology["food"]=5.;a.extraction["food"]=1
            b.geology={"food":5.,"oil":5.,"ore":5.};b.extraction=dict.fromkeys(GOODS,1.)
            w.cut.add((0,1))
            power=economic(w,1)["by"][0]["power"]
            if arch=="network":self.assertEqual(power,0.)
            else:self.assertGreater(power,0.)
    def test_partial_vs_binary(self):
        powers=[]
        for mode in ("partial","binary"):
            w=make_world(Rules(utilization=mode,trade="closed",reserves=0,labor="none"))
            for s in w.sites:
                if s.owner==0:s.extraction=vec()
            s=w.sites[0];s.factories=2;s.geology={"food":10.,"oil":1.1,"ore":1.};s.extraction=dict.fromkeys(GOODS,1.)
            powers.append(economic(w,1)["by"][0]["power"])
        self.assertGreater(powers[0],0);self.assertEqual(powers[1],0)
    def test_factory_delay(self):
        w=make_world(Rules())
        s=w.sites[0];s.factories=2;s.pending=1;s.timer=2
        self.assertEqual(s.factories-s.pending,1);settle_tick(w);self.assertEqual(s.pending,1)
        settle_tick(w);self.assertEqual(s.pending,0)
    def test_no_war_and_determinism(self):
        c=Rules(war=False,frontier=True,seed=9)
        a=simulate(c);self.assertEqual(a,simulate(c));self.assertEqual(a["battles"],0.)
    def test_nonintegrated_stock_not_created(self):
        w=make_world(Rules(frontier=True));s=w.sites[0];s.integration=2;stock=s.stock.copy()
        economic(w,1);self.assertEqual(stock,s.stock)
    def test_shock_recovery_and_zero_shock(self):
        c=Rules(seed=8)
        a=shock_run(c,"none");b=shock_run(c,"mine",severity=0)
        self.assertEqual(a,b)
        self.assertEqual(len(a),9)
    def test_stock_no_double_consumption(self):
        w=make_world(Rules(arch="network",frontier=True))
        for _ in range(5):
            e=economic(w,1)
            for g in e["groups"].values():
                for p in GOODS:self.assertLessEqual(g.use[p],g.got[p]+EPS)
    def test_read_only_checkpoint(self):
        w=make_world(Rules(frontier=True));before=[(s.stock.copy(),s.will) for s in w.sites]
        gold=[n.gold for n in w.nations];economic(w,1,apply=False)
        self.assertEqual(before,[(s.stock,s.will) for s in w.sites]);self.assertEqual(gold,[n.gold for n in w.nations])

    def test_concentration_preserves_geology(self):
        c=Rules(frontier=True,seed=7)
        a=make_world(c);b=make_world(replace(c,concentration=.7,industry_cluster=True))
        for i in range(c.actors):
            for g in GOODS:self.assertAlmostEqual(sum(x.geology[g] for x in a.sites if x.home==i),sum(x.geology[g] for x in b.sites if x.home==i))
            self.assertEqual(sum(x.factories for x in a.sites if x.home==i),sum(x.factories for x in b.sites if x.home==i))
    def test_reserve_policy_matrix(self):
        for policy in ("surplus","target"):
            for priority in ("stock-first","trade-first"):
                w=make_world(Rules(frontier=True,arch="network",reserve_policy=policy,reserve_order=priority,concentration=.7))
                for r in range(1,6):
                    e=economic(w,r)
                    for p in GOODS:self.assertAlmostEqual(e["stock_before"][p]+e["raw"][p],e["consumed"][p]+e["stock_after"][p]+e["waste"][p])
    def test_opening_capacity_curve(self):
        c=Rules();a=make_world(c);b=make_world(replace(c,curve=.55,upkeep=.55,mobilized_only=True))
        x=economic(a,1,False);y=economic(b,1,False)
        for d,e in zip(x["by"],y["by"]):
            if d["capacity"]<=5:self.assertAlmostEqual(d["capacity"],e["capacity"])
            else:self.assertLess(e["capacity"],d["capacity"])
    def test_marginal_upkeep(self):
        c=Rules(frontier=True,topology="island",upkeep=.55,mobilized_only=True)
        a=make_world(c);b=make_world(replace(c,upkeep=0.))
        x=economic(a,1,False);y=economic(b,1,False)
        self.assertAlmostEqual(y["by"][0]["capacity"]-x["by"][0]["capacity"],.55*(2.7-1.5+.7))
    def test_trace_has_same_result(self):
        c=Rules(seed=11,frontier=True,curve=.55,campaign="limited",breach_rule="persistent")
        a=simulate(c);b=simulate(c,True);b.pop("trace");self.assertEqual(a,b)
    def test_target_selection_architecture_independent(self):
        c=Rules(frontier=True,concentration=.75,seed=4)
        a=make_world(c);b=make_world(replace(c,arch="national"))
        self.assertEqual(shock_targets(a,"link-targeted"),shock_targets(b,"link-targeted"))
    def test_recipe_conservation(self):
        for mode in ("adaptive","two-input"):
            w=make_world(Rules(frontier=True,recipe_mode=mode))
            for s in w.sites:
                if active(s):s.factories=2;s.recipes={"heavy":1,"motor":1}
            for r in range(1,4):
                e=economic(w,r)
                for p in GOODS:self.assertAlmostEqual(e["stock_before"][p]+e["raw"][p],e["consumed"][p]+e["stock_after"][p]+e["waste"][p])
    def test_recipes_have_different_bottlenecks(self):
        def power(recipe,oil,ore):
            w=make_world(Rules(actors=2,width=2,trade="closed",reserves=0,labor="none",recipe_mode="adaptive",arch="national"))
            for s in w.sites:
                if s.owner==0:s.extraction=vec();s.factories=0
            s=w.sites[0];s.factories=2;s.recipes={recipe:2};s.geology={"food":10.,"oil":oil,"ore":ore};s.extraction=dict.fromkeys(GOODS,1.)
            return economic(w,1)["by"][0]["power"]
        self.assertGreater(power("heavy",1.5,4),power("motor",1.5,4))
        self.assertGreater(power("motor",4,1),power("heavy",4,1))
if __name__=="__main__":unittest.main()
