"""Slices generated art sheets into sprites the game loads.

    python3 tools/slice_sheets.py               # every art/sheets/<sheet-id>.png that exists
    python3 tools/slice_sheets.py settlements   # just these sheets
    python3 tools/slice_sheets.py --test        # make fake sheets in art/test_sheets and slice those (pipeline check)

Needs Pillow and numpy (pip install pillow numpy).

For each sheet it:
  1. finds the grid. Generators rarely draw cells exactly on the grid, so each cut line is moved to the
     emptiest column/row within 12% of a cell of where it should be;
  2. finds the background colour (the median of the sheet border) unless the image already has transparency;
  3. for cut-out sheets (tokens, props, icons, UI...), removes background connected to the cell edge
     (a flood fill with tolerance, so shadows and parchment inside the figure survive), then trims and centres;
  4. skips empty cells;
  5. writes art/sprites/<sheet>/<nn>_<name>.png, art/sprites/index.json (kind -> name -> file) for the game,
     and a contact sheet art/sprites/_preview/<sheet>.png with the names, to check the order at a glance.
"""
import json, os, re, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ART = os.path.join(ROOT, 'art')
OUT = os.path.join(ART, 'sprites')
SIZE = {'unit_token': 256, 'ship_token': 256, 'marker': 192, 'prop': 256, 'settlement': 256, 'improvement': 256, 'icon': 128,
        'enh_icon': 128, 'status': 128, 'award': 160, 'arms': 256, 'sigil': 256, 'card': 512, 'region': 512, 'terrain': 512,
        'unit_portrait': 512, 'ship_portrait': 512, 'leader': 512, 'estate': 384, 'wonder': 512, 'landmark': 512,
        'circle_scene': 512, 'frame': 512, 'ui': 512, 'vfx': 256, 'border': 256}


def slug(s):
    s = s.replace('’', "'")
    return re.sub(r'[^a-z0-9]+', '_', s.lower()).strip('_')


def background(img):
    a = np.asarray(img.convert('RGB')).astype(np.int16)
    border = np.concatenate([a[0], a[-1], a[:, 0], a[:, -1]])
    return np.median(border, axis=0)


def ink(a, bg, tol):
    """Per-pixel 'is not background'."""
    if a.shape[2] == 4 and a[..., 3].min() < 250:
        return a[..., 3] > 24
    return np.abs(a[..., :3].astype(np.int16) - bg).max(axis=2) > tol


def cuts(profile, n, length):
    """Cut positions: the emptiest line near each ideal grid line."""
    cell = length / n
    out = [0]
    for k in range(1, n):
        c = int(round(k * cell))
        w = max(2, int(cell * 0.12))
        lo, hi = max(1, c - w), min(length - 1, c + w)
        seg = profile[lo:hi]
        best = np.flatnonzero(seg == seg.min())
        out.append(lo + int(best[len(best) // 2]))       # middle of the emptiest run
    out.append(length)
    return out


def flood_cutout(cell, bg, tol):
    """Alpha mask: background that touches the edge of the cell becomes transparent."""
    a = np.asarray(cell.convert('RGBA'))
    if a[..., 3].min() < 250:                             # already transparent
        return cell.convert('RGBA')
    near = np.abs(a[..., :3].astype(np.int16) - bg).max(axis=2) <= tol
    h, w = near.shape
    seen = np.zeros_like(near)
    stack = [(y, x) for y in (0, h - 1) for x in range(0, w, 3)] + [(y, x) for x in (0, w - 1) for y in range(0, h, 3)]
    # scanline flood fill (fast enough for 512 px cells)
    while stack:
        y, x = stack.pop()
        if not near[y, x] or seen[y, x]:
            continue
        x0 = x
        while x0 > 0 and near[y, x0 - 1] and not seen[y, x0 - 1]:
            x0 -= 1
        x1 = x
        while x1 < w - 1 and near[y, x1 + 1] and not seen[y, x1 + 1]:
            x1 += 1
        seen[y, x0:x1 + 1] = True
        for yy in (y - 1, y + 1):
            if 0 <= yy < h:
                row = near[yy, x0:x1 + 1] & ~seen[yy, x0:x1 + 1]
                for xx in np.flatnonzero(row):
                    stack.append((yy, x0 + int(xx)))
    alpha = np.where(seen, 0, 255).astype(np.uint8)
    m = Image.fromarray(alpha).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    out = cell.convert('RGBA')
    out.putalpha(m)
    return out


def fit(img, size, pad=0.06):
    """Trim to the visible bbox and centre on a square canvas."""
    bb = img.getbbox() if img.mode == 'RGBA' else None
    if bb:
        img = img.crop(bb)
    w, h = img.size
    s = (1 - 2 * pad) * size / max(w, h)
    img = img.resize((max(1, int(w * s)), max(1, int(h * s))), Image.LANCZOS)
    canvas = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    canvas.paste(img, ((size - img.width) // 2, (size - img.height) // 2 if img.height < size * 0.9 else size - img.height - int(pad * size)), img)
    return canvas


def slice_sheet(sid, spec, path, index):
    img = Image.open(path)
    img.load()
    W, H = img.size
    cols, rows = spec['cols'], spec['rows']
    bg = background(img)
    a = np.asarray(img.convert('RGBA'))
    tol = 22
    mask = ink(a, bg, tol)
    xs = cuts(mask.mean(axis=0), cols, W)
    ys = cuts(mask.mean(axis=1), rows, H)
    out_dir = os.path.join(OUT, sid)
    os.makedirs(out_dir, exist_ok=True)
    for f in os.listdir(out_dir):
        os.remove(os.path.join(out_dir, f))
    kind = spec['kind']
    size = SIZE.get(kind, 256)
    made = []
    for r in range(rows):
        for c in range(cols):
            n = r * cols + c
            name = spec['names'][n] if n < len(spec['names']) else ''
            box = (xs[c], ys[r], xs[c + 1], ys[r + 1])
            cm = mask[box[1]:box[3], box[0]:box[2]]
            if cm.mean() < 0.004:                         # empty cell
                continue
            cell = img.crop(box)
            if spec['cutout']:
                spr = fit(flood_cutout(cell, bg, tol + 8), size)
            else:
                m = 0.02                                   # trim the gutter, keep the square
                cw, ch = cell.size
                spr = cell.crop((int(cw * m), int(ch * m), int(cw * (1 - m)), int(ch * (1 - m)))).convert('RGBA').resize((size, size), Image.LANCZOS)
            fname = f'{n + 1:02d}_{slug(name) or "cell"}.png'
            spr.save(os.path.join(out_dir, fname))
            made.append((fname, name, spr))
            if name:
                index.setdefault(kind, {})[slug(name)] = f'{sid}/{fname}'
    preview(sid, made, cols)
    return len(made)


def preview(sid, made, cols):
    if not made:
        return
    t = 160
    rows = (len(made) + cols - 1) // cols
    sheet = Image.new('RGB', (cols * t, rows * (t + 18)), (60, 52, 44))
    d = ImageDraw.Draw(sheet)
    for i, (fname, name, spr) in enumerate(made):
        x, y = (i % cols) * t, (i // cols) * (t + 18)
        checker = Image.new('RGB', (t, t), (200, 200, 200))
        cd = ImageDraw.Draw(checker)
        for k in range(0, t, 16):
            for j in range(0, t, 16):
                if (k + j) // 16 % 2:
                    cd.rectangle([k, j, k + 15, j + 15], fill=(170, 170, 170))
        th = spr.resize((t, t))
        checker.paste(th, (0, 0), th)
        sheet.paste(checker, (x, y))
        d.text((x + 3, y + t + 3), f'{fname[:2]} {name}'[:26], fill=(240, 230, 210))
    os.makedirs(os.path.join(OUT, '_preview'), exist_ok=True)
    sheet.save(os.path.join(OUT, '_preview', sid + '.png'))


def make_test_sheets(sheets, which):
    """Fake sheets in the generator's habits: parchment ground, cells a little off-grid, soft shadows, noise."""
    rng = np.random.default_rng(7)
    d = os.path.join(ART, 'test_sheets')
    os.makedirs(d, exist_ok=True)
    for sid in which:
        spec = sheets[sid]
        cols, rows = spec['cols'], spec['rows']
        S = 256
        img = Image.new('RGB', (cols * S, rows * S), (240, 230, 210))
        dr = ImageDraw.Draw(img)
        for n in range(spec['used']):
            r, c = divmod(n, cols)
            cx = c * S + S // 2 + int(rng.integers(-14, 15))
            cy = r * S + S // 2 + int(rng.integers(-14, 15))
            hue = tuple(int(v) for v in rng.integers(40, 200, 3))
            k = int(rng.integers(0, 4))
            dr.ellipse([cx - 70, cy + 60, cx + 70, cy + 84], fill=(214, 202, 180))           # shadow
            if k == 0:
                dr.polygon([(cx, cy - 90), (cx - 60, cy + 70), (cx + 60, cy + 70)], fill=hue, outline=(30, 24, 20), width=5)
            elif k == 1:
                dr.rounded_rectangle([cx - 55, cy - 80, cx + 55, cy + 70], 18, fill=hue, outline=(30, 24, 20), width=5)
            elif k == 2:
                dr.ellipse([cx - 65, cy - 75, cx + 65, cy + 70], fill=hue, outline=(30, 24, 20), width=5)
            else:
                dr.polygon([(cx - 60, cy + 70), (cx - 30, cy - 80), (cx + 40, cy - 60), (cx + 60, cy + 70)], fill=hue, outline=(30, 24, 20), width=5)
            dr.rectangle([cx - 18, cy - 10, cx + 18, cy + 20], fill=(240, 230, 210), outline=(30, 24, 20), width=3)  # parchment inside the figure
            dr.text((cx - 20, cy - 40), str(n + 1), fill=(255, 255, 255))
        a = np.asarray(img).astype(np.int16) + rng.integers(-4, 5, (rows * S, cols * S, 3))
        Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(os.path.join(d, sid + '.png'))
    return d


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    sheets = json.load(open(os.path.join(ART, 'sheets.json'), encoding='utf-8'))
    src = os.path.join(ART, 'sheets')
    if '--test' in sys.argv:
        src = make_test_sheets(sheets, args or ['units-generic-token', 'ships-token', 'settlements', 'terrain-props', 'cards-action-1', 'army-markers'])
    index_path = os.path.join(OUT, 'index.json')
    index = json.load(open(index_path)) if os.path.exists(index_path) and '--test' not in sys.argv else {}
    total = 0
    for sid, spec in sheets.items():
        if args and sid not in args:
            continue
        path = os.path.join(src, sid + '.png')
        if not os.path.exists(path):
            continue
        k = slice_sheet(sid, spec, path, index)
        total += k
        print(f'{sid}: {k} sprites')
    os.makedirs(OUT, exist_ok=True)
    json.dump(index, open(index_path, 'w'), indent=1, ensure_ascii=False)
    print(f'{total} sprites; index at {index_path}' if total else f'No sheets found in {src}. Save them as <sheet-id>.png (see art/sheets.json).')


if __name__ == '__main__':
    main()
