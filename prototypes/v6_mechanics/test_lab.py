import unittest
from dataclasses import replace
from lab import *

class TestLab(unittest.TestCase):
    def test_hierarchy_and_connected_hexes(self):
        ts,ns=world(Config(actors=4,width=3))
        self.assertEqual(len(ts),24)
        self.assertEqual(set(Counter(t.region for t in ts).values()),{2})
        self.assertTrue(all(len(t.hexes)==9 for t in ts))
        self.assertEqual(len({(h.q,h.r) for t in ts for h in t.hexes}),216)
        for t in ts:
            for j in t.adjacent:self.assertIn(t.id,ts[j].adjacent)
    def test_seed_determinism(self):
        c=Config(mode="flex",seed=19,rounds=10)
        self.assertEqual(run(c),run(c))
    def test_scope(self):
        c=Config(mode="hybrid",scope="production")
        _,ns=world(c)
        self.assertTrue(all(card.family in ("extract","industry") for card in ns[0].deck))
    def test_strict_and_basics(self):
        _,ns=world(Config());n=ns[0];n.hand=[Card("industry")]
        self.assertEqual(enables(n,Config(mode="strict"),"assault",set()),[])
        self.assertEqual(enables(n,Config(mode="economic"),"extract",set()),[])
        self.assertEqual(enables(n,Config(mode="hybrid"),"extract",set()),[(None,0)])
        self.assertEqual(enables(n,Config(mode="dual"),"extract",set()),[(0,0)])
        self.assertEqual(enables(n,Config(mode="hybrid"),"assault",set()),[(None,0)])
    def test_flex(self):
        _,ns=world(Config());n=ns[0];n.hand=[Card("extract",2)]
        self.assertIn((0,1),enables(n,Config(mode="flex"),"industry",set()))
        self.assertNotIn((0,2),enables(n,Config(mode="flex"),"industry",set()))
        self.assertNotIn((0,1),enables(n,Config(mode="flex"),"industry",{0}))
    def test_damaged_and_pending_assets(self):
        ts,ns=world(Config());t=ts[ns[0].capital];h=t.hexes[3]
        self.assertIn(h,assets([t]))
        h.damage=1;self.assertNotIn(h,assets([t]))
        h.damage=0;h.timer=2;self.assertNotIn(h,assets([t]))
    def test_trade_conservation(self):
        c=Config();ts,ns=world(c)
        snap=[flows(ts,n,1,c) for n in ns]
        # Make seats 0 and 1 adjacent; use the same snapshot for input-output check.
        ts[1].owner=1
        gold=sum(n.gold for n in ns)
        out=supply_trade(ts,ns,snap,1,c,{})
        for g in GOODS:self.assertAlmostEqual(sum(q[g] for q in out),sum(q[2][g] for q in snap))
        self.assertAlmostEqual(gold,sum(n.gold for n in ns))
    def test_region_access(self):
        c=Config();ts,ns=world(c);n=ns[0]
        ts[n.capital].integration=2
        self.assertNotIn(ts[n.capital],network(ts,n))
    def test_shortlisting_preserves_greedy_top_choice(self):
        c=Config(seed=7,rounds=12)
        a=run(c);b=run(replace(c,shortlist=2))
        for k in ("standing","battles","captures","orders"):self.assertEqual(a[k],b[k])
        self.assertLess(b["presented"],a["presented"])
    def test_all_modes(self):
        for m in MODES:
            x=run(Config(mode=m,seed=1,rounds=9))
            self.assertGreaterEqual(x["standing"],0)
            self.assertLessEqual(x["captures"],x["battles"])
            self.assertLessEqual(x["card_use"],1)
    def test_budget_and_order_limits(self):
        for m in ("strict","hybrid","flex","convert"):
            x=run(Config(mode=m,seed=4,rounds=12,budget=2))
            self.assertLessEqual(x["orders"],2)
            self.assertLessEqual(x["conversions"],2)
    def test_no_shock_before_middle(self):
        c=Config();ts,ns=world(c)
        self.assertEqual(flows(ts,ns[1],3,c),flows(ts,ns[1],3,replace(c,shock=False)))
        self.assertLessEqual(flows(ts,ns[1],9,c)[2]["oil"],flows(ts,ns[1],9,replace(c,shock=False))[2]["oil"])
if __name__=="__main__":unittest.main()
