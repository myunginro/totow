import unittest,random
from dataclasses import replace
from adaptive import Config,run,generate,raw_supply,demand,connected,operating,Land,Nation
from war_design import WarDesign,Goal,Access,pair
from war_sweep import trial

class TestWarDesign(unittest.TestCase):
    def test_baseline_compatibility(self):
        # Golden outputs from experiment 02 representative seed.
        x=run(Config(4,20,18,seed=3))
        self.assertEqual(x["battles"],5)
        self.assertEqual(x["war_mode"],"baseline")
    def test_goal_boundaries_truce(self):
        c=Config(4,20,18,war_mode="limited",truce_rounds=3)
        lands,ns=generate(c);w=WarDesign(c)
        j=next(x.id for x in lands if x.owner==1)
        w.proposals[0]=(j,"acquire","oil")
        g=w.on_battle(0,1,j,4,lands,ns)
        self.assertEqual(g.site,j)
        w.battle_result(g,0,True)
        lands[j].owner=0
        w.negotiate(4,lands,ns,[dict(oil=2,ore=2,food=4)]*4,[dict(oil=1,ore=1,food=2)]*4,[("grow",None)]*4,[1]*4)
        self.assertEqual(w.stats()["peace_objective"],1)
        self.assertFalse(w.allowed(0,1,7));self.assertTrue(w.allowed(0,1,8))
        self.assertTrue(w.allowed(0,2,5))
    def test_exhaustion_and_defender_refusal(self):
        c=Config(4,20,18,war_mode="limited");lands,ns=generate(c);w=WarDesign(c)
        j=next(x.id for x in lands if x.owner==1);lands[j].owner=0
        w.active[(0,1)]=Goal(0,1,j,"acquire","",4,0,battles=1,last=4)
        ns[0].army=1;ns[1].army=8
        goods=[dict(oil=2,ore=2,food=4)]*4
        w.negotiate(4,lands,ns,goods,goods,[("grow",None)]*4,[1]*4)
        self.assertEqual(len(w.active),1)
        w.negotiate(6,lands,ns,goods,goods,[("grow",None)]*4,[1]*4)
        self.assertEqual(len(w.active),0)
    def test_access_conservation_expiry(self):
        lands,ns=generate(Config())
        w=WarDesign(Config(war_mode="leverage"))
        w.access=[Access(1,0,"oil",1,6)]
        raw=[dict(oil=0,ore=2,food=4),dict(oil=4,ore=2,food=4)] + [dict(oil=2,ore=2,food=4)]*2
        needs=[dict(oil=2,ore=1,food=2)]*4
        gold=sum(n.gold for n in ns)
        supply,deals=w.supplies(raw,needs,ns,5)
        self.assertEqual(len(deals),1);self.assertAlmostEqual(sum(n.gold for n in ns),gold)
        self.assertAlmostEqual(sum(x["oil"] for x in supply),sum(x["oil"] for x in raw))
        self.assertEqual(supply[0]["oil"],1)
        self.assertFalse(w.supplies(raw,needs,ns,7)[1])
    def test_no_war_counterfactual(self):
        for m in ("payback","limited","preventive","leverage"):
            c=Config(4,20,12,war_mode=m,war=False,seed=2)
            x=run(c);b=run(replace(c,war_mode="baseline"))
            self.assertEqual(x["nation_scores"],b["nation_scores"])
            self.assertEqual(x["battles"],0)
    def test_war_episode_accounting(self):
        for m in ("limited","preventive","leverage"):
            c=Config(4,20,14,war_mode=m,seed=4)
            a=run(c);self.assertEqual(a,run(c))
            self.assertEqual(a["war_goals"],a["goal_acquire"]+a["goal_deny"])
            self.assertEqual(a["war_goals"],a["peace_deals"]+a["open_wars"])
            self.assertEqual(a["peace_deals"],sum(a[k] for k in ("peace_objective","peace_access","peace_exhaustion","peace_elimination")))
            self.assertLessEqual(a["fulfilled_interest"],a["peace_deals"])
            self.assertLessEqual(a["conquers"],a["battles"])
            self.assertEqual(sum(a["nation_land"])+a["unclaimed"],c.territories)
    def test_mobilization_commitment(self):
        c=Config(4,20,18,war_mode="limited",prep_rounds=2,war_threshold=-100)
        lands,ns=generate(c);w=WarDesign(c)
        p=0;j=next(x.id for x in lands if x.owner==1)
        goods=dict(oil=2,ore=2,food=4)
        args=(p,[],[],lands,ns,goods,goods,goods,1,10)
        def action(r):
            return w.policy(*args,r,[],set(),random.Random(1),operating,
                            lambda *_:[j],lambda:("grow",None))
        self.assertEqual(action(3),("defend",None))
        self.assertEqual(action(4),("defend",None))
        self.assertEqual(action(5),("attack",j))
        self.assertEqual(action(7),("defend",None)) # missed round resets
    def test_geology_does_not_change_starting_seats(self):
        c=Config(4,20,seed=19)
        a,_=generate(c);b,_=generate(replace(c,clustered=True))
        self.assertEqual([l.owner for l in a],[l.owner for l in b])
        self.assertNotEqual([l.geology for l in a],[l.geology for l in b])
    def test_triangle_duel(self):
        x=run(Config(2,6,12,fixed_postures=("rush","guard")))
        self.assertEqual(sum(x["nation_land"])+x["unclaimed"],6)
        self.assertEqual(x["nation_attacks"][1],0)
        self.assertGreater(x["nation_attacks"][0],0)
    def test_sweep_metric(self):
        c=Config(4,20,12,war_mode="limited",seed=1)
        x=trial(c)
        self.assertLessEqual(x["attacker_positive"],x["attacker_n"])
        self.assertLessEqual(x["successful_n"],x["attacker_n"])

if __name__=="__main__":unittest.main()
