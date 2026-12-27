"""Reproducible staged matrix: war goals plus creative economic/scoring variations."""
from adaptive import Config,run
from dataclasses import replace
import argparse,csv
from collections import defaultdict
from pathlib import Path
from statistics import mean
from war_design import MODES

def matrix(stage):
    # Primary full factorial: density and actors independent, common economic model.
    if stage=="core":
        for n in (4,6,8):
            for d in (3,5,8):
                for m in MODES:
                    yield f"core-{m}",Config(n,n*d,18,war_mode=m)
    elif stage=="threshold":
        for n in (4,6,8):
            for mode in ("payback","limited"):
                for thresh in (3,6,10):
                    yield f"threshold-{mode}-{thresh}",Config(n,n*5,18,war_mode=mode,war_threshold=thresh)
    elif stage=="creative":
        # Paired changes from limited base. Test rules independently, not bundled.
        for n in (4,6,8):
            base=Config(n,n*5,18,war_mode="limited",war_threshold=6)
            for name,c in [
                ("limited-mid",base),
                ("short-truce",replace(base,truce_rounds=1)),
                ("long-truce",replace(base,truce_rounds=6)),
                ("rapid-maturation",replace(base,maturation=1)),
                ("patient-maturation",replace(base,maturation=4)),
                ("live-standing",replace(base,milestone_weight=0)),
                ("legacy-standing",replace(base,milestone_weight=3)),
                ("industrial-only",replace(base,model="A")),
                ("mobilized-labor",replace(base,model="C")),
                ("labor-scarcity",replace(base,labor=True)),
                ("no-trade",replace(base,trade=False)),
                ("long-campaign",replace(base,rounds=24)),
                ("preventive",replace(base,war_mode="preventive")),
                ("leverage",replace(base,war_mode="leverage")),
            ]:yield name,c
    elif stage=="frontier":
        for n in (4,6,8):
            base=Config(n,n*5,18,war_mode="limited",war_threshold=10,truce_rounds=6)
            for name,c in [
                ("reference",base),
                ("commit-one",replace(base,prep_rounds=1)),
                ("commit-two",replace(base,prep_rounds=2)),
                ("commit-three",replace(base,prep_rounds=3)),
                ("resource-belts",replace(base,clustered=True)),
                ("rapid-occupation",replace(base,integration_rounds=1)),
                ("slow-occupation",replace(base,integration_rounds=4)),
                ("commit-belts",replace(base,prep_rounds=2,clustered=True)),
                ("selective",replace(base,war_threshold=18)),
                ("selective-commit",replace(base,war_threshold=14,prep_rounds=2)),
                ("selective-leverage",replace(base,war_mode="leverage",prep_rounds=2)),
            ]:yield name,c
    elif stage=="holdout":
        # Different seeds and actor densities: check the candidate rule on unseen maps.
        for n in (4,6,8):
            for d in (4,6):
                for name,mode,threshold,truce,prep in (("baseline","baseline",1,3,0),("limited","limited",10,6,0),("commit","limited",10,6,2),("selective","limited",18,6,0),("leverage","leverage",10,6,2)):
                    yield f"holdout-{name}",Config(n,n*d,18,war_mode=mode,war_threshold=threshold,truce_rounds=truce,prep_rounds=prep)
    else:raise ValueError(stage)

METRICS=("battles","conquers","war_pairs","repeat_battles","war_goals","goal_acquire","goal_deny","peace_deals","peace_objective","peace_access","peace_exhaustion","peace_elimination","met_goals","fulfilled_interest","open_wars","mean_closed_duration","access_deliveries","access_volume","repeat_wars","trade_deals","trade_volume","damage","unused","military_share","leader_stays","winner_share","winner_gap","shortage_share","winner_attacker","mean_vp","mean_capacity","eliminated","settlements")
def trial(c,reference=None):
    x=run(c)
    if reference is None:reference=run(replace(c,war=False))
    ix=[i for i,v in enumerate(x["nation_attacks"]) if v]
    untouched=[i for i in range(c.actors) if i not in x["nation_engaged"]]
    delta=[x["nation_scores"][i]-reference["nation_scores"][i] for i in ix]
    success_ix=[i for i in ix if x["nation_wins"][i]]
    # Score margin against the best other nation, independently in each game.
    def margin(scores,i):return scores[i]-max(v for j,v in enumerate(scores) if j!=i)
    relative=[margin(x["nation_scores"],i)-margin(reference["nation_scores"],i) for i in ix]
    return dict(relative_delta=mean(relative) if relative else 0,relative_positive=sum(v>0 for v in relative),**{k:x.get(k,0) for k in METRICS},first_war=x["first_war"],
      attacker_delta=mean(delta) if delta else 0,attacker_n=len(ix),attacker_positive=sum(v>0 for v in delta),
      successful_attack_delta=mean(x["nation_scores"][i]-reference["nation_scores"][i] for i in success_ix) if success_ix else 0,successful_n=len(success_ix),
      untouched_n=len(untouched),untouched_delta=mean(x["nation_scores"][i]-reference["nation_scores"][i] for i in untouched) if untouched else 0,
      total_vp_delta=x["total_vp"]-reference["total_vp"])

def sweep(stage,seeds,offset):
    refs={}
    for label,c in matrix(stage):
        for s in range(offset,offset+seeds):
            c=replace(c,seed=s)
            # No-war reference does not need rerun for each war policy; cache by
            # all economic/horizon conditions that affect its peaceful trajectory.
            key=(c.actors,c.territories,c.rounds,c.model,c.trade,c.labor,c.seed,c.maturation,c.active_weight,c.milestone_weight,c.clustered)
            if key not in refs:refs[key]=run(replace(c,war=False,war_mode="baseline"))
            # With war disabled, experimental policy calls the same fallback and
            # does not consume random attack-estimation draws.
            yield dict(stage=stage,label=label,actors=c.actors,territories=c.territories,rounds=c.rounds,model=c.model,mode=c.war_mode,
              threshold=c.war_threshold,truce=c.truce_rounds,maturation=c.maturation,milestone_weight=c.milestone_weight,
              trade=c.trade,labor=c.labor,prep=c.prep_rounds,integration=c.integration_rounds,clustered=c.clustered,seed=s,**trial(c,refs[key]))

def summary(rows):
    groups=defaultdict(list)
    fields=("stage","label","actors","territories","rounds","model","mode","threshold","truce","maturation","milestone_weight","trade","labor","prep","integration","clustered")
    for x in rows:groups[tuple(x[k] for k in fields)].append(x)
    for key,g in groups.items():
        av=lambda k:mean(float(x[k]) for x in g)
        active=[x for x in g if x["first_war"]]
        att=[x for x in g if x["attacker_n"]]
        success=[x for x in g if x["successful_n"]]
        neut=[x for x in g if x["untouched_n"]]
        n=int(g[0]["actors"])
        vals=dict(zip(fields,key))
        vals.update(seeds=len(g),war_pct=100*len(active)/len(g),first_war=mean(x["first_war"] for x in active) if active else 0,
            battles_per_actor=av("battles")/n,conquests_per_actor=av("conquers")/n,trade_per_actor=av("trade_deals")/n,
            repeat_battle_pct=100*sum(x["repeat_battles"] for x in g)/max(1,sum(x["battles"] for x in g)),
            goals_per_game=av("war_goals"),peace_per_game=av("peace_deals"),objective_per_game=av("peace_objective"),access_per_game=av("peace_access"),
            exhaustion_per_game=av("peace_exhaustion"),deny_per_game=av("goal_deny"),open_per_game=av("open_wars"),
            fulfillment_pct=100*sum(x["fulfilled_interest"] for x in g)/max(1,sum(x["war_goals"] for x in g)),
            repeat_war_pct=100*sum(x["repeat_wars"] for x in g)/max(1,sum(x["war_goals"] for x in g)),
            closed_duration=sum(x["mean_closed_duration"]*x["peace_deals"] for x in g)/max(1,sum(x["peace_deals"] for x in g)),
            access_volume=av("access_volume"),idle_pct=100*av("unused"),military_pct=100*av("military_share"),
            relative_delta=mean(x["relative_delta"] for x in att) if att else 0,relative_positive_pct=100*sum(x["relative_positive"] for x in g)/max(1,sum(x["attacker_n"] for x in g)),
            attacker_delta=mean(x["attacker_delta"] for x in att) if att else 0,
            attacker_positive_pct=100*sum(x["attacker_positive"] for x in g)/max(1,sum(x["attacker_n"] for x in g)),
            successful_attack_delta=mean(x["successful_attack_delta"] for x in success) if success else 0,
            untouched_per_game=av("untouched_n"),untouched_delta=mean(x["untouched_delta"] for x in neut) if neut else 0,
            total_vp_delta=av("total_vp_delta"),mid_leader_pct=100*av("leader_stays"),winner_share=av("winner_share"),
            mean_vp=av("mean_vp"),mean_capacity=av("mean_capacity"),eliminated=av("eliminated"))
        yield {k:round(v,4) if isinstance(v,float) else v for k,v in vals.items()}

def write(path,rows):
    with path.open("w",newline="") as f:
        wr=csv.DictWriter(f,fieldnames=rows[0]);wr.writeheader();wr.writerows(rows)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--stage",choices=("core","threshold","creative","frontier","holdout"),required=True)
    p.add_argument("--seeds",type=int,default=24);p.add_argument("--offset",type=int,default=0)
    p.add_argument("--out",type=Path,default=Path("."))
    a=p.parse_args();a.out.mkdir(parents=True,exist_ok=True)
    rows=list(sweep(a.stage,a.seeds,a.offset));summ=list(summary(rows))
    write(a.out/f"war_{a.stage}_raw.csv",rows);write(a.out/f"war_{a.stage}_summary.csv",summ)
    print(f"{a.stage}: {len(rows)} scenario runs, {len(summ)} grouped configurations, seeds {a.offset}..{a.offset+a.seeds-1}")
if __name__=="__main__":main()
