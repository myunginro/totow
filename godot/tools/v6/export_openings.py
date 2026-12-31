"""Regenerate frozen V6 openings and no-order economy fixtures from research."""
from dataclasses import asdict
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "prototypes/v6_network8"))
from catalogue import Contract, Core, E, build  # noqa: E402

BASELINE = "1e69f8d326aeb06efff9e784af3924a595125ad7"
DATA = ROOT / "godot/data/v6"


def write(name, data):
    (DATA / name).write_text(json.dumps(data, indent=2, sort_keys=True, allow_nan=False) + "\n")


def export(scenario_id, seed, map_name, firm=False, denial=False):
    lab = build(
        seed, map_name, ["A"] * 4, seed % 4, "none", rounds=26, cls=Core,
        model="A", assurance="certified", roster=True, politics=True, firm=True,
        unified=True, compact=True, intent="baseline", maintenance="aggregate",
        foreign=False, strict=True, return_terms=False, operation="denial",
        standing="finished", contract_policy="priority", stress="none",
        bundle_variant="M", investment_policy="fixed", prepared="control",
    )
    world = lab.w
    opening = dict(
        schema=1, rules_revision="v6-economy-1", content_revision="core13-1",
        research=BASELINE, id=scenario_id, seed=seed, research_map=map_name,
        sites=[dict(asdict(site), office=lab.office.get(site.id, 0)) for site in world.sites],
        nations=[dict(id=n.id, capital=n.capital, trait=n.trait,
                      role=lab.c.roles[n.id], gold=n.gold, army=n.army, fleet=n.fleet,
                      known=sorted(lab.known[n.id])) for n in world.nations],
        edges=[dict(a=a, b=b, kind=kind, base=base)
               for (a, b), (kind, base) in sorted(world.edges.items())],
        gateways=sorted(lab.gateway_sites), rules=asdict(world.rules),
        recipes=E.recipes(world.rules), formations=[
            dict(asdict(unit), composition=lab.compositions.get(unit.id, {}))
            for unit in lab.alive()
        ],
        initial_bins=[dict(site=site, stock=dict(stock)) for site, stock in sorted(lab.bins.items())],
        stations=[list(entry) for entry in lab.stations(world, 1)],
    )
    write(scenario_id + ".json", opening)
    write(scenario_id + "-cells.json", dict(
        schema=1, research=BASELINE, scenario_id=scenario_id,
        sites=[dict(id=site.id, cells=sorted(world.territory_cells[site.id]),
                    assets=lab.asset_cells[site.id]) for site in world.sites],
    ))
    checkpoints = []
    # Compare the physical kernel with explicit empty orders and diplomacy.
    # No policy, politics, manufactured conversion or standing between ticks.
    for round_number in range(1, 5):
        term = None
        if firm and round_number == 2:
            _, source, destination, good, *_ = lab.network_flows[0]
            term = dict(id=0, seller=source[0], buyer=destination[0], good=good,
                        quantity=.4, price=.8, start=2, end=3)
            lab.contracts.append(Contract(0, term["seller"], term["buyer"],
                                          good, .4, .8, 2, 3))
        occupations = []
        if denial and 2 <= round_number <= 3:
            # Explicit fixture state, independent of any combat policy.
            for site_id, kinds in ((0, ("oil", "industry", "link")), (3, ("port",))):
                site = world.sites[site_id]
                cells = sorted({lab.asset_cells[site_id][kind] for kind in kinds})
                occupier = (site.owner + 1) % 4
                occupations.append(dict(site=site_id, owner=occupier, cells=cells))
        for claim in occupations:
            lab.footholds[claim["owner"], claim["site"]] = set(claim["cells"])
        E.settle_tick(world)
        with lab.economic_access():
            economy = E.economic(world, round_number, True, lab)
        lab.footholds.clear()
        checkpoints.append(dict(
            input_contract=term,
            input_occupations=occupations,
            firm=[dict(id=row["id"], due=row["due"], delivered=row["actual"])
                  for row in lab.delivery_rows if row["r"] == round_number],
            keys=[group[1] for _, group in sorted(economy["keys"].items())],
            totals={k: economy[k] for k in ("raw", "waste", "consumed", "stock_before", "stock_after", "trade", "payments")},
            nations=[{k: d[k] for k in ("power", "capacity", "food", "demand", "got", "imports", "exports", "short", "stockdraw")} for d in economy["by"]],
            gold=[n.gold for n in world.nations],
            stock=[t.stock.copy() for t in world.sites],
            edges=[dict(a=min(a[1], b[1]), b=max(a[1], b[1]), capacity=cap, used=economy["edge_used"][a,b])
                   for (a,b), cap in sorted(economy["edge_limit"].items())],
        ))
    return checkpoints


if __name__ == "__main__":
    DATA.mkdir(parents=True, exist_ok=True)
    source = ROOT / "prototypes/v6_network8/starter_manifest.json"
    write("core13-1.json", dict(json.loads(source.read_text()), schema=1, revision="core13-1", research=BASELINE))
    fixtures = {
        "corridor-4": export("corridor-4", 801, "developed"),
        "maritime-4": export("maritime-4", 802, "island_asym"),
        "corridor-firm": export("corridor-4", 801, "developed", firm=True),
        "maritime-denial": export("maritime-4", 802, "island_asym", denial=True),
    }
    output = ROOT / "godot/v6/fixtures"
    output.mkdir(exist_ok=True)
    (output / "opening_economy.json").write_text(json.dumps(fixtures, separators=(",", ":"), allow_nan=False) + "\n")
