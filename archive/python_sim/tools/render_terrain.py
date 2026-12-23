"""Draw a v0.10 world: territories coloured by terrain, rivers, lakes, passes, region borders.
    PYTHONHASHSEED=0 python3 tools/render_terrain.py <seed> <seats> <out.png> ['json params']"""
import sys, os, json, math
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from PIL import Image, ImageDraw
from v10.game import Game
from v10.territories import SIDES, DIRS_EVEN, DIRS_ODD

COL = {'plains': (196, 190, 120), 'steppe': (214, 196, 140), 'urban': (176, 160, 140), 'forest': (96, 136, 78), 'hills': (160, 146, 98),
       'marsh': (120, 138, 110), 'jungle': (60, 112, 66), 'mountains': (130, 124, 120)}
SEA, LAKE, RIVER = (52, 92, 120), (74, 132, 168), (60, 120, 190)


def main():
    seed, seats, out = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
    q = json.loads(sys.argv[4]) if len(sys.argv) > 4 else {}
    g = Game(seed, dict(q, n_seats=seats))
    S = 26.0
    cells = {r['cell'] for r in g.R.values()} | {tuple(c) for sz in g.seas.values() for c in sz.get('cells', [])}
    W = max(c[0] for c in cells) + 2; H = max(c[1] for c in cells) + 2
    img = Image.new('RGB', (int(math.sqrt(3) * S * (W + 0.5)) + 20, int(1.5 * S * H + S) + 20), SEA)
    d = ImageDraw.Draw(img)
    def center(c):
        return (10 + math.sqrt(3) * S * (c[0] + 0.5 * (c[1] % 2)) + S, 10 + 1.5 * S * c[1] + S)
    def vert(c, ang):
        x, y = center(c); return (x + S * math.cos(math.radians(ang)), y + S * math.sin(math.radians(ang)))
    def side_pts(c, dd):      # screen: E=0 is to the right, NE up-right (y down)
        return vert(c, -60 * dd - 30), vert(c, -60 * dd + 30)
    geo_cell = {}
    for tid, t in g.T.items():
        geo_cell[t['geo']] = g.R[t['geo']]['cell'] if t['geo'] in g.R else None
    lakes = {x for L in g.lakes for x in L}
    for geo in sorted({t['geo'] for t in g.T.values()} | {x.split('#')[0] for x in lakes}):
        c = g.R[geo]['cell']; k = g._orig_size[geo]
        for j in range(k):
            tid = f'{geo}#{j}'
            ds = [dd for dd in range(6) if SIDES[k][dd] == j]
            mid = math.atan2(sum(math.sin(math.radians(-60 * dd)) for dd in ds), sum(math.cos(math.radians(-60 * dd)) for dd in ds))
            angs = sorted({(-60 * dd + o) % 360 for dd in ds for o in (-30, 30)},
                          key=lambda an: (math.degrees(math.radians(an) - mid) + 180) % 360)
            pts = [center(c)] + [vert(c, an) for an in angs]
            col = LAKE if tid in lakes else COL.get(g.TT.get(tid), (200, 0, 200))
            d.polygon(pts, fill=col, outline=(90, 80, 60) if tid not in lakes else LAKE)
        for dd in range(6):
            a, b = side_pts(c, dd); d.line([a, b], fill=(50, 40, 30), width=2)
    # rivers and passes on hex sides
    tside = {}
    for geo in g._orig_size:
        if geo not in g.R: continue
        c = g.R[geo]['cell']; k = g._orig_size[geo]
        for dd in range(6): tside.setdefault(f'{geo}#{SIDES[k][dd]}', []).append((c, dd))
    def shared_side(e):
        x, y = sorted(e)
        gx, gy = x.split('#')[0], y.split('#')[0]
        if gx == gy: return None
        cx = g.R[gx]['cell']; cy = g.R[gy]['cell']
        D = DIRS_ODD if cx[1] % 2 else DIRS_EVEN
        for (dx, dy), dd in D.items():
            if (cx[0] + dx, cx[1] + dy) == cy: return side_pts(cx, dd)
        return None
    for e in g.rivers:
        s = shared_side(e)
        if s: d.line(s, fill=RIVER, width=6)
    for e in g.passes:
        s = shared_side(e)
        if s and e not in g.blocked:
            (x1, y1), (x2, y2) = s; mx, my = (x1 + x2) / 2, (y1 + y2) / 2
            d.ellipse([mx - 4, my - 4, mx + 4, my + 4], fill=(240, 230, 200), outline=(40, 30, 20))
    for r in g.R.values():
        if r['kind'] == 'capital':
            x, y = center(r['cell']); d.regular_polygon((x, y, 9), 5, fill=(200, 40, 40), outline=(30, 10, 10))
    img.save(out)
    print(out, img.size, 'rivers', len(g.river_list), 'lakes', len(g.lakes), 'bays', g.world.get('bays'), 'peninsulas', g.world.get('peninsulas'))


if __name__ == '__main__':
    main()
