RESBAR = '<div class="res">%s</div>'

def topbar(cls, inner):
    return f'<div class="{cls}">{inner}</div>'

THEMES += [
# 1 ---------------------------------------------------------------- Euro wood & cardboard
dict(file='LookEuro', title='Euro · wood and cardboard', map='euro',
 fonts='Bree+Serif&family=Source+Sans+3:wght@400;600;700',
 wire='', stand='Victory track', kicker='Coal region · level 2', energy='Actions', end='Pass turn',
 body='You own 3 of 4 spaces. Take the forest space from Velkaga to upgrade to level 3. River bonus: +½ grain.',
 b1='Upgrade · 6', b2='1st Army',
 decor='''<div style="position: absolute; left: 470px; top: 24px; display: flex; gap: 4px; z-index: 5">
<div class="track"><span>18</span><span>19</span><span>20</span><span class="on">21<i style="background: #2a62c9"></i></span><span>22</span><span>23</span><span class="on">24<i style="background: #c2552c"></i></span><span>25</span></div></div>''',
 css='''
.root{--accent:#8a3b12;font-family:'Source Sans 3',sans-serif;color:#2d2418}
.pnl{background:#efe4c9;background-image:repeating-linear-gradient(0deg,rgba(90,60,20,.05) 0 1px,transparent 1px 3px),repeating-linear-gradient(90deg,rgba(90,60,20,.05) 0 1px,transparent 1px 3px);
 border-radius:10px;box-shadow:0 1px 0 #fff8 inset,0 0 0 1px #b9a57a,0 3px 0 #a8946a,0 10px 18px rgba(30,20,8,.45)}
.ph{font-family:'Bree Serif',serif;color:#2d2418}.sub{font-size:14px;color:#6b5a3c}.rule{height:2px;background:#c9b48a;margin:8px 0}
.ri{width:14px;height:14px;border-radius:2px;box-shadow:inset -2px -2px 0 rgba(0,0,0,.25),inset 2px 2px 0 rgba(255,255,255,.3),0 2px 2px rgba(0,0,0,.35)}
.res{font-size:15px}.wh{font:13px 'Bree Serif';color:#8a3b12}.wire{font-size:15px}.body{font-size:16px;line-height:1.4}
.b1{background:#8a3b12;color:#fff;border:0;border-radius:8px;font:16px 'Bree Serif';box-shadow:0 3px 0 #5a2408}
.b2{background:#fff7e4;color:#2d2418;border:0;border-radius:8px;font:16px 'Bree Serif';box-shadow:0 0 0 1px #b9a57a,0 3px 0 #a8946a}
.track{display:flex;gap:3px;padding:6px;background:#efe4c9;border-radius:8px;box-shadow:0 0 0 1px #b9a57a,0 3px 0 #a8946a,0 8px 14px rgba(30,20,8,.4)}
.track span{width:34px;height:34px;border:1px solid #b9a57a;border-radius:4px;font:13px 'Bree Serif';display:flex;align-items:flex-start;justify-content:center;position:relative;background:#f7efda}
.track span i{position:absolute;bottom:3px;width:18px;height:18px;border-radius:50%;box-shadow:inset -2px -3px 0 rgba(0,0,0,.25),0 2px 2px rgba(0,0,0,.4)}
.card{background:#f4ead2;border:0;border-radius:10px;box-shadow:0 0 0 1px #b9a57a,0 8px 18px rgba(30,20,8,.5);color:#2d2418;font-family:'Source Sans 3'}
.card .cost{background:radial-gradient(circle at 35% 30%,#f08a5d,#b94a22);color:#fff;font:20px 'Bree Serif';box-shadow:inset -3px -4px 0 rgba(0,0,0,.25),0 3px 4px rgba(0,0,0,.4)}
.card .cname{font:17px/1.1 'Bree Serif'}.card .art{border-radius:6px;background:#e3d3ad;color:#5a4528;box-shadow:inset 0 0 0 1px #c4ad7f}
.card .ctype{font:600 11px 'Source Sans 3';text-transform:uppercase;letter-spacing:.08em;color:#fff;border-radius:10px;background:#6b5a3c}
.k-army .ctype{background:#a33a24}.k-act .ctype{background:#2a62c9}.k-sig .ctype{background:#b8862a}.k-spy .ctype{background:#6a4a8a}.k-reg .ctype{background:#3e8a3a}
.card .ctext{font-size:13px;line-height:1.3}
.orb{background:radial-gradient(circle at 35% 30%,#e9c98f,#a67c3e);box-shadow:inset -6px -8px 0 rgba(0,0,0,.2),0 0 0 4px #efe4c9,0 0 0 5px #b9a57a,0 10px 18px rgba(30,20,8,.5);color:#2d2418}
.on{font:34px 'Bree Serif'}.ol{font:600 12px 'Source Sans 3';text-transform:uppercase}
.pile{color:#5a4528}.pl{font:12px 'Bree Serif'}.pile .n{background:#8a3b12;color:#fff;font:14px 'Bree Serif'}
.endbtn{background:radial-gradient(circle at 40% 30%,#f2c45a,#c8922a);border:0;border-radius:32px;font:20px 'Bree Serif';color:#2d2418;box-shadow:inset -4px -5px 0 rgba(0,0,0,.18),0 4px 0 #8a6218,0 10px 18px rgba(30,20,8,.45)}
.toast{background:#efe4c9;border-radius:8px;box-shadow:0 0 0 1px #b9a57a,0 6px 12px rgba(30,20,8,.4);font:15px 'Bree Serif'}
.hot{background:radial-gradient(circle,rgba(138,59,18,.35),transparent 70%);border:4px dashed #8a3b12}
.mm{border-radius:10px;box-shadow:0 0 0 6px #efe4c9,0 0 0 7px #b9a57a,0 10px 18px rgba(30,20,8,.45)}
'''),
# 2 ---------------------------------------------------------------- Lithograph poster
dict(file='LookLitho', title='Lithograph · period poster', map='litho',
 fonts='Alfa+Slab+One&family=Oswald:wght@400;600&family=Libre+Franklin:wght@400;600',
 wire='Bulletin · ', stand='The Great Race', kicker='Coal country · grade II', energy='Steam', end='Next round ▸',
 body='Three of four districts fly the flag of Kesselmark. Win the Velkaga forest to rise to grade III!',
 b1='Build works · 6', b2='1st Army',
 css='''
.root{--accent:#c43d2b;font-family:'Libre Franklin',sans-serif;color:#1f1a14}
.pnl{background:#efe3c6;background-image:radial-gradient(rgba(31,53,87,.18) 1px,transparent 1.4px);background-size:5px 5px;border:3px solid #1f1a14;box-shadow:6px 6px 0 #c43d2b}
.ph{font-family:'Alfa Slab One',serif;color:#1f3557;letter-spacing:.01em}.sub{font:600 13px 'Oswald';text-transform:uppercase;letter-spacing:.12em;color:#c43d2b}
.rule{height:3px;background:#1f1a14;margin:8px 0;box-shadow:0 4px 0 #efe3c6,0 6px 0 #1f1a14}
.ri{border-radius:50%;border:1.5px solid #1f1a14}.res{font:15px 'Oswald'}.wh{font:600 12px 'Oswald';text-transform:uppercase;letter-spacing:.12em;color:#c43d2b}
.wire{font-size:14px}.body{font-size:15px;line-height:1.4}
.b1{background:#c43d2b;color:#efe3c6;border:3px solid #1f1a14;font:15px 'Alfa Slab One'}.b2{background:#d9a23a;color:#1f1a14;border:3px solid #1f1a14;font:15px 'Alfa Slab One'}
.card{background:#efe3c6;border:3px solid #1f1a14;box-shadow:5px 5px 0 #1f3557;color:#1f1a14}
.card .cost{background:#c43d2b;border:3px solid #1f1a14;color:#efe3c6;font:20px 'Alfa Slab One'}
.card .cname{font:16px/1.05 'Alfa Slab One';color:#1f3557}
.card .art{background:#d9a23a;background-image:repeating-conic-gradient(from 0deg at 50% 100%,#e6b558 0 8deg,#d9a23a 8deg 16deg);border:2px solid #1f1a14;color:#1f1a14}
.card .ctype{font:600 11px 'Oswald';letter-spacing:.14em;text-transform:uppercase;background:#1f3557;color:#efe3c6;border:2px solid #1f1a14}
.k-army .art{background-color:#c43d2b;background-image:repeating-conic-gradient(from 0deg at 50% 100%,#d65a45 0 8deg,#c43d2b 8deg 16deg);color:#efe3c6}
.k-spy .art{background-color:#1f3557;background-image:repeating-conic-gradient(from 0deg at 50% 100%,#2c4a75 0 8deg,#1f3557 8deg 16deg);color:#efe3c6}
.card .ctext{font-size:13px;line-height:1.3}
.orb{background:#1f3557;border:4px solid #1f1a14;box-shadow:6px 6px 0 #c43d2b;color:#efe3c6}.on{font:34px 'Alfa Slab One'}.ol{font:600 12px 'Oswald';letter-spacing:.14em;text-transform:uppercase;color:#d9a23a}
.pile{color:#1f1a14}.pl{font:600 12px 'Oswald';text-transform:uppercase}.pile .n{background:#c43d2b;border:2px solid #1f1a14;color:#efe3c6;font:14px 'Alfa Slab One'}
.endbtn{background:#d9a23a;border:3px solid #1f1a14;box-shadow:6px 6px 0 #1f3557;font:20px 'Alfa Slab One';color:#1f1a14}
.toast{background:#1f3557;color:#efe3c6;border:3px solid #1f1a14;font:600 15px 'Oswald';letter-spacing:.08em;text-transform:uppercase}
.hot{border:5px solid #c43d2b;background:rgba(196,61,43,.2)}
.mm{border:4px solid #1f1a14;box-shadow:6px 6px 0 #c43d2b}
'''),
# 3 ---------------------------------------------------------------- Mid-century modern
dict(file='LookMid', title='Mid-century modern', map='mid',
 fonts='Jost:wght@400;500;700&family=Fraunces:opsz,wght@9..144,600',
 wire='', stand='Standings', kicker='Coal · tier 2', energy='Energy', end='End turn',
 body='3 of 4 territories held. Take the forest from Velkaga for tier 3. The Ulwen gives +½ grain.',
 b1='Build · 6', b2='1st Army',
 decor='''<svg aria-hidden="true" viewBox="0 0 100 100" style="position: absolute; left: 470px; top: 24px; width: 56px; height: 60px; z-index: 5"><path d="M50 4 L56 44 L96 50 L56 56 L50 96 L44 56 L4 50 L44 44 Z" fill="#e0a630"/></svg>''',
 css='''
.root{--accent:#e2674a;font-family:'Jost',sans-serif;color:#2b2b2b}
.pnl{background:#f3ead7;border-radius:22px;box-shadow:0 8px 20px rgba(30,30,30,.3)}
.ph{font-family:'Fraunces',serif;color:#1d5c63}.sub{font:500 13px 'Jost';letter-spacing:.14em;text-transform:uppercase;color:#e2674a}
.rule{height:4px;border-radius:2px;background:linear-gradient(90deg,#2f8f88 0 33%,#e0a630 33% 66%,#e2674a 66%);margin:8px 0}
.ri{border-radius:50% 50% 50% 0}.res{font-size:15px}.wh{font:700 12px 'Jost';letter-spacing:.14em;text-transform:uppercase;color:#2f8f88}
.wire{font-size:15px;border-radius:18px 18px 18px 4px}.body{font-size:16px;line-height:1.4}
.b1{background:#e2674a;color:#fff;border:0;border-radius:22px;font:700 15px 'Jost'}.b2{background:#1d5c63;color:#f3ead7;border:0;border-radius:22px;font:700 15px 'Jost'}
.card{background:#f3ead7;border:0;border-radius:18px;box-shadow:0 10px 22px rgba(30,30,30,.4);color:#2b2b2b}
.card .cost{background:#e0a630;color:#2b2b2b;font:700 20px 'Jost';box-shadow:0 0 0 4px #f3ead7}
.card .cname{font:600 17px/1.1 'Fraunces';color:#1d5c63}
.card .art{border-radius:60px 60px 14px 14px;background:#2f8f88;color:#f3ead7}
.k-army .art{background:#e2674a}.k-sig .art{background:#e0a630;color:#2b2b2b}.k-spy .art{background:#2b2b2b}.k-reg .art{background:#8aa05a}
.card .ctype{font:700 10px 'Jost';letter-spacing:.16em;text-transform:uppercase;background:#2b2b2b;color:#f3ead7;border-radius:10px}
.card .ctext{font-size:13px;line-height:1.3}
.orb{background:#2f8f88;color:#f3ead7;box-shadow:0 0 0 6px #f3ead7,0 10px 22px rgba(30,30,30,.4)}.on{font:700 34px 'Jost'}.ol{font:500 11px 'Jost';letter-spacing:.16em;text-transform:uppercase}
.pile{color:#1d5c63}.pl{font:500 12px 'Jost'}.pile .n{background:#e2674a;color:#fff;font:700 14px 'Jost'}
.endbtn{background:#e0a630;border:0;border-radius:32px;font:700 20px 'Jost';color:#2b2b2b;letter-spacing:.04em;box-shadow:0 10px 22px rgba(30,30,30,.4)}
.toast{background:#2b2b2b;color:#f3ead7;border-radius:20px;font:500 15px 'Jost'}
.hot{border:5px solid #e2674a;background:rgba(226,103,74,.25)}
.mm{border-radius:50%;box-shadow:0 0 0 6px #f3ead7,0 0 0 10px #2f8f88}
'''),
# 4 ---------------------------------------------------------------- Hand-painted fantasy (Scythe/Root)
dict(file='LookPainted', title='Hand-painted · storybook dieselpunk', map='paint',
 fonts='Almendra:wght@400;700&family=Crimson+Pro:wght@400;600',
 wire='', stand='Renown', kicker='The Coal Marches · second rank', energy='Will', end='End the day',
 body='Three of the four steadings answer to you. The forest steading is Velkaga’s still; take it, and Bellinstad may rise.',
 b1='Raise works · 6', b2='The 1st Army',
 css='''
.root{--accent:#e8b44a;font-family:'Crimson Pro',serif;color:#f3e7cc}
.pnl{background:linear-gradient(160deg,#5a3d26,#3a2616);border:3px solid #c8963e;border-radius:6px;
 box-shadow:inset 0 0 0 2px #2a1a0e,inset 0 0 22px rgba(0,0,0,.5),0 10px 22px rgba(10,6,2,.6)}
.ph{font-family:'Almendra',serif;font-weight:700;color:#f2cf7a;text-shadow:0 2px 0 #2a1a0e}.sub{font:italic 15px 'Crimson Pro';color:#d9bf8a}
.rule{height:10px;margin:6px 0;background:radial-gradient(circle,#c8963e 2px,transparent 3px) center/14px 10px repeat-x}
.ri{border-radius:50%;box-shadow:0 0 0 2px #2a1a0e}.res{font-size:16px}.wh{font:700 14px 'Almendra';color:#f2cf7a}
.wire{font-size:16px}.body{font-size:17px;line-height:1.35}
.b1{background:linear-gradient(#e8b44a,#a8741e);color:#2a1a0e;border:2px solid #2a1a0e;border-radius:4px;font:700 16px 'Almendra'}
.b2{background:#2a1a0e;color:#f2cf7a;border:2px solid #c8963e;border-radius:4px;font:700 16px 'Almendra'}
.card{background:linear-gradient(170deg,#6b4a2e,#3a2616);border:3px solid #c8963e;border-radius:8px;box-shadow:inset 0 0 0 2px #2a1a0e,0 10px 22px rgba(10,6,2,.7);color:#f3e7cc}
.card .cost{background:radial-gradient(circle at 35% 30%,#9ad1e8,#2a6f9a);border:3px solid #c8963e;color:#fff;font:700 20px 'Almendra';text-shadow:0 2px 0 #12324a}
.card .cname{font:700 17px/1.05 'Almendra';color:#f2cf7a}
.card .art{border:2px solid #c8963e;border-radius:50% 50% 6px 6px / 30% 30% 6px 6px;background:radial-gradient(circle at 50% 30%,#e9d3a0,#b98a4a);color:#3a2616}
.k-army .art{background:radial-gradient(circle at 50% 30%,#f0b39a,#a64a2e)}.k-spy .art{background:radial-gradient(circle at 50% 30%,#b9a6d6,#5a3d7a)}.k-reg .art{background:radial-gradient(circle at 50% 30%,#c8e0a0,#5e8a3a)}
.card .ctype{font:700 12px 'Almendra';background:#2a1a0e;color:#e8b44a;border:2px solid #c8963e;border-radius:3px}
.card .ctext{font-size:14px;line-height:1.25}
.orb{background:radial-gradient(circle at 35% 30%,#ffe39a,#d08a1e 55%,#7a4a10);border:4px solid #2a1a0e;box-shadow:0 0 0 4px #c8963e,0 0 30px rgba(232,180,74,.6);color:#2a1a0e}
.on{font:700 34px 'Almendra'}.ol{font:700 13px 'Almendra'}
.pile{color:#f2cf7a}.pl{font:700 13px 'Almendra'}.pile .n{background:#2a1a0e;border:2px solid #c8963e;color:#f2cf7a;font:700 14px 'Almendra'}
.endbtn{background:linear-gradient(#e8b44a,#a8741e);border:3px solid #2a1a0e;border-radius:6px;font:700 20px 'Almendra';color:#2a1a0e;box-shadow:0 0 0 3px #c8963e,0 10px 22px rgba(10,6,2,.6)}
.toast{background:#2a1a0e;border:2px solid #c8963e;color:#f2cf7a;font:700 16px 'Almendra'}
.hot{border:4px solid #e8b44a;background:radial-gradient(circle,rgba(232,180,74,.5),transparent 70%)}
.mm{border:4px solid #c8963e;border-radius:6px;box-shadow:inset 0 0 0 2px #2a1a0e,0 10px 22px rgba(10,6,2,.6)}
'''),
# 5 ---------------------------------------------------------------- Woodcut / block print
dict(file='LookBlock', title='Block print · two inks', map='block',
 fonts='Rubik+Dirt&family=Courier+Prime:wght@400;700',
 wire='', stand='Standing', kicker='Coal · rank II', energy='Ink', end='End turn',
 body='Three parishes of four are ours. The forest is Velkaga’s. Take it to rise.',
 b1='Build · 6', b2='1st Army',
 css='''
.root{--accent:#b8322a;font-family:'Courier Prime',monospace;color:#1a1714}
.pnl{background:#ece2cc;border:4px solid #1a1714;border-radius:3px 7px 4px 6px;box-shadow:inset 0 0 0 3px #ece2cc,inset 0 0 0 5px #1a1714}
.ph{font-family:'Rubik Dirt',sans-serif;color:#b8322a}.sub{font:700 13px 'Courier Prime';text-transform:uppercase;letter-spacing:.1em}
.rule{height:6px;background:repeating-linear-gradient(90deg,#1a1714 0 10px,transparent 10px 14px);margin:8px 0}
.ri{border:2px solid #1a1714;background:#ece2cc !important}.res{font-size:15px}.wh{font:16px 'Rubik Dirt';color:#b8322a}
.wire{font-size:14px}.body{font-size:15px;line-height:1.4}
.b1{background:#b8322a;color:#ece2cc;border:3px solid #1a1714;font:16px 'Rubik Dirt'}.b2{background:#ece2cc;color:#1a1714;border:3px solid #1a1714;font:16px 'Rubik Dirt'}
.card{background:#ece2cc;border:4px solid #1a1714;border-radius:4px;color:#1a1714;box-shadow:4px 6px 0 rgba(26,23,20,.6)}
.card .cost{background:#1a1714;color:#ece2cc;font:20px 'Rubik Dirt'}
.card .cname{font:17px/1.05 'Rubik Dirt'}
.card .art{background:#b8322a;color:#ece2cc;border:3px solid #1a1714;background-image:repeating-linear-gradient(-20deg,transparent 0 6px,rgba(26,23,20,.35) 6px 8px)}
.k-act .art,.k-reg .art{background-color:#1a1714}
.card .ctype{font:700 11px 'Courier Prime';text-transform:uppercase;letter-spacing:.14em;background:#ece2cc;border:3px solid #1a1714}
.card .ctext{font-size:13px;line-height:1.25}
.orb{background:#b8322a;border:5px solid #1a1714;color:#ece2cc;background-image:repeating-radial-gradient(circle,transparent 0 6px,rgba(26,23,20,.3) 6px 8px)}.on{font:34px 'Rubik Dirt'}.ol{font:700 12px 'Courier Prime';text-transform:uppercase}
.pile{color:#1a1714}.pl{font:700 12px 'Courier Prime'}.pile .n{background:#b8322a;border:3px solid #1a1714;color:#ece2cc;font:14px 'Rubik Dirt'}
.endbtn{background:#1a1714;border:0;font:22px 'Rubik Dirt';color:#ece2cc;box-shadow:5px 5px 0 #b8322a}
.toast{background:#ece2cc;border:4px solid #1a1714;font:700 15px 'Courier Prime'}
.hot{border:6px solid #b8322a;background:rgba(184,50,42,.2)}
.mm{border:5px solid #1a1714;filter:grayscale(.3)}
'''),
# 6 ---------------------------------------------------------------- Anno 1800
dict(file='LookAnno', title='Anno · Victorian green and brass', map='anno',
 fonts='Playfair+Display+SC:wght@400;700&family=Lora:wght@400;600',
 wire='The Gazette · ', stand='Investors', kicker='Coal province · tier II', energy='Influence', end='Close session',
 body='Three of four estates are yours. Acquire the Velkaga forest estate to found tier III works.',
 b1='Construct · 6', b2='1st Army',
 top='''<div style="position: absolute; left: 0; right: 0; top: 0; height: 58px; display: flex; align-items: center; gap: 22px; padding: 0 200px 0 24px; box-sizing: border-box; background: linear-gradient(#1f3a2c,#142619); border-bottom: 3px solid #b8964e; box-shadow: 0 6px 16px rgba(0,0,0,.5); z-index: 10">
<div class="ph" style="font-size: 22px">Kesselmark</div><div style="width: 2px; height: 34px; background: #b8964e"></div>
<div style="display: flex; gap: 18px; flex: 1">%RES%</div><div class="sub">Session {{round}} of 18 · 21 VP</div></div>''',
 css='''
.root{--accent:#e8c66a;font-family:'Lora',serif;color:#f1ead8}
.root .res{font-size:15px;gap:6px}.root .res b{color:#fff}
.pnl{background:linear-gradient(#22402f,#16291e);border:2px solid #b8964e;border-radius:4px;box-shadow:inset 0 0 0 3px #16291e,inset 0 0 0 4px rgba(184,150,78,.5),0 10px 22px rgba(0,0,0,.5)}
.ph{font-family:'Playfair Display SC',serif;font-weight:700;color:#e8c66a}.sub{font:italic 14px 'Lora';color:#c9b98a}
.ri{border-radius:50%;box-shadow:0 0 0 2px #b8964e}.wh{font:700 13px 'Playfair Display SC';color:#e8c66a}
.wire{background:#efe6cf;color:#2a2418;border:0;box-shadow:0 8px 16px rgba(0,0,0,.45);font-size:15px}.wire .wh{color:#7a2a18;border-bottom:1px solid #2a2418;padding-bottom:3px}
.wires{top:84px}.stand{top:84px}.mm{top:84px}.region{top:256px}
.body{font-size:15px;line-height:1.45}
.b1{background:linear-gradient(#e8c66a,#a8843a);color:#142619;border:1px solid #5a4418;border-radius:3px;font:700 15px 'Playfair Display SC'}
.b2{background:#142619;color:#e8c66a;border:1px solid #b8964e;border-radius:3px;font:700 15px 'Playfair Display SC'}
.card{background:#efe6cf;border:2px solid #b8964e;border-radius:6px;box-shadow:inset 0 0 0 4px #efe6cf,inset 0 0 0 5px #1f3a2c,0 10px 22px rgba(0,0,0,.55);color:#2a2418}
.card .cost{background:radial-gradient(circle at 35% 30%,#3f6a52,#16291e);border:2px solid #b8964e;color:#e8c66a;font:700 19px 'Playfair Display SC'}
.card .cname{font:700 16px/1.05 'Playfair Display SC';color:#1f3a2c}
.card .art{background:linear-gradient(#cfd9c4,#9fb08f);border:1px solid #1f3a2c;color:#1f3a2c}
.card .ctype{font:italic 12px 'Lora';background:#1f3a2c;color:#e8c66a;border:1px solid #b8964e;border-radius:2px}
.card .ctext{font-size:13px;line-height:1.3}
.orb{background:radial-gradient(circle at 35% 30%,#3f6a52,#142619);border:3px solid #b8964e;box-shadow:inset 0 0 0 6px #142619,inset 0 0 0 7px #b8964e,0 10px 22px rgba(0,0,0,.5);color:#e8c66a}
.on{font:700 32px 'Playfair Display SC'}.ol{font:italic 13px 'Lora'}
.pile{color:#e8c66a}.pl{font:12px 'Playfair Display SC'}.pile .n{background:#142619;border:2px solid #b8964e;color:#e8c66a;font:700 14px 'Lora'}
.endbtn{background:linear-gradient(#e8c66a,#a8843a);border:2px solid #5a4418;border-radius:4px;font:700 18px 'Playfair Display SC';color:#142619;box-shadow:0 0 0 3px #142619,0 0 0 4px #b8964e,0 10px 22px rgba(0,0,0,.5)}
.toast{top:72px;background:#efe6cf;color:#2a2418;font:italic 15px 'Lora';box-shadow:0 6px 14px rgba(0,0,0,.4);border-top:3px double #2a2418}
.hot{border:3px solid #e8c66a;background:radial-gradient(circle,rgba(232,198,106,.5),transparent 70%)}
.mm{border:3px solid #b8964e;border-radius:50%;box-shadow:inset 0 0 0 4px #142619,0 10px 22px rgba(0,0,0,.5)}
'''),
# 7 ---------------------------------------------------------------- Frostpunk
dict(file='LookFrost', title='Frostpunk · iron and frost', map='frost',
 fonts='Oswald:wght@400;500;600;700&family=Roboto+Condensed:wght@400;700',
 wire='', stand='Rivals', kicker='Coal district · level 2', energy='Heat', end='End day',
 body='3/4 sectors held. Velkaga holds the forest sector: level 3 locked until it falls.',
 b1='BUILD · 6', b2='1ST ARMY',
 decor='''<div style="position: absolute; left: 50%; top: -110px; width: 300px; height: 300px; margin-left: -150px; border-radius: 50%; background: radial-gradient(circle, #1a1d20 54%, transparent 55%), conic-gradient(from 225deg, #3a7fb8 0 40deg, #8fa3b0 40deg 80deg, #e89a3a 80deg 140deg, #d24a2a 140deg 270deg, transparent 270deg); box-shadow: 0 0 0 3px #0e1012, 0 10px 30px rgba(0,0,0,.6); z-index: 8"></div>
<div style="position: absolute; left: 50%; top: 92px; transform: translateX(-50%); font: 600 13px 'Oswald'; letter-spacing: .3em; color: #e89a3a; z-index: 9">VEIL PRESSURE · 18</div>''',
 css='''
.root{--accent:#e89a3a;font-family:'Roboto Condensed',sans-serif;color:#e8ecef}
.pnl{background:linear-gradient(#2a2f34,#1a1d20);border:1px solid #5a646c;box-shadow:inset 0 1px 0 #6a747c,0 0 0 2px #0e1012,0 10px 24px rgba(0,0,0,.6);
 background-image:linear-gradient(#2a2f34,#1a1d20),radial-gradient(circle,#fff 1px,transparent 1px)}
.ph{font-family:'Oswald',sans-serif;font-weight:600;color:#fff;letter-spacing:.06em;text-transform:uppercase}.sub{font:500 12px 'Oswald';letter-spacing:.2em;text-transform:uppercase;color:#e89a3a}
.rule{height:1px;background:#5a646c;margin:8px 0}.ri{box-shadow:0 0 0 1px #0e1012}.res{font-size:15px}
.wh{font:600 12px 'Oswald';letter-spacing:.2em;text-transform:uppercase;color:#e89a3a}.wire{font-size:14px;border-left:3px solid #e89a3a}.body{font-size:15px;line-height:1.4}
.toast{top:120px}
.b1{background:#e89a3a;color:#1a1d20;border:0;font:600 15px 'Oswald';letter-spacing:.12em}.b2{background:transparent;color:#e8ecef;border:1px solid #8fa3b0;font:600 15px 'Oswald';letter-spacing:.12em}
.card{background:linear-gradient(#2e3439,#1a1d20);border:1px solid #6a747c;box-shadow:0 0 0 2px #0e1012,0 12px 24px rgba(0,0,0,.6);color:#e8ecef}
.card::before{content:'';position:absolute;inset:0;background:radial-gradient(circle at 0 0,rgba(220,235,245,.35),transparent 30%),radial-gradient(circle at 100% 100%,rgba(220,235,245,.25),transparent 30%);pointer-events:none}
.card .cost{background:radial-gradient(circle,#ffb35a,#c4621a);color:#1a1d20;font:700 20px 'Oswald';box-shadow:0 0 14px rgba(232,154,58,.8)}
.card .cname{font:600 16px/1.05 'Oswald';text-transform:uppercase;letter-spacing:.04em}
.card .art{background:#0e1012;border:1px solid #5a646c;color:#e89a3a}
.card .ctype{font:500 11px 'Oswald';letter-spacing:.2em;text-transform:uppercase;background:#3a4248;border:1px solid #6a747c}
.card .ctext{font-size:13px;line-height:1.3;color:#c9d2d8}
.orb{background:radial-gradient(circle,#ffc06a,#e06a1a 45%,#5a1e08 80%);box-shadow:0 0 0 4px #1a1d20,0 0 0 6px #5a646c,0 0 40px rgba(232,120,40,.7);color:#1a1d20}
.on{font:700 34px 'Oswald'}.ol{font:600 12px 'Oswald';letter-spacing:.2em;text-transform:uppercase}
.pile{color:#c9d2d8}.pl{font:500 11px 'Oswald';letter-spacing:.16em;text-transform:uppercase}.pile .n{background:#e89a3a;color:#1a1d20;font:700 14px 'Oswald'}
.endbtn{background:linear-gradient(#3a4248,#1a1d20);border:1px solid #8fa3b0;font:600 20px 'Oswald';letter-spacing:.2em;color:#fff;text-transform:uppercase;box-shadow:0 0 0 2px #0e1012,0 10px 24px rgba(0,0,0,.6)}
.toast{background:#1a1d20;border:1px solid #5a646c;font:500 14px 'Oswald';letter-spacing:.12em;text-transform:uppercase}
.hot{border:3px solid #e89a3a;background:radial-gradient(circle,rgba(232,154,58,.45),transparent 70%)}
.mm{border:2px solid #8fa3b0;box-shadow:0 0 0 3px #0e1012;filter:saturate(.4)}
'''),
# 8 ---------------------------------------------------------------- StarCraft
dict(file='LookStar', title='StarCraft-style command console', map='sc',
 fonts='Rajdhani:wght@500;600;700&family=Share+Tech+Mono',
 wire='>> ', stand='Players', kicker='Sector: coal · tier 2', energy='Supply', end='END TURN',
 body='HOLDINGS 3/4 · FOREST SECTOR HOSTILE (VELKAGA) · TIER 3 LOCKED · RIVER ULWEN EAST',
 b1='BUILD [6]', b2='1ST ARMY',
 top='''<div style="position: absolute; right: 190px; top: 0; height: 40px; display: flex; align-items: center; gap: 16px; padding: 0 16px; background: linear-gradient(#20262b,#0c0f12); border: 1px solid #4a5660; border-top: 0; clip-path: polygon(14px 0,100% 0,100% 100%,0 100%,0 14px); z-index: 10">%RES%</div>
<div style="position: absolute; left: 24px; top: 14px; font: 700 26px 'Rajdhani'; color: #7dff8a; letter-spacing: .1em; text-shadow: 0 0 10px rgba(125,255,138,.6); z-index: 10">KESSELMARK <span style="font: 14px 'Share Tech Mono'; color: #9fb3c0">ROUND {{round}}/18 · 21 VP</span></div>''',
 decor='''<div style="position: absolute; left: 0; bottom: 0; width: 280px; height: 250px; background: linear-gradient(#262d33,#0c0f12); clip-path: polygon(0 0,70% 0,100% 30%,100% 100%,0 100%); border-top: 2px solid #4a5660; z-index: 6"></div>
<div style="position: absolute; right: 0; bottom: 0; width: 280px; height: 250px; background: linear-gradient(#262d33,#0c0f12); clip-path: polygon(30% 0,100% 0,100% 100%,0 100%,0 30%); z-index: 6"></div>''',
 css='''
.root{--accent:#7dff8a;font-family:'Rajdhani',sans-serif;color:#d6e2ea}
.root .res{font:15px 'Share Tech Mono';gap:6px}.root .res .k{font-size:0}.root .res .ri{width:14px;height:14px;clip-path:polygon(50% 0,100% 50%,50% 100%,0 50%)}
.pnl{background:rgba(10,14,18,.82);border:1px solid #4a5660;clip-path:polygon(12px 0,100% 0,100% calc(100% - 12px),calc(100% - 12px) 100%,0 100%,0 12px);box-shadow:inset 0 0 20px rgba(125,255,138,.06)}
.ph{font-family:'Rajdhani';font-weight:700;color:#7dff8a;letter-spacing:.08em;text-transform:uppercase;text-shadow:0 0 8px rgba(125,255,138,.5)}
.sub{font:13px 'Share Tech Mono';color:#9fb3c0;text-transform:uppercase}.wh{font:13px 'Share Tech Mono';color:#ffd84a}
.wires{top:70px}.stand{top:52px}.mm{top:52px}.region{top:224px}
.wire{font:600 15px 'Rajdhani'}.body{font:13px/1.5 'Share Tech Mono';color:#9fb3c0}
.b1{background:linear-gradient(#2a4a30,#12261a);color:#7dff8a;border:1px solid #7dff8a;font:700 15px 'Rajdhani';letter-spacing:.1em}
.b2{background:#12181c;color:#d6e2ea;border:1px solid #4a5660;font:700 15px 'Rajdhani';letter-spacing:.1em}
.card{background:linear-gradient(#1a2228,#0a0e12);border:1px solid #4a5660;clip-path:polygon(14px 0,100% 0,100% calc(100% - 14px),calc(100% - 14px) 100%,0 100%,0 14px);color:#d6e2ea;overflow:hidden}
.card .cost{left:6px;top:6px;width:30px;height:30px;border-radius:0;clip-path:polygon(50% 0,100% 50%,50% 100%,0 50%);background:#3fb6ff;color:#06121a;font:700 16px 'Rajdhani'}
.card .cname{font:700 14px/1.05 'Rajdhani';text-transform:uppercase;letter-spacing:.04em;color:#7dff8a;padding-left:42px}
.card .art{background:#06090c;border:1px solid #2c3a44;color:#7dff8a;background-image:linear-gradient(rgba(125,255,138,.08) 1px,transparent 1px);background-size:100% 4px}
.k-army .art{color:#ff6a5a}.k-spy .art{color:#c07dff}.k-sig .art{color:#ffd84a}
.card .ctype{margin-top:6px;font:12px 'Share Tech Mono';color:#ffd84a;text-transform:uppercase}
.card .ctext{font:12px/1.35 'Share Tech Mono';color:#9fb3c0}
.orb{background:radial-gradient(circle,#12261a,#06090c);border:2px solid #7dff8a;box-shadow:0 0 22px rgba(125,255,138,.45);color:#7dff8a}
.on{font:700 34px 'Rajdhani'}.ol{font:12px 'Share Tech Mono';text-transform:uppercase}
.pile{color:#9fb3c0}.pl{font:11px 'Share Tech Mono';text-transform:uppercase}.pile .n{background:#0a0e12;border:1px solid #7dff8a;color:#7dff8a;font:13px 'Share Tech Mono'}
.endbtn{background:linear-gradient(#2a4a30,#12261a);border:1px solid #7dff8a;font:700 20px 'Rajdhani';letter-spacing:.16em;color:#7dff8a;clip-path:polygon(12px 0,100% 0,100% calc(100% - 12px),calc(100% - 12px) 100%,0 100%,0 12px)}
.toast{background:rgba(10,14,18,.9);border:1px solid #ffd84a;color:#ffd84a;font:14px 'Share Tech Mono'}
.hot{border:2px solid #ff6a5a;border-radius:0;background:transparent;box-shadow:0 0 0 6px rgba(255,106,90,.25)}
.mm{border:2px solid #4a5660;border-radius:0}
'''),
# 9 ---------------------------------------------------------------- Bad North minimal
dict(file='LookBadNorth', title='Minimal · Bad North-style', map='bad',
 fonts='Karla:wght@400;500;700',
 wire='', stand='', kicker='coal · tier 2', energy='', end='end turn',
 body='3 of 4 held. The forest belongs to Velkaga.',
 b1='build · 6', b2='army',
 top='''<div style="position: absolute; left: 28px; top: 24px; display: flex; gap: 18px; align-items: baseline; z-index: 10; color: #f4f1ea; text-shadow: 0 1px 3px rgba(0,0,0,.5)"><div style="font: 700 20px 'Karla'">Kesselmark</div><div style="font: 14px 'Karla'; opacity: .8">round {{round}} · 21 vp · 2nd</div></div>
<div style="position: absolute; left: 28px; top: 58px; display: flex; gap: 14px; z-index: 10; color: #f4f1ea; text-shadow: 0 1px 3px rgba(0,0,0,.5)">%RES%</div>''',
 css='''
.root{--accent:#f4f1ea;font-family:'Karla',sans-serif;color:#2b2a28}
.root .res{font-size:14px;gap:4px}.root .res .k{font-size:0}.ri{border-radius:50%;width:9px;height:9px}
.pnl{background:rgba(244,241,234,.92);border-radius:4px;box-shadow:0 4px 14px rgba(0,0,0,.25)}
.ph{font-weight:700;color:#2b2a28}.sub{font-size:13px;color:#7a766e}.wh{font-size:12px;color:#7a766e}
.wires{top:110px;width:250px}.wire{font-size:14px}.stand{display:none}.mm{width:120px;height:120px;border-radius:4px;opacity:.9}.region{top:170px;width:260px}
.body{font-size:14px;line-height:1.4}.ph[style]{font-size:24px !important}
.b1{background:#2b2a28;color:#f4f1ea;border:0;border-radius:3px;font:500 14px 'Karla'}.b2{background:transparent;color:#2b2a28;border:1px solid #2b2a28;border-radius:3px;font:500 14px 'Karla'}
.card{width:150px;height:210px;background:rgba(244,241,234,.96);border:0;border-radius:6px;box-shadow:0 6px 16px rgba(0,0,0,.35);color:#2b2a28}
.card .cost{left:10px;top:10px;width:26px;height:26px;background:#2b2a28;color:#f4f1ea;font:700 14px 'Karla'}
.card .cname{font:700 15px/1.1 'Karla';padding-left:44px}.card .art{height:72px;color:#2b2a28;opacity:.8}.card .art svg{width:44px;height:44px}
.card .ctype{display:none}.card .ctext{font-size:12px;line-height:1.3;color:#5a5650}
.orb{width:72px;height:72px;left:44px;bottom:140px;background:rgba(244,241,234,.92);color:#2b2a28;box-shadow:0 4px 14px rgba(0,0,0,.3)}.on{font:700 22px 'Karla'}.ol{display:none}
.pile{width:60px;height:74px;color:#f4f1ea}.pl{font-size:11px}.pile .n{background:#f4f1ea;color:#2b2a28;font:700 12px 'Karla';width:26px;height:26px}
.endbtn{width:130px;height:44px;background:#f4f1ea;border:0;border-radius:22px;font:700 15px 'Karla';color:#2b2a28;box-shadow:0 4px 14px rgba(0,0,0,.3)}
.toast{background:transparent;color:#f4f1ea;font:14px 'Karla';text-shadow:0 1px 3px rgba(0,0,0,.6);top:24px}
.hot{border:2px solid #f4f1ea;background:rgba(244,241,234,.2)}
'''),
# 10 ---------------------------------------------------------------- Old World
dict(file='LookOldWorld', title='Old World · court and chronicle', map='ow',
 fonts='Marcellus&family=Marcellus+SC&family=Alegreya:ital,wght@0,400;0,600;1,400',
 wire='Chronicle · ', stand='Rival houses', kicker='Province of the coal hills · second rank', energy='Orders', end='End year',
 body='Three of four parishes swear to your house. The forest parish owes fealty to Velkaga; the province cannot rise until it is won.',
 b1='Raise works · 6', b2='The 1st Army',
 decor='''<div style="position: absolute; left: 470px; top: 24px; display: flex; gap: 10px; z-index: 6">
<div class="por"><b>A</b><span>Queen Adalind</span></div><div class="por"><b>O</b><span>Heir Otto</span></div><div class="por"><b>M</b><span>Chancellor Moritz</span></div><div class="por" style="opacity: .7"><b>+</b><span>Court</span></div></div>''',
 css='''
.root{--accent:#e3c27a;font-family:'Alegreya',serif;color:#ece4d0}
.pnl{background:linear-gradient(#24323a,#16222a);border:1px solid #8a7444;border-radius:3px;box-shadow:inset 0 0 0 3px #16222a,inset 0 0 0 4px rgba(227,194,122,.35),0 10px 22px rgba(0,0,0,.5)}
.ph{font-family:'Marcellus SC',serif;color:#e3c27a}.sub{font:italic 14px 'Alegreya';color:#b9b09a}.rule{height:1px;background:linear-gradient(90deg,transparent,#e3c27a,transparent);margin:8px 0}
.ri{border-radius:50%;box-shadow:0 0 0 2px #16222a,0 0 0 3px #8a7444}.res{font-size:15px}.wh{font:13px 'Marcellus SC';color:#e3c27a}
.wire{font-size:15px}.body{font-size:15px;line-height:1.45}
.por{width:74px;display:flex;flex-direction:column;align-items:center;gap:4px}
.por b{width:56px;height:56px;border-radius:50%;background:radial-gradient(circle at 40% 35%,#3a5260,#16222a);border:2px solid #e3c27a;display:flex;align-items:center;justify-content:center;font:24px 'Marcellus';color:#e3c27a;box-shadow:0 6px 14px rgba(0,0,0,.5)}
.por span{font:12px/1.1 'Alegreya';text-align:center;color:#ece4d0;text-shadow:0 1px 3px #000}
.b1{background:linear-gradient(#e3c27a,#a8873e);color:#16222a;border:0;border-radius:2px;font:16px 'Marcellus SC'}.b2{background:#16222a;color:#e3c27a;border:1px solid #8a7444;border-radius:2px;font:16px 'Marcellus SC'}
.card{background:linear-gradient(#2a3a44,#16222a);border:1px solid #8a7444;border-radius:4px;box-shadow:inset 0 0 0 4px #16222a,inset 0 0 0 5px rgba(227,194,122,.5),0 10px 22px rgba(0,0,0,.6);color:#ece4d0}
.card .cost{background:radial-gradient(circle at 40% 35%,#e3c27a,#8a6a2a);color:#16222a;font:20px 'Marcellus';border:2px solid #16222a}
.card .cname{font:16px/1.05 'Marcellus SC';color:#e3c27a}
.card .art{background:radial-gradient(circle at 50% 40%,#dccfae,#a8987a);border:1px solid #8a7444;border-radius:50% 50% 4px 4px / 40% 40% 4px 4px;color:#2a3a44}
.card .ctype{font:italic 12px 'Alegreya';color:#e3c27a;background:#16222a;border:1px solid #8a7444}
.card .ctext{font-size:13px;line-height:1.3}
.orb{background:radial-gradient(circle at 40% 35%,#3a5260,#16222a);border:2px solid #e3c27a;box-shadow:0 0 0 5px #16222a,0 0 0 6px #8a7444,0 10px 22px rgba(0,0,0,.5);color:#e3c27a}
.on{font:32px 'Marcellus'}.ol{font:13px 'Marcellus SC'}
.pile{color:#e3c27a}.pl{font:12px 'Marcellus SC'}.pile .n{background:#16222a;border:1px solid #e3c27a;color:#e3c27a;font:14px 'Marcellus'}
.endbtn{background:linear-gradient(#e3c27a,#a8873e);border:0;border-radius:2px;font:20px 'Marcellus SC';color:#16222a;box-shadow:0 0 0 3px #16222a,0 0 0 4px #8a7444,0 10px 22px rgba(0,0,0,.5)}
.toast{top:112px;background:#16222a;border:1px solid #8a7444;color:#ece4d0;font:italic 15px 'Alegreya'}
.hot{border:3px solid #e3c27a;background:radial-gradient(circle,rgba(227,194,122,.4),transparent 70%)}
.mm{border:2px solid #8a7444;border-radius:50%;box-shadow:0 0 0 4px #16222a,0 0 0 5px #8a7444}
'''),
]
