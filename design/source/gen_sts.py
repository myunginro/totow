import json, os
os.chdir('/home/claude/uiux/project')
B = {'euro':'8c2f46d40e4d1fbc588db37919710034','litho':'2b6a206f201f38114bc6dd713da157d8','mid':'e97adfc97c061c42dbed6554bf993ecb',
     'paint':'e4f05846e293c77899e88a4245f3937b','block':'28b68bd0b1db8e97638be370a76a52d9','anno':'0f5f28aae8469a022f58f63b3ab3893f',
     'frost':'bccadf39168a696a342c17366ccfc39e','sc':'51703bfacd76d8c567930a4a24a3e30e','bad':'166d7c49524857f649d22329d5a7110c','ow':'ba0543ab34a57effcf3995c28ac101a0'}

RES = [('Gold','23','#d9a23a'),('Energy','3/4','#e2674a'),('Industry','7','#8a7560'),('Grain','40','#d8c25a'),
       ('Steel','12','#7d8ea0'),('Fuel','6','#3a3a3a'),('Luxuries','4','#9c5aa0'),('Veil','18','#3fb6b0')]
RACE = [('Novgara',24,'#c2552c'),('Kesselmark',21,'#2a62c9'),('Hanlin',19,'#8b4fb3'),('Tavaru',15,'#3e8a3a')]
WIRES = [('Frontier','Hanlin masses troops on our border.'),('Workers','The guilds ask for two Steel by round 12 (2 VP).'),('Engineers','A pontoon can carry us over the Ulwen this turn.')]

# shared structure CSS (positions, hand mechanics). Themes add looks.
BASE = '''
body{margin:0}
.root{width:1600px;height:900px;position:relative;overflow:hidden;overflow:clip;background-size:cover;background-position:center}
.hand{position:absolute;left:0;right:0;bottom:0;height:0}
.card{position:absolute;left:calc(50% - 85px + var(--x));bottom:var(--b);width:170px;height:240px;transform:rotate(var(--r));transform-origin:50% 100%;
 transition:transform .14s ease-out,translate .14s ease-out,bottom .14s ease-out,filter .14s;cursor:pointer;padding:0;box-sizing:border-box;text-align:left;display:flex;flex-direction:column;overflow:visible}
.hand .card:hover{transform:rotate(0deg) scale(1.32);bottom:14px;z-index:40}
.hand .card:hover ~ .card{translate:58px 0}
.hand .card:has(~ .card:hover){translate:-58px 0}
.card.dim{filter:saturate(.35) brightness(.8)}
.card .cost{position:absolute;left:-12px;top:-12px;width:40px;height:40px;border-radius:50%;display:flex;align-items:center;justify-content:center;z-index:2}
.card.dim .cost{color:#ff6a5a !important}
.card .art{height:92px;margin:0 10px;display:flex;align-items:center;justify-content:center;overflow:hidden}
.card .art svg{width:58px;height:58px}
.card .ic{display:none}
.card.is-rail .ic-rail{display:block}
.card.is-march .ic-march{display:block}
.card.is-seize .ic-seize{display:block}
.card.is-bridge .ic-bridge{display:block}
.card.is-charter .ic-charter{display:block}
.card.is-agent .ic-agent{display:block}
.card.is-order .ic-order{display:block}
.held,.aim,.backdrop{display:none}.held.on{display:flex}.aim.on,.backdrop.on{display:block}
.card .cname{padding:12px 12px 6px 34px;min-height:24px}
.card .ctype{align-self:center;margin-top:-10px;padding:2px 10px;position:relative;z-index:1}
.card .ctext{padding:8px 12px;flex:1}
.held{position:absolute;left:calc(50% - 85px);bottom:250px;transform:scale(1.15);z-index:60;pointer-events:none}
.backdrop{position:absolute;inset:0;background:transparent;border:0;cursor:default;z-index:30}
.hot{position:absolute;left:487px;top:240px;width:60px;height:60px;border-radius:50%;z-index:70;cursor:crosshair;animation:pulse 1s ease-in-out infinite alternate}
@keyframes pulse{from{transform:scale(.85)}to{transform:scale(1.15)}}
@media (prefers-reduced-motion: reduce){.hot{animation:none}.card{transition:none}}
.arrow{position:absolute;inset:0;z-index:65;pointer-events:none}
.orb{position:absolute;left:44px;bottom:118px;width:112px;height:112px;border-radius:50%;display:flex;flex-direction:column;align-items:center;justify-content:center;z-index:20}
.pile{position:absolute;bottom:22px;width:78px;height:96px;display:flex;flex-direction:column;align-items:center;justify-content:flex-end;padding-bottom:8px;box-sizing:border-box;z-index:20}
.pile .n{position:absolute;right:-10px;bottom:-8px;width:34px;height:34px;border-radius:50%;display:flex;align-items:center;justify-content:center}
.draw{left:30px}.disc{right:30px}
.endbtn{position:absolute;right:40px;bottom:140px;width:176px;height:64px;cursor:pointer;z-index:20}
.toast{position:absolute;left:50%;top:84px;transform:translateX(-50%);padding:8px 18px;z-index:50;white-space:nowrap}
.mm{position:absolute;right:24px;top:24px;width:150px;height:150px;overflow:hidden;background-size:cover;background-position:center}
.stand{position:absolute;right:190px;top:24px;width:220px;padding:12px 14px;box-sizing:border-box}
.region{position:absolute;right:24px;top:196px;width:330px;padding:16px;box-sizing:border-box}
.wires{position:absolute;left:24px;top:180px;width:290px;display:flex;flex-direction:column;gap:10px}
.wire{padding:10px 12px}
.ledger{position:absolute;left:24px;top:24px;width:430px;padding:12px 16px;box-sizing:border-box}
.resgrid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:4px 14px}
.res{display:flex;align-items:center;gap:6px;justify-content:space-between}
.res .k{display:flex;align-items:center;gap:6px}
.ri{width:12px;height:12px;display:inline-block;flex:none}
.row{display:flex;gap:8px;align-items:center;padding:3px 0}
.dot{width:12px;height:12px;border-radius:50%;flex:none}
.btns{display:flex;gap:8px;margin-top:12px}
.btns button{flex:1;height:44px;cursor:pointer}
'''

ICONS = {
 'rail':'<path d="M18 6 L10 58 M46 6 L54 58 M14 18 H50 M12 32 H52 M10 46 H54"/>',
 'march':'<path d="M8 40 H40 M30 30 L40 40 L30 50 M44 40 H56 M50 34 L56 40 L50 46 M10 24 C20 12 34 12 44 22"/>',
 'seize':'<path d="M14 54 V22 L22 14 V22 L32 12 L42 22 V14 L50 22 V54 Z M28 54 V42 H36 V54"/>',
 'bridge':'<path d="M4 40 H60 M8 40 C18 22 46 22 56 40 M16 40 V30 M24 40 V25 M32 40 V24 M40 40 V25 M48 40 V30 M4 50 C14 46 20 54 32 50 C44 46 50 54 60 50"/>',
 'charter':'<path d="M14 10 H46 C52 10 52 18 46 18 H18 V54 H50 V22 M22 28 H42 M22 36 H42 M22 44 H34 M14 10 C8 10 8 18 14 18"/>',
 'agent':'<path d="M6 32 C16 16 48 16 58 32 C48 48 16 48 6 32 Z"/><circle cx="32" cy="32" r="8"/>',
 'order':'<path d="M32 6 L38 24 L58 24 L42 36 L48 56 L32 44 L16 56 L22 36 L6 24 L26 24 Z"/>',
}

DECK = [
 dict(id='rail',name='Rail Bonds',cost=1,type='Action',kind='act',text='Lay a railway. +2 Industry.',target=False),
 dict(id='march',name='Forced March',cost=1,type='Army',kind='army',text='An army in reach takes one more step.',target=True),
 dict(id='seize',name='Seize the Parish',cost=2,type='Army',kind='army',text='Attack the forest parish of Velkaga.',target=True),
 dict(id='bridge',name='Pontoon Bridge',cost=0,type='Army',kind='army',text='Every river is bridged this turn.',target=False),
 dict(id='charter',name='Hanseatic Charter',cost=1,type='Signature',kind='sig',text='Open a trade route. Sell dearer.',target=True),
 dict(id='agent',name='Agent Provocateur',cost=1,type='Intrigue',kind='spy',text='Stir unrest in a rival region.',target=True),
 dict(id='order',name='Bellinstad Order',cost=1,type='Region',kind='reg',text='+3 Industry from Bellinstad.',target=False),
]

SCRIPT = r'''
class Component extends DCLogic {
  constructor(props) {
    super(props);
    this.state = { hand: ['rail','march','seize','bridge','charter','agent'], next: 6, sel: null, energy: 4, draw: 14, discard: 3, round: 10, msg: '' };
  }
  deck() { return DECK_JSON; }
  card(id) { return this.deck().find((c) => c.id === id); }
  play(id, onto) {
    const c = this.card(id); const s = this.state;
    this.setState({ hand: s.hand.filter((h) => h !== id), sel: null, energy: s.energy - c.cost, discard: s.discard + 1,
      msg: onto ? (c.name + ' played on ' + onto) : (c.name + ' played') });
  }
  pick(id) {
    const c = this.card(id); const s = this.state;
    if (s.sel === id) { if (!c.target) this.play(id); return; }
    if (c.cost > s.energy) { this.setState({ msg: 'Not enough energy for ' + c.name }); return; }
    this.setState({ sel: id, msg: c.target ? 'Choose a target on the map' : 'Click the card again to play it' });
  }
  endTurn() {
    const s = this.state; const d = this.deck(); const hand = []; let n = s.next;
    for (let i = 0; i < 5; i++) { hand.push(d[n % d.length].id); n++; }
    let draw = s.draw - 5, discard = s.discard + s.hand.length;
    if (draw < 0) { draw += discard; discard = 0; }
    this.setState({ hand, next: n, sel: null, energy: 4, draw, discard, round: s.round + 1, msg: 'Round ' + (s.round + 1) + ' begins' });
  }
  renderVals() {
    const s = this.state; const vis = s.hand.filter((h) => h !== s.sel); const n = vis.length; const mid = (n - 1) / 2;
    const cards = vis.map((id, i) => { const c = this.card(id); const o = i - mid;
      return { ...c, cls: 'k-' + c.kind + ' is-' + c.id + (c.cost > s.energy ? ' dim' : ''), x: (o * 112) + 'px', b: (-78 - o * o * 7) + 'px', r: (o * 5) + 'deg',
        ['is_' + c.id]: true, pick: () => this.pick(id) }; });
    const held = s.sel ? { ...this.card(s.sel), cls: 'k-' + this.card(s.sel).kind + ' is-' + s.sel, ['is_' + s.sel]: true } : { cls: '', name: '', cost: '', type: '', text: '' };
    return { cards, held, heldOn: s.sel ? 'on' : '', aimOn: (s.sel && this.card(s.sel).target) ? 'on' : '', energy: s.energy, draw: s.draw, discard: s.discard,
      round: s.round, msg: s.msg || 'Hover a card to read it. Click to pick it up.',
      cancel: () => this.setState({ sel: null, msg: '' }), hit: () => this.play(s.sel, 'Velkaga'), endTurn: () => this.endTurn() };
  }
}
'''

def card_inner(v):
    icons = ''.join(f'<svg class="ic ic-{k}" viewBox="0 0 64 64" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">{p}</svg>' for k, p in ICONS.items())
    return (f'<span class="cost">{{{{ {v}.cost }}}}</span><span class="cname">{{{{ {v}.name }}}}</span>'
            f'<span class="art">{icons}</span><span class="ctype">{{{{ {v}.type }}}}</span><span class="ctext">{{{{ {v}.text }}}}</span>')

def build(t):
    res_items = ''.join(f'<div class="res"><span class="k"><span class="ri" style="background: {c}"></span>{k}</span><b>{v}</b></div>' for k, v, c in RES)
    race = ''.join(f'<div class="row"><span class="dot" style="background: {c}"></span><span style="flex: 1">{n}</span><b>{vp}</b></div>' for n, vp, c in RACE)
    wires = ''.join(f'<div class="wire pnl"><div class="wh">{t["wire"]}{k}</div>{w}</div>' for k, w in WIRES)
    top = t.get('top') or f'''<div class="ledger pnl"><div style="display: flex; align-items: baseline; justify-content: space-between"><div class="ph" style="font-size: 26px">Kesselmark</div><div class="sub">Round {{{{round}}}} of 18 · 21 VP</div></div><div class="rule"></div><div class="resgrid">{res_items}</div></div>'''
    top = top.replace('%RES%', res_items)
    html = f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{t["title"]}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family={t["fonts"]}&display=swap" rel="stylesheet">
<style>
{BASE}
{t["css"]}
.root{{background-image:url(/_blob/{B[t["map"]]})}}
.mm{{background-image:url(/_blob/{B[t["map"]]})}}
</style>
</helmet>
<div class="root">
{t.get("decor", "")}
{top}
<div class="mm"></div>
<div class="stand pnl"><div class="ph" style="font-size: 16px; margin-bottom: 6px">{t["stand"]}</div>{race}</div>
<div class="region pnl">
<div class="sub">{t["kicker"]}</div>
<div class="ph" style="font-size: 32px; margin: 4px 0 8px">Bellinstad</div>
<div class="body">{t["body"]}</div>
<div class="btns"><button class="b1">{t["b1"]}</button><button class="b2">{t["b2"]}</button></div>
</div>
<div class="wires">{wires}</div>
<div class="toast">{{{{msg}}}}</div>
<button class="backdrop {{{{heldOn}}}}" aria-label="Put the card back" onClick="{{{{cancel}}}}"></button>
<div class="orb"><div class="on">{{{{energy}}}}/4</div><div class="ol">{t["energy"]}</div></div>
<div class="pile draw pnl"><svg viewBox="0 0 64 64" width="36" height="36" fill="none" stroke="currentColor" stroke-width="3" aria-hidden="true"><rect x="14" y="10" width="30" height="42" rx="3"/><rect x="20" y="14" width="30" height="42" rx="3"/></svg><div class="pl">Draw</div><div class="n">{{{{draw}}}}</div></div>
<div class="pile disc pnl"><svg viewBox="0 0 64 64" width="36" height="36" fill="none" stroke="currentColor" stroke-width="3" aria-hidden="true"><rect x="14" y="12" width="30" height="42" rx="3" transform="rotate(-12 29 33)"/><rect x="22" y="10" width="30" height="42" rx="3" transform="rotate(10 37 31)"/></svg><div class="pl">Discard</div><div class="n">{{{{discard}}}}</div></div>
<button class="endbtn" onClick="{{{{endTurn}}}}">{t["end"]}</button>
<div class="hand">
<sc-for list="{{{{cards}}}}" as="c" hint-placeholder-count="6">
<button class="card {{{{c.cls}}}}" style="--x: {{{{c.x}}}}; --b: {{{{c.b}}}}; --r: {{{{c.r}}}}" onClick="{{{{c.pick}}}}">{card_inner("c")}</button>
</sc-for>
</div>
<div class="card held {{{{held.cls}}}} {{{{heldOn}}}}">{card_inner("held")}</div>
<div class="aim {{{{aimOn}}}}">
<svg class="arrow" viewBox="0 0 1600 900" aria-hidden="true"><path d="M800 372 Q690 170 552 256" fill="none" stroke="var(--accent)" stroke-width="12" stroke-linecap="round" stroke-dasharray="1 20"/><path d="M536 267 L565 266 L552 242 Z" fill="var(--accent)"/></svg>
<button class="hot" aria-label="Target Velkaga" onClick="{{{{hit}}}}"></button>
</div>
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":1600,"height":900}}}}'>
{SCRIPT.replace("DECK_JSON", json.dumps([{k: d[k] for k in ("id","name","cost","type","kind","text","target")} for d in DECK]))}
</script>
</body>
</html>'''
    return html

THEMES = []
exec(open('/home/claude/uiux/themes_sts.py').read())

c = json.load(open('canvas.json'))
for i, t in enumerate(THEMES):
    fn = t['file'] + '.dc.html'
    open(fn, 'w').write(build(t))
    c['boards'][fn] = {"x": 10500 + (i % 2) * 1680, "y": (i // 2) * 1020, "w": 1600, "h": 900, "title": t['title'], "is_interactive": True}
    if fn not in c['order']:
        c['order'].append(fn)
c['notes']['t4'] = {"x": 10500, "y": -300, "text": "Ten full looks, map and interface, with a Slay the Spire hand (hover, click, target, end turn)", "kind": "title1", "maxW": 3280}
json.dump(c, open('canvas.json', 'w'), ensure_ascii=False, indent=0)
print([t['file'] for t in THEMES])
