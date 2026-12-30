# V6 acquisition research checkpoint (2026-12-30)

Parent: 93d14b58976fa4193af8c06c2e0211f84ab33003. Research only, no Godot or shared-engine changes.

Read in order: v6_finalists/RESULTS.md, v6_nations/RESULTS.md,
v6_agentcases/RESULTS.md, v6_hybrid/RESULTS.md. The current next-step document
is context/V6_RESEARCH_ROADMAP.md. Test scripts and design documents are
directly browseable; tables are included directly where compact. Four
evidence.zip files preserve data and recorded decisions. Extract from the
repository root using Python (paths inside each archive start at prototypes/):

```sh
python -m zipfile -e prototypes/v6_finalists/evidence.zip .
python -m zipfile -e prototypes/v6_nations/evidence.zip .
python -m zipfile -e prototypes/v6_agentcases/evidence.zip .
python -m zipfile -e prototypes/v6_hybrid/evidence.zip .
cd prototypes/v6_hybrid
python test_hybrid.py
python replay_tests.py
```

Finalist and agent/hybrid archives contain the non-code evidence from the
respective saved checkpoints; national archive omits the large per-campaign
*_cases.json.gz snapshots to keep the Git checkpoint compact. National
actor data, summaries, paired data, and decision probes remain included.
The full national checkpoint is retained separately in the research archive.
Compressed actor CSVs may need decompression for analysis scripts; see each
lab's RESULTS for commands and cohort definitions. Unfinished smoke runs and
generated caches are excluded. Exact replay uses immutable replies; seven
replays and six targeted hybrid tests were rerun at checkpoint and passed.
No claim of human validation or final balance. The two hybrid opportunity
mechanisms have not been combined in a single acquisition stream yet.
