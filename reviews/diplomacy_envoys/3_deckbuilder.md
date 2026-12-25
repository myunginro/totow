# Envoys: a deckbuilder's review

*Roguelike deckbuilder designer. Desk review only: nothing was played or simulated.*

## 1. Verdict

This is the first diplomacy draft that speaks the game's own language. The Dispatch and Develop already teach "pick 1 of 3", so a 3-bundle deal screen reads as a third reward screen. That beats the v4 offer screen, which is a spreadsheet, and Terms, which are a second economy.

The Grievance ledger is more emergent, but it can't say "pay me and I'll stop". Keep the ledger as state and let Envoys settle it.

Three parts are still bolted on: the rank track, propose-and-counter, and peace that depends on drawing a card. All three can be fixed.

## 2. Generated versus free choice

Generated bundles rule out five kinds of deal:
- a specific ask ("the wonder territory, not the forest");
- a deal about a third party ("join me against Qolla");
- a conditional deal;
- a three-way deal;
- a pure gift to a friend.

Losing gifts and conditional deals is a good thing: kingmaking and rules arguments live there. Losing the specific ask and the third party is not acceptable, because they are why anyone negotiates.

The designer's own phrase, "what you're negotiating over", points to the fix. **The Envoy names a subject when it is played:** a good, a territory, a third nation, or peace. Every bundle is built around that subject. That brings back intent without a menu.

## 3. Snowball

In war the leader gets the best deals, and war score already does the same. Outside war, tilt means nothing: if refusing costs nothing, the recipient simply refuses any bundle tilted against it. So outside war, leverage should change what appears in the bundles, not how far they tilt.

The corps is the right size. Seven candidates plus a nudge, against three, is worth perhaps +1 to +2 value. But a separate 0–3 rank fed by three sources is a new track, and that is the bolted-on part. Put the corps in the card instead (section 6).

## 4. Propose-and-counter or simultaneous match

Propose-and-counter is backwards for a card game. The proposer pays 1 Energy; the recipient gets a free pick from its own draw and the last word.

A blind simultaneous match is a coin flip, because two players rarely pick the same one of three.

Use a **curated spread** instead. The opener shapes the spread, then sends one or more bundles; the recipient takes one or declines. That is one exchange in one Plan, resolved at the Diplomacy step, and silence counts as declining. **One deal takes one round.**

## 5. Leverage and value table

- **War score ÷ 2 grows without limit,** because war score piles up every round a territory stays occupied. Cap war leverage at 4.
- **Missing inputs:** hostile armies on the recipient's border, and the recipient's own shortages. A good it is short of is worth 2.
- **The Oath is a flat 3 for any number of rounds.** Make it 1 per 2 rounds, minimum 2.
- **Territory ignores points.** A wonder territory carries 2–3 points. Price each point at about 3 value.
- **Honours are missing,** which takes away the biggest prize of peace.
- **Collusion:** without a limit, an Envoy deal is an uncapped Send. Count Resource lines against both sides' Send cap. Land moved by a bundle scores nothing (only Claim scores), and v4's two-battle rule stays.
- **Envoy spam** is already limited by the card: Keep, about one use per deck cycle. Allow at most 2 copies and add no other rules.

## 6. Card and deck fit, and corps progression

**The draw rate is the real problem.** With an 8-card starting deck, the Envoy is in hand in about 60% of rounds. By round 8, with about 18 cards, that falls to about 28%. For trade that is fine. For peace it is a disaster: a losing nation must not stay at war because its Envoy is in the discard pile.

The fix is already in the deck. **War Weariness can open peace:** play it at your enemy for 0 Energy, and it resolves free if peace is signed. Losers draw more War Weariness, so the side that needs peace gets the opener.

It also makes an archetype: a diplomatic nation thins its deck and adds a second Envoy.

**The corps, in vocabulary the game already has:**
- **Envoy (+)** shows 4 bundles. A card holds only one upgrade, so a player chooses between Cheaper (0 Energy), Draw and (+). That is a real choice.
- **Embassy,** a Rider development, gives one reroll.
- **A rare relic** lets you nudge one line.

**Don't call the development a Chancery.** Chancery is already an estate, and only some nations have it. Call it an **Embassy**. A development is still the right home: it can be occupied or razed, so a rival's embassy becomes a war goal.

**Commitments must not be cards.** Five Oaths and Charters in a deck would bury the Envoy. Track them on the relations row; Writs pay out at Upkeep on their own.

## 7. UX and AI

**On a phone:** Envoy, then nation, then subject, then 3–4 bundle cards. Each card has a "You give / They give" column pair, a tilt scale and at most 3 lines per side. The recipient answers with one tap. The whole flow takes under 30 seconds.

**CPUs** play it easily, scoring each bundle against a threshold weighted by their shortages; weight by context so humans can't farm mispricings.

## 8. My version

1. **Envoy** (court card, Keep, 1 Energy). Play it at a rival and name a subject: a good, an occupied territory, a third nation, or peace. One open negotiation per pair; at most 2 Envoys per deck.
2. **War Weariness** may be played at your enemy as a peace Envoy, for 0 Energy. It resolves free if peace is signed.
3. **Spread.** Deal 3 bundles around the subject, themed Resources, Land (war only) and Commitments. In war, bundles tilt 2 value per point of net leverage toward the opener. Outside war they stay within ±1 of even, and leverage decides the contents: their surplus, your shortages.
4. **Leverage** = war score difference ÷ 2 (max 4), +1 for a Grievance you hold against them, +1 if more than half their route income passes you, +1 for an army on their border, −1 at Renown 2 or less.
5. **Corps.** Envoy (+): 4 bundles. Embassy (a Rider, in a town or the Capital): 1 reroll. A rare relic: nudge one line one step. Each is lost with its source.
6. **Resolve.** The opener reshapes the spread and sends any bundles. The recipient takes one before Plan ends, or the offer lapses. Deals execute at the Diplomacy step; peace cancels that round's battles.
7. **Values.** Gold or a good is 1, or 2 if the receiver is short of it. A point is 3. Territory is 4 + its people + 3 per point. Oath is 1 per 2 rounds (min 2). Charter 2, Banner 3, Writ X, Forgive 2, Withdraw 2, Embargo 2 (+1 per route of the embargoer's it cuts).
8. **Limits.** Resource lines count toward Send caps. Land and points lines need two battles in the war. Land ceded by a bundle counts as Claimed and scores nothing extra.
9. **Commitments** are tracked, not cards. Breaking one gives the victim a Grievance and costs 2 Renown.

---

Verdict:
1. Better than the offer screen and Terms, and a partner to the Grievance ledger, not a rival.
2. The 3-bundle screen works because the game already teaches pick-1-of-3 twice.
3. The Envoy must name a subject, or generated deals lose all intent.
4. Replace propose-and-counter with a curated spread: the opener offers, the recipient picks, one round per deal.
5. Put the corps in the card and an Embassy, let War Weariness open peace, and keep commitments out of the deck.
