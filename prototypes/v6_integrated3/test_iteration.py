import unittest,pickle,json
from settlements import *
from assurance import one as assurance_game
class Test(unittest.TestCase):
    def fixture(self,cls=SettlementLab,**kw):
        s=build(542,'developed',['A']*4,2,'none',cls=cls,rounds=26,assurance='trial',**kw)
        s.tick(1)
        with s.economic_access():e=E.economic(s.w,1,False,s)
        return s,e
    def test_probe_identity_and_actual(self):
        s,e=self.fixture()
        def snap():return pickle.dumps((s.w,s.contracts,s.pacts,s.next_contract,s.stats,s.licenses,s.firm_log,s.last_delivery,s.leg_revenue,s.market_volume,s.delivery_rows,s.assurance_rows))
        before=snap();t=Compact(2,0,'oil',.1,1.2)
        result=s.probe_term(1,t);self.assertGreaterEqual(result['actual'],.05)
        self.assertEqual(before,snap())
        self.assertFalse(s.bind_compact(1,e,t,{0:{t}}));self.assertFalse(s.contracts)
        self.assertTrue(s.bind_compact(1,e,t,{0:{t},2:{t}}))
        with s.economic_access(True):E.economic(s.w,1,True,s)
        self.assertAlmostEqual(result['actual'],s.delivery_rows[0]['actual'])
        self.assertEqual(s.provisional[0]['state'],'trial')
    def test_strict_trial_transition(self):
        for delivery in (.02,.09):
            s,e=self.fixture();t=Compact(2,0,'oil',.1,1.2)
            self.assertTrue(s.bind_compact(1,e,t,{0:{t},2:{t}}))
            s.contracts[0].delivered=delivery;s.contracts[0].promised=.1
            s.negotiate(2,e);self.assertEqual(s.provisional[0]['state'],'trial')
            s.pacts[(0,2)]=9  # separate longer pact
            s.negotiate(3,e)
            self.assertEqual(s.provisional[0]['state'],'extended' if delivery>=.075 else 'expired')
            self.assertEqual(s.pacts[(0,2)],9)
            self.assertEqual(s.contracts[0].cancelled,delivery<.075)
    def test_typed_combat_no_double_scalar(self):
        s,e=self.fixture(maintenance='typed');u=next(x for x in s.alive(0) if x.domain=='land')
        s.supply[u.id]=.5;s.typed_supply[u.id]={'works':.2,'arms':.8}
        base=s.comp(u);a=s.army(u,e,1,{min(s.cells(u.site))})
        for k,v in base.items():self.assertAlmostEqual(a.comp[k],v*(.55+.45*(.2 if k in HEAVY else .8)))
        self.assertAlmostEqual(a.ready*(.55+.45*.5),s.readiness(u,e,1))
        self.assertEqual(base,s.comp(u))
    def test_return_validation_and_threshold(self):
        for amount,changed in ((.09,False),(.02,False),(.09,True)):
            s,e=self.fixture()
            t=next(t for t in s.w.sites if t.owner>=0 and t.id not in [n.capital for n in s.w.nations] and not any(u.site==t.id for u in s.alive()))
            former=t.owner;holder=(former+1)%4;t.owner=holder;t.integration=2;t.damage=.4
            s.captured_from[t.id]=(holder,former,1)
            term=ReturnTerm(t.id,holder,former,'oil',.1,1.2,4)
            self.assertFalse(s.bind_return(1,e,term,{holder:{term}}))
            # Controlled ledger fixture: no synthetic goods in live solver.
            x=Contract(99,former,holder,'oil',.1,1.2,1,4);x.delivered=amount;x.promised=.2
            s.contracts.append(x);s.return_pending[t.id]=(term,x.id,3)
            if changed:t.owner=(holder+1)%4
            before=(t.damage,dict(t.stock),dict(t.extraction),t.population)
            s.execute_returns(2);self.assertIn(t.id,s.return_pending)
            s.execute_returns(3);self.assertNotIn(t.id,s.return_pending)
            self.assertEqual(before,(t.damage,dict(t.stock),dict(t.extraction),t.population))
            success=amount>=.075 and not changed
            self.assertEqual(s.handbacks[-1]['status']=='returned',success)
            if success:self.assertEqual(t.owner,former);self.assertGreaterEqual(t.integration,1)
            if changed:self.assertEqual(t.owner,(holder+1)%4)
            if not success and not changed:self.assertEqual(t.owner,holder)
    def test_evidence_recovered(self):
        p=Path(__file__).parent
        for name,n in [('assurance',36),('objectives',90),('next_models',72),('settlements',36)]:
            rows=list(map(json.loads,(p/(name+'.jsonl')).read_text().splitlines()))
            self.assertEqual(len(rows),n)
            for x in rows:
                self.assertLess(max(x['roster_error'],x['cap_error'],x['stock_error']),1e-6)
                for c in x.get('contracts',[]):self.assertLessEqual(c['delivered'],c['promised']+EPS)
                for d in x.get('delivery',[]):
                    self.assertTrue(-EPS<=d['actual']<=d['due']+EPS<=d['nominal']+2*EPS)
                for r,i,u,good,need,got in x.get('allocations',[]):self.assertTrue(-EPS<=got<=need+EPS)
        groups=defaultdict(list)
        for x in map(json.loads,(Path(__file__).parent/'objectives.jsonl').read_text().splitlines()):groups[tuple(x['job'][:3])].append(x)
        for xs in groups.values():
            self.assertEqual(len(xs),5)
            for x in xs:
                self.assertEqual(x['history'][:10],xs[0]['history'][:10]);self.assertEqual(x['target'],xs[0]['target'])
    def test_exact_replay(self):
        j=(651,'developed','A','trial')
        self.assertEqual(assurance_game(j),assurance_game(j))
if __name__=='__main__':unittest.main()
