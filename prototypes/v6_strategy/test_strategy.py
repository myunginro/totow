import unittest
from strategy import *
from scenarios import campaign,shock,claim_fixture
from import_world import build_world

class StrategyTests(unittest.TestCase):
    def base(self,**kw):
        c=replace(StrategyConfig(actors=3,width=3,frontier=True,topology="continental",seed=17),**kw)
        w=E.make_world(erules(c));s=Strategy(c,w);s.tick(1);return c,w,s
    def test_hex_partition(self):
        for n in (2,4,6):
            for seed in range(5):
                c=StrategyConfig(actors=n,geography="hex",seed=seed);w=make_hex_world(c)
                self.assertEqual(len(w.nations),n)
                self.assertEqual(sum(len(x) for x in w.territory_cells.values()),len(w.hex_cells))
                self.assertTrue(all(6<=len(cells)<=12 and connected(cells) for cells in w.territory_cells.values()))
                self.assertTrue(all(v==3 for v in Counter(t.region for t in w.sites).values()))
                self.assertTrue(all(any(w.hex_cells.get(b)==j for a in w.territory_cells[i] for b in adjacent(a)) for (i,j),(kind,_) in w.edges.items() if kind=="land"))
    def test_hex_internal_split(self):
        c=StrategyConfig(geography="hex",frontier=True);w=make_hex_world(c);s=Strategy(c,w)
        same=[t for t in w.sites if t.region==w.sites[0].region and t.owner==w.sites[0].owner]
        if len(same)<2:return
        a,b=same[:2];self.assertEqual(s.key(w,a),s.key(w,b))
        for j in w.adj[a.id]:w.cut.add(E.pair(a.id,j))
        self.assertNotEqual(s.key(w,a),s.key(w,b))
    def test_determinism(self):
        c=StrategyConfig(geography="hex",seed=1,rounds=8,operations="combined",market_model="hybrid",raid=True)
        self.assertEqual(run(c),run(c))
    def test_closed_market_even_hybrid(self):
        c,w,s=self.base(diplomacy="closed",market_model="hybrid")
        x=E.economic(w,1,True,s);self.assertEqual(x["trade"],0)
    def test_hybrid_conservation(self):
        c,w,s=self.base(market_model="hybrid")
        for t in w.sites:
            if t.owner==0:t.geology["ore"]=8.;t.extraction["ore"]=1.
            if t.owner==1:t.geology["ore"]=0.;t.factories=2;t.recipes={"standard":2}
        x=E.economic(w,1,True,s)
        self.assertGreater(x["trade"],0)
        self.assertAlmostEqual(x["gold_before"],x["gold_after_trade"])
        for p in GOODS:self.assertAlmostEqual(x["stock_before"][p]+x["raw"][p],x["consumed"][p]+x["stock_after"][p]+x["waste"][p])
    def test_sanction_blocks_spot_and_contract(self):
        c,w,s=self.base(market_model="hybrid")
        s.contracts=[Contract(0,0,1,"oil",2,1,1,3)];w.embargo.add((0,1))
        E.economic(w,1,True,s);self.assertEqual(s.trade_links[0,1]+s.trade_links[1,0],0)
    def test_reserve_requires_prior_commitment(self):
        c,w,s=self.base(operations="reserve")
        s.units=[];u=s.spawn(0,"line",5,2.4,1);v=s.spawn(1,"mobile",8,2.4,1)
        u.objective=6;u.prepared_at=0;s.reserve_ready[v.id]=(2,5)
        e=E.economic(w,1,False,s)
        plans=[([Action(9,0,0,"attack",6,unit=u.id)],0,0,0),([],0,0,0),([],0,0,0)]
        s.respond(plans,e,1);self.assertEqual(v.site,8)
        s.respond(plans,e,2);self.assertEqual(v.site,6);self.assertNotIn(v.id,s.reserve_ready);self.assertEqual(s.stats["responses"],1)
    def test_no_double_response(self):
        c,w,s=self.base(operations="reserve")
        s.units=[];a=s.spawn(0,"line",5,2.4,1);b=s.spawn(0,"line",5,2.4,1);v=s.spawn(1,"mobile",8,2.4,1)
        a.objective=6;b.objective=7;a.prepared_at=b.prepared_at=0;s.reserve_ready[v.id]=(1,5)
        e=E.economic(w,1,False,s)
        plans=[([Action(9,0,0,"attack",6,unit=a.id),Action(9,0,0,"attack",7,unit=b.id)],0,0,0),([],0,0,0),([],0,0,0)]
        s.respond(plans,e,1);self.assertEqual(s.stats["responses"],1)
    def test_reserve_does_not_teleport(self):
        c,w,s=self.base(operations="reserve")
        s.units=[];a=s.spawn(0,"line",5,2.4,1);v=s.spawn(1,"line",11,2.4,1)
        a.objective=6;a.prepared_at=0;s.reserve_ready[v.id]=(1,5)
        e=E.economic(w,1,False,s);plans=[([Action(9,0,0,"attack",6,unit=a.id)],0,0,0),([],0,0,0),([],0,0,0)]
        s.respond(plans,e,1);self.assertEqual(v.site,11)
    def test_raid_no_capture(self):
        x=campaign(47001,"rear","raid",True);self.assertGreater(x["raids"],0);self.assertEqual(x["capture"],0)
    def test_bargain_only_conflict(self):
        a=claim_fixture(49000,True,True);b=claim_fixture(49000,True,False)
        self.assertEqual(a["deals"],1);self.assertGreater(a["deal_delivery"],0);self.assertEqual(b["deals"],0)
    def test_redundancy_protects_supply(self):
        a=shock(48000,"hybrid",False,True,True);b=shock(48000,"hybrid",False,True,False)
        self.assertAlmostEqual(sum(x["output"] for x in a["hist"]),sum(x["output"] for x in b["hist"]))
        self.assertGreater(a["alternative_volume"],b["alternative_volume"])
    def test_project_capacity(self):
        c=StrategyConfig(project_commitment=1.35,geography="hex",seed=1,rounds=10)
        x=run(c);self.assertGreater(x["project_capacity"],0)
    def test_conditional_claims_preserve_migration_and_contest(self):
        c,w,s=self.base(claim_mode="conditional")
        t=w.sites[6];t.owner=-1
        pop=sum(x.population for x in w.sites)
        s.resolve_claims(1,[(0,Action(4,0,0,"charter",6,"5"))])
        self.assertEqual(t.owner,0);self.assertGreater(t.integration,0)
        self.assertAlmostEqual(sum(x.population for x in w.sites),pop)
        c,w,s=self.base(claim_mode="conditional");w.sites[6].owner=-1
        s.resolve_claims(1,[(0,Action(4,0,0,"charter",6,"5")),(1,Action(4,0,0,"charter",6,"7"))])
        self.assertEqual(w.sites[6].owner,-1);self.assertEqual(len(s.claims),2)
    def test_actual_graph_import_if_source_available(self):
        p=Path(".worlds/6_6000.json")
        if not p.exists():p=Path("../../godot/data/worlds/6_6000.json")
        if not p.exists():self.skipTest("source world JSON not present")
        c=StrategyConfig(actors=6,geography="godot-region",frontier=False,topology="island",rounds=3)
        w=build_world(c,p);v=build_world(c,p,feature_concentration=.75)
        for good in GOODS:self.assertAlmostEqual(sum(t.geology[good] for t in w.sites),sum(t.geology[good] for t in v.sites))
        self.assertGreater(len(w.sites),60);self.assertEqual(len(w.nations),6)
        self.assertTrue(all(v==3 for v in Counter(t.region for t in w.sites).values()))
        x=run(c,w=w);self.assertGreater(x["output"],0)

if __name__=="__main__":unittest.main()
