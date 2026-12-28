import unittest
from endgame_lab import *
class Tests(unittest.TestCase):
    def test_streak(self):
        s=Counter()
        update_streak(s,["industrial"]);update_streak(s,["industrial"])
        self.assertEqual(s["industrial"],2);update_streak(s,[]);self.assertEqual(s["industrial"],0)
    def test_floor(self):
        q=[dict.fromkeys(ROUTES,1.5)]*2
        st=[Counter(dict.fromkeys(ROUTES,2)) for _ in range(2)]
        self.assertFalse(qualification(q,st,[4,20],0,Rules(floor=.65)))
        self.assertEqual(qualification(q,st,[15,20],0,Rules(floor=.65)),list(ROUTES))
    def test_single_vs_instant(self):
        q=[{}];st=[Counter(standing=1)]
        self.assertEqual(qualification(q,st,[30],0,Rules(mode="instant")),["standing"])
        self.assertFalse(qualification(q,st,[30],0,Rules(mode="single")))
    def test_shared_winner(self):
        self.assertEqual(winner_indices([21,25,22]),[1])
        self.assertEqual(winner_indices([25,25,12]),[0,1])
    def test_deadline(self):
        for m in MODES:
            c=Rules(mode=m,deadline=8,seed=3)
            x=run(c);self.assertLessEqual(x["duration"],8)
            self.assertGreaterEqual(x["duration"],1)
            if m=="fixed":self.assertEqual(x["duration"],8)
            if x["declared"] and m=="instant":self.assertEqual(x["duration"],x["trigger"])
    def test_deterministic(self):
        c=Rules(seed=17,frontier=True)
        self.assertEqual(run(c),run(c))
    def test_window_and_no_reset(self):
        x=run(Rules(seed=1,mode="multi_auto",window=4),trace=True)
        self.assertTrue(x["declared"])
        self.assertEqual(x["duration"],min(x["deadline"],x["trigger"]+4))
        self.assertEqual(len({t["declare"] for t in x["trace"] if t["declare"] is not None}),1)
    def test_deadline_reserves_window(self):
        x=run(Rules(mode="multi",deadline=12,window=4,absolute_floor=1000))
        self.assertEqual(x["trigger"],8);self.assertEqual(x["duration"],12)
        self.assertEqual(x["route"],"deadline");self.assertFalse(x["declared"])
    def test_no_direct_army_standing(self):
        c=Rules();ts,ns=lab.world(lab.Config())
        n=ns[0];snap=lab.flows(ts,n,1,lab.Config());sup=snap[2]
        x=facts(snap,sup,12,2,1,n,0,set(),c)
        n.army=5;y=facts(snap,sup,12,2,1,n,0,set(),c)
        self.assertEqual(x[1:],y[1:]);self.assertGreater(y[0]["military"],x[0]["military"])
    def test_trade_conservation(self):
        c=lab.Config(actors=3,width=2);ts,ns=lab.world(c)
        for t in ts:
            t.owner=t.region//2
        ss=[lab.flows(ts,n,1,c) for n in ns];gold=sum(n.gold for n in ns)
        sp,vol,partners=trade(ts,ns,ss,1,{},[0]*3,0,False)
        self.assertAlmostEqual(sum(n.gold for n in ns),gold)
        for g in lab.GOODS:self.assertAlmostEqual(sum(x[g] for x in sp),sum(x[2][g] for x in ss))
        self.assertTrue(all(v>=0 for v in vol))
if __name__=="__main__":unittest.main()
