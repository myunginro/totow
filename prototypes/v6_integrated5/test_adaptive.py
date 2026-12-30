import unittest,json,pickle
from collections import defaultdict,Counter
from adaptive import *

class TestAdaptive(unittest.TestCase):
    def test_campaigns(self):
        rows=list(map(json.loads,(Path(__file__).parent/'adaptive.jsonl').read_text().splitlines()))
        self.assertEqual(len(rows),126)
        groups=defaultdict(dict)
        for x in rows:
            groups[tuple(x['job'][:3])][x['job'][3]]=x
            self.assertLess(max(x['cap_error'],x['stock_error'],x['roster_error']),1e-6)
            for a in x['reserve']:self.assertTrue(-EPS<=a['actual']<=a['nominal']+EPS)
            for f in x['forecast']:
                self.assertEqual(len(f['horizons']),3)
                self.assertTrue(all(h>=f['r'] for h in f['horizons']))
                p=f['plans'];i=x['target']['i']
                for q in p:
                    for margin,v in zip(q['margin'],q['forecasts']):
                        self.assertAlmostEqual(margin,v[i]-max(z for j,z in enumerate(v) if i!=j))
                    self.assertAlmostEqual(q['expected'],sum(a*b for a,b in zip(q['margin'],(.5,.25,.25))))
                    self.assertAlmostEqual(q['worst'],min(q['margin']))
                policy=x['job'][3]
                if policy in ('adaptive','expected'):
                    risk=.25 if policy=='adaptive' else 0.
                    self.assertEqual(f['picked'],max(p,key=lambda q:((1-risk)*q['expected']+risk*q['worst'],q['expected'],q['worst'],q['name']))['name'])
        self.assertEqual(len(groups),18)
        for g in groups.values():
            self.assertEqual(len(g),7)
            for x in g.values():
                self.assertEqual(x['target'],g['baseline']['target'])
                self.assertEqual(x['history'][:10],g['baseline']['history'][:10])
                if not x['target']:self.assertEqual(x['history'],g['baseline']['history'])
        self.assertTrue(any(g['baseline']['target'] for g in groups.values()))
    def test_replay(self):
        j=(732,'island_asym','A','adaptive')
        a=game(j);self.assertTrue(a['forecast']);self.assertEqual(a,game(j))
    def test_forecasting_no_material_mutation(self):
        class Audit(AdaptiveLab):
            checked=0
            def estimate_plans(self,e,r):
                def physical():
                    return pickle.dumps((self.w,self.pacts,self.contracts,self.stats,self.next_contract,self.actual_market,self.footholds,self.denial,self.licenses,self.cash_preview))
                old=physical();z=super().estimate_plans(e,r);self_case.assertEqual(old,physical());self.checked+=1
                return z
        self_case=self;seed=732;mp='island_asym';n=F.SCENARIOS[mp][0]
        s=build(seed,mp,['A']*n,seed%4,'none',rounds=26,cls=Audit,model='A',assurance='certified',roster=True,politics=True,firm=True,unified=True,compact=True,maintenance='aggregate',foreign=False,strict=True,return_terms=False,operation='denial',standing='finished',contract_policy='insurance',reserve_contracts=True,policy='adaptive')
        s.c=replace(s.c,end_mode='crisis')
        R.run_reference(s.c,s.w,s);self.assertGreater(s.checked,0)
if __name__=='__main__':unittest.main()
