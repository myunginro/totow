# Competitive player brief
Play to develop the best sustainable and competitive nation, not to prove a
design. Same world and underlying rules in both cases. Keep private plans
and explain tradeoffs; no prior results, future info, source or rival private
files. Ordinary development, known designs, permanent research always direct.
Research costs 2.4 work over 2 funded rounds and .7 cash, one ongoing job.
Permanent design only available after resolution, separate construction paid.
A: rounds 2,5,8,11,... bring up to two unknown specialist contractors, one may
be held for next round only. Contractor project +12% work/+25% cash, no
knowledge; construction paid normally. B: same windows/hold but mission
expedites research: 2.4 work immediately instead of installments, 1.2 cash,
design learned after resolution. Normal R&D remains. G direct only; C has
3 contractors each round. Ignore any offers not worth acting on.
Physical projects compete with military orders for wallet; max two national
starts and one action per unit, all paid. Prior jobs automatically funded.
Residual industry and uncontrolled rounds automatic. Real economy requires
food, ore, oil, freight, local powered plant, cash and actual equipment.
Route cap/used are current regional flows on accessible links, repeated
physical links can share same group capacity. Weather/war may change routes.
Recipe inputs per powered output (food, oil, ore): standard 0,.68,.90;
heavy 0,.30,1.25; motor 0,1.05,.46; agro 1.15,.35,.22; precision .15,.12,1.20;
modular .15,.92,.24; bioprocess 1.4,.12,.26. See actual project previews.
Inspect your current request only. Use exact semantic keys from menu; choose
priority order (engine rechecks joint affordability, no substitution).
Each request contains all individually affordable generated options, not
guarantee all combine. Select 0-2 national actions and 0-1 operation/unit.
Operations: deploy, prepare, attack, raid, blockade, scout, reserve, entrench,
reshape. Other actions national. No forced use; pass if appropriate. Do not
overweight nation label. Public voluntary messages in multiplayer visible
at next controlled checkpoint; engine trade/treaties still automatic.
Write reply.json atomically (temp file then rename) as:
{"orders":["exact key",...],"hold":null,"why":"brief intent and expected effect","message":"optional public statement"}
hold integer from may_hold or null. Only unused, uncarried opportunity can
survive. If error.txt, correct reply. Do not read others' private files.
During each controlled round inspect changed state, reconsider actual
plans, distinguish offer choice from general economic changes. Debrief:
where did opportunity make an actual difference? Was a pivot useful or a
distraction? Did it shortcut research, exploit strength, or undermine
control? Did expectations match effects? What would you omit/refine?
