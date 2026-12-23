#!/usr/bin/env python3
"""Field-manual UI art: paper, inked frames, card faces, plaques, banner and resource / unit emblems.
Everything is drawn here (cairo + a little numpy for the watercolour wash) and written to ui/fm/.
Run:  python3 tools/gen_fm_ui.py   (from the godot folder)"""
import math, os, sys
import numpy as np, cv2, cairocffi as cairo

OUT = os.path.join(os.path.dirname(__file__), "..", "ui", "fm")
os.makedirs(OUT, exist_ok=True)
RNG = np.random.default_rng(7)
INK = (0.17, 0.14, 0.10)
PAPER = np.array([238, 230, 211], np.float32)   # RGB


# ------------------------------------------------------------------ helpers
def surf(w, h):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    return s, cairo.Context(s)


def to_np(s):
    """cairo ARGB32 (premultiplied BGRA) -> straight RGBA float 0..1"""
    w, h = s.get_width(), s.get_height()
    a = np.frombuffer(s.get_data(), np.uint8).reshape(h, s.get_stride() // 4, 4)[:, :w].astype(np.float32) / 255
    rgb = a[..., [2, 1, 0]]
    al = a[..., 3:4]
    rgb = np.where(al > 0, rgb / np.maximum(al, 1e-4), 0)
    return np.concatenate([rgb, al], 2)


def save(img, name):
    img = np.clip(img * 255 + 0.5, 0, 255).astype(np.uint8)
    cv2.imwrite(os.path.join(OUT, name), cv2.cvtColor(img, cv2.COLOR_RGBA2BGRA))


def over(dst, src):
    a = src[..., 3:4]
    out = dst.copy()
    out[..., :3] = src[..., :3] * a + dst[..., :3] * dst[..., 3:4] * (1 - a)
    out[..., 3:4] = a + dst[..., 3:4] * (1 - a)
    out[..., :3] = np.where(out[..., 3:4] > 0, out[..., :3] / np.maximum(out[..., 3:4], 1e-4), 0)
    return out


def noise(h, w, scale, seed=None):
    r = np.random.default_rng(seed) if seed is not None else RNG
    sh, sw = max(2, int(h / scale)), max(2, int(w / scale))
    n = r.random((sh, sw)).astype(np.float32)
    return cv2.resize(n, (w, h), interpolation=cv2.INTER_CUBIC)


def wobble(pts, amp=0.9, step=5.0, closed=False, seed=None):
    """Subdivide a polyline and nudge it with smooth noise: a hand-inked line."""
    r = np.random.default_rng(seed)
    out = []
    n = len(pts)
    segs = n if closed else n - 1
    for i in range(segs):
        a, b = np.array(pts[i], float), np.array(pts[(i + 1) % n], float)
        L = np.linalg.norm(b - a)
        k = max(1, int(L / step))
        for j in range(k):
            out.append(a + (b - a) * j / k)
    if not closed:
        out.append(np.array(pts[-1], float))
    m = len(out)
    ph = r.random(3) * 6.28
    res = []
    for i, p in enumerate(out):
        t = i / max(1, m)
        d = amp * (0.6 * math.sin(t * 17 + ph[0]) + 0.3 * math.sin(t * 41 + ph[1]) + 0.25 * math.sin(t * 7 + ph[2]))
        res.append((p[0] + d * 0.7, p[1] - d * 0.7))
    return res


def path(cr, pts, closed=False):
    cr.move_to(*pts[0])
    for p in pts[1:]:
        cr.line_to(*p)
    if closed:
        cr.close_path()


def ink_line(cr, pts, w=2.0, closed=False, amp=0.8, seed=None, alpha=1.0):
    pp = wobble(pts, amp, closed=closed, seed=seed)
    cr.set_line_join(cairo.LINE_JOIN_ROUND)
    cr.set_line_cap(cairo.LINE_CAP_ROUND)
    cr.set_source_rgba(*INK, alpha)
    cr.set_line_width(w)
    path(cr, pp, closed)
    cr.stroke()
    # dry second pass, slightly off
    cr.set_source_rgba(*INK, 0.35 * alpha)
    cr.set_line_width(w * 0.6)
    path(cr, [(x + 0.6, y + 0.4) for x, y in wobble(pts, amp, closed=closed, seed=(seed or 0) + 99)], closed)
    cr.stroke()


def wash(mask, rgb, strength=1.0, seed=None):
    """Watercolour: blotchy tone, pigment pooling at the edges, a little granulation."""
    h, w = mask.shape
    n1 = noise(h, w, max(6, w / 10), seed)
    n2 = noise(h, w, 2.5, (seed or 0) + 1)
    blur = cv2.GaussianBlur(mask, (0, 0), max(1.5, w / 60))
    edge = np.clip(mask - blur, 0, 1) * 2.2
    tone = 0.88 + 0.22 * n1 - 0.08 * n2
    col = np.array(rgb, np.float32)[None, None, :] / 255 * tone[..., None]
    col = col * (1 - 0.45 * edge[..., None])
    a = mask * (0.78 + 0.2 * n1) * strength
    return np.concatenate([np.clip(col, 0, 1), a[..., None]], 2)


def shape_mask(w, h, draw):
    s, cr = surf(w, h)
    cr.set_source_rgba(1, 1, 1, 1)
    draw(cr)
    cr.fill()
    return to_np(s)[..., 3]


def paper(w, h, seed=3, tone=1.0):
    n1 = noise(h, w, 90, seed)
    n2 = noise(h, w, 18, seed + 1)
    n3 = RNG.random((h, w)).astype(np.float32)
    fib = cv2.GaussianBlur(n3, (0, 0), 0.6)
    base = PAPER / 255 * tone
    col = base[None, None, :] * (0.95 + 0.06 * n1[..., None] + 0.03 * n2[..., None] + 0.025 * (fib[..., None] - 0.5))
    # faint stains
    st = np.clip(noise(h, w, 140, seed + 2) - 0.72, 0, 1) * 0.5
    col = col * (1 - st[..., None] * np.array([0.05, 0.09, 0.16]))
    return np.concatenate([np.clip(col, 0, 1), np.ones((h, w, 1), np.float32)], 2)


def pnoise(n, scale, seed):
    """Seamless (periodic) smooth noise: low-pass filtered white noise in the frequency domain."""
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.random((n, n)) - 0.5)
    k = np.fft.fftfreq(n)[:, None] ** 2 + np.fft.fftfreq(n)[None, :] ** 2
    f *= np.exp(-k * (scale ** 2) * 9.0)
    out = np.real(np.fft.ifft2(f)).astype(np.float32)
    out -= out.min()
    return out / max(1e-6, out.max())


def tile_paper(n=512):
    n1 = pnoise(n, 90, 3)
    n2 = pnoise(n, 18, 4)
    fib = pnoise(n, 0.8, 5)
    base = PAPER / 255
    col = base[None, None, :] * (0.95 + 0.06 * n1[..., None] + 0.03 * n2[..., None] + 0.025 * (fib[..., None] - 0.5))
    st = np.clip(pnoise(n, 140, 6) - 0.72, 0, 1) * 0.5
    col = col * (1 - st[..., None] * np.array([0.05, 0.09, 0.16]))
    return np.concatenate([np.clip(col, 0, 1), np.ones((n, n, 1), np.float32)], 2)


def layer_from(w, h, draw):
    s, cr = surf(w, h)
    draw(cr)
    return to_np(s)


# ------------------------------------------------------------------ frames
def frame_panel(name, w=192, h=192, double=True, tone=1.0):
    img = paper(w, h, tone=tone)
    # soft darkened edge
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y))
    vig = np.clip(1 - d / 22, 0, 1) ** 2 * 0.12
    img[..., :3] *= (1 - vig[..., None] * np.array([0.6, 0.8, 1.1]))

    def dr(cr):
        ink_line(cr, [(5, 5), (w - 5, 5), (w - 5, h - 5), (5, h - 5)], 1.4, True, 0.5, 11)
        if double:
            ink_line(cr, [(10, 10), (w - 10, 10), (w - 10, h - 10), (10, h - 10)], 2.4, True, 0.6, 12)
        for cx, cy in [(10, 10), (w - 10, 10), (10, h - 10), (w - 10, h - 10)]:
            cr.set_source_rgba(*INK, 1)
            cr.move_to(cx, cy - 4); cr.line_to(cx + 4, cy); cr.line_to(cx, cy + 4); cr.line_to(cx - 4, cy); cr.close_path()
            cr.fill()
    img = over(img, layer_from(w, h, dr))
    save(img, name)


def plaque(name, w=192, h=64, fill=(63, 74, 87), light=False, point=True):
    """A dark slate tag (the RESOURCES plaque) or a paper plaque button."""
    def outline(cr, inset=0):
        i = inset
        n = 10 - i * 0.5
        pts = [(i + n, i), (w - i - n, i), (w - i, h / 2), (w - i - n, h - i), (i + n, h - i), (i, h / 2)] if point else \
            [(i + 6, i), (w - i - 6, i), (w - i, i + 6), (w - i, h - i - 6), (w - i - 6, h - i), (i + 6, h - i), (i, h - i - 6), (i, i + 6)]
        return pts
    m = shape_mask(w, h, lambda cr: path(cr, outline(cr, 2), True))
    if light:
        base = paper(w, h, seed=hash(name) % 100)
        body = base.copy()
        body[..., 3] = m
    else:
        body = wash(m, fill, 1.0, seed=hash(name) % 100)
        body[..., 3] = m * 0.97
    img = np.zeros((h, w, 4), np.float32)
    img = over(img, body)

    def dr(cr):
        ink_line(cr, outline(cr, 2), 2.2, True, 0.5, 5)
        if not light:
            cr.set_source_rgba(0.93, 0.88, 0.76, 0.85)
            cr.set_line_width(1.2)
            path(cr, wobble(outline(cr, 6), 0.4, closed=True, seed=6), True)
            cr.stroke()
        else:
            ink_line(cr, outline(cr, 6), 1.0, True, 0.4, 7, 0.6)
    img = over(img, layer_from(w, h, dr))
    save(img, name)


def bar(name="bar.png", w=256, h=72):
    def rr(cr, i):
        r = (h - 2 * i) / 2.6
        x0, y0, x1, y1 = i, i, w - i, h - i
        cr.new_sub_path()
        cr.arc(x1 - r, y0 + r, r, -math.pi / 2, 0)
        cr.arc(x1 - r, y1 - r, r, 0, math.pi / 2)
        cr.arc(x0 + r, y1 - r, r, math.pi / 2, math.pi)
        cr.arc(x0 + r, y0 + r, r, math.pi, 1.5 * math.pi)
        cr.close_path()
    m = shape_mask(w, h, lambda cr: rr(cr, 3))
    img = paper(w, h, seed=21)
    img[..., 3] = m

    def dr(cr):
        cr.set_source_rgba(*INK, 1)
        cr.set_line_width(2.2)
        rr(cr, 3)
        cr.stroke()
        cr.set_source_rgba(*INK, 0.55)
        cr.set_line_width(0.9)
        rr(cr, 7)
        cr.stroke()
    img = over(img, layer_from(w, h, dr))
    save(img, name)


def divider(name="divider.png", h=64):
    def dr(cr):
        ink_line(cr, [(3, 6), (3, h - 6)], 1.3, False, 0.4, 3, 0.8)
    save(layer_from(6, h, dr), name)


def rule_h(name="rule.png", w=256):
    def dr(cr):
        ink_line(cr, [(4, 3), (w - 4, 3)], 1.2, False, 0.5, 4, 0.85)
        ink_line(cr, [(4, 7), (w - 4, 7)], 0.6, False, 0.5, 5, 0.5)
    save(layer_from(w, 10, dr), name)


def finial(cr, cx, top, s=1.0):
    """The little cross-spike that crowns each card, as on the design sheet."""
    cr.set_source_rgba(*INK, 1)
    # spike
    cr.move_to(cx, top)
    cr.line_to(cx + 3 * s, top + 10 * s)
    cr.line_to(cx - 3 * s, top + 10 * s)
    cr.close_path()
    cr.fill()
    # cross bar
    cr.set_line_width(2.0 * s)
    cr.move_to(cx - 9 * s, top + 12 * s); cr.line_to(cx + 9 * s, top + 12 * s); cr.stroke()
    cr.arc(cx, top + 12 * s, 3.2 * s, 0, 2 * math.pi); cr.fill()
    # little scrolls
    for sx in (-1, 1):
        cr.set_line_width(1.6 * s)
        cr.move_to(cx + sx * 4 * s, top + 16 * s)
        cr.curve_to(cx + sx * 14 * s, top + 16 * s, cx + sx * 16 * s, top + 24 * s, cx + sx * 8 * s, top + 24 * s)
        cr.stroke()
    cr.move_to(cx, top + 14 * s); cr.line_to(cx, top + 24 * s); cr.set_line_width(2.4 * s); cr.stroke()


def card_frame(name, accent=None, W=320, H=460):
    """Card face with a transparent picture window: picture sits under it in Godot."""
    top = 30
    win = (22, top + 22, W - 22, top + 222)           # x0, y0, x1, y1
    body = shape_mask(W, H, lambda cr: cr.rectangle(4, top, W - 8, H - top - 4))
    img = paper(W, H, seed=hash(name) % 1000)
    img[..., 3] = body
    if accent is not None:
        band = np.zeros((H, W), np.float32)
        band[top + 6:H - 10, 8:W - 8] = 1
        band[top + 14:H - 18, 16:W - 16] = 0
        img = over(img, wash(band, accent, 0.55, seed=4))
    # cut the window
    img[win[1]:win[3], win[0]:win[2], 3] = 0

    def dr(cr):
        ink_line(cr, [(5, top), (W - 5, top), (W - 5, H - 5), (5, H - 5)], 2.6, True, 0.5, 31)
        ink_line(cr, [(12, top + 7), (W - 12, top + 7), (W - 12, H - 12), (12, H - 12)], 3.4, True, 0.6, 32)
        ink_line(cr, [(win[0], win[1]), (win[2], win[1]), (win[2], win[3]), (win[0], win[3])], 2.0, True, 0.6, 33)
        # title plaque (notched)
        py0, py1 = win[3] + 10, win[3] + 52
        pts = [(26, py0), (W - 26, py0), (W - 18, (py0 + py1) / 2), (W - 26, py1), (26, py1), (18, (py0 + py1) / 2)]
        cr.set_source_rgba(0.95, 0.92, 0.84, 1)
        path(cr, pts, True); cr.fill()
        ink_line(cr, pts, 2.0, True, 0.5, 34)
        ink_line(cr, [(30, py0 + 5), (W - 30, py0 + 5)], 0.7, False, 0.3, 35, 0.6)
        ink_line(cr, [(30, py1 - 5), (W - 30, py1 - 5)], 0.7, False, 0.3, 36, 0.6)
        # corner diamonds
        for cx, cy in [(12, top + 7), (W - 12, top + 7), (12, H - 12), (W - 12, H - 12)]:
            cr.set_source_rgba(*INK, 1)
            cr.move_to(cx, cy - 5); cr.line_to(cx + 5, cy); cr.line_to(cx, cy + 5); cr.line_to(cx - 5, cy); cr.close_path(); cr.fill()
        finial(cr, W / 2, 0, 1.3)
    img = over(img, layer_from(W, H, dr))
    save(img, name)


def banner(emblem=True):
    """Swallow-less hanging banner: cloth (tinted per nation in Godot) and trim (pole, fringe, outline)."""
    W, H = 120, 260
    def cloth_path(cr):
        cr.move_to(14, 22); cr.line_to(106, 22); cr.line_to(106, 214)
        cr.line_to(60, 236); cr.line_to(14, 214); cr.close_path()
    m = shape_mask(W, H, cloth_path)
    cl = wash(m, (235, 235, 235), 1.0, seed=8)
    cl[..., 3] = m
    # folds
    fold = (np.sin(np.linspace(0, 6 * math.pi, W)) * 0.05)[None, :, None]
    cl[..., :3] = np.clip(cl[..., :3] * (0.95 + fold), 0, 1)
    save(cl, "banner_cloth.png")

    def dr(cr):
        # pole
        cr.set_source_rgba(0.42, 0.30, 0.18, 1)
        cr.rectangle(6, 16, W - 12, 6); cr.fill()
        ink_line(cr, [(6, 16), (W - 6, 16), (W - 6, 22), (6, 22)], 1.4, True, 0.3, 40)
        for x in (6, W - 6):
            cr.set_source_rgba(0.80, 0.63, 0.25, 1)
            cr.arc(x, 19, 5, 0, 2 * math.pi); cr.fill()
            cr.set_source_rgba(*INK, 1); cr.set_line_width(1.2); cr.arc(x, 19, 5, 0, 2 * math.pi); cr.stroke()
        # cord
        cr.set_source_rgba(*INK, 1); cr.set_line_width(1.2)
        cr.move_to(20, 16); cr.line_to(60, 3); cr.line_to(100, 16); cr.stroke()
        # gold fringe along the bottom
        for i in range(24):
            t = i / 23
            x = 14 + t * 92
            y = 214 + (22 * (1 - abs(t - 0.5) * 2))
            cr.set_source_rgba(0.83, 0.66, 0.27, 1)
            cr.set_line_width(2.4)
            cr.move_to(x, y); cr.line_to(x, y + 12); cr.stroke()
            cr.set_source_rgba(*INK, 0.6); cr.set_line_width(0.6)
            cr.move_to(x + 1.2, y); cr.line_to(x + 1.2, y + 12); cr.stroke()
        # gold border band
        cr.set_source_rgba(0.83, 0.66, 0.27, 1)
        cr.set_line_width(3)
        cr.move_to(20, 26); cr.line_to(100, 26); cr.line_to(100, 210); cr.line_to(60, 230); cr.line_to(20, 210); cr.close_path(); cr.stroke()
        ink_line(cr, [(14, 22), (106, 22), (106, 214), (60, 236), (14, 214)], 1.8, True, 0.5, 41)
        if not emblem:
            return
        # emblem: a spired cathedral in gold, with laurels
        cx, by = 60, 160
        cr.set_source_rgba(0.85, 0.69, 0.30, 1)
        cr.move_to(cx - 20, by); cr.line_to(cx - 20, by - 30); cr.line_to(cx - 14, by - 44); cr.line_to(cx - 8, by - 30)
        cr.line_to(cx - 6, by - 30); cr.line_to(cx, by - 78); cr.line_to(cx + 6, by - 30); cr.line_to(cx + 8, by - 30)
        cr.line_to(cx + 14, by - 44); cr.line_to(cx + 20, by - 30); cr.line_to(cx + 20, by); cr.close_path(); cr.fill_preserve()
        cr.set_source_rgba(*INK, 0.9); cr.set_line_width(1.1); cr.stroke()
        cr.set_source_rgba(*INK, 0.8)
        cr.rectangle(cx - 3, by - 14, 6, 14); cr.fill()
        for sx in (-1, 1):
            for k in range(6):
                a = math.pi / 2 + sx * (0.35 + k * 0.32)
                x = cx + math.cos(a) * 32 * -1 * -1
                x = cx + sx * math.sin(0.35 + k * 0.32) * 32
                y = by - 26 + math.cos(0.35 + k * 0.32) * 32
                cr.save(); cr.translate(x, y); cr.rotate(sx * (0.35 + k * 0.32) + (0 if sx > 0 else math.pi))
                cr.scale(1, 0.45)
                cr.set_source_rgba(0.85, 0.69, 0.30, 1)
                cr.arc(0, 0, 6, 0, 2 * math.pi); cr.fill_preserve()
                cr.restore()
                cr.set_source_rgba(*INK, 0.7); cr.set_line_width(0.6); cr.stroke()
    save(layer_from(W, H, dr), "banner_trim.png" if emblem else "banner_trim_plain.png")


# ------------------------------------------------------------------ emblems (128 px, hand-inked with a wash)
S = 128


def icon(name, shapes):
    """shapes: list of (kind, fn, rgb) where fn(cr) builds a path. kind 'wash' fills with watercolour, 'ink' fills solid ink,
    'line' strokes in ink (fn returns list of point lists), 'stroke' strokes the path built by fn."""
    img = np.zeros((S, S, 4), np.float32)
    for k, fn, rgb in shapes:
        if k == "wash":
            m = shape_mask(S, S, fn)
            img = over(img, wash(m, rgb, 1.0, seed=hash((name, str(rgb))) % 999))
        elif k == "ink":
            img = over(img, layer_from(S, S, lambda cr: (cr.set_source_rgba(*(np.array(rgb) / 255 if rgb else INK), 1), fn(cr), cr.fill())))
        elif k == "stroke":
            def dr(cr, fn=fn, rgb=rgb):
                fn(cr)
                cr.set_source_rgba(*INK, 1)
                cr.set_line_width(rgb or 3.0)
                cr.set_line_join(cairo.LINE_JOIN_ROUND)
                cr.set_line_cap(cairo.LINE_CAP_ROUND)
                cr.stroke()
            img = over(img, layer_from(S, S, dr))
        elif k == "line":
            def dr(cr, fn=fn, rgb=rgb):
                for pts in fn():
                    ink_line(cr, pts, rgb or 3.0, len(pts) > 2 and pts[0] == pts[-1], 0.7, hash(str(pts[:2])) % 999)
            img = over(img, layer_from(S, S, dr))
    save(img, "i_" + name + ".png")


def ell(cr, cx, cy, rx, ry):
    cr.save(); cr.translate(cx, cy); cr.scale(rx, ry); cr.arc(0, 0, 1, 0, 2 * math.pi); cr.restore()


def poly(cr, pts):
    path(cr, pts, True)


def gear_path(cr, cx, cy, r0, r1, n=8, hole=0):
    for i in range(n * 2):
        a0 = (i / (n * 2)) * 2 * math.pi
        a1 = ((i + 1) / (n * 2)) * 2 * math.pi
        r = r1 if i % 2 == 0 else r0
        cr.line_to(cx + math.cos(a0 + 0.05) * r, cy + math.sin(a0 + 0.05) * r)
        cr.line_to(cx + math.cos(a1 - 0.05) * r, cy + math.sin(a1 - 0.05) * r)
    cr.close_path()
    if hole:
        cr.new_sub_path(); cr.arc_negative(cx, cy, hole, 2 * math.pi, 0)


def icons():
    GOLD = (212, 166, 58)
    # gold: three coins stacked + one standing
    coins = []
    for i, (x, y) in enumerate([(40, 92), (40, 80), (40, 68)]):
        coins.append(("wash", lambda cr, x=x, y=y: (cr.rectangle(x - 26, y - 6, 52, 12), ell(cr, x, y + 6, 26, 9)), GOLD))
        coins.append(("stroke", lambda cr, x=x, y=y: (cr.move_to(x - 26, y), cr.line_to(x - 26, y + 6), cr.arc_negative(0, 0, 0, 0, 0) if False else None, ell(cr, x, y + 6, 26, 9), cr.new_sub_path(), ell(cr, x, y, 26, 9)), 2.6))
    coins.append(("wash", lambda cr: ell(cr, 40, 62, 26, 9), (232, 196, 90)))
    coins.append(("wash", lambda cr: ell(cr, 86, 66, 26, 30), GOLD))
    coins.append(("stroke", lambda cr: (ell(cr, 86, 66, 26, 30), cr.new_sub_path(), ell(cr, 86, 66, 18, 21)), 2.8))
    coins.append(("stroke", lambda cr: (cr.move_to(80, 56), cr.line_to(92, 56), cr.move_to(86, 52), cr.line_to(86, 80), cr.move_to(80, 66), cr.line_to(92, 66)), 2.2))
    icon("gold", coins)

    # grain: three wheat stalks crossed, ears of grain
    def ear(cr, x0, y0, ang, n=6):
        for i in range(n):
            t = i * 7.5
            for side in (-1, 1):
                cx = x0 + math.cos(ang) * t + side * math.cos(ang + math.pi / 2) * 5
                cy = y0 + math.sin(ang) * t + side * math.sin(ang + math.pi / 2) * 5
                cr.save(); cr.translate(cx, cy); cr.rotate(ang + side * 0.5); cr.scale(6.5, 3.4); cr.new_sub_path(); cr.arc(0, 0, 1, 0, 2 * math.pi); cr.restore()
        cx = x0 + math.cos(ang) * n * 7.5
        cy = y0 + math.sin(ang) * n * 7.5
        cr.save(); cr.translate(cx, cy); cr.rotate(ang); cr.scale(6, 3.6); cr.new_sub_path(); cr.arc(0, 0, 1, 0, 2 * math.pi); cr.restore()
    stalks = [(64, 118, -math.pi / 2 - 0.0), (60, 118, -math.pi / 2 - 0.42), (68, 118, -math.pi / 2 + 0.42)]
    sh = []
    for x, y, a in stalks:
        sh.append(("line", lambda x=x, y=y, a=a: [[(x, y), (x + math.cos(a) * 66, y + math.sin(a) * 66)]], 2.4))
    for x, y, a in stalks:
        x0, y0 = x + math.cos(a) * 52, y + math.sin(a) * 52
        sh.append(("wash", lambda cr, x0=x0, y0=y0, a=a: ear(cr, x0, y0, a), (214, 175, 85)))
        sh.append(("stroke", lambda cr, x0=x0, y0=y0, a=a: ear(cr, x0, y0, a), 1.7))
    sh.append(("wash", lambda cr: cr.rectangle(52, 88, 24, 8), (170, 60, 50)))
    sh.append(("stroke", lambda cr: cr.rectangle(52, 88, 24, 8), 2.0))
    icon("grain", sh)

    # steel ingot
    top = [(30, 58), (82, 50), (104, 62), (52, 72)]
    front = [(30, 58), (52, 72), (52, 92), (24, 78)]
    side = [(52, 72), (104, 62), (106, 82), (52, 92)]
    icon("steel", [("wash", lambda cr: poly(cr, front), (128, 136, 146)), ("wash", lambda cr: poly(cr, side), (150, 158, 168)),
                   ("wash", lambda cr: poly(cr, top), (196, 202, 208)), ("line", lambda: [top + [top[0]], front + [front[0]], side + [side[0]]], 2.6),
                   ("line", lambda: [[(40, 60), (78, 54)]], 1.2)])

    # works: gear
    icon("works", [("wash", lambda cr: gear_path(cr, 64, 64, 34, 46, 8, 14), (128, 130, 124)),
                   ("stroke", lambda cr: gear_path(cr, 64, 64, 34, 46, 8, 14), 3.0),
                   ("stroke", lambda cr: (cr.new_sub_path(), cr.arc(64, 64, 26, 0, 2 * math.pi)), 1.2)])

    # veil: flask with purple liquid
    def flask(cr):
        cr.move_to(54, 18); cr.line_to(74, 18); cr.line_to(74, 48)
        cr.curve_to(104, 60, 108, 112, 64, 114); cr.curve_to(20, 112, 24, 60, 54, 48); cr.close_path()
    def liquid(cr):
        cr.move_to(30, 76); cr.curve_to(50, 70, 80, 82, 99, 76); cr.curve_to(104, 100, 90, 113, 64, 113)
        cr.curve_to(38, 113, 24, 100, 30, 76); cr.close_path()
    icon("veil", [("wash", flask, (226, 222, 230)), ("wash", liquid, (122, 78, 168)), ("stroke", flask, 3.0),
                  ("line", lambda: [[(50, 18), (78, 18)], [(44, 60), (40, 70)]], 2.4),
                  ("wash", lambda cr: (ell(cr, 54, 96, 5, 5), cr.new_sub_path(), ell(cr, 72, 88, 3.5, 3.5)), (210, 190, 240))])

    # fuel: coal lumps
    lumps = [[(22, 96), (34, 70), (56, 64), (66, 84), (54, 104), (30, 106)], [(56, 98), (66, 72), (92, 60), (108, 82), (98, 104), (70, 108)],
             [(40, 70), (52, 44), (76, 40), (86, 60), (66, 74), (50, 76)]]
    sh = []
    for L in lumps:
        sh.append(("wash", lambda cr, L=L: poly(cr, L), (62, 60, 58)))
    for L in lumps:
        sh.append(("line", lambda L=L: [L + [L[0]]], 2.6))
    sh.append(("line", lambda: [[(60, 46), (70, 58)], [(76, 70), (92, 66)], [(30, 84), (42, 76)]], 1.2))
    icon("fuel", sh)

    # luxuries: faceted gem
    gem_o = [(30, 48), (46, 30), (82, 30), (98, 48), (64, 104)]
    icon("lux", [("wash", lambda cr: poly(cr, gem_o), (176, 70, 74)), ("wash", lambda cr: poly(cr, [(30, 48), (98, 48), (82, 30), (46, 30)]), (214, 120, 118)),
                 ("line", lambda: [gem_o + [gem_o[0]], [(30, 48), (98, 48)], [(46, 30), (56, 48), (64, 104)], [(82, 30), (72, 48), (64, 104)], [(56, 48), (64, 30), (72, 48)]], 2.4)])

    # energy: wax seal with an embossed crown-star
    def seal(cr):
        for i in range(36):
            a = i / 36 * 2 * math.pi
            r = 44 + (3 if i % 2 else -1)
            cr.line_to(64 + math.cos(a) * r, 64 + math.sin(a) * r)
        cr.close_path()
    star = [(64 + math.cos(-math.pi / 2 + i * math.pi / 5) * (22 if i % 2 == 0 else 9), 66 + math.sin(-math.pi / 2 + i * math.pi / 5) * (22 if i % 2 == 0 else 9)) for i in range(10)]
    icon("energy", [("wash", seal, (168, 52, 44)), ("stroke", seal, 2.6), ("stroke", lambda cr: (cr.new_sub_path(), cr.arc(64, 64, 32, 0, 2 * math.pi)), 1.4),
                    ("wash", lambda cr: poly(cr, star), (120, 30, 26)), ("line", lambda: [star + [star[0]]], 1.8)])

    # spies: eye
    def eye(cr):
        cr.move_to(16, 64); cr.curve_to(40, 34, 88, 34, 112, 64); cr.curve_to(88, 94, 40, 94, 16, 64); cr.close_path()
    icon("spies", [("wash", eye, (240, 234, 220)), ("wash", lambda cr: ell(cr, 64, 64, 17, 17), (70, 98, 130)), ("ink", lambda cr: ell(cr, 64, 64, 7, 7), None),
                   ("stroke", eye, 3.0), ("stroke", lambda cr: (cr.new_sub_path(), ell(cr, 64, 64, 17, 17)), 2.0),
                   ("line", lambda: [[(26, 46), (20, 38)], [(44, 38), (40, 28)], [(64, 34), (64, 24)], [(84, 38), (88, 28)], [(102, 46), (108, 38)]], 2.2)])

    # renown: laurel wreath
    def leaves(cr, side):
        for k in range(8):
            a = math.pi / 2 + side * (0.45 + k * 0.3)
            x = 64 + math.cos(a) * 40
            y = 62 + math.sin(a) * 40
            cr.save(); cr.translate(x, y); cr.rotate(a + side * 1.2); cr.scale(9, 4.2); cr.new_sub_path(); cr.arc(0, 0, 1, 0, 2 * math.pi); cr.restore()
    sh = [("stroke", lambda cr: (cr.new_sub_path(), cr.arc(64, 62, 40, math.pi * 0.62, math.pi * 2.38)), 2.2)]
    for sd in (-1, 1):
        sh.append(("wash", lambda cr, sd=sd: leaves(cr, sd), (120, 142, 70)))
        sh.append(("stroke", lambda cr, sd=sd: leaves(cr, sd), 1.6))
    sh.append(("wash", lambda cr: poly(cr, [(54, 98), (74, 98), (78, 116), (64, 108), (50, 116)]), (170, 60, 50)))
    sh.append(("line", lambda: [[(54, 98), (74, 98), (78, 116), (64, 108), (50, 116), (54, 98)]], 1.8))
    icon("renown", sh)

    # vp: crown
    crown = [(24, 94), (20, 46), (42, 66), (64, 34), (86, 66), (108, 46), (104, 94)]
    icon("vp", [("wash", lambda cr: poly(cr, crown), GOLD), ("wash", lambda cr: cr.rectangle(24, 92, 80, 14), (196, 150, 50)),
                ("line", lambda: [crown + [crown[0]], [(24, 92), (104, 92), (104, 106), (24, 106), (24, 92)]], 2.6),
                ("wash", lambda cr: (ell(cr, 64, 76, 6, 6), cr.new_sub_path(), ell(cr, 42, 80, 4, 4), cr.new_sub_path(), ell(cr, 86, 80, 4, 4)), (170, 56, 50)),
                ("ink", lambda cr: (ell(cr, 20, 44, 4, 4), cr.new_sub_path(), ell(cr, 64, 32, 4, 4), cr.new_sub_path(), ell(cr, 108, 44, 4, 4)), None)])

    # mages: candle
    def flame(cr):
        cr.move_to(64, 14); cr.curve_to(76, 32, 74, 44, 64, 46); cr.curve_to(54, 44, 52, 32, 64, 14); cr.close_path()
    icon("mages", [("wash", lambda cr: cr.rectangle(50, 48, 28, 58), (236, 226, 200)), ("wash", flame, (236, 170, 60)),
                   ("wash", lambda cr: ell(cr, 64, 108, 30, 8), (150, 120, 70)),
                   ("line", lambda: [[(50, 48), (78, 48), (78, 106), (50, 106), (50, 48)], [(64, 48), (64, 40)]], 2.6), ("stroke", flame, 2.0),
                   ("stroke", lambda cr: ell(cr, 64, 108, 30, 8), 2.4)])

    # infantry: three little soldiers
    def man(cr, x, y, s=1.0):
        cr.new_sub_path(); cr.arc(x, y - 30 * s, 7 * s, 0, 2 * math.pi)
        cr.new_sub_path()
        cr.move_to(x - 9 * s, y - 22 * s); cr.line_to(x + 9 * s, y - 22 * s); cr.line_to(x + 10 * s, y); cr.line_to(x + 4 * s, y)
        cr.line_to(x + 5 * s, y + 22 * s); cr.line_to(x + 1 * s, y + 22 * s); cr.line_to(x, y + 4 * s); cr.line_to(x - 1 * s, y + 22 * s)
        cr.line_to(x - 5 * s, y + 22 * s); cr.line_to(x - 4 * s, y); cr.line_to(x - 10 * s, y); cr.close_path()
    def men(cr):
        for x in (36, 64, 92):
            man(cr, x, 70, 1.15)
    icon("infantry", [("ink", men, None), ("line", lambda: [[(48, 30), (48, 100)], [(76, 30), (76, 100)], [(104, 30), (104, 100)]], 2.0)])

    # artillery: field gun
    def barrel(cr):
        cr.save(); cr.translate(56, 66); cr.rotate(-0.38)
        cr.move_to(-10, -9); cr.line_to(58, -6); cr.line_to(58, 6); cr.line_to(-10, 9); cr.close_path(); cr.restore()
    icon("artillery", [("wash", barrel, (90, 92, 90)), ("stroke", barrel, 2.6),
                       ("line", lambda: [[(56, 72), (14, 108)], [(56, 72), (22, 110)]], 3.2),
                       ("wash", lambda cr: ell(cr, 58, 86, 22, 22), (150, 110, 70)),
                       ("stroke", lambda cr: (cr.new_sub_path(), cr.arc(58, 86, 22, 0, 2 * math.pi), cr.new_sub_path(), cr.arc(58, 86, 4, 0, 2 * math.pi)), 2.6),
                       ("line", lambda: [[(58 + math.cos(a) * 4, 86 + math.sin(a) * 4), (58 + math.cos(a) * 21, 86 + math.sin(a) * 21)] for a in [i * math.pi / 5 for i in range(10)]], 1.6)])

    # cavalry: horse in profile
    horse = [(22, 64), (30, 50), (50, 46), (78, 46), (88, 36), (96, 22), (104, 24), (108, 34), (114, 46), (110, 50), (100, 46), (96, 60),
             (92, 72), (94, 96), (98, 112), (92, 112), (86, 96), (82, 76), (60, 78), (52, 96), (54, 112), (48, 112), (42, 96), (40, 78),
             (32, 76), (26, 98), (28, 112), (22, 112), (18, 96), (20, 76)]
    tail = [[(22, 60), (12, 72), (10, 92)]]
    icon("cavalry", [("ink", lambda cr: poly(cr, horse), None), ("line", lambda: tail, 3.4), ("line", lambda: [[(94, 22), (86, 34), (80, 44)]], 2.2)])

    # landship
    hull = [(14, 76), (26, 50), (104, 50), (116, 76), (104, 100), (26, 100)]
    icon("landship", [("wash", lambda cr: poly(cr, hull), (118, 124, 128)), ("wash", lambda cr: cr.rectangle(48, 30, 34, 20), (98, 104, 108)),
                      ("line", lambda: [hull + [hull[0]], [(48, 50), (48, 30), (82, 30), (82, 50)], [(82, 38), (110, 34)]], 2.6),
                      ("line", lambda: [[(26 + 13 * i, 56), (26 + 13 * i, 94)] for i in range(7)], 1.2),
                      ("wash", lambda cr: cr.rectangle(54, 62, 14, 12), (176, 62, 52))])

    # ship: steam frigate
    hull2 = [(10, 80), (118, 80), (104, 104), (24, 104)]
    icon("ship", [("wash", lambda cr: poly(cr, hull2), (92, 70, 52)), ("wash", lambda cr: poly(cr, [(44, 40), (44, 76), (78, 76)]), (236, 230, 214)),
                  ("wash", lambda cr: poly(cr, [(84, 30), (84, 76), (108, 76)]), (236, 230, 214)),
                  ("wash", lambda cr: cr.rectangle(60, 52, 10, 28), (60, 60, 60)),
                  ("line", lambda: [hull2 + [hull2[0]], [(42, 80), (42, 26)], [(82, 80), (82, 18)], [(44, 40), (78, 76)], [(84, 30), (108, 76)], [(60, 52), (70, 52)]], 2.4),
                  ("line", lambda: [[(4, 110), (30, 106), (60, 110), (90, 106), (124, 110)]], 1.4)])

    # str: sabre
    icon("str", [("line", lambda: [[(28, 104), (98, 26)], [(22, 86), (46, 110)]], 4.0), ("line", lambda: [[(98, 26), (104, 20)]], 2.0),
                 ("wash", lambda cr: ell(cr, 30, 102, 6, 6), (196, 150, 50))])
    # move: boot
    boot = [(42, 18), (74, 18), (72, 76), (110, 90), (112, 108), (36, 108), (40, 70)]
    icon("move", [("wash", lambda cr: poly(cr, boot), (96, 64, 40)), ("line", lambda: [boot + [boot[0]], [(36, 100), (112, 100)], [(42, 30), (74, 30)]], 2.6)])
    # morale: flag
    flagp = [(36, 20), (106, 26), (92, 46), (108, 66), (36, 62)]
    icon("morale", [("wash", lambda cr: poly(cr, flagp), (176, 62, 52)), ("line", lambda: [flagp + [flagp[0]], [(34, 14), (34, 116)]], 2.8)])
    # timer: hourglass
    hg = [(34, 18), (94, 18), (64, 64), (94, 110), (34, 110), (64, 64)]
    icon("timer", [("wash", lambda cr: poly(cr, [(46, 96), (82, 96), (94, 110), (34, 110)]), (214, 180, 110)),
                   ("line", lambda: [hg + [hg[0]], [(26, 16), (102, 16)], [(26, 112), (102, 112)]], 2.8)])
    # war: crossed sabres
    icon("war", [("line", lambda: [[(24, 104), (100, 24)], [(104, 104), (28, 24)], [(16, 92), (36, 112)], [(92, 112), (112, 92)]], 4.0)])
    # peace: olive branch
    def olive(cr):
        for k in range(6):
            t = 0.15 + k * 0.14
            x, y = 24 + t * 80, 104 - t * 80
            for sd in (-1, 1):
                cr.save(); cr.translate(x + sd * 7, y + sd * 5); cr.rotate(-0.8 + sd * 0.6); cr.scale(10, 4); cr.new_sub_path(); cr.arc(0, 0, 1, 0, 2 * math.pi); cr.restore()
    icon("peace", [("line", lambda: [[(20, 108), (108, 22)]], 2.6), ("wash", olive, (120, 142, 70)), ("stroke", olive, 1.4)])
    # alliance: interlocked rings
    icon("alliance", [("stroke", lambda cr: (cr.new_sub_path(), cr.arc(48, 64, 26, 0, 2 * math.pi), cr.new_sub_path(), cr.arc(80, 64, 26, 0, 2 * math.pi)), 6.0),
                      ("line", lambda: [[(48, 38), (48, 38)]], 1.0)])
    # fog: cloud
    def cloud(cr):
        for x, y, r in [(44, 70, 22), (66, 56, 26), (88, 70, 20), (64, 78, 22)]:
            cr.new_sub_path(); cr.arc(x, y, r, 0, 2 * math.pi)
    icon("fog", [("wash", cloud, (196, 204, 214)), ("stroke", cloud, 2.2)])


# ------------------------------------------------------------------ card vignettes (watercolour scenes for the picture window)
PW, PH = 276, 200


def ragged(mask, amt=3.0, seed=0):
    n = noise(mask.shape[0], mask.shape[1], 6, seed)
    b = cv2.GaussianBlur(mask, (0, 0), amt)
    return np.clip((b - 0.5 + (n - 0.5) * 0.5) * 6 + 0.5, 0, 1)


def scene_base(seed, sky=(150, 178, 200), sky2=(232, 226, 208)):
    img = paper(PW, PH, seed=seed)
    y = np.linspace(0, 1, PH)[:, None]
    m = np.clip(1 - y * 1.6, 0, 1) * np.ones((PH, PW))
    m = m * (0.55 + 0.45 * noise(PH, PW, 30, seed))
    sk = wash((m > 0.25).astype(np.float32) * m, sky, 0.75, seed)
    return over(img, sk)


def wlayer(img, draw, rgb, strength=0.9, seed=0, rag=2.0):
    m = shape_mask(PW, PH, draw)
    m = ragged(m, rag, seed)
    return over(img, wash(m, rgb, strength, seed))


def ilayer(img, draw):
    return over(img, layer_from(PW, PH, draw))


def hills_path(cr, base, amp, freq, ph, bottom=PH):
    cr.move_to(0, bottom)
    for x in range(0, PW + 6, 6):
        y = base - amp * (0.6 * math.sin(x * freq + ph) + 0.4 * math.sin(x * freq * 2.3 + ph * 1.7))
        cr.line_to(x, y)
    cr.line_to(PW, bottom)
    cr.close_path()


def hill_line(base, amp, freq, ph, x0=0, x1=PW):
    return [(x, base - amp * (0.6 * math.sin(x * freq + ph) + 0.4 * math.sin(x * freq * 2.3 + ph * 1.7))) for x in range(x0, x1 + 1, 8)]


def tree(cr, x, y, r):
    for dx, dy, rr in [(0, -r * 1.2, r), (-r * 0.6, -r * 0.6, r * 0.8), (r * 0.6, -r * 0.6, r * 0.8)]:
        cr.new_sub_path(); cr.arc(x + dx, y + dy, rr, 0, 2 * math.pi)


def pine(cr, x, y, h):
    cr.move_to(x, y - h); cr.line_to(x + h * 0.32, y); cr.line_to(x - h * 0.32, y); cr.close_path()


def scene(name, kind):
    sd = hash(name) % 1000
    img = scene_base(sd)
    if kind in ("plains", "court", "town", "issue", "military"):
        img = wlayer(img, lambda cr: hills_path(cr, 120, 10, 0.02, 1.0), (150, 165, 175), 0.6, sd + 1, 3)
        img = wlayer(img, lambda cr: hills_path(cr, 140, 8, 0.03, 2.0), (168, 170, 110), 0.85, sd + 2)
        img = wlayer(img, lambda cr: hills_path(cr, 165, 5, 0.025, 4.0), (196, 172, 102), 0.85, sd + 3)
        if kind == "plains":
            img = ilayer(img, lambda cr: [ink_line(cr, [(x, 170 + (x % 23)), (x + 70, 196)], 0.8, False, 0.4, x, 0.55) for x in range(0, PW, 18)])
            img = wlayer(img, lambda cr: [tree(cr, x, 146, 7) for x in (40, 60, 210, 228)], (92, 112, 70), 0.9, sd + 4)
            img = wlayer(img, lambda cr: cr.rectangle(150, 128, 26, 16), (176, 150, 120), 0.9, sd + 5, 1)
            img = wlayer(img, lambda cr: (cr.move_to(146, 129), cr.line_to(163, 116), cr.line_to(180, 129), cr.close_path()), (150, 70, 56), 0.9, sd + 6, 1)
            img = ilayer(img, lambda cr: (ink_line(cr, [(150, 144), (150, 128), (176, 128), (176, 144)], 1.4, False, 0.3, 1), ink_line(cr, [(146, 129), (163, 116), (180, 129)], 1.4, False, 0.3, 2)))
        if kind == "court":
            def palace(cr):
                cr.rectangle(80, 96, 116, 44)
                for x in (80, 120, 156, 186):
                    cr.rectangle(x, 74, 10, 24)
                cr.move_to(128, 50); cr.line_to(150, 96); cr.line_to(106, 96); cr.close_path()
            img = wlayer(img, palace, (200, 190, 170), 0.95, sd + 7, 1)
            img = ilayer(img, lambda cr: (ink_line(cr, [(80, 140), (80, 96), (196, 96), (196, 140)], 1.6, False, 0.3, 3),
                                          ink_line(cr, [(106, 96), (128, 50), (150, 96)], 1.6, False, 0.3, 4),
                                          [ink_line(cr, [(x, 98), (x, 74), (x + 10, 74), (x + 10, 98)], 1.2, False, 0.3, x) for x in (80, 120, 156, 186)],
                                          [ink_line(cr, [(x, 112), (x, 126)], 1.0, False, 0.2, x) for x in range(90, 196, 12)],
                                          ink_line(cr, [(128, 50), (128, 36)], 1.2, False, 0.1, 5)))
            img = wlayer(img, lambda cr: (cr.move_to(128, 36), cr.line_to(146, 40), cr.line_to(128, 44), cr.close_path()), (176, 62, 52), 0.9, sd + 8, 0.5)
        if kind in ("town", "issue"):
            def mill(cr):
                cr.rectangle(40, 100, 180, 50)
                for x in (70, 100, 140, 170):
                    cr.rectangle(x, 50, 9, 52)
            img = wlayer(img, mill, (160, 92, 70), 0.95, sd + 9, 1)
            smoke_rgb = (110, 108, 106) if kind == "town" else (90, 80, 76)
            img = wlayer(img, lambda cr: [cr.arc(x + 4 + k * 9, 40 - k * 9, 9 + k * 2.4, 0, 2 * math.pi) or cr.new_sub_path() for x in (70, 100, 140, 170) for k in range(4)], smoke_rgb, 0.7, sd + 10, 4)
            img = ilayer(img, lambda cr: (ink_line(cr, [(40, 150), (40, 100), (220, 100), (220, 150)], 1.6, False, 0.3, 6),
                                          [ink_line(cr, [(x, 100), (x, 50), (x + 9, 50), (x + 9, 100)], 1.3, False, 0.2, x) for x in (70, 100, 140, 170)],
                                          [ink_line(cr, [(x, 112), (x, 124)], 1.2, False, 0.2, x) for x in range(50, 216, 14)]))
            if kind == "issue":
                img = wlayer(img, lambda cr: [cr.arc(x, 118, 12, 0, 2 * math.pi) or cr.new_sub_path() for x in (92, 160)], (226, 120, 50), 0.85, sd + 11, 3)
        if kind == "military":
            img = wlayer(img, lambda cr: [cr.arc(x, y, r, 0, 2 * math.pi) or cr.new_sub_path() for x, y, r in [(70, 100, 34), (120, 86, 40), (190, 104, 32), (230, 90, 26)]], (150, 146, 140), 0.65, sd + 12, 6)
            img = wlayer(img, lambda cr: (cr.arc(140, 132, 16, 0, 2 * math.pi)), (240, 200, 90), 0.95, sd + 13, 4)
            img = ilayer(img, lambda cr: [ink_line(cr, [(140, 132), (140 + math.cos(a) * 34, 132 + math.sin(a) * 26)], 1.4, False, 0.6, int(a * 10), 0.8) for a in [i * 0.7 for i in range(9)]])
            def soldiers(cr):
                for x in range(30, 250, 18):
                    cr.new_sub_path(); cr.arc(x, 152, 3, 0, 2 * math.pi)
                    cr.rectangle(x - 3, 155, 6, 12)
            img = ilayer(img, lambda cr: (cr.set_source_rgba(*INK, 0.85), soldiers(cr), cr.fill(),
                                          [ink_line(cr, [(x + 4, 168), (x + 8, 140)], 1.0, False, 0.1, x) for x in range(30, 250, 18)]))
    elif kind == "hills":
        img = wlayer(img, lambda cr: hills_path(cr, 110, 22, 0.022, 0.5), (140, 160, 170), 0.6, sd + 1, 3)
        img = wlayer(img, lambda cr: hills_path(cr, 140, 24, 0.03, 1.4), (150, 160, 100), 0.85, sd + 2)
        img = wlayer(img, lambda cr: hills_path(cr, 172, 16, 0.04, 3.3), (176, 160, 96), 0.9, sd + 3)
        img = ilayer(img, lambda cr: (ink_line(cr, hill_line(140, 24, 0.03, 1.4), 1.2, False, 0.4, 7), ink_line(cr, hill_line(172, 16, 0.04, 3.3), 1.2, False, 0.4, 8)))
        img = wlayer(img, lambda cr: [tree(cr, x, 150 - 10 * math.sin(x * 0.04), 6) for x in (30, 44, 190, 206, 220)], (92, 112, 70), 0.9, sd + 4)
    elif kind == "mountains":
        def peaks(cr, base, pts):
            cr.move_to(0, PH)
            cr.line_to(0, base)
            for x, y in pts:
                cr.line_to(x, y)
            cr.line_to(PW, base); cr.line_to(PW, PH); cr.close_path()
        P1 = [(40, 80), (80, 40), (120, 86), (160, 30), (210, 92), (250, 60)]
        img = wlayer(img, lambda cr: peaks(cr, 120, P1), (140, 150, 160), 0.85, sd + 1, 1.5)
        img = wlayer(img, lambda cr: [(cr.move_to(x - 14, y + 18), cr.line_to(x, y), cr.line_to(x + 14, y + 18), cr.close_path()) for x, y in [(80, 40), (160, 30), (250, 60)]], (248, 248, 250), 0.9, sd + 2, 0.8)
        img = ilayer(img, lambda cr: ink_line(cr, [(0, 120)] + P1 + [(PW, 120)], 1.6, False, 0.5, 9))
        img = ilayer(img, lambda cr: [ink_line(cr, [(x, y), (x + 10, y + 40)], 0.8, False, 0.3, x, 0.6) for x, y in [(84, 44), (164, 34), (124, 90), (214, 96)]])
        img = wlayer(img, lambda cr: hills_path(cr, 168, 10, 0.03, 2.2), (120, 130, 90), 0.9, sd + 3)
        img = wlayer(img, lambda cr: [pine(cr, x, 170, 22) for x in range(10, PW, 16)], (70, 90, 70), 0.9, sd + 4, 1)
    elif kind == "forest":
        img = wlayer(img, lambda cr: hills_path(cr, 120, 8, 0.03, 0.5), (130, 150, 140), 0.6, sd + 1, 3)
        img = wlayer(img, lambda cr: [pine(cr, x, 130 + (x * 7) % 12, 40 + (x * 13) % 20) for x in range(0, PW, 12)], (88, 110, 88), 0.8, sd + 2, 1)
        img = wlayer(img, lambda cr: [pine(cr, x, 180 + (x * 5) % 14, 64 + (x * 11) % 24) for x in range(6, PW, 18)], (58, 80, 60), 0.95, sd + 3, 1)
        img = ilayer(img, lambda cr: [ink_line(cr, [(x - 18, 182), (x, 120 + (x * 11) % 24), (x + 18, 182)], 1.0, False, 0.3, x, 0.7) for x in range(6, PW, 36)])
    elif kind == "coast":
        img = wlayer(img, lambda cr: cr.rectangle(0, 112, PW, 90), (110, 146, 170), 0.85, sd + 1, 1)
        img = ilayer(img, lambda cr: [ink_line(cr, [(x, y), (x + 20, y - 2), (x + 40, y)], 0.8, False, 0.3, x + y, 0.6) for y in range(124, 200, 14) for x in range((y * 7) % 30, PW, 60)])
        img = wlayer(img, lambda cr: (cr.move_to(0, PH), cr.line_to(0, 140), cr.curve_to(60, 130, 90, 160, 120, PH), cr.close_path()), (190, 170, 110), 0.95, sd + 2)
        def ship(cr, x, y, s):
            cr.move_to(x - 20 * s, y); cr.line_to(x + 22 * s, y); cr.line_to(x + 16 * s, y + 7 * s); cr.line_to(x - 16 * s, y + 7 * s); cr.close_path()
        img = wlayer(img, lambda cr: (ship(cr, 190, 130, 1.4), ship(cr, 240, 116, 0.8)), (90, 66, 50), 0.95, sd + 3, 0.5)
        img = wlayer(img, lambda cr: [(cr.move_to(x, y - 34 * s), cr.line_to(x, y - 2), cr.line_to(x + 18 * s, y - 2), cr.close_path()) for x, y, s in [(186, 130, 1.4), (238, 116, 0.8)]], (240, 236, 224), 0.95, sd + 4, 0.5)
        img = ilayer(img, lambda cr: [ink_line(cr, [(x, y), (x, y - 40 * s)], 1.1, False, 0.1, x) for x, y, s in [(186, 130, 1.4), (238, 116, 0.8)]])
    elif kind == "intrigue":
        img = scene_base(sd, sky=(60, 72, 100))
        img = wlayer(img, lambda cr: cr.rectangle(0, 0, PW, PH), (40, 50, 76), 0.55, sd + 1, 1)
        img = wlayer(img, lambda cr: (cr.rectangle(30, 70, 60, 130), cr.rectangle(190, 60, 70, 140), cr.rectangle(100, 100, 80, 100)), (30, 34, 46), 0.9, sd + 2, 0.7)
        img = wlayer(img, lambda cr: cr.arc(140, 92, 22, 0, 2 * math.pi), (236, 196, 110), 0.8, sd + 3, 6)
        img = ilayer(img, lambda cr: (ink_line(cr, [(140, 70), (140, 30)], 1.4, False, 0.1, 1), cr.set_source_rgba(*INK, 0.9), cr.rectangle(132, 86, 16, 14), cr.fill()))
        img = wlayer(img, lambda cr: [cr.rectangle(x, y, 6, 8) or cr.new_sub_path() for x, y in [(42, 90), (62, 120), (204, 80), (226, 110), (240, 150)]], (230, 200, 120), 0.9, sd + 4, 0.4)
    elif kind == "magic":
        img = scene_base(sd, sky=(120, 96, 150))
        img = wlayer(img, lambda cr: hills_path(cr, 150, 8, 0.03, 0.5), (110, 120, 110), 0.85, sd + 1)
        img = wlayer(img, lambda cr: cr.arc(138, 96, 50, 0, 2 * math.pi), (190, 160, 230), 0.6, sd + 2, 10)
        def stones(cr):
            for x in (60, 92, 124, 156, 188, 216):
                h = 34 + (x * 7) % 16
                cr.rectangle(x, 150 - h, 14, h)
        img = wlayer(img, stones, (120, 118, 112), 0.95, sd + 3, 0.6)
        img = ilayer(img, lambda cr: [ink_line(cr, [(x, 152), (x, 150 - (34 + (x * 7) % 16)), (x + 14, 150 - (34 + (x * 7) % 16)), (x + 14, 152)], 1.3, False, 0.3, x) for x in (60, 92, 124, 156, 188, 216)])
    # inky vignette
    y, x = np.mgrid[0:PH, 0:PW].astype(np.float32)
    d = np.sqrt(((x - PW / 2) / (PW / 2)) ** 2 + ((y - PH / 2) / (PH / 2)) ** 2)
    img[..., :3] *= (1 - np.clip(d - 0.75, 0, 1) * 0.35)[..., None]
    img[..., 3] = 1
    save(img, "pic_" + name + ".png")


def scenes():
    for n in ["plains", "hills", "mountains", "forest", "coast", "town", "court", "military", "intrigue", "issue", "magic"]:
        scene(n, n)


if __name__ == "__main__":
    pp = tile_paper(512)
    save(pp, "paper.png")
    frame_panel("panel.png")
    frame_panel("panel_dark.png", tone=0.93)
    frame_panel("panel_single.png", 96, 96, double=False)
    plaque("plaque_slate.png", 192, 64)
    plaque("btn.png", 160, 56, light=True, point=False)
    plaque("btn_red.png", 160, 56, fill=(150, 52, 44), point=False)
    plaque("btn_slate.png", 160, 56, fill=(63, 74, 87), point=False)
    bar()
    divider()
    rule_h()
    card_frame("card_court.png")
    card_frame("card_land.png", (110, 140, 80))
    card_frame("card_sig.png", (205, 160, 60))
    card_frame("card_issue.png", (170, 60, 50))
    card_frame("card_intrigue.png", (80, 96, 140))
    banner()
    banner(False)
    icons()
    scenes()
    print("ui/fm written:", len(os.listdir(OUT)), "files")
