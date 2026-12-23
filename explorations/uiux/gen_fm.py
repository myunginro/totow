import json, os, re
src = open('/home/claude/uiux/gen_sts.py').read()
exec(src[:src.index('THEMES = []')])   # BASE, SCRIPT, DECK machinery
os.chdir('/home/claude/uiux/project')
A = {'map_colour':'05137d5f179d96ef2f69723af1bf73be','map_mono':'649248338579a2ca80f919758ce4e33d','bombard':'5327608324c933d4746423cc9fafeeab',
 'mobilise':'49ba55a7e7869da4c75433b5c15e1572','factory':'db2e12e0d2ce3cabf6ac3af1be93f973','landship':'f2c830ffdcc55611bc8b70157ba90062',
 'uhlan':'88c4d23ad68660ec369b5ff5df5a2198','balloon':'fd41ca12129037032185980b160fd812','eagle':'42e0cce4c6f464464b34fe1b4db55811',
 'banner':'40dffe0bbda253c6b169054b94a4dc16','compass':'05021acf0b8cd7ebbf914d5c90a43641','conscripts':'1801cae0706a930a9cf09a6aff27893c',
 'grenadier':'9b124c11c9892abadc71381a4c1905f5','artillery':'06293056e1bfd5a69b1967b5d3d740d0','jager':'114296fef02448c2de1e2524ba63b623',
 'm_eagle':'c700396b73e19c642dc18cdc6cf79948','m_banner':'b922870c13e909ac6d0dbbdaeb90a6dc'}
U = lambda k: '/_blob/' + A[k]
FMDECK = [
 dict(id='bombard',name='Bombardment',cost=2,type='Army',kind='army',text='Break the walls of a target fort: +2 siege progress.',target=True,art='bombard'),
 dict(id='mobilise',name='Mobilise',cost=1,type='Army',kind='army',text='Reinforce a friendly army this turn: +1 Line.',target=False,art='mobilise'),
 dict(id='bonds',name='Rail Bonds',cost=1,type='Works',kind='act',text='+3 Works into the pool; lay a rail.',target=False,art='factory'),
 dict(id='march',name='Forced March',cost=1,type='Army',kind='army',text='An army moves one more region.',target=True,art='uhlan'),
 dict(id='balloon',name='Balloon',cost=0,type='Scout',kind='spy',text='See the posture of one army this round.',target=True,art='balloon'),
 dict(id='landship',name='Landship',cost=2,type='Industry',kind='act',text='Muster a Landship at an Industrial region, -2 Works.',target=False,art='landship'),
]
UNITS = [('Line Infantry','conscripts',3,6,'x4'),('Light Infantry','jager',3,6,'x2'),('Guards','grenadier',5,9,'x2'),('Field Artillery','artillery',4,5,'x1'),('Landship','landship',9,10,'x1')]
RACE = [('Novgara',24,'#9b5a4a'),('Kesselmark',21,'#4f6788'),('Hanlin',19,'#8a6a8e'),('Tavaru',15,'#6f8a55')]
LEDG = [('Conquest',[2,4,1,1]),('Commerce',[6,2,3,5]),('Works',[3,7,4,2]),('Discovery',[2,1,5,6])]
WIRES = [('Telegram · Frontier','Hanlin masses troops on our border. Advise.'),('Telegram · Workers','The guilds ask two Materiel by the Diet of round XII.'),('Telegram · Engineers','A pontoon can carry the Corps over the Ulwen this round.')]

def card_html(v):
    arts = ''.join(f'<img class="ca ca-{d["id"]}" src="{U(d["art"])}" alt="">' for d in FMDECK)
    return (f'<span class="cost">{{{{ {v}.cost }}}}</span><span class="cname">{{{{ {v}.name }}}}</span>'
            f'<span class="art">{arts}</span><span class="ctype">{{{{ {v}.type }}}}</span><span class="ctext">{{{{ {v}.text }}}}</span>')

def build(mono):
    ink = '#1d1a16' if mono else '#2b2620'
    acc = '#1d1a16' if mono else '#8e3b2e'
    navy = '#3a3a3a' if mono else '#33475f'
    paper = '#f3efe6' if mono else '#f2e9d6'
    filt = 'filter:grayscale(1) contrast(1.15);' if mono else ''
    css = f'''
.root{{--accent:{acc};font-family:'IM Fell English',serif;color:{ink};background-image:url({U('map_mono' if mono else 'map_colour')})}}
.mm{{display:none}}
.pnl{{background:{paper};border:1.5px solid {ink};box-shadow:inset 0 0 0 4px {paper},inset 0 0 0 5px {ink},3px 4px 0 rgba(40,30,20,.25);border-radius:2px}}
.ph{{font-family:'IM Fell English SC',serif;color:{ink};letter-spacing:.02em}}
.sub{{font-style:italic;font-size:15px;color:#5a5044}}
.rule{{height:1px;background:{ink};margin:7px 0;box-shadow:0 3px 0 {paper},0 4px 0 {ink}}}
.wire{{font-size:15px;line-height:1.3;transform:rotate(-.6deg)}}.wire:nth-child(2){{transform:rotate(.7deg)}}
.wh{{font:13px 'IM Fell English SC';color:{acc};margin-bottom:3px;letter-spacing:.05em}}
.wires{{top:200px;width:280px}}
.ca{{display:none;width:100%;height:100%;object-fit:cover;{filt}}}
''' + ''.join(f'.card.is-{d["id"]} .ca-{d["id"]}{{display:block}}\n' for d in FMDECK) + f'''
.card{{background:{paper};border:1.5px solid {ink};border-radius:3px;box-shadow:inset 0 0 0 4px {paper},inset 0 0 0 5px {ink},4px 6px 10px rgba(30,20,10,.35);color:{ink};font-family:'IM Fell English',serif}}
.card .cost{{left:-10px;top:-10px;width:36px;height:36px;background:{paper};border:1.5px solid {ink};box-shadow:inset 0 0 0 3px {paper},inset 0 0 0 4px {ink};font:20px 'IM Fell English SC';color:{acc}}}
.card .cname{{font:13px/1.05 'IM Fell English SC';padding:11px 6px 5px 24px;text-align:center;white-space:normal;overflow:visible;text-overflow:clip}}
.card .art{{height:92px;margin:0 9px;border:1px solid {ink};background:#e8dfcb;padding:0}}
.card .ctype{{margin-top:4px;font:italic 12px 'IM Fell English';color:#5a5044;background:none}}
.card .ctext{{font:italic 13px/1.25 'IM Fell English';text-align:center;padding:4px 10px 10px}}
.orb{{background:{('radial-gradient(circle at 40% 35%,#6b6b6b,#1d1a16 70%)' if mono else 'radial-gradient(circle at 40% 35%,#b5513f,#7a2a1f 70%)')};color:#f2e9d6;border-radius:50%;box-shadow:0 0 0 3px {paper},0 0 0 4.5px {ink},2px 4px 6px rgba(0,0,0,.35);
  clip-path:polygon(50% 0,58% 5%,67% 2%,72% 9%,82% 8%,84% 17%,93% 20%,91% 30%,99% 36%,94% 45%,100% 52%,94% 60%,98% 68%,90% 73%,91% 83%,82% 85%,79% 94%,69% 93%,62% 100%,53% 95%,45% 100%,38% 94%,29% 97%,25% 88%,15% 87%,15% 77%,6% 72%,9% 63%,1% 57%,6% 48%,0 40%,8% 34%,5% 25%,14% 21%,15% 11%,25% 10%,29% 2%,38% 6%,45% 0)}}
.on{{font:32px 'IM Fell English SC'}}.ol{{font:italic 12px 'IM Fell English'}}
.pile{{color:{ink}}}.pl{{font:italic 11px 'IM Fell English';white-space:nowrap}}.pile .n{{background:{paper};border:1.5px solid {ink};color:{ink};font:14px 'IM Fell English SC'}}
.endbtn{{background:{paper};border:1.5px solid {ink};box-shadow:inset 0 0 0 3px {paper},inset 0 0 0 4px {ink},3px 4px 0 rgba(40,30,20,.3);font:18px 'IM Fell English SC';color:{acc};letter-spacing:.04em}}
.toast{{background:{paper};border:1px solid {ink};font:italic 15px 'IM Fell English';box-shadow:2px 3px 0 rgba(40,30,20,.25)}}
.hot{{border:2px dashed {acc};background:radial-gradient(circle,rgba(142,59,46,.25),transparent 70%)}}
.res{{display:flex;align-items:center;gap:6px;font:16px 'IM Fell English'}}.res b{{font-weight:400;font-family:'IM Fell English SC'}}
.res svg{{width:22px;height:22px}}
.utab{{width:100%;border-collapse:collapse;font-size:14px}}.utab th{{font:12px 'IM Fell English SC';text-align:left;border-bottom:1px solid {ink};padding:2px 4px}}
.utab td{{padding:2px 4px;border-bottom:1px dotted #8a7c66;font-style:italic}}.utab img{{height:30px;width:34px;object-fit:contain;vertical-align:middle;{filt}}}
.post{{display:flex;gap:6px;margin-top:8px}}.post button{{flex:1;height:32px;background:{paper};border:1px solid {ink};font:14px 'IM Fell English SC';color:{ink};cursor:pointer}}
.post button.sel{{background:{navy};color:{paper}}}
.lbar{{display:flex;align-items:center;gap:6px;font-size:13px;margin:3px 0}}.lbar span{{width:72px;font-style:italic}}
.lbar i{{display:inline-block;height:9px;border:1px solid {ink};background:repeating-linear-gradient(45deg,{ink} 0 1px,transparent 1px 4px)}}
.lbar i.me{{background:{navy if not mono else ink}}}
'''
    res_icons = {
     'Gold':'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.4"><ellipse cx="12" cy="17" rx="7" ry="2.5"/><path d="M5 17v-3c0 1.4 3.1 2.5 7 2.5s7-1.1 7-2.5v3M5 14v-3c0 1.4 3.1 2.5 7 2.5s7-1.1 7-2.5v3"/><ellipse cx="12" cy="11" rx="7" ry="2.5"/></svg>',
     'Grain':'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.4"><path d="M12 22V6M12 9c-3-1-4-3-4-5 2 0 4 2 4 5zm0 0c3-1 4-3 4-5-2 0-4 2-4 5zm0 5c-3-1-4-3-4-5 2 0 4 2 4 5zm0 0c3-1 4-3 4-5-2 0-4 2-4 5z"/></svg>',
     'Materiel':'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.4"><path d="M3 17l3-6h12l3 6zM6 11l2-4h8l2 4"/></svg>',
     'Luxuries':'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.4"><path d="M10 3h4M11 3v5l-5 9a3 3 0 0 0 3 4h6a3 3 0 0 0 3-4l-5-9V3"/><path d="M8 15h8"/></svg>',
     'Works':'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.4"><circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M5 5l2 2M17 17l2 2M5 19l2-2M17 7l2-2"/></svg>'}
    resv = [('Gold','23'),('Grain','40'),('Materiel','12'),('Luxuries','4'),('Works','7')]
    res = ''.join(f'<div class="res" title="{k}">{res_icons[k]}<b>{v}</b></div>' for k,v in resv)
    RC = [(n,v,('#222','#555','#888','#bbb')[i] if mono else c) for i,(n,v,c) in enumerate(RACE)]
    race = ''.join(f'<div class="row"><span class="dot" style="background: {c}"></span><span style="flex: 1">{n}</span><b style="font-family: IM Fell English SC; font-weight: 400">{vp}</b></div>' for n,vp,c in RC)
    ledg = ''.join(f'<div class="lbar"><span>{n}</span>' + ''.join(f'<i class="{"me" if j==1 else ""}" style="width: {v*7}px" title="{RACE[j][0]}"></i>' for j,v in enumerate(vals)) + '</div>' for n,vals in LEDG)
    wires = ''.join(f'<div class="wire pnl"><div class="wh">{k}</div>{w}</div>' for k,w in WIRES)
    units = ''.join(f'<tr><td><img src="{U(img)}" alt=""> {n}</td><td>{s}</td><td>{m}</td><td>{z}</td></tr>' for n,img,s,m,z in UNITS)
    deck_js = json.dumps([{k: d[k] for k in ('id','name','cost','type','kind','text','target')} for d in FMDECK])
    script = SCRIPT.replace('DECK_JSON', deck_js).replace("hand: ['rail','march','seize','bridge','charter','agent']","hand: ['bombard','mobilise','bonds','march','balloon','landship']")
    script = script.replace("hit: () => this.play(s.sel, 'Velkaga')","hit: () => this.play(s.sel, 'Velkaga')").replace("'Hover a card to read it. Click to pick it up.'","'Planning: 2:14 remain. Hover a card to read it; click to pick it up.'")
    title = 'Field manual · ink' if mono else 'Field manual · watercolour'
    html = f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=IM+Fell+English:ital@0;1&family=IM+Fell+English+SC&display=swap" rel="stylesheet">
<style>
{BASE}
{css}
</style>
</helmet>
<div class="root">
<div class="pnl" style="position: absolute; left: 24px; top: 20px; width: 400px; padding: 12px 16px; box-sizing: border-box">
<div style="display: flex; align-items: center; gap: 12px"><img src="{U('m_banner' if mono else 'banner')}" alt="" style="height: 64px; width: 38px; object-fit: cover"><div><div class="ph" style="font-size: 30px; line-height: 1">Kesselmark</div><div class="sub">Round X of XVIII &middot; the Iron era</div></div></div>
<div class="rule"></div>
<div style="display: flex; justify-content: space-between">{res}</div>
</div>
<img src="{U('m_eagle' if mono else 'eagle')}" alt="" style="position: absolute; left: 50%; top: 0; width: 260px; transform: translateX(-50%); mix-blend-mode: multiply; pointer-events: none; -webkit-mask-image: radial-gradient(ellipse 50% 50% at 50% 50%, #000 55%, transparent 72%); mask-image: radial-gradient(ellipse 50% 50% at 50% 50%, #000 55%, transparent 72%)">
<div class="pnl" style="position: absolute; right: 24px; top: 20px; width: 360px; padding: 12px 16px; box-sizing: border-box">
<div style="display: flex; justify-content: space-between; align-items: baseline"><div class="ph" style="font-size: 18px">The Standings</div><div class="sub" style="font-size: 13px">projected</div></div>
<div class="rule"></div>
<div style="display: grid; grid-template-columns: 130px minmax(0, 1fr); gap: 4px 14px"><div>{race}</div><div>{ledg}</div></div>
</div>
<div class="pnl" style="position: absolute; right: 24px; top: 236px; width: 360px; padding: 12px 16px; box-sizing: border-box">
<div style="display: flex; align-items: baseline; justify-content: space-between"><div class="ph" style="font-size: 22px">I. Corps</div><div class="sub" style="font-size: 13px">at Bellinstad &middot; 2 moves left</div></div>
<div class="rule"></div>
<table class="utab"><thead><tr><th>Unit</th><th>Pow</th><th>Mor</th><th>Size</th></tr></thead><tbody>{units}</tbody></table>
<div class="sub" style="font-size: 13px; margin-top: 8px">Posture (hidden from rivals)</div>
<div class="post"><button class="sel">Hold</button><button>Counter</button><button>Withdraw</button><button>Support</button></div>
</div>
<div class="wires">{wires}</div>
<img src="{U('compass')}" alt="" style="position: absolute; right: 420px; top: 520px; width: 84px; {filt} mix-blend-mode: multiply; opacity: .9; pointer-events: none; -webkit-mask-image: radial-gradient(circle, #000 52%, transparent 70%); mask-image: radial-gradient(circle, #000 52%, transparent 70%)">
<div class="toast">{{{{msg}}}}</div>
<button class="backdrop {{{{heldOn}}}}" aria-label="Put the card back" onClick="{{{{cancel}}}}"></button>
<div class="orb"><div class="on">{{{{energy}}}}/4</div><div class="ol">Energy</div></div>
<div class="pile draw pnl"><svg viewBox="0 0 64 64" width="34" height="34" fill="none" stroke="currentColor" stroke-width="2.5" aria-hidden="true"><rect x="14" y="10" width="30" height="42" rx="2"/><rect x="20" y="14" width="30" height="42" rx="2"/></svg><div class="pl">Court</div><div class="n">{{{{draw}}}}</div></div>
<div class="pile disc pnl"><svg viewBox="0 0 64 64" width="34" height="34" fill="none" stroke="currentColor" stroke-width="2.5" aria-hidden="true"><rect x="14" y="12" width="30" height="42" rx="2" transform="rotate(-12 29 33)"/><rect x="22" y="10" width="30" height="42" rx="2" transform="rotate(10 37 31)"/></svg><div class="pl">Discard</div><div class="n">{{{{discard}}}}</div></div>
<button class="endbtn" onClick="{{{{endTurn}}}}">Seal the orders</button>
<div class="hand">
<sc-for list="{{{{cards}}}}" as="c" hint-placeholder-count="6">
<button class="card {{{{c.cls}}}}" style="--x: {{{{c.x}}}}; --b: {{{{c.b}}}}; --r: {{{{c.r}}}}" onClick="{{{{c.pick}}}}">{card_html("c")}</button>
</sc-for>
</div>
<div class="card held {{{{held.cls}}}} {{{{heldOn}}}}">{card_html("held")}</div>
<div class="aim {{{{aimOn}}}}">
<svg class="arrow" viewBox="0 0 1600 900" aria-hidden="true"><path d="M800 372 Q690 170 552 256" fill="none" stroke="var(--accent)" stroke-width="5" stroke-linecap="round" stroke-dasharray="2 10"/><path d="M536 267 L565 266 L552 242 Z" fill="var(--accent)"/></svg>
<button class="hot" aria-label="Target Velkaga" onClick="{{{{hit}}}}"></button>
</div>
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":1600,"height":900}}}}'>
{script}
</script>
</body>
</html>'''
    return html

for mono, fn in [(False, 'FieldManualColour'), (True, 'FieldManualInk')]:
    open(fn + '.dc.html', 'w').write(build(mono))
print('ok')
