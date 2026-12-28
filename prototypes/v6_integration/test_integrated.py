import unittest
from integrated import *

def fixture(**kwargs):
    c=replace(Config(actors=3,width=2,frontier=True,seed=13),**kwargs)
    w=E.make_world(erules(c));s=Systems(c,w);s.tick(1);return c,w,s
def econ(w,s,r=1):return E.economic(w,r,False,s)
def plans(s,orders):
    s.choose=lambda i,e,r:(orders.get(i,[]),0,s.w.nations[i].gold,0)
def border(w):
    return next((a,b) if w.sites[a].owner==0 else (b,a) for a,b in w.edges if {w.sites[a].owner,w.sites[b].owner}=={0,1} and w.edges[a,b][0]=="land")
class IntegrationTests(unittest.TestCase):
    def test_determinism_and_trace(self):
        c=Config(rounds=8,seed=4,settlement_base=.35,start_floor=1.2)
        a=simulate(c);b=simulate(c,True);b.pop("trace");self.assertEqual(a,b)
    def test_no_war(self):
        a=simulate(Config(frontier=True,war=False,rounds=10))
        self.assertEqual(a["battles"]+a["blockades"],0)
    def test_geological_conservation(self):
        c=Config(seed=8,start_floor=1.2)
        w=E.make_world(erules(c));before={p:sum(s.geology[p] for s in w.sites) for p in GOODS};Systems(c,w)
        for p in GOODS:self.assertAlmostEqual(before[p],sum(s.geology[p] for s in w.sites))
    def test_deploy_delay_and_mobile_range(self):
        c,w,s=fixture(topology="continental")
        u=s.spawn(0,"line",0,1.5,1);v=s.spawn(0,"mobile",0,1.5,1)
        self.assertGreater(len(s.reachable(v)),len(s.reachable(u)))
        target=s.reachable(u)[0];plans(s,{0:[Action(1,0,0,"deploy",target,unit=u.id)]})
        s.resolve_orders(econ(w,s),1);self.assertEqual(u.site,0);s.tick(2);self.assertEqual(u.site,target)
    def test_preparation_and_pact(self):
        c,w,s=fixture();a,b=border(w);u=s.spawn(0,"line",a,2,1)
        u.objective=b;u.prepared_at=1;plans(s,{0:[Action(1,0,0,"attack",b,unit=u.id)]})
        s.resolve_orders(econ(w,s),1);self.assertEqual(s.stats["battles"],0)
        s.pacts[0,1]=4;s.resolve_orders(econ(w,s,2),2);self.assertEqual(s.stats["battles"],0)
    def test_committed_entrench(self):
        c,w,s=fixture();u=s.alive(0)[0];plans(s,{0:[Action(1,0,0,"entrench",u.site,unit=u.id)]})
        s.resolve_orders(econ(w,s),1);self.assertEqual(u.entrench_from,2)
    def test_reactive_entrench(self):
        c,w,s=fixture(defense="reactive");u=s.alive(0)[0];plans(s,{0:[Action(1,0,0,"entrench",u.site,unit=u.id)]})
        s.resolve_orders(econ(w,s),1);self.assertEqual(u.entrench_from,1)
    def test_siege_cannot_occupy(self):
        c,w,s=fixture();a,b=border(w);u=s.spawn(0,"siege",a,2,1);u.objective=b;u.prepared_at=0
        s.pressure[0,b]=(5.,0);s.readiness=lambda u,e,r:1.
        plans(s,{0:[Action(1,0,0,"attack",b,unit=u.id)]})
        for r in range(1,8):
            u.size=2;s.resolve_orders(econ(w,s,r),r)
        self.assertGreater(s.stats["success"],0);self.assertEqual(w.sites[b].owner,1)
    def test_claims_migrate_and_integrate(self):
        c,w,s=fixture(frontier=False,topology="continental",settlement_base=.35)
        a,b=next((a,b) if w.sites[a].owner==0 else (b,a) for a,b in w.edges if {w.sites[a].owner,w.sites[b].owner}=={0,-1})
        total=sum(x.population for x in w.sites)
        s.resolve_claims(1,[(0,Action(1,0,0,"survey",b,str(a)))])
        self.assertEqual(w.sites[b].owner,-1)
        s.resolve_claims(2,[(0,Action(1,0,0,"charter",b,str(a)))])
        self.assertEqual(w.sites[b].owner,0);self.assertFalse(E.active(w.sites[b]));self.assertAlmostEqual(total,sum(x.population for x in w.sites))
        s.tick(3);s.tick(4);self.assertTrue(E.active(w.sites[b]))
    def test_disconnected_integration(self):
        c,w,s=fixture(frontier=False);t=next(x for x in w.sites if x.home==2 and x.owner<0);t.owner=0;t.integration=2
        for j in w.adj[t.id]:w.cut.add(E.pair(t.id,j))
        s.tick(2);self.assertEqual(t.integration,2);self.assertGreater(s.stats["integration_stalls"],0)
    def test_transit_requires_two_permissions(self):
        c,w,s=fixture(topology="continental")
        e=econ(w,s);route=E.Routing(w,e["groups"],e["keys"]);a=next(k for k in e["groups"] if k[0]==0);b=next(k for k in e["groups"] if k[0]==2)
        self.assertIsNone(s.route_between(route,a,b,1)[0]);s.transit[0,1]=4;self.assertIsNone(s.route_between(route,a,b,1)[0]);s.transit[1,2]=4
        self.assertIsNotNone(s.route_between(route,a,b,1)[0])
    def test_blockade_reduces_real_throughput(self):
        c,w,s=fixture(topology="island")
        a,b=next(k for k,v in w.edges.items() if v[0]=="sea" and w.sites[k[0]].owner!=w.sites[k[1]].owner)
        u=s.spawn(w.sites[a].owner,"fleet",a,2,1);u.objective=b
        cap=E.edge_cap(w,a,b,*w.edges[a,b]);s.blockades[a,b]=(u.owner,u.id,b,3);s.tick(2)
        self.assertAlmostEqual(E.edge_cap(w,a,b,*w.edges[a,b]),cap*.2)
        s.tick(4);self.assertAlmostEqual(E.edge_cap(w,a,b,*w.edges[a,b]),cap)
    def test_contract_embargo_prevents_delivery(self):
        c,w,s=fixture(topology="continental")
        s.contracts.append(Contract(0,0,1,"ore",1,1,1,2));w.embargo.add((0,1));e=E.economic(w,1,True,s)
        self.assertEqual(s.stats["delivered"],0);self.assertAlmostEqual(e["gold_before"],e["gold_after_trade"])
    def test_contract_delivers_and_stores(self):
        c,w,s=fixture(topology="continental")
        for t in w.sites:
            if t.owner==0:t.geology["ore"]=9;t.extraction["ore"]=1
            if t.owner==1:t.geology["ore"]=0;t.warehouse=2;t.factories=0
        s.contracts.append(Contract(0,0,1,"ore",1.5,1,1,2,True));e=E.economic(w,1,True,s)
        self.assertGreater(s.stats["stock_purchased"],0);self.assertAlmostEqual(e["gold_before"],e["gold_after_trade"])
    def test_preview_does_not_record_shipments(self):
        c,w,s=fixture();s.contracts.append(Contract(0,0,1,"ore",1,1,1,2));econ(w,s)
        self.assertEqual(s.stats["contract_checks"],0);self.assertEqual(s.contracts[0].promised,0)
    def test_internal_split(self):
        c,w,s=fixture();a,b=0,1;self.assertEqual(s.key(w,w.sites[a]),s.key(w,w.sites[b]));w.cut.add((a,b))
        self.assertNotEqual(s.key(w,w.sites[a]),s.key(w,w.sites[b]))
if __name__=="__main__":unittest.main()
