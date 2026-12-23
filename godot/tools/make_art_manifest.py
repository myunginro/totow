"""Builds art/sheets.json (grid, cutout and cell names for every sheet) from the art prompt pack.

    python3 tools/make_art_manifest.py            # reads art/prompt_pack.md, writes art/sheets.json

Cell names come from the numbered lists in the prompts ("1 Levy (...), 2 Conscripts (...)"), from comma lists
where the prompt has no numbers (enhancements, awards, circles), or from the nations table. The slicer uses the
names to file each sprite under a key the game can look up (units, ships, cards, regions...).
"""
import json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)

# Sheets whose sprites are cut out of their background (map pieces, icons, UI); the rest keep their square.
CUTOUT = ('token', 'army-markers', 'terrain-props', 'settlements', 'improvements', 'territory-borders', 'card-frames',
          'nation-arms', 'circles-sigils', 'icons-', 'ui-kit', 'vfx', 'portrait', 'estates', 'nation-leaders')
# What kind of thing each sheet holds: the game looks sprites up by (kind, name).
KIND = [('units-generic-portrait', 'unit_portrait'), ('units-national-portrait', 'unit_portrait'),
        ('units-generic-token', 'unit_token'), ('units-national-token', 'unit_token'), ('ships-portrait', 'ship_portrait'),
        ('ships-token', 'ship_token'), ('army-markers', 'marker'), ('terrain-tiles', 'terrain'), ('terrain-props', 'prop'),
        ('region-vignettes', 'region'), ('settlements', 'settlement'), ('improvements', 'improvement'),
        ('territory-borders', 'border'), ('cards-', 'card'), ('card-frames', 'frame'), ('nation-arms', 'arms'),
        ('nation-leaders', 'leader'), ('estates', 'estate'), ('circles-sigils', 'sigil'), ('circles-scenes', 'circle_scene'),
        ('landmarks', 'landmark'), ('wonders', 'wonder'), ('icons-resources', 'icon'), ('icons-enhancements', 'enh_icon'),
        ('icons-awards', 'award'), ('icons-policies-tracks', 'icon'), ('icons-status', 'status'), ('ui-kit', 'ui'), ('vfx', 'vfx')]


def slug(s):
    s = s.replace('’', "'").replace('“', '').replace('”', '')
    return re.sub(r'[^a-z0-9]+', '_', s.lower()).strip('_')


def numbered(text):
    """'1 Levy (old muskets, pitchforks), 2 Conscripts (...)' -> {1: 'Levy', 2: 'Conscripts'} (handles '9–16 ...')."""
    out = {}
    # strip parentheses (their commas would split names)
    flat, depth = '', 0
    for ch in text:
        if ch == '(':
            depth += 1
        elif ch == ')':
            depth = max(0, depth - 1)
        elif depth == 0:
            flat += ch
    for m in re.finditer(r'(?:^|[,:.;]\s*)(\d+)(?:\s*[–-]\s*(\d+))?\s+([^,.;:]+)', flat):
        a, b, name = int(m.group(1)), m.group(2), m.group(3).strip()
        if a > 40 or not name or name[0].isdigit():
            continue
        if b:
            for k in range(a, int(b) + 1):
                out.setdefault(k, f'{name} {k - a + 1}')
        else:
            out.setdefault(a, name)
    return out


def comma_list(text):
    flat, depth = '', 0
    for ch in text:
        if ch == '(':
            depth += 1
        elif ch == ')':
            depth = max(0, depth - 1)
        elif depth == 0:
            flat += ch
    head = flat[:120]
    if ':' in head:
        flat = flat[head.rfind(':') + 1:]
    parts = [re.sub(r'^then\s+', '', p.strip(' .\n')) for p in flat.split(',')]
    parts = [p.split('.')[0].strip() for p in parts]
    return [p for p in parts if p and len(p) < 40]


def main():
    md = open(os.path.join(ROOT, 'art', 'prompt_pack.md'), encoding='utf-8').read()
    rows = re.findall(r'^\| ([a-z0-9-]+) \| (\d+) × (\d+) \| (\d+) \| (\d) \|$', md, re.M)
    nations = [n for n in re.findall(r'^\| ([A-Z][a-z]+) \| [A-Za-z]', md, re.M) if n != 'Nation']
    blocks = {}
    for m in re.finditer(r'\*\*([a-z0-9-]+(?: / -\d)?)\*\*', md):
        blocks.setdefault(m.group(1), m.end())
    sheets = {}
    for sid, cols, rws, used, prio in rows:
        cols, rws, used = int(cols), int(rws), int(used)
        base = re.sub(r'-\d$', '', sid)
        idx = sid[-1] if re.search(r'-\d$', sid) else None
        key = sid if sid in blocks else (f'{base}-1 / -2' if f'{base}-1 / -2' in blocks else (base if base in blocks else None))
        start = blocks.get(key, -1)
        text = ''
        if start >= 0:
            nxt = md.find('\n**', start)
            text = md[start:nxt if nxt > 0 else len(md)]
        names = {}
        if sid.startswith('units-generic-token') or sid.startswith('ships-token') or sid.startswith('units-national-token'):
            pass                                                     # same list as the portraits: filled below
        elif sid in ('nation-arms', 'nation-leaders'):
            names = {i + 1: n for i, n in enumerate(nations)}
        elif base in ('circles-sigils', 'circles-scenes', 'icons-enhancements'):
            src = text if base != 'circles-scenes' else md[blocks['circles-sigils-1 / -2']:md.find('\n**', blocks['circles-sigils-1 / -2'])]
            lst = comma_list(src)
            off = 16 if idx == '2' else 0
            names = {i + 1: n for i, n in enumerate(lst[off:off + used])}
        elif sid == 'icons-awards':
            names = {i + 1: n for i, n in enumerate(comma_list(text)[:16])}
        elif sid.startswith('vfx'):
            rowsn = re.findall(r'row (\d) ([^(]+?) \(', text)
            for r, n in rowsn:
                for f in range(cols):
                    names[(int(r) - 1) * cols + f + 1] = f'{n.strip()} {f + 1}'
        else:
            if idx and f'Sheet {idx}' in text:
                part = text.split(f'Sheet {idx}', 1)[1]
                part = part.split(f'Sheet {int(idx) + 1}', 1)[0]
                names = numbered(part)
            else:
                names = numbered(text)
        if base not in ('circles-sigils', 'circles-scenes', 'icons-enhancements') and not sid.startswith('vfx'):
            dup = [n for n in names.values() if list(names.values()).count(n) > 1]
            if dup:                                           # e.g. three 'tier-1 village': add the bracket ('European')
                par = {k: v.split(',')[0] for k, v in re.findall(r'(?:^|[,:]\s*)(\d+) [^,(]+?\(([^)]{1,30})\)', text)}
                names = {k: (f'{v} {par.get(str(k), "")}'.strip() if v in dup else v) for k, v in names.items()}
        sheets[sid] = {'cols': cols, 'rows': rws, 'used': used, 'priority': int(prio),
                       'cutout': any(c in sid for c in CUTOUT) and not sid.startswith('cards'),
                       'kind': next((k for p, k in KIND if sid.startswith(p)), 'misc'),
                       'names': [names.get(i + 1, '') for i in range(cols * rws)]}
    for tok, por in (('units-generic-token', 'units-generic-portrait'), ('units-national-token-1', 'units-national-portrait-1'),
                     ('units-national-token-2', 'units-national-portrait-2'), ('ships-token', 'ships-portrait')):
        if tok in sheets and por in sheets:
            sheets[tok]['names'] = list(sheets[por]['names'])
    # the terrain tiles are textures: keep their full square
    if 'terrain-tiles' in sheets:
        sheets['terrain-tiles']['cutout'] = False
    out = os.path.join(ROOT, 'art', 'sheets.json')
    json.dump(sheets, open(out, 'w'), indent=1, ensure_ascii=False)
    missing = {s: sum(1 for n in v['names'][:v['used']] if not n) for s, v in sheets.items()}
    print(f'{len(sheets)} sheets -> {out}')
    for s, v in sheets.items():
        print(f'  {s:26s} {v["kind"]:13s} cut={int(v["cutout"])} named {v["used"] - missing[s]}/{v["used"]}: {", ".join(n for n in v["names"][:4] if n)}…')


if __name__ == '__main__':
    main()
