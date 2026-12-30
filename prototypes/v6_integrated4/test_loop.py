import unittest,pickle,random,json
from reserves import *
class Test(unittest.TestCase):
    def fixture(self,cls=ReserveLab,**kw):
        s=build(542,'developed',['A']*4,2,'none',cls=cls,rounds=26,assurance='trial',**kw)
        s.tick(1)
        with s.economic_access():e=E.economic(s.w,1,False,s)
        return s,e
    def test_denial_no_annex_and_counterclear(self):
        s,e=self.fixture();u=s.next_unit_by_id(0);j=19;t=s.w.sites[j];owner=t.owner
        self.assertNotEqual(u.owner,owner);self.assertTrue(s.targetable(u,j))
        u.objective=j;u.prepared_at=0
        s.tags={u.id:'deny:oil'};s.c=replace(s.c,capture_fraction=.01)
        class Win:
            def random(self):return 0.
        for r in range(4,8):
            s.used_defense=set();s.used_screen=set()
            s.local_battle(u.owner,j,[u],e,r,Win())
            self.assertEqual(t.owner,owner)
        self.assertTrue(s.footholds.get((u.owner,j)));self.assertIn((u.owner,j),s.denial)
        # Controlled defender fixture: ensure ready formation at site (not a
        # live gameplay teleport). Actual clear kernel uses conserved mass.
        d=next(x for x in s.alive(owner) if x.domain=='land');d.site=j;d.ready_at=1;d.fatigue=0
        s.used_defense=set();s.used_screen=set()
        before=len(s.footholds.get((u.owner,j),()))
        s.clear_battle(owner,j,u.owner,[d],e,8,Win())
        self.assertLess(len(s.footholds.get((u.owner,j),())),before)
        self.assertEqual(t.owner,owner);self.assertLess(s.roster_audit(),1e-6)
    def test_limited_peace_preview_no_mutation(self):
        s,e=self.fixture();u=s.next_unit_by_id(0);j=19;t=s.w.sites[j]
        key=(u.owner,j);s.denial[key]=('oil',1);s.footholds[key]={s.asset_cells[j]['oil']}
        before=pickle.dumps((s.w,s.pacts,s.contracts,s.footholds,s.denial,s.stats,s.next_contract))
        s.probe_term(1,Compact(t.owner,u.owner,'oil',.1,1.2))
        self.assertEqual(before,pickle.dumps((s.w,s.pacts,s.contracts,s.footholds,s.denial,s.stats,s.next_contract)))
        s.clear_pressure(u.owner,t.owner);self.assertNotIn(key,s.denial);self.assertNotIn(key,s.footholds)
    def test_reserve_is_actual_stock(self):
        s,e=self.fixture();b,f=self.fixture()
        s.contracts=[Contract(999,0,2,'food',.5,1.05,1,2,True)]
        # Actual paid market; stock arrives, not current civilian consumption.
        with s.economic_access(True):e=E.economic(s.w,1,True,s)
        with b.economic_access(True):f=E.economic(b.w,1,True,b)
        self.assertAlmostEqual(s.reserve_rows[0]['actual'],.5)
        self.assertAlmostEqual(sum(t.stock['food'] for t in s.w.sites if t.owner==2)-sum(t.stock['food'] for t in b.w.sites if t.owner==2),.5)
        self.assertAlmostEqual(e['by'][2]['food'],f['by'][2]['food'])
        self.assertAlmostEqual(sum(s.actual_market[0][1]),0.)
        self.assertAlmostEqual(s.contracts[0].delivered,.5)
    def test_dry_trade_no_state_change(self):
        s,e=self.fixture(TradeLab)
        before=pickle.dumps((s.w,s.pacts,s.contracts,s.stats,s.next_contract,s.actual_market))
        s.dry(1,FirmTerm(2,0,'oil',.1,1.2))
        self.assertEqual(before,pickle.dumps((s.w,s.pacts,s.contracts,s.stats,s.next_contract,s.actual_market)))
    def test_all_campaigns(self):
        root=Path(__file__).parent
        for name,n in [('operations',48),('trade',36),('holdout',96),('reserves',48)]:
            rows=list(map(json.loads,(root/(name+'.jsonl')).read_text().splitlines()));self.assertEqual(len(rows),n)
            for x in rows:
                self.assertLess(max(x['roster_error'],x['cap_error'],x['stock_error']),1e-6)
                for z in x.get('market',[]):self.assertAlmostEqual(sum(z[1]),0.,places=6)
                for z in x.get('contracts',[]):self.assertLessEqual(z['delivered'],z['promised']+EPS)
                for z in x.get('reserve',[]):self.assertTrue(-EPS<=z['actual']<=z['nominal']+EPS)
        g=defaultdict(dict)
        for x in map(json.loads,(root/'operations.jsonl').read_text().splitlines()):g[tuple(x['job'][:3])][tuple(x['job'][3:5])]=x
        for q in g.values():
            for x in q.values():
                self.assertEqual(x['history'][:10],q['annex','baseline']['history'][:10]);self.assertEqual(x['target'],q['annex','baseline']['target'])
        g=defaultdict(dict)
        for x in map(json.loads,(root/'holdout.jsonl').read_text().splitlines()):g[tuple(x['job'][:3])][x['job'][3]]=x
        for q in g.values():
            for v in ('cut','damage'):self.assertEqual(q[v]['history'][:16],q['full']['history'][:16])
        g=defaultdict(dict)
        for x in map(json.loads,(root/'reserves.jsonl').read_text().splitlines()):g[tuple(x['job'][:4])][x['job'][4]]=x
        for q in g.values():self.assertEqual(q['cut']['history'][:16],q['none']['history'][:16])
    def test_replay(self):
        from holdout import one
        j=(711,'developed','B','full')
        self.assertEqual(one(j),one(j))
if __name__=='__main__':unittest.main()
