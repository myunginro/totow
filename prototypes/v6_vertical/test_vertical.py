import unittest
from vertical import *
class PhysicalTests(unittest.TestCase):
    def fixture(self,**kw):
        c=minimal_config(2,2,3,'continental',True,fixed=True,rounds=18)
        s=VerticalGame(c,make_hex_world(c),rules('V',bundles=True,**kw))
        t=E.owner_sites(s.w,0)[0]
        t.factories=2;t.pending=0;t.recipes={'standard':2};t.link=1;t.warehouse=1
        for p in GOODS:t.geology[p]=2.;t.extraction[p]=.5
        return c,s,t
    def test_working_extraction_and_restore(self):
        c,s,t=self.fixture()
        s.installations[t.id].add('drilling');s.operating.add((t.id,'drilling'))
        with s.economic_access(True):self.assertAlmostEqual(t.extraction['oil'],.65)
        self.assertAlmostEqual(t.extraction['oil'],.5)
        t.extraction['oil']=0
        with s.economic_access(True):self.assertEqual(t.extraction['oil'],0)
    def test_route_cut_still_cut(self):
        c,s,t=self.fixture()
        j=next(j for j in s.w.adj[t.id] if s.w.edges[E.pair(t.id,j)][0]!='sea')
        k=E.pair(t.id,j);kind,base=s.w.edges[k]
        s.installations[t.id].add('terminal');s.operating.add((t.id,'terminal'))
        before=s.w.edge_factor.copy()
        plain=E.edge_cap(s.w,*k,kind,base)
        with s.economic_access(True):self.assertGreater(E.edge_cap(s.w,*k,kind,base),plain)
        s.w.cut.add(k)
        with s.economic_access(True):self.assertEqual(E.edge_cap(s.w,*k,kind,base),0)
        self.assertEqual(s.w.edge_factor,before)
    def test_depot_room(self):
        c,s,t=self.fixture()
        before=s.room(t)
        s.installations[t.id].add('depot');s.operating.add((t.id,'depot'))
        self.assertGreater(s.room(t),before)
        t.damage=.9
        self.assertFalse(s.working(t,'depot'))
    def test_site_cap_and_anchor(self):
        c,s,t=self.fixture(slots_per_site=1)
        self.assertTrue(s.bundle_legal(0,t,'tools|industry|standard'))
        t.factories=3
        self.assertFalse(s.bundle_legal(0,t,'tools|industry|standard'))
        s.installations[t.id].add('depot')
        self.assertFalse(s.can_install(0,t,'tools'))
        self.assertFalse(s.can_install(1,t,'depot'))
    def test_hands_and_ordinary(self):
        c,s,t=self.fixture(family_gate='local',relief=True)
        e=E.economic(s.w,1,True,s)
        for r in range(1,10):
            raw=s.raw(0,e,r);s.refresh(0,raw,e,r)
            self.assertLessEqual(len(s.temp[0]),3)
            self.assertFalse(s.temp[0]&s.known[0])
            self.assertTrue(s.temp[0]<=s.temp_deck[0])
            v=s.variants(0,raw,e,r,s.eligible(0))
            self.assertTrue(all(any(s.key_action(a)==s.key_action(b) and k==-1 for b,k,rd in v) for a in raw if a.kind in OPERATIONS or a.kind=='extract'))
    def test_research_institute_paid_option(self):
        c,s,t=self.fixture(institute_service=True)
        s.installations[t.id].add('institute');s.operating.add((t.id,'institute'))
        e=E.economic(s.w,1,True,s);raw=s.raw(0,e,1);s.refresh(0,raw,e,1)
        opts=s.candidates_for_rd(0,raw,e,1)
        local=[(a,k) for a,k in opts if a.target==t.id]
        self.assertTrue(local)
        for a,k in local:
            self.assertGreater(a.cost,0);self.assertGreater(a.cash,0)
            self.assertEqual(s.duration(a,s.rule(0),True,k),max(1,s.rule(0).rd_time-1))
        self.assertEqual(s.known[0],{0,1,2})
    def test_paid_campaign(self):
        c,s,t=self.fixture(composition=True,institute_service=True,practice=.3)
        h,s,_=run_reference(c,s.w,s)
        s.ledger()
        self.assertTrue(all(x['paid']+x['direct']<=x['gross']+x['procure']+1e-6 and x['national']<=c.slots for x in s.audit))
        self.assertEqual(sum(s.paid_assets.values()),len(s.facility_trace))
        self.assertAlmostEqual(sum(x[-1] for x in s.facility_trace),s.asset_spend['completed_capacity'])
        self.assertTrue(all(x[-1]>0 for x in s.facility_trace))
        for i in range(c.actors):self.assertEqual(len(s.known[i]),3+s.stats_by[i]['rd_completed'])
        for p in ('works','arms','naval'):self.assertLessEqual(s.asset_effect['delivered_'+p],s.asset_effect['need_'+p]+1e-6)
    def test_damage_and_capture(self):
        c,s,t=self.fixture()
        s.installations[t.id].add('tools');t.damage=.95
        s.tick(1);self.assertFalse(s.working(t,'tools'))
        t.owner=1;t.damage=0
        s.tick(2);self.assertIn('tools',s.installations[t.id]);self.assertEqual(s.asset_loss['captured'],1)
if __name__=='__main__':unittest.main()
