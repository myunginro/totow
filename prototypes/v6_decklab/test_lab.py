import unittest
from lab import *
class LabTests(unittest.TestCase):
    def fixture(self,mode='G',**kw):
        c=minimal_config(2,2,3,'continental',True,fixed=True,rounds=13)
        s=LabGame(c,make_hex_world(c),rules(mode,**kw))
        e=E.economic(s.w,1,True,s);s.production_limit.update(s.limit_sites(0,e))
        return c,s,e
    def test_costs_positive(self):
        for o in OFFERS:
            self.assertGreater(o.factor,0);self.assertGreater(o.cash,0)
        with self.assertRaises(AssertionError):rules('V',contract_fee=.5)
    def test_G_same_as_production(self):
        c,s,e=self.fixture()
        h,s,_=run_reference(c,s.w,s)
        c,t,e=self.fixture()
        legacy=ProductionGame(c,t.w,t.rules)
        h0,_,_=run_reference(c,legacy.w,legacy)
        self.assertEqual([x['scores'] for x in h],[x['scores'] for x in h0])
    def test_deck_conserved(self):
        for mode in ('H','I','J'):
            c,s,e=self.fixture(mode)
            for r in range(1,20):
                s.refresh(0,s.raw(0,e,r),e,r)
                self.assertEqual(len(s.portfolio[0]),6)
                self.assertEqual(len(set(s.offer_hand[0])),3)
                self.assertTrue(set(s.offer_hand[0])<=s.portfolio[0])
    def test_temporary_not_known(self):
        for m in ('T','U','V'):
            c,s,e=self.fixture(m)
            s.refresh(0,s.raw(0,e,1),e,1)
            self.assertTrue(s.temp[0]);self.assertFalse(s.temp[0]&s.known[0])
            self.assertEqual(s.known[0],{0,1,2})
    def test_direct_rd_vs_draft(self):
        c,s,e=self.fixture('V')
        raw=s.raw(0,e,1);s.refresh(0,raw,e,1)
        self.assertTrue(all(k in s.temp[0] for a,k in s.candidates_for_rd(0,raw,e,1)))
        c,s,e=self.fixture('V',directed_rd=True)
        raw=s.raw(0,e,1);s.refresh(0,raw,e,1)
        self.assertTrue(any(k not in s.temp[0] for a,k in s.candidates_for_rd(0,raw,e,1)))
    def test_temporary_no_free_knowledge(self):
        c,s,e=self.fixture('V')
        h,s,_=run_reference(c,s.w,s)
        for i in range(c.actors):
            self.assertEqual(len(s.known[i]),3+s.stats_by[i]['rd_completed'])
    def test_pruning_dominated_haste(self):
        c,s,e=self.fixture('J',prune=True);s.offer_hand[0]=[1]
        raw=s.raw(0,e,1);v=s.variants(0,raw,e,1,s.known[0])
        self.assertTrue(all(a.kind in ('industry','retrofit','shipyard') for a,k,rd in v if is_offer(k)))
    def test_ordinary_always_present(self):
        for mode in ('H','J','K','L','T','U','V'):
            c,s,e=self.fixture(mode);raw=s.raw(0,e,1);s.refresh(0,raw,e,1)
            v=s.variants(0,raw,e,1,s.eligible(0))
            self.assertTrue(all(any(s.key_action(a)==s.key_action(b) and k==-1 for b,k,rd in v) for a in raw if a.kind in OPERATIONS or a.kind=='extract'))
    def test_campaign_conservation(self):
        for mode in ('none','A2','C2','G','H','I','J','K','L','T','U','V','open'):
            c,s,e=self.fixture(mode)
            h,s,cr=run_reference(c,s.w,s)
            s.ledger()
            self.assertTrue(all(x['paid']+x['direct']<=x['gross']+x['procure']+1e-6 for x in s.audit))
            self.assertTrue(all(x['national']<=c.slots for x in s.audit))
            if mode in ('K','L'):self.assertTrue(all(sum(u.values())<=len(h)-1 for u in s.offer_uses))
    def test_retention_bounded(self):
        c,s,e=self.fixture('V',retain=True,living=True)
        for r in range(1,8):
            s.refresh(0,s.raw(0,e,r),e,r)
            self.assertLessEqual(len(s.temp[0]),3)
            pool=s.temp[0]-{s.carried[0]};s.carry[0]=min(pool,default=None)
            self.assertTrue(s.temp[0]<=s.temp_deck[0])
    def test_paid_opportunity_terms(self):
        c,s,e=self.fixture('H')
        a=Action(2,3,2,'industry',s.w.nations[0].capital,'standard')
        for j in range(len(OFFERS)):
            b=s.adjust(0,j,a)
            self.assertGreater(b.cost,0);self.assertGreater(b.cash,0)
            self.assertEqual(s.key_action(a),s.key_action(b))
    def test_offer_plans_independent(self):
        # H deck RNG is private, different evaluation order doesn't change
        # the chosen hand for any actor (no shared market race).
        c,s,e=self.fixture('H')
        c,t,f=self.fixture('H')
        for i in (0,1):s.refresh(i,s.raw(i,e,1),e,1)
        for i in (1,0):t.refresh(i,t.raw(i,f,1),f,1)
        self.assertEqual(s.offer_hand,t.offer_hand)
if __name__=='__main__':unittest.main()
