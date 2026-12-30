import unittest,pickle,json
from network import *
from collections import defaultdict

class TestNetwork(unittest.TestCase):
    def fixture(self,v,edges,needs,supplies):
        s=build(741,'developed',['A']*4,1,'none',cls=NetworkLab,rounds=26,network=v,firm=True)
        self.assertEqual(s.network_variant,v)
        gs={}
        for i in range(4):
            site=next(t for t in s.w.sites if t.owner==i)
            site.warehouse=1;site.stock=E.vec()
            gs[(i,0)]=E.Group((i,0),[site])
            gs[i,0].supply['oil']=supplies.get(i,0.)
            gs[i,0].demand['oil']=needs.get(i,0.)
        rt=E.Routing.__new__(E.Routing);rt.res={};rt.adj=defaultdict(list);rt.w=s.w
        for a,b,cap in edges:
            x,y=(a,0),(b,0)
            rt.res[E.pair(x,y)]=cap;rt.adj[x].append(y);rt.adj[y].append(x)
        rt.original=rt.res.copy()
        s.transit={E.pair(i,j):99 for i in range(4) for j in range(i+1,4)}
        return s,gs,rt,[10.]*4
    def trade(self,v,edges,needs,supplies,embargo=None):
        s,g,rt,gold=self.fixture(v,edges,needs,supplies)
        if embargo:s.w.embargo.add(embargo)
        z=s.market(s.w,4,g,rt,sorted(g),gold,True)
        self.assertAlmostEqual(sum(gold),40.)
        for k,q in rt.res.items():self.assertTrue(-EPS<=q<=rt.original[k]+EPS)
        for p in GOODS:self.assertAlmostEqual(sum(x.supply[p]+x.got[p] for x in g.values()),sum(supplies.values()) if p=='oil' else 0.)
        for row in s.network_flows:self.assertGreater(row[4],0.)
        return s,g,rt,gold,z
    def test_connection_mandatory_and_embargo(self):
        s,g,rt,gold,z=self.trade('base',[(0,2,2.)],{2:1.,3:1.},{0:2.})
        self.assertAlmostEqual(g[2,0].got['oil'],1.)
        self.assertEqual(g[3,0].got['oil'],0.)
        self.assertGreater(gold[0],10.)
        s,g,rt,gold,z=self.trade('base',[(0,2,2.)],{2:1.},{0:2.},(0,2))
        self.assertEqual(g[2,0].got['oil'],0.)
    def test_transit_infrastructure_externality(self):
        low,g,rt,gold,z=self.trade('price',[(0,1,2.),(1,2,2.)],{2:3.},{0:4.})
        high,h,rt2,gold2,z2=self.trade('price',[(0,1,3.),(1,2,3.)],{2:3.},{0:4.})
        self.assertAlmostEqual(g[2,0].got['oil'],2.)
        self.assertAlmostEqual(h[2,0].got['oil'],3.)
        self.assertGreater(gold2[0],gold[0])
        self.assertGreater(gold2[1],10.)
        s,g,rt,gold=self.fixture('price',[(0,1,3.),(1,2,3.)],{2:3.},{0:4.})
        del s.transit[1,2]
        s.market(s.w,4,g,rt,sorted(g),gold,True)
        self.assertEqual(g[2,0].got['oil'],0.)
    def test_nearest_not_cheapest(self):
        e=[(0,2,.55),(1,3,10.),(3,2,10.)]
        b,*_=self.trade('base',e,{2:.5},{0:.6,1:2.})
        n,*_=self.trade('near',e,{2:.5},{0:.6,1:2.})
        self.assertEqual(b.network_flows[0][1][0],1)
        self.assertEqual(n.network_flows[0][1][0],0)
    def test_price_only_reachable_and_scarcity(self):
        e=[(0,2,3.)]
        low,*_=self.trade('price',e,{2:.25},{0:2.})
        high,*_=self.trade('price',e,{2:2.},{0:2.})
        disconnected,*_=self.trade('price',e,{2:.25,3:9.},{0:2.})
        self.assertGreater(high.network_flows[0][5],low.network_flows[0][5])
        self.assertEqual(low.network_flows[0][5],disconnected.network_flows[0][5])
    def test_reserve_preserves_contract(self):
        s,g,rt,gold=self.fixture('reserve',[(0,2,3.)],{2:2.},{0:2.})
        s.contracts=[Contract(901,0,2,'oil',1.,1.,4,6)]
        s.market(s.w,4,g,rt,sorted(g),gold,True)
        self.assertAlmostEqual(s.contracts[0].delivered,1.)
        self.assertAlmostEqual(g[0,0].supply['oil'],1.)
        self.assertEqual(len(s.network_flows),0)
    def test_stock_sale_and_paid_plan(self):
        s,g,rt,gold=self.fixture('stockmarket',[(0,2,3.)],{2:1.},{0:0.})
        a=g[0,0];a.stockstart['oil']=2.5;a.reserve['oil']=1.25
        s.market(s.w,4,g,rt,sorted(g),gold,True)
        self.assertAlmostEqual(s.stock_sold,1.)
        self.assertAlmostEqual(a.stock_draw['oil'],1.)
        self.assertAlmostEqual(a.reserve['oil'],.25)
        self.assertEqual(a.supply['oil'],0.)
        self.assertAlmostEqual(g[2,0].got['oil'],1.)
        for planned in (False,True):
            s,g,rt,gold=self.fixture('plan',[(0,2,3.)],{2:2.},{0:2.})
            if planned:s.reserve_until[0]=7
            s.market(s.w,4,g,rt,sorted(g),gold,True)
            self.assertAlmostEqual(g[2,0].got['oil'],.75 if planned else 2.)
    def test_followup(self):
        rs=[json.loads(l) for l in (Path(__file__).parent/'followup.jsonl').read_text().splitlines()]
        self.assertEqual(len(rs),36)
        self.assertEqual(len({tuple(x['job']) for x in rs}),36)
        by={tuple(x['job']):x for x in rs}
        assert any(x['stock_sold']>0 for x in rs if x['job'][3]=='stockmarket')
        for x in rs:
            self.assertLess(max(x['cap_error'],x['stock_error'],x['roster_error']),1e-6)
            for r,d in x['market']:self.assertAlmostEqual(sum(d),0.,places=6)
            if x['job'][-1]=='cut':self.assertEqual(x['history'][:16],by[tuple(x['job'][:-1])+('none',)]['history'][:16])
    def test_preview_immutable(self):
        s,g,rt,gold=self.fixture('price',[(0,2,3.)],{2:1.},{0:2.})
        snap=lambda:pickle.dumps((s.w,s.pacts,s.contracts,s.stats,s.network_flows,s.held_back,s.actual_market))
        before=snap()
        s.market(s.w,4,g,rt,sorted(g),gold,False)
        self.assertEqual(before,snap())
    def test_real_campaign_parity(self):
        a=game((741,'developed','A','base','none'));b=one((741,'developed','A','full'))
        for k in ('history','scores','winner','stats','length'):self.assertEqual(a[k],b[k])
        self.assertEqual(a,game((741,'developed','A','base','none')))
    def test_real_campaigns(self):
        rs=[json.loads(l) for l in (Path(__file__).parent/'validated.jsonl').read_text().splitlines()]
        self.assertEqual(len(rs),84)
        self.assertEqual(len({tuple(x['job']) for x in rs}),84)
        by={tuple(x['job']):x for x in rs}
        for x in rs:
            self.assertLess(max(x['cap_error'],x['stock_error'],x['roster_error']),1e-6)
            for r,d in x['market']:self.assertAlmostEqual(sum(d),0.,places=6)
            if x['job'][-1]=='cut':
                self.assertEqual(x['history'][:16],by[tuple(x['job'][:-1])+('none',)]['history'][:16])
            for r in x['contracts']:self.assertTrue(-EPS<=r['actual']<=r['due']+EPS)
        for v in ('price','nodes','reserve','blend'):
            self.assertTrue(any(x['history']!=by[tuple(x['job'][:3])+('base',x['job'][4])]['history'] for x in rs if x['job'][3]==v),v)
if __name__=='__main__':unittest.main()
