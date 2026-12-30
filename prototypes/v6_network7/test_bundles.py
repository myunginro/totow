import unittest,pickle,json
from bundles import *

class TestBundles(unittest.TestCase):
    def fixture(self,v='N'):
        s=build(751,'developed',['A']*4,3,'none',cls=BundleLab,rounds=26,bundle_variant=v,firm=True)
        gs={}
        for i in range(4):
            t=next(t for t in s.w.sites if t.owner==i)
            gs[i,0]=E.Group((i,0),[t])
        gs[0,0].supply['oil']=2.;gs[2,0].demand['oil']=1.
        rt=E.Routing.__new__(E.Routing);rt.res={((0,0),(2,0)):3.};rt.original=rt.res.copy()
        rt.adj={(0,0):[(2,0)],(2,0):[(0,0)]};rt.w=s.w
        return s,gs,rt,[10.]*4
    def test_restriction_only_spot_not_contract(self):
        for variant in ('M','N'):
            s,g,rt,gold=self.fixture(variant)
            if variant=='N':s.restrictions[0,2,'oil']=7
            s.contracts=[Contract(901,0,2,'oil',.4,1.,4,7)]
            s.market(s.w,4,g,rt,sorted(g),gold,True)
            self.assertAlmostEqual(s.contracts[0].delivered,.4)
            self.assertAlmostEqual(g[2,0].got['oil'],.4 if variant=='N' else 1.)
            self.assertAlmostEqual(sum(gold),40.)
        s,g,rt,gold=self.fixture();s.restrictions[0,2,'oil']=7
        self.assertFalse(s.spot_allowed(0,2,'oil',7));self.assertTrue(s.spot_allowed(0,2,'oil',8))
        self.assertTrue(s.spot_allowed(0,2,'ore',7));self.assertTrue(s.spot_allowed(2,0,'oil',7))
        s.market(s.w,8,g,rt,sorted(g),gold,True);self.assertAlmostEqual(g[2,0].got['oil'],1.)
    def test_selective_gateway_nodes(self):
        dims=[]
        for v in ('R','H','M'):
            s,g,rt,gold=self.fixture(v)
            with s.economic_access():e=E.economic(s.w,1,False,s)
            dims.append(len(e['groups']))
            if v=='M':
                self.assertEqual(len(s.gateway_sites),len({s.w.sites[x].region for x in s.gateway_sites}))
                for i in s.gateway_sites:
                    t=s.w.sites[i]
                    if E.active(t):self.assertEqual(len(e['groups'][e['keys'][i]].sites),1)
                self.assertLess(len(s.gateway_sites),len(gateways(s.w)))
        self.assertLess(dims[0],dims[2]);self.assertLess(dims[2],dims[1])
    def test_paid_plan_preserves_existing_contract(self):
        s,g,rt,gold=self.fixture('L');s.reserve_until[0]=6
        t=g[0,0].sites[0];t.warehouse=2;t.stock=E.vec()
        s.contracts=[Contract(902,0,2,'oil',.5,1.,4,7)]
        s.market(s.w,4,g,rt,sorted(g),gold,True)
        self.assertAlmostEqual(s.contracts[0].delivered,.5)
        self.assertAlmostEqual(g[2,0].got['oil'],.5)
    def test_reference_parity(self):
        a=game((751,'developed','A','R','fixed','none','A'));b=one((751,'developed','A','full'))
        for k in ('history','scores','winner','stats','length'):self.assertEqual(a[k],b[k])
    def test_forecast_immutable_and_replay(self):
        owner=self
        class Audit(BundleLab):
            def link_preview(self,i,e,r,raw):
                snap=lambda:pickle.dumps((self.w,self.contracts,self.pacts,self.transit,self.stats,self.actual_market,self.cash_preview,self.reserve_until,self.restrictions))
                before=snap();q=super().link_preview(i,e,r,raw);owner.assertEqual(snap(),before);return q
        j=(752,'island_asym','A','N','adaptive','none','A')
        a=game(j,cls=Audit);self.assertTrue(a['quotes']);self.assertEqual(a,game(j))
    def test_all_campaigns(self):
        a=[json.loads(l) for l in (Path(__file__).parent/'bundles.jsonl').read_text().splitlines()]
        b=[json.loads(l) for l in (Path(__file__).parent/'selective.jsonl').read_text().splitlines()]
        self.assertEqual(len(a),96);self.assertEqual(len(b),48)
        rs=a+b;by={tuple(x['job']):x for x in rs};self.assertEqual(len(by),144)
        for x in rs:
            self.assertLess(max(x['cap_error'],x['stock_error'],x['roster_error']),1e-6)
            for r,d in x['market']:self.assertAlmostEqual(sum(d),0.,places=6)
            for row in x['contracts']:self.assertTrue(-EPS<=row['actual']<=row['due']+EPS)
            self.assertEqual(x['stats'].get('order_spot-control',0),len(x['restrictions']))
            for z in x['restrictions']:
                self.assertIn(x['job'][3],('S','N'));self.assertGreater(z['cost'],0.);self.assertGreater(z['cash'],0.)
                self.assertEqual(z['until'],z['r']+3)
                for r,src,dst,p,*_ in x['flows']:
                    if z['r']<r<=z['until']:self.assertFalse((src[0],dst[0],p)==(z['i'],z['j'],z['p']))
            if x['job'][5]=='cut':
                key=tuple(x['job'][:5])+('none',x['job'][6]);self.assertEqual(x['history'][:16],by[key]['history'][:16])
            if x['job'][4]=='adaptive' and x['job'][5]=='none' and x['job'][6]=='A':
                f=by[tuple(x['job'][:4])+('fixed','none','A')]
                self.assertEqual(x['history'][:6],f['history'][:6])
            if x['job'][6]=='G':self.assertFalse(x['specials'])
        self.assertTrue(any(x['restrictions'] for x in rs if x['job'][3]=='N'))
    def test_exposed_cut(self):
        rs=[json.loads(l) for l in (Path(__file__).parent/'stress.jsonl').read_text().splitlines()]
        self.assertEqual(len(rs),24)
        self.assertEqual(len({tuple(x['job']) for x in rs}),24)
        control={tuple(x['job']):x for p in ('bundles.jsonl','selective.jsonl') for x in map(json.loads,(Path(__file__).parent/p).read_text().splitlines())}
        for x in rs:
            base=control[tuple(x['job'][:5])+('none','A')]
            self.assertEqual(x['history'][:16],base['history'][:16])
            self.assertLess(max(x['roster_error'],x['stock_error'],x['cap_error']),1e-6)
            recent=base['state'][13:16]
            exp=[mean(sum(z['imports'][i].values()) for z in recent) for i in range(len(base['scores']))]
            i=max(range(len(exp)),key=lambda i:(exp[i],-i))
            self.assertAlmostEqual(x['cut_exposure'],exp[i])
            self.assertEqual(x['cut_target'],i if exp[i]>.05 else None)
            for _,d in x['market']:self.assertAlmostEqual(sum(d),0.,places=6)
            if x['cut_target'] is not None:
                for r in range(17,20):self.assertAlmostEqual(x['history'][r-1]['imports'][i],0.)
if __name__=='__main__':unittest.main()
