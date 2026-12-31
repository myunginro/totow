import unittest,pickle,json
from prepared import *
from policy import PreparedPolicy

class TestPrepared(unittest.TestCase):
    def fixture(self,v='N',p='depot'):
        s=build(801,'developed',['A']*4,1,'none',cls=PreparedLab,rounds=26,bundle_variant=v,prepared=p,firm=True)
        gs={}
        for i in range(4):
            t=next(t for t in s.w.sites if t.owner==i);t.warehouse=1;t.stock=E.vec()
            gs[i,0]=E.Group((i,0),[t])
        gs[0,0].supply['oil']=2.
        rt=E.Routing.__new__(E.Routing);rt.res={((0,0),(2,0)):3.,((2,0),(3,0)):3.};rt.original=rt.res.copy()
        rt.adj={(0,0):[(2,0)],(2,0):[(0,0),(3,0)],(3,0):[(2,0)]};rt.w=s.w
        return s,gs,rt,[10.]*4
    def test_reserve_not_current_consumption_or_reexport(self):
        s,g,rt,gold=self.fixture();s.restrictions[0,2,'oil']=7
        s.contracts=[Contract(901,0,2,'oil',.6,1.,4,7,True),Contract(902,2,3,'oil',.4,1.,4,7,True)]
        s.market(s.w,4,g,rt,sorted(g),gold,True)
        self.assertAlmostEqual(s.contracts[0].delivered,.6)
        self.assertAlmostEqual(s.contracts[1].delivered,0.)
        self.assertAlmostEqual(g[2,0].got['oil'],0.)
        self.assertAlmostEqual(g[2,0].supply['oil'],.6)
        self.assertAlmostEqual(sum(gold),40.)
    def test_reserve_competes_after_spot_and_firm(self):
        s,g,rt,gold=self.fixture('M')
        g[2,0].demand['oil']=1.;g[0,0].supply['oil']=1.2
        s.contracts=[Contract(901,0,2,'oil',.8,1.,4,7,True)]
        s.market(s.w,4,g,rt,sorted(g),gold,True)
        self.assertAlmostEqual(g[2,0].got['oil'],1.)
        self.assertAlmostEqual(s.contracts[0].delivered,.2)
    def test_no_capacity_no_treasury_no_room(self):
        for mode in ('route','gold','room'):
            s,g,rt,gold=self.fixture();s.contracts=[Contract(901,0,2,'oil',.6,1.,4,7,True)]
            if mode=='route':rt.res[((0,0),(2,0))]=0.
            if mode=='gold':gold[2]=0.
            if mode=='room':g[2,0].sites[0].warehouse=0
            s.market(s.w,4,g,rt,sorted(g),gold,True)
            self.assertAlmostEqual(s.contracts[0].delivered,0.)
    def test_dry_immutable(self):
        s,g,rt,gold=self.fixture();s.contracts=[Contract(901,0,2,'oil',.6,1.,1,4,True)]
        s.tick(1)
        snap=lambda:pickle.dumps((s.w,s.contracts,s.stats,s.actual_market,s.reserve_rows,s.reserve_legs,s.cash_preview,s.next_contract))
        before=snap();s.dry(1);self.assertEqual(before,snap())
    def test_control_parity(self):
        a=campaign((801,'developed','A','M','control','none','A'))
        b=game((801,'developed','A','M','fixed','none','A'))
        for k in ('history','scores','winner','stats','length'):self.assertEqual(a[k],b[k])
    def test_replay(self):
        j=(802,'island_asym','A','N','both','none','A')
        self.assertEqual(campaign(j),campaign(j))
    def test_evidence(self):
        allrows={}
        for b,n in [('main',104),('stress',48),('policy',24)]:
            p=Path(__file__).parent/(b+'.jsonl')
            rows=list(map(json.loads,p.read_text().splitlines()));self.assertEqual(len(rows),n)
            allrows[b]={tuple(x['job']):x for x in rows};self.assertEqual(len(allrows[b]),n)
            for x in rows:
                self.assertLess(max(x['cap_error'],x['stock_error'],x['roster_error']),1e-6)
                for _,d in x['market']:self.assertAlmostEqual(sum(d),0.,places=6)
                for z in x['reserve']:self.assertTrue(-EPS<=z['actual']<=z['nominal']+EPS)
                for z in x['legs']:self.assertTrue(0<z['q']<=z['room']+EPS and z['price']>0)
                self.assertAlmostEqual(sum(z['q'] for z in x['legs']),sum(z['actual'] for z in x['reserve']))
                if x['job'][4] in ('control','stock'):self.assertFalse(x['reserve'])
                if x['cut_target'] is not None:
                    for r in range(17,20):self.assertAlmostEqual(x['history'][r-1]['imports'][x['cut_target']],0.)
        for b in ('stress','policy'):
            for j,x in allrows[b].items():
                if j[5]=='targetcut':
                    match=j[:5]+('none',)+j[6:]
                    control=allrows['main'][match] if b=='stress' else allrows[b][match]
                    self.assertEqual(x['history'][:16],control['history'][:16])
if __name__=='__main__':unittest.main()
