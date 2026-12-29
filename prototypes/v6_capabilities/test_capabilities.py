import unittest
from capabilities import *
class Tests(unittest.TestCase):
    def model(self,ru=Rules('G')):
        c=minimal_config(2,3,3,'continental',True,fixed=True);w=make_hex_world(c);s=CapabilityGame(c,w,ru);e=E.economic(w,1,True,s)
        return c,w,s,e
    def test_generic_and_split_conserve(self):
        c,w,s,e=self.model()
        for mode in ('generic','soft','hard','elastic','science','elastic_science','expertise'):
            for i in range(c.actors):
                a=mix(s,i,e,Rules(capacity=mode));self.assertAlmostEqual(sum(a.values()),e['by'][i]['capacity']);self.assertTrue(all(v>=0 for v in a.values()))
    def test_hard_mismatch_no_free_conversion(self):
        w=Wallet({'heavy':4.,'light':1.,'flex':1.})
        self.assertIsNone(w.quote('light',3.))
        self.assertIsNone(w.quote('light',3.,1.5))
        q=w.quote('light',2.);w.pay(q);self.assertAlmostEqual(sum(w.left.values()),4.)
    def test_elastic_costs_real_capacity(self):
        w=Wallet({'heavy':4.,'light':1.,'flex':1.},.30)
        q=w.quote('light',3.);self.assertAlmostEqual(q[2],.3);w.pay(q);self.assertAlmostEqual(sum(w.left.values()),2.7)
    def test_rd_cannot_be_zero(self):
        with self.assertRaises(AssertionError):Rules(rd_cost=0)
    def test_physical_output_not_nameplate(self):
        c,w,s,e=self.model();ru=Rules(capacity='soft')
        s0=mix(s,0,e,ru);t=w.sites[w.nations[0].capital];t.factories+=100
        # Same economic snapshot means no new usable output from nameplate alone.
        self.assertEqual(s0,mix(s,0,e,ru))
    def test_direct_basics_not_gated(self):
        c,w,s,e=self.model(Rules('A2'));raw=s.raw(0,e,1);v=s.variants(0,raw,e,1,set())
        self.assertTrue(any(a.kind=='industry' and a.item=='standard' and k==-1 for a,k,rd in v))
        self.assertTrue(any(a.kind=='extract' and k==-1 for a,k,rd in v))
        self.assertFalse(any(a.kind=='industry' and a.item!='standard' for a,k,rd in v))
    def test_card_acquisition_does_not_create_extra_capacity(self):
        c,w,s,e=self.model();b=mix(s,0,e,s.rule(0));s.known[0].update(range(len(CAT)))
        self.assertEqual(b,mix(s,0,e,s.rule(0)))
    def test_paid_rd_not_visible_same_phase(self):
        c,w,s,e=self.model(Rules('G',rd_bias=100.))
        cap=w.nations[0].capital
        j=Job(Action(9,2.,.7,'research-cap',cap,'3'),3,1,2,2.,1.,1,'flex',True)
        s.jobs[0]=[j];raw=s.raw(0,e,2);_,_,done,_,_=s._plan(0,e,2,raw)
        self.assertTrue(any(x.research and x.capability==3 for x in done));self.assertNotIn(3,s.known[0])
        self.assertNotIn(3,s.eligible(0))
    def test_project_credit_requires_full_payment(self):
        c,w,s,e=self.model();cap=w.nations[0].capital;raw=s.raw(0,e,2)
        j=Job(Action(9,2.,.7,'research-cap',cap,'3'),3,1,2,2.,1.,1,'flex',True);s.jobs[0]=[j]
        e['by'][0]['capacity']=0
        _,_,done,_,_=s._plan(0,e,2,raw)
        self.assertFalse(done);self.assertEqual(j.paid,1.);self.assertEqual(s.stats_by[0]['paused_rd'],1)
    def test_capture_loses_research_without_refund(self):
        c,w,s,e=self.model();cap=w.nations[0].capital;raw=s.raw(0,e,2)
        j=Job(Action(9,2.,.7,'research-cap',cap,'3'),3,1,2,2.,1.,1,'flex',True);s.jobs[0]=[j]
        w.sites[cap].owner=1;before=w.nations[0].gold
        _,_,done,_,_=s._plan(0,e,2,raw)
        self.assertFalse(done);self.assertEqual(s.stats_by[0]['lost_rd'],1);self.assertEqual(w.nations[0].gold,before)
    def test_simultaneous_plan_order(self):
        def compare(order):
            c,w,s,e=self.model(Rules('A2','elastic','uncertain'));raw=[s.raw(i,e,1) for i in range(c.actors)];out={}
            for i in order:
                chosen,starts,done,paid,cash=s._plan(i,e,1,raw[i])
                out[i]=([s.key_action(a) for a in chosen],[(s.key_action(j.action),j.capability) for j in starts],[(s.key_action(j.action),j.capability) for j in done],paid,cash)
            return out
        self.assertEqual(compare((0,1,2)),compare((2,1,0)))
    def test_architecture_same_phase_multiplicity(self):
        for arch in ('C2','A2','G'):
            c,w,s,e=self.model(Rules(arch));s.known[0].add(3)
            cap=w.nations[0].capital;s.jobs[0]=[Job(Action(4,3.6,1,'industry',cap,'precision'),3,1,2,3.6,1.8,1,'heavy')]
            if arch=='A2':s.hands[0]=[3]
            self.assertEqual(3 in s.eligible(0),arch!='C2')
    def test_campaign_ledgers(self):
        for arch,cap in (('A2','generic'),('C2','science'),('G','elastic'),('G','hard'),('G','expertise')):
            c=minimal_config(4,3,3,'continental',False,fixed=True,rounds=15);w=make_hex_world(c);s=CapabilityGame(c,w,Rules(arch,cap));h,s,_=run_reference(c,w,s)
            self.assertTrue(all(x['paid']+x['direct']<=x['gross']+x['procure']+1e-6 for x in s.audit))
            self.assertTrue(all(x['national']<=c.slots for x in s.audit))
            for i,st in enumerate(s.stats_by):
                self.assertEqual(st['rd_started'],st['rd_completed']+st['lost_rd']+sum(j.research for j in s.jobs[i]))
                self.assertEqual(st['project_started'],st['project_completed']+st['lost']+sum(not j.research for j in s.jobs[i]))
            self.assertTrue(all(sum(t.recipes.values())<=t.factories for t in w.sites))
    def test_bulk_cost_no_free_recursion(self):
        c,w,s,e=self.model();s.known[0].add(8)
        raw=s.raw(0,e,1);out=s.variants(0,raw,e,1,{8})
        for a,k,rd in out:
            if k==8:
                old=next(x for x in raw if s.key_action(x)==s.key_action(a));self.assertGreater(a.cost,old.cost)
if __name__=='__main__':unittest.main()
