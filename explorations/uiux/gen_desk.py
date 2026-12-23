import json
M={'A':'228d1974a4c5ef608aa65d2b1af59607','B':'14670c81f6bd8baf82117ee745a0ca9f','C':'7bb6c1d3655ea0d9ec965330e98e2881','D':'20448f3c4de15d865789599b9362cced','E':'a4fa7385b5e215cb84206af3ec32efe0','F':'ba95f5399f9011846b431d5b8f9db25d'}
T=[
dict(file='DeskMetro',title='Desk layout · Metro',map='D',fonts='Barlow:wght@400;500;600;700&family=Barlow+Condensed:wght@600;700',
 body="'Barlow',sans-serif",head="'Barlow Condensed',sans-serif",ink='#f2f4f7',sub='#9aa5b4',accent='#ffb547',accent_ink='#17191d',
 panel='background:rgba(20,23,29,.86);backdrop-filter:blur(10px);border-radius:4px;box-shadow:0 8px 24px rgba(0,0,0,.35)',
 wire='background:rgba(20,23,29,.86);border-left:4px solid #ffb547;border-radius:2px;font:500 14px/1.35 Barlow,sans-serif;color:#f2f4f7',
 card='background:#1d2129;color:#f2f4f7;border-radius:4px;box-shadow:0 10px 24px rgba(0,0,0,.45);border-top:6px solid {c}',
 rule='background:rgba(255,255,255,.12)',dot='rgba(255,255,255,.1)',tilt=0,head_upper=True,
 end='background:#ffb547;color:#17191d;border-radius:50%;font:700 20px/1.1 "Barlow Condensed";box-shadow:0 10px 24px rgba(0,0,0,.4)',end_txt='END<br>TURN',
 mm='background:#14171d;border-radius:50%;box-shadow:0 0 0 3px #ffb547,0 10px 24px rgba(0,0,0,.4)',btn1='background:#ffb547;color:#17191d',btn2='background:rgba(255,255,255,.08);color:#f2f4f7',btnfont='700 16px "Barlow Condensed"',
 L=dict(sub='Round 10 of 18 · 21 VP',stand='Standings',wire='',kicker='Region · Coal · tier 2',body='You hold 3 of 4 territories. The forest is Velkaga\'s; until it is yours, tier 2 is your cap. The Ulwen runs along the east border: +½ Grain.',b1='Build tier 3 · 6',b2='1st Army',costs=['2','1','1','0','1']),
 vignette='inset 0 0 120px rgba(0,0,0,.35)'),
dict(file='DeskRTS',title='Desk layout · Neo-classic RTS',map='E',fonts='Cinzel:wght@600;700&family=Alegreya+Sans:wght@400;500;700',
 body="'Alegreya Sans',sans-serif",head="'Cinzel',serif",ink='#efe4c8',sub='#b9a67c',accent='#d8b25a',accent_ink='#1a140b',
 panel='background:linear-gradient(#3a3225,#231e16);border:2px solid #0d0a06;box-shadow:inset 0 1px 0 #6d5d3e,inset 0 -2px 0 #120e08,0 6px 18px rgba(0,0,0,.5);border-radius:3px',
 wire='background:linear-gradient(#2b251b,#1b1710);border:1px solid #0d0a06;box-shadow:inset 0 1px 0 #5b4d33;font:500 14px/1.35 "Alegreya Sans";color:#efe4c8',
 card='background:linear-gradient(#3a3225,#211c14);color:#efe4c8;border:2px solid #0d0a06;border-radius:3px;box-shadow:inset 0 0 0 2px {c},inset 0 1px 0 #7a6844,0 10px 20px rgba(0,0,0,.55)',
 rule='background:#6d5d3e',dot='#4a3f2c',tilt=0,head_upper=False,
 end='background:radial-gradient(circle at 40% 35%,#e5c46e,#8f6b23 75%);color:#1a140b;border-radius:50%;border:3px solid #0d0a06;box-shadow:inset 0 2px 0 #fff3c4,0 8px 18px rgba(0,0,0,.5);font:700 18px/1.1 Cinzel',end_txt='End<br>Turn',
 mm='background:#231e16;border-radius:50%;border:3px solid #0d0a06;box-shadow:inset 0 0 0 4px #8f6b23,0 8px 18px rgba(0,0,0,.5)',btn1='background:linear-gradient(#e5c46e,#9d7a2e);color:#1a140b;border:2px solid #0d0a06',btn2='background:linear-gradient(#4a4030,#2a241a);color:#efe4c8;border:2px solid #0d0a06',btnfont='700 15px Cinzel',
 L=dict(sub='Round 10 of 18 · 21 VP',stand='Standings',wire='',kicker='Coal region · tier 2',body='3 of 4 territories held. Take the forest from Velkaga to unlock tier 3. River Ulwen on the east border.',b1='Build · 6',b2='1st Army',costs=['2','1','1','0','1']),
 vignette='inset 0 0 120px rgba(0,0,0,.45)'),
dict(file='DeskDeco',title='Desk layout · Art Deco',map='F',fonts='Poiret+One&family=Josefin+Sans:wght@400;600;700',
 body="'Josefin Sans',sans-serif",head="'Poiret One',sans-serif",ink='#f3e6c4',sub='#c9a85a',accent='#d4af37',accent_ink='#0e0d0b',
 panel='background:#0e0d0b;border:1px solid #d4af37;box-shadow:inset 0 0 0 4px #0e0d0b,inset 0 0 0 5px rgba(212,175,55,.5),0 12px 28px rgba(0,0,0,.6)',
 wire='background:#0e0d0b;border:1px solid rgba(212,175,55,.6);font:400 14px/1.4 "Josefin Sans";color:#f3e6c4;letter-spacing:.04em',
 card='background:linear-gradient(160deg,#16140f,#0b0a08);color:#f3e6c4;border:1px solid #d4af37;box-shadow:inset 0 0 0 5px #0e0d0b,inset 0 0 0 6px {c},0 12px 24px rgba(0,0,0,.6)',
 rule='background:linear-gradient(90deg,transparent,#d4af37,transparent)',dot='rgba(212,175,55,.25)',tilt=0,head_upper=True,
 end='background:repeating-conic-gradient(#d4af37 0 10deg,#0e0d0b 10deg 20deg);color:#d4af37;border-radius:50%;box-shadow:inset 0 0 0 14px transparent,0 10px 26px rgba(0,0,0,.6);font:400 20px/1.1 "Poiret One";text-shadow:0 0 6px #0e0d0b',end_txt='<span style="display:inline-flex;width:92px;height:92px;border-radius:50%;background:#0e0d0b;border:1px solid #d4af37;align-items:center;justify-content:center">END<br>TURN</span>',
 mm='background:#0e0d0b;border-radius:50%;box-shadow:0 0 0 1px #d4af37,0 0 0 6px #0e0d0b,0 0 0 7px rgba(212,175,55,.5),0 10px 24px rgba(0,0,0,.6)',btn1='background:#d4af37;color:#0e0d0b;border:0',btn2='background:transparent;color:#d4af37;border:1px solid #d4af37',btnfont='600 14px "Josefin Sans";letter-spacing:.12em',
 L=dict(sub='Round X of XVIII · 21 VP',stand='Standings',wire='Wire · ',kicker='Coal region · tier II',body='Three of four territories fly your flag. Take the forest from Velkaga to rise to tier III. The Ulwen runs along the east.',b1='BUILD · 6',b2='1ST ARMY',costs=['II','I','I','—','I']),
 vignette='inset 0 0 160px rgba(0,0,0,.5)'),
dict(file='DeskArcane',title='Desk layout · Arcane instrument',map='F',fonts='Chakra+Petch:wght@500;600;700&family=JetBrains+Mono:wght@400;500',
 body="'Chakra Petch',sans-serif",head="'Chakra Petch',sans-serif",ink='#d9fbff',sub='#6fb9c4',accent='#4fe3f0',accent_ink='#04161a',
 panel='background:rgba(6,16,22,.82);border:1px solid rgba(79,227,240,.45);box-shadow:0 0 18px rgba(79,227,240,.15),inset 0 0 24px rgba(79,227,240,.06);clip-path:polygon(0 0,calc(100% - 14px) 0,100% 14px,100% 100%,14px 100%,0 calc(100% - 14px))',
 wire='background:rgba(6,16,22,.82);border-left:2px solid #4fe3f0;font:400 13px/1.45 "JetBrains Mono";color:#bdf3f8',
 card='background:linear-gradient(180deg,rgba(18,40,50,.92),rgba(6,16,22,.95));color:#d9fbff;border:1px solid {c};box-shadow:0 0 16px {c}55,0 10px 24px rgba(0,0,0,.5)',
 rule='background:rgba(79,227,240,.35)',dot='rgba(79,227,240,.15)',tilt=0,head_upper=True,
 end='background:radial-gradient(circle,#0b2a31 55%,#06161b);color:#4fe3f0;border-radius:50%;border:2px solid #4fe3f0;box-shadow:0 0 28px rgba(79,227,240,.55),inset 0 0 22px rgba(79,227,240,.35);font:700 18px/1.15 "Chakra Petch";letter-spacing:.12em',end_txt='END<br>TURN',
 mm='background:#06161b;border-radius:50%;border:1px solid #4fe3f0;box-shadow:0 0 22px rgba(79,227,240,.35)',btn1='background:rgba(79,227,240,.18);color:#4fe3f0;border:1px solid #4fe3f0',btn2='background:transparent;color:#bdf3f8;border:1px solid rgba(79,227,240,.4)',btnfont='600 14px "Chakra Petch";letter-spacing:.1em',
 L=dict(sub='R10/18 · VP 21 · energy 3/4',stand='VP race',wire='SIG · ',kicker='Target · coal region · tier 2',body='> held 3/4 territories\n> forest held by Velkaga: tier cap 2\n> river Ulwen on east edge: +0.5 grain',b1='BUILD · 6 IND',b2='1ST ARMY',costs=['2','1','1','0','1']),
 vignette='inset 0 0 140px rgba(0,8,12,.6)'),
dict(file='DeskInk',title='Desk layout · Ink & paper',map='A',fonts='Bricolage+Grotesque:opsz,wght@12..96,500;12..96,700;12..96,800',
 body="'Bricolage Grotesque',sans-serif",head="'Bricolage Grotesque',sans-serif",ink='#17120d',sub='#5b4e3e',accent='#c2361f',accent_ink='#fff8e8',
 panel='background:#fff8e8;border:3px solid #17120d;box-shadow:5px 5px 0 #17120d;border-radius:14px',
 wire='background:#fff8e8;border:3px solid #17120d;box-shadow:4px 4px 0 #17120d;border-radius:14px;font:500 14px/1.35 "Bricolage Grotesque";color:#17120d',
 card='background:#fff8e8;color:#17120d;border:3px solid #17120d;border-radius:12px;box-shadow:5px 5px 0 #17120d,inset 0 34px 0 {c}',
 rule='background:#17120d',dot='rgba(23,18,13,.2)',tilt=1,head_upper=False,
 end='background:#c2361f;color:#fff8e8;border-radius:50%;border:3px solid #17120d;box-shadow:5px 5px 0 #17120d;font:800 24px/1 "Bricolage Grotesque"',end_txt='End<br>turn!',
 mm='background:#fff8e8;border-radius:50%;border:3px solid #17120d;box-shadow:5px 5px 0 #17120d',btn1='background:#ffd23f;color:#17120d;border:3px solid #17120d;box-shadow:3px 3px 0 #17120d',btn2='background:#fff8e8;color:#17120d;border:3px solid #17120d;box-shadow:3px 3px 0 #17120d',btnfont='800 16px "Bricolage Grotesque"',
 L=dict(sub='Round 10 of 18 · 21 VP · 2nd',stand='Who\'s winning',wire='',kicker='Coal · tier 2',body='3 of 4 bits are yours. Grab the forest from Velkaga to reach tier 3.',b1='Build · 6',b2='Army · 2 MP',costs=['2','1','1','0','1']),
 vignette='none'),
dict(file='DeskNouveau',title='Desk layout · Belle Époque',map='C',fonts='Cormorant+Garamond:ital,wght@0,500;0,600;0,700;1,500&family=Cormorant+SC:wght@500;600;700',
 body="'Cormorant Garamond',serif",head="'Cormorant SC',serif",ink='#f1e6c8',sub='#c9b27a',accent='#c9a44c',accent_ink='#1a2a24',
 panel='background:linear-gradient(#1f3a31,#132720);border:2px solid #c9a44c;border-radius:24px 24px 6px 6px;box-shadow:inset 0 0 0 4px #132720,inset 0 0 0 5px rgba(201,164,76,.55),0 12px 26px rgba(10,20,16,.55)',
 wire='background:linear-gradient(#1f3a31,#132720);border:1px solid #c9a44c;border-radius:18px 4px 18px 4px;font:italic 500 16px/1.3 "Cormorant Garamond";color:#f1e6c8',
 card='background:linear-gradient(#1f3a31,#132720);color:#f1e6c8;border:2px solid #c9a44c;border-radius:75px 75px 8px 8px;box-shadow:inset 0 0 0 4px #132720,inset 0 0 0 5px {c},0 12px 24px rgba(10,20,16,.6)',
 rule='background:linear-gradient(90deg,transparent,#c9a44c,transparent)',dot='rgba(201,164,76,.3)',tilt=0,head_upper=False,
 end='background:radial-gradient(circle at 40% 35%,#2b4d41,#132720);color:#e8cd85;border-radius:50%;border:2px solid #c9a44c;box-shadow:inset 0 0 0 6px #132720,inset 0 0 0 7px rgba(201,164,76,.6),0 10px 24px rgba(10,20,16,.6);font:600 20px/1.1 "Cormorant SC"',end_txt='End the<br>round',
 mm='background:#132720;border-radius:50%;border:2px solid #c9a44c;box-shadow:inset 0 0 0 5px #132720,0 10px 24px rgba(10,20,16,.6)',btn1='background:linear-gradient(#e8cd85,#b38c35);color:#1a2a24;border:0;border-radius:22px',btn2='background:transparent;color:#e8cd85;border:1px solid #c9a44c;border-radius:22px',btnfont='600 17px "Cormorant SC"',
 L=dict(sub='Round the tenth of eighteen · 21 laurels',stand='The Standings',wire='Dispatch · ',kicker='Coal country · second rank',body='Three of four parishes are yours; the forest answers to Velkaga, and the province cannot rise past the second rank until it is won.',b1='Raise works · 6',b2='The 1st Army',costs=['2','1','1','0','1']),
 vignette='inset 0 0 140px rgba(10,20,16,.45)'),
]
for _t in T:
    for _k,_v in list(_t.items()):
        if isinstance(_v,str) and _k!='end_txt': _t[_k]=_v.replace('"',"'")
RES=[('Gold','23'),('Energy','3/4'),('Industry','7'),('Grain','40'),('Steel','12'),('Fuel','6'),('Luxuries','4'),('Veil','18')]
RACE=[('Novgara',24,'#c2552c'),('Kesselmark',21,'#2a62c9'),('Hanlin',19,'#8b4fb3'),('Tavaru',15,'#3e8a3a')]
WIRES=[('Frontier','Hanlin masses troops on our border.'),('Workers','The guilds ask for two Steel by round 12 (2 VP).'),('Engineers','A pontoon can carry us over the Ulwen this turn.')]
HAND=[('Action','Rail Bonds','Lay a railway; +2 Industry','#2a62c9'),('Army','Forced March','One more campaign','#c2361f'),('Region','Bellinstad','Order: +3 Industry','#3e8a3a'),('Army','Pontoon Bridge','Every river bridged','#c2361f'),('Signature','Hanseatic Charter','A route; sell dearer','#b8862a')]
ROT=[-12,-6,0,6,12];DY=[26,6,-4,6,26]
c=json.load(open('canvas.json'))
for i,t in enumerate(T):
    up=(lambda s:s.upper()) if t['head_upper'] else (lambda s:s)
    tl=lambda d:f'transform:rotate({d}deg);' if t['tilt'] else ''
    res=''.join(f'<div style="display:flex;justify-content:space-between;border-bottom:1px solid {t["dot"]};padding:2px 0"><span style="color:{t["sub"]}">{k}</span><span style="font-weight:700">{v}</span></div>' for k,v in RES)
    race=''.join(f'<div style="display:flex;gap:8px;align-items:center;font-size:15px;padding:4px 0;border-bottom:1px solid {t["dot"]}"><div style="width:12px;height:12px;border-radius:50%;background:{col};box-shadow:0 0 0 1px rgba(0,0,0,.5)"></div><div style="flex:1">{n}</div><div style="font-weight:700">{vp}</div></div>' for n,vp,col in RACE)
    wires=''.join(f'<div style="{t["wire"]};padding:10px 12px;{tl([-1,.8,-.4][j])}"><div style="font:600 12px/1 {t["head"]};color:{t["accent"]};margin-bottom:5px;letter-spacing:.06em">{up(t["L"]["wire"]+k)}</div>{w}</div>' for j,(k,w) in enumerate(WIRES))
    hand=''.join(f'<button style="width:150px;height:210px;margin:0 -12px;padding:12px;box-sizing:border-box;transform:rotate({ROT[j]}deg) translateY({DY[j]}px);display:flex;flex-direction:column;gap:6px;text-align:left;cursor:pointer;font-family:{t["body"]};{t["card"].format(c=col)}"><div style="display:flex;justify-content:space-between;width:100%;font:700 12px/1 {t["head"]};color:{"#fff8e8" if t["file"]=="DeskInk" else col};letter-spacing:.06em"><span>{up(k)}</span><span>{t["L"]["costs"][j]}</span></div><div style="font:700 19px/1.1 {t["head"]};margin-top:{14 if t["file"]=="DeskInk" else 0}px">{n}</div><div style="font-size:14px;line-height:1.3;color:{t["sub"]}">{e}</div></button>' for j,(k,n,e,col) in enumerate(HAND))
    body=t['L']['body'].replace('\n','<br>')
    bodyfont="400 13px/1.5 'JetBrains Mono'" if t['file']=='DeskArcane' else f"16px/1.45 {t['body']}"
    html=f'''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>{t["title"]}</title><script src="./support.js"></script></head>
<body><x-dc>
<helmet><link rel="preconnect" href="https://fonts.googleapis.com"><link href="https://fonts.googleapis.com/css2?family={t["fonts"]}&display=swap" rel="stylesheet"><style>body{{margin:0}}button{{border:0}}</style></helmet>
<div style="width:1600px;height:900px;position:relative;overflow:hidden;background:url(/_blob/{M[t["map"]]}) center/cover;font-family:{t["body"]};color:{t["ink"]}">
<div style="position:absolute;inset:0;box-shadow:{t["vignette"]};pointer-events:none"></div>
<!-- top-left: nation ledger -->
<div style="position:absolute;left:24px;top:22px;width:430px;padding:14px 18px;box-sizing:border-box;{t["panel"]};{tl(-0.6)}">
<div style="display:flex;align-items:baseline;justify-content:space-between"><div style="font:700 26px/1 {t["head"]};color:{t["accent"]}">{up("Kesselmark")}</div><div style="font-size:15px;color:{t["sub"]}">{t["L"]["sub"]}</div></div>
<div style="height:1px;margin:10px 0 8px;{t["rule"]}"></div>
<div style="display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:4px 14px;font-size:15px">{res}</div>
</div>
<!-- top-right: standings -->
<div style="position:absolute;right:26px;top:22px;width:250px;padding:14px 16px;box-sizing:border-box;{t["panel"]};{tl(0.8)}">
<div style="font:700 17px/1 {t["head"]};text-align:center;margin-bottom:8px;color:{t["accent"]}">{up(t["L"]["stand"])}</div>{race}
</div>
<!-- left: dispatches -->
<div style="position:absolute;left:24px;top:188px;width:290px;display:flex;flex-direction:column;gap:10px">{wires}</div>
<!-- right: selected region -->
<div style="position:absolute;right:26px;top:238px;width:340px;padding:18px;box-sizing:border-box;{t["panel"]}">
<div style="font:600 13px/1 {t["head"]};color:{t["sub"]};letter-spacing:.06em">{up(t["L"]["kicker"])}</div>
<div style="font:700 34px/1.1 {t["head"]};color:{t["accent"]};margin:6px 0 8px">{up("Bellinstad")}</div>
<div style="font:{bodyfont}">{body}</div>
<div style="display:flex;gap:8px;margin-top:14px"><button style="flex:1;height:44px;cursor:pointer;font:{t["btnfont"]};{t["btn1"]}">{t["L"]["b1"]}</button><button style="flex:1;height:44px;cursor:pointer;font:{t["btnfont"]};{t["btn2"]}">{t["L"]["b2"]}</button></div>
</div>
<!-- bottom: fanned hand -->
<div style="position:absolute;left:0;right:0;bottom:-40px;display:flex;justify-content:center;align-items:flex-end">{hand}</div>
<!-- bottom-right: end turn -->
<button aria-label="End turn" style="position:absolute;right:40px;bottom:34px;width:128px;height:128px;cursor:pointer;display:flex;align-items:center;justify-content:center;text-align:center;{t["end"]}">{t["end_txt"]}</button>
<!-- bottom-left: round minimap -->
<div style="position:absolute;left:30px;bottom:30px;width:170px;height:170px;padding:8px;box-sizing:border-box;{t["mm"]}"><div style="width:100%;height:100%;border-radius:50%;background:url(/_blob/{M[t["map"]]}) center/cover"></div></div>
</div>
</x-dc></body></html>'''
    fn=t['file']+'.dc.html'; open(fn,'w').write(html)
    c['boards'][fn]={"x":7000+(i%2)*1680,"y":(i//2)*1020,"w":1600,"h":900,"title":t['title']}
    if fn not in c['order']: c['order'].append(fn)
c['notes']['t3']={"x":7000,"y":-300,"text":"Cartographer's desk layout in six other looks","kind":"title1","maxW":3280}
json.dump(c,open('canvas.json','w'),ensure_ascii=False,indent=0)
