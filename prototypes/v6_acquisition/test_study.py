import unittest
from study import *
class AccessTests(unittest.TestCase):
    def fixture(self,mode):
        c=minimal_config(53,4,4,'corridor',True,('industrial','fortress','maneuver','commercial'),fixed=True,rounds=22)
        s=Study(c,make_hex_world(c),MOD[mode]);s.tick(1)
        e=E.economic(s.w,1,False,s);raw=s.raw(0,e,1)
        return c,s,e,raw
    def test_program_lock_and_learning(self):
        c,s,e,raw=self.fixture('H_program')
        s.refresh(0,raw,e,1);old=s.temp[0].copy();self.assertEqual(len(old),1)
        s.refresh(0,raw,e,2);self.assertEqual(s.temp[0],old)
        s.known[0]|=old;s.refresh(0,raw,e,3);self.assertFalse(s.temp[0])
        s.refresh(0,raw,e,5);self.assertEqual(len(s.temp[0]),1)
        self.assertFalse(s.temp[0]&s.known[0])
    def test_exposure_is_not_free_knowledge(self):
        c,s,e,raw=self.fixture('exposure')
        self.assertEqual(s.known[0],s.known[1]);original=s.known[0].copy()
        s.refresh(0,raw,e,1);self.assertFalse(s.temp[0])
        self.assertTrue(s.candidates_for_rd(0,raw,e,1))
        k=IDS['drilling'];s.known[1].add(k);s.market_volume[0,1]=1
        s.refresh(0,raw,e,2);self.assertEqual(s.temp[0],{k});self.assertEqual(s.known[0],original)
        s.w.embargo.add(E.pair(0,1))
        # Current embargo removes access despite historical trade.
        s.refresh(0,raw,e,3);self.assertFalse(s.temp[0])
    def test_open_prices_and_known(self):
        c,s,e,raw=self.fixture('open')
        k=IDS['drilling'];s.refresh(0,raw,e,1)
        self.assertEqual(s.temp[0],s.catalog(0)-s.known[0])
        v=s.variants(0,raw,e,1,s.known[0])
        base={(a.target,a.item):a for a,j,_ in s.options_facilities(0,e,1) if j==k}
        found=[a for a,j,rd in v if j==k and a.kind=='facility'];self.assertTrue(found)
        for a in found:
            b=base[a.target,a.item]
            self.assertAlmostEqual(a.cost,b.cost*s.rule(0).contract_fee)
            self.assertAlmostEqual(a.cash,b.cash*s.rule(0).contract_cash)
        s.known[0].add(k);s.refresh(0,raw,e,2);self.assertNotIn(k,s.temp[0])
        found=[a for a,j,rd in s.variants(0,raw,e,2,s.known[0]) if j==k and a.kind=='facility']
        self.assertTrue(found)
        for a in found:self.assertAlmostEqual(a.cost,base[a.target,a.item].cost)
    def test_direct_orders_and_hold_expiry(self):
        c,s,e,raw=self.fixture('hold')
        h,s,_=run_reference(c,s.w,s)
        self.assertTrue(s.hold_events)
        for r,k,age,used,keep in s.hold_events:
            self.assertLessEqual(age,3)
            self.assertFalse(keep and (used or age==3))
        for r,i,offer,known in s.access_history:
            self.assertFalse(set(offer)&set(known))
        self.assertTrue(all(x['national']<=c.slots for x in s.audit))
        self.assertTrue(all(x['paid']+x['direct']<=x['gross']+x['procure']+1e-6 for x in s.audit))
    def test_documentation_price_and_completion(self):
        c,s,e,raw=self.fixture('doc_open')
        s.refresh(0,raw,e,1);v=s.variants(0,raw,e,1,s.known[0])
        ordinary={(a.target,a.item,k):a for a,k,rd in v if a.kind=='facility' and not isinstance(a,DocumentedAction)}
        docs=[(a,k) for a,k,rd in v if isinstance(a,DocumentedAction)]
        self.assertTrue(docs)
        for a,k in docs:
            b=ordinary[a.target,a.item,k]
            self.assertAlmostEqual(a.cost-b.cost,.65*s.rule(0).rd_cost)
            self.assertAlmostEqual(a.cash-b.cash,.5)
            self.assertNotIn(k,s.known[0])
        self.assertTrue(all(k<len(BASE) for a,k in s.candidates_for_rd(0,raw,e,1)))
        # Fresh real campaign with the paid mechanism; run ledger assertions and
        # check any documented result had a corresponding paid installation.
        c=minimal_config(151,4,4,'corridor',True,('industrial','fortress','maneuver','commercial'),fixed=True,rounds=22)
        s=Study(c,make_hex_world(c),MOD['doc_open']);h,s,_=run_reference(c,s.w,s)
        for i in range(c.actors):
            st=s.stats_by[i]
            self.assertLessEqual(st['documented'],st['documentation_started'])
            self.assertLessEqual(st['documented'],sum(x[1]==i for x in s.facility_trace))
            self.assertEqual(len(s.known[i]),3+st['rd_completed']+st['documented'])
        s.ledger()
    def test_replay_control(self):
        for mode in ('none','ordinary','G','open','program'):
            a=run(('test',61,'duel',mode,'',False,'none',16,0,.6,False))
            b=run(('test',61,'duel',mode,'',False,'none',16,1,.6,False))
            self.assertEqual([x['score'] for x in a],[x['score'] for x in b])
if __name__=='__main__':unittest.main()
