#!/usr/bin/env python3
"""Placeholder sounds for Twilight of the Old World: paper, quill, wood, wax, brass and distant drums.

Standard library only, deterministic, 44.1 kHz 16-bit mono WAV into godot/audio/. Replace any file with a
recording of the same name. Run: python3 godot/tools/make_sounds.py [name ...]
"""
import math
import random
import struct
import sys
import wave
import zlib
from pathlib import Path

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "audio"
TAU = math.tau


# ---------------------------------------------------------------- building blocks
def silence(sec):
    return [0.0] * int(sec * SR)


def noise(sec, rng):
    return [rng.uniform(-1.0, 1.0) for _ in range(int(sec * SR))]


def biquad(x, kind, freq, q=0.707):
    w = TAU * min(freq, SR * 0.45) / SR
    c, s = math.cos(w), math.sin(w)
    a = s / (2.0 * q)
    if kind == "lp":
        b0, b1, b2 = (1 - c) / 2, 1 - c, (1 - c) / 2
    elif kind == "hp":
        b0, b1, b2 = (1 + c) / 2, -(1 + c), (1 + c) / 2
    else:  # band
        b0, b1, b2 = a, 0.0, -a
    a0, a1, a2 = 1 + a, -2 * c, 1 - a
    b0, b1, b2, a1, a2 = b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0
    x1 = x2 = y1 = y2 = 0.0
    out = []
    for v in x:
        y = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1 = x1, v
        y2, y1 = y1, y
        out.append(y)
    return out


def shape(x, attack, decay):
    """Linear rise over `attack` s, then exponential fall with time constant `decay` s."""
    n = max(1, int(attack * SR))
    return [v * (i / n if i < n else math.exp(-(i - n) / (decay * SR))) for i, v in enumerate(x)]


def modal(sec, modes, rng=None, detune=0.0):
    """Struck body: damped sines. modes = [(Hz, amplitude, time constant s)]."""
    out = silence(sec)
    for f, a, d in modes:
        if rng:
            f *= 1.0 + rng.uniform(-detune, detune)
        w = TAU * f / SR
        k = math.exp(-1.0 / (d * SR))
        env = a
        for i in range(len(out)):
            out[i] += env * math.sin(w * i)
            env *= k
            if env < 1e-4:
                break
    return out


def add(dst, src, at=0.0, gain=1.0, wrap=False):
    i0 = int(at * SR)
    n = len(dst)
    if not wrap and i0 + len(src) > n:
        dst.extend([0.0] * (i0 + len(src) - n))
        n = len(dst)
    for i, v in enumerate(src):
        dst[(i0 + i) % n] += v * gain
    return dst


def paper(sec, rng, lo=900.0, hi=6000.0, attack=0.004, decay=0.04, grain=0.6):
    """A rustle: band noise whose level flutters as fibres catch."""
    x = biquad(biquad(noise(sec, rng), "hp", lo), "lp", hi)
    level = 1.0
    target = 1.0
    for i in range(len(x)):
        if i % 90 == 0:
            target = 1.0 - grain * rng.random()
        level += (target - level) * 0.08
        x[i] *= level
    return shape(x, attack, decay)


def swish(sec, rng, f0, f1, q=1.2):
    """Air or a card passing: noise through a band that slides, rising then falling."""
    x = noise(sec, rng)
    out = []
    low = band = 0.0
    n = len(x)
    for i, v in enumerate(x):
        t = i / n
        f = 2.0 * math.sin(math.pi * min(f0 + (f1 - f0) * t, SR / 6) / SR)
        low += f * band
        high = v - low - band / q
        band += f * high
        out.append(band * math.sin(math.pi * t) ** 1.6)
    return out


def thump(sec, f0, f1, decay, rng=None, click=0.0):
    """A low blow: a sine that drops in pitch, with a little muffled grit."""
    out = []
    phase = 0.0
    for i in range(int(sec * SR)):
        t = i / SR
        f = f1 + (f0 - f1) * math.exp(-t / (decay * 0.35))
        phase += TAU * f / SR
        out.append(math.sin(phase) * math.exp(-t / decay) * min(1.0, i / (0.003 * SR)))
    if rng and click > 0:
        add(out, shape(biquad(noise(sec * 0.5, rng), "lp", f0 * 6), 0.001, decay * 0.35), 0.0, click)
    return out


def drum(rng, size=1.0, far=0.0):
    body = thump(0.7 * size, 150 / size, 62 / size, 0.16 * size, rng, 0.6)
    add(body, modal(0.4, [(105 / size, 0.35, 0.09), (172 / size, 0.2, 0.06)], rng, 0.02))
    skin = shape(biquad(noise(0.08, rng), "bp", 900, 0.8), 0.001, 0.015)
    add(body, skin, 0.0, 0.5)
    if far:
        body = biquad(body, "lp", 2400 - 1800 * far)
    return body


def wood(rng, f=420.0, decay=0.035, sec=0.14):
    body = modal(sec, [(f, 1.0, decay), (f * 2.41, 0.45, decay * 0.6), (f * 3.9, 0.2, decay * 0.4)], rng, 0.03)
    add(body, shape(biquad(noise(0.02, rng), "bp", f * 5, 0.9), 0.0005, 0.004), 0.0, 0.7)
    return body


def brass_coin(rng, f=2300.0, sec=0.35):
    m = modal(sec, [(f, 0.6, 0.07), (f * 1.53, 0.45, 0.05), (f * 2.27, 0.3, 0.035), (f * 3.11, 0.15, 0.02)], rng, 0.02)
    add(m, shape(biquad(noise(0.012, rng), "hp", 3000), 0.0005, 0.003), 0.0, 0.35)
    return m


def bell(rng, f=880.0, sec=1.2, decay=0.45):
    return modal(sec, [(f, 1.0, decay), (f * 2.0, 0.35, decay * 0.6), (f * 2.76, 0.3, decay * 0.45),
                       (f * 5.4, 0.12, decay * 0.2), (f * 1.19, 0.18, decay * 0.8)], rng, 0.004)


def quill(rng, sec=0.28, strokes=3):
    out = silence(sec)
    for i in range(strokes):
        d = sec / strokes
        s = biquad(noise(d * 0.8, rng), "bp", rng.uniform(2600, 4200), 2.2)
        for j in range(len(s)):
            s[j] *= (0.35 + 0.65 * abs(math.sin(j * TAU * rng.uniform(55, 70) / SR))) * math.sin(math.pi * j / len(s))
        add(out, s, i * d)
    return out


def horn(f, sec, attack=0.08, bright=1400.0, vib=0.004):
    """Soft brass: a handful of partials that open up as the note swells."""
    out = []
    phase = 0.0
    n = int(sec * SR)
    for i in range(n):
        t = i / SR
        swell = min(1.0, t / attack) * min(1.0, (sec - t) / 0.25)
        phase += TAU * f * (1.0 + vib * math.sin(TAU * 5.1 * t) * min(1.0, t * 2)) / SR
        v = 0.0
        for h in range(1, 7):
            v += math.sin(phase * h) / h ** 1.25 * (1.0 if h < 3 else swell)
        out.append(v * swell)
    return biquad(out, "lp", bright)


def pluck(f, sec, rng, bright=0.5, decay=0.996):
    """Karplus-Strong string."""
    n = max(2, int(SR / f))
    buf = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    for _ in range(int((1.0 - bright) * 6) + 1):
        buf = [(buf[i] + buf[i - 1]) * 0.5 for i in range(n)]
    mean = sum(buf) / n
    buf = [v - mean for v in buf]
    out = []
    i = 0
    for k in range(int(sec * SR)):
        v = buf[i]
        out.append(v * min(1.0, k / 60.0))
        buf[i] = (v + buf[(i + 1) % n]) * 0.5 * decay
        i = (i + 1) % n
    return out


def room(x, mix=0.25, size=1.0, tail=0.35):
    """A small damped room: four feedback delays."""
    x = x + silence(tail)
    wet = [0.0] * len(x)
    for d, g in ((0.0297, 0.62), (0.0371, 0.58), (0.0411, 0.55), (0.0533, 0.5)):
        n = int(d * size * SR)
        buf = [0.0] * n
        low = 0.0
        for i, v in enumerate(x):
            y = buf[i % n]
            low += (y - low) * 0.45
            buf[i % n] = v + low * g
            wet[i] += y * 0.3
    return [a + b * mix for a, b in zip(x, wet)]


def finish(x, peak_db, fade=True):
    mean = sum(x) / len(x)
    x = [v - mean for v in x]
    if fade:
        x = biquad(x, "hp", 25.0)
        # drop the silent tail
        top = max(abs(v) for v in x) or 1.0
        end = len(x)
        while end > 1 and abs(x[end - 1]) < top * 0.002:
            end -= 1
        x = x[:min(len(x), end + int(0.01 * SR))]
        n = min(int(0.005 * SR), len(x) // 3)
        for i in range(n):
            x[i] *= i / n
            x[-1 - i] *= i / n
        mean = sum(x) / len(x)
        # take what DC is left out under a window, so that the ends stay at nought
        w = [math.sin(math.pi * i / len(x)) ** 2 for i in range(len(x))]
        k = mean * len(x) / sum(w)
        x = [v - k * a for v, a in zip(x, w)]
    top = max(abs(v) for v in x) or 1.0
    g = 10 ** (peak_db / 20.0) / top
    return [v * g for v in x]


def write(name, x):
    OUT.mkdir(exist_ok=True)
    with wave.open(str(OUT / (name + ".wav")), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(struct.pack("<%dh" % len(x), *[int(round(max(-1.0, min(1.0, v)) * 32767)) for v in x]))


# ---------------------------------------------------------------- the sounds
def s_hover(r):
    return paper(0.05, r, 1800, 5200, 0.004, 0.009, 0.5)


def s_click(r):
    x = wood(r, r.uniform(520, 600), 0.018, 0.09)
    return add(x, paper(0.03, r, 1500, 7000, 0.001, 0.006), 0.0, 0.3)


def s_click_big(r):
    x = wood(r, 300, 0.05, 0.22)
    add(x, thump(0.16, 190, 95, 0.045), 0.0, 0.8)
    return room(x, 0.2, 0.8, 0.15)


def s_toggle(r):
    x = wood(r, r.uniform(700, 780), 0.012, 0.06)
    return add(x, wood(r, 980, 0.01, 0.05), 0.045, 0.6)


def s_disabled(r):
    x = wood(r, 190, 0.035, 0.12)
    add(x, wood(r, 172, 0.035, 0.12), 0.09, 0.8)
    return biquad(x, "lp", 1600)


def s_tab(r):
    x = paper(0.14, r, 900, 5500, 0.012, 0.035, 0.8)
    return add(x, wood(r, 640, 0.008, 0.04), 0.09, 0.2)


def s_popup_open(r):
    x = swish(0.2, r, 500, 2400)
    return add(x, paper(0.14, r, 1200, 6500, 0.02, 0.04, 0.7), 0.05, 0.6)


def s_popup_close(r):
    x = swish(0.13, r, 1900, 500)
    return add(x, wood(r, 260, 0.02, 0.07), 0.08, 0.12)


def s_card_hover(r):
    return paper(0.07, r, r.uniform(1300, 1700), 6500, 0.008, 0.014, 0.85)


def s_card_pick(r):
    x = paper(0.13, r, 900, 7000, 0.006, 0.028, 0.8)
    return add(x, swish(0.1, r, 900, 2600), 0.0, 0.5)


def s_card_drop(r):
    x = paper(0.1, r, 500, 4200, 0.002, 0.02, 0.6)
    return add(x, thump(0.09, r.uniform(200, 230), 120, 0.022), 0.0, 0.5)


def s_card_play(r):
    x = swish(0.14, r, 1500, 500)
    add(x, paper(0.1, r, 500, 5000, 0.001, 0.02), 0.11, 1.0)
    add(x, thump(0.16, 170, 80, 0.04, r, 0.4), 0.11, 0.9)
    add(x, wood(r, r.uniform(330, 370), 0.028, 0.1), 0.115, 0.4)
    return room(x, 0.15, 0.7, 0.12)


def s_card_draw(r):
    x = swish(0.16, r, r.uniform(1200, 1600), 3600)
    return add(x, paper(0.07, r, 2000, 8000, 0.003, 0.012), 0.0, 0.7)


def s_card_discard(r):
    x = swish(0.17, r, 3000, r.uniform(700, 1000))
    return add(x, paper(0.06, r, 800, 5000, 0.002, 0.012), 0.12, 0.6)


def s_shuffle(r):
    x = silence(0.6)
    t = 0.0
    for i in range(18):
        add(x, paper(0.05, r, 1100, 6500, 0.002, 0.01), t, r.uniform(0.5, 1.0))
        t += r.uniform(0.016, 0.036)
    add(x, paper(0.12, r, 600, 4000, 0.002, 0.025), t + 0.03, 1.0)
    add(x, thump(0.1, 200, 110, 0.025), t + 0.03, 0.5)
    return x


def s_coin(r):
    x = brass_coin(r, r.uniform(2100, 2500))
    add(x, brass_coin(r, r.uniform(2600, 3000)), r.uniform(0.045, 0.07), 0.65)
    add(x, brass_coin(r, r.uniform(1900, 2200)), r.uniform(0.11, 0.14), 0.45)
    return biquad(x, "lp", 7500)


def s_works(r):
    x = silence(0.35)
    for i, (t, g) in enumerate(((0.0, 0.8), (0.14, 1.0))):
        add(x, wood(r, r.uniform(240, 270), 0.035, 0.14), t, g)
        add(x, modal(0.12, [(1650, 0.18, 0.025), (2710, 0.1, 0.018)], r, 0.04), t, g)
    return room(x, 0.2, 0.8, 0.12)


def s_grain(r):
    x = silence(0.4)
    for i in range(70):
        t = (i / 70.0) ** 1.2 * 0.3
        add(x, paper(0.02, r, 2500, 7500, 0.0008, 0.003), t, r.uniform(0.2, 1.0) * math.sin(math.pi * (i + 3) / 76))
    return add(x, swish(0.34, r, 2600, 1500), 0.0, 0.25)


def s_seal(r):
    x = silence(0.75)
    add(x, swish(0.09, r, 400, 1100), 0.0, 0.25)
    add(x, thump(0.45, 140, 52, 0.11, r, 0.7), 0.085, 1.0)
    add(x, wood(r, 210, 0.05, 0.2), 0.085, 0.6)
    squelch = shape(biquad(noise(0.18, r), "bp", 700, 1.4), 0.015, 0.045)
    add(x, squelch, 0.095, 0.7)
    add(x, paper(0.2, r, 900, 4500, 0.02, 0.05), 0.3, 0.14)
    return room(x, 0.2, 1.0, 0.2)


def s_alert(r):
    x = wood(r, 390, 0.04, 0.14)
    add(x, wood(r, 520, 0.05, 0.18), 0.13, 1.0)
    add(x, bell(r, 660, 0.6, 0.16), 0.13, 0.18)
    return room(x, 0.25, 1.0, 0.2)


def s_alert_urgent(r):
    x = silence(1.3)
    for t, g in ((0.0, 1.0), (0.2, 0.75), (0.4, 0.9)):
        add(x, bell(r, 1175, 0.9, 0.22), t, g)
    return room(x, 0.2, 1.1, 0.3)


def s_offer(r):
    x = quill(r, 0.34, 3)
    add(x, bell(r, 784, 0.7, 0.22), 0.34, 0.5)
    return room(x, 0.2, 1.0, 0.25)


def s_treaty(r):
    x = quill(r, 0.45, 4)
    add(x, thump(0.3, 150, 65, 0.07, r, 0.5), 0.52, 1.4)
    for f, t in ((392, 0.62), (494, 0.66), (587, 0.70)):
        add(x, bell(r, f, 1.4, 0.45), t, 0.35)
    return room(x, 0.3, 1.2, 0.4)


def s_war_declared(r):
    x = silence(2.4)
    for t, size, g in ((0.0, 1.3, 1.0), (0.42, 1.0, 0.55), (0.55, 1.0, 0.6), (0.72, 1.3, 0.9), (1.14, 1.0, 0.55),
                       (1.27, 1.0, 0.65), (1.44, 1.6, 1.0)):
        add(x, drum(r, size, 0.3), t, g)
    add(x, horn(98.0, 1.5, 0.35, 700), 0.6, 0.12)
    return room(x, 0.35, 1.5, 0.5)


def s_march(r):
    x = silence(1.5)
    for i in range(6):
        t = i * 0.22
        for k in range(5):
            j = t + r.uniform(0.0, 0.03)
            add(x, thump(0.1, r.uniform(150, 230), 90, 0.02, r, 0.5), j, 0.3 * (1.0 if i % 2 == 0 else 0.75))
        add(x, paper(0.09, r, 600, 3200, 0.006, 0.02), t, 0.5)
        add(x, brass_coin(r, r.uniform(3200, 4200), 0.08), t + 0.015, 0.015)
    n = len(x)
    x = [v * (0.45 + 0.55 * math.sin(math.pi * min(1.0, i / n * 1.1))) for i, v in enumerate(x)]
    return biquad(room(x, 0.2, 1.0, 0.2), "lp", 4200)


def s_sail(r):
    x = silence(1.4)
    add(x, swish(1.3, r, 250, 900, 0.9), 0.0, 1.0)
    for i in range(5):
        add(x, paper(0.12, r, 300, 2200, 0.02, 0.03), 0.15 + i * 0.09, 0.4)
    creak = silence(0.5)
    phase = 0.0
    for i in range(len(creak)):
        t = i / SR
        phase += (34 + 16 * math.sin(TAU * 1.7 * t)) / SR
        if phase >= 1.0:
            phase -= 1.0
            add(creak, wood(r, 520, 0.006, 0.03), t, math.sin(math.pi * t / 0.5))
    add(x, creak[:int(0.55 * SR)], 0.55, 0.22)
    return x


def gun(r, size):
    x = thump(1.0, 120 / size, 38, 0.2 * size, r, 1.0)
    add(x, shape(biquad(noise(0.8, r), "lp", 520), 0.004, 0.15 * size), 0.0, 1.2)
    return biquad(x, "lp", 900)


def s_battle(r):
    x = silence(2.0)
    t = 0.0
    for i in range(5):
        add(x, gun(r, r.uniform(0.8, 1.3)), t, r.uniform(0.5, 1.0))
        t += r.uniform(0.16, 0.34)
    for i in range(26):  # ragged musketry, far off
        add(x, shape(biquad(noise(0.04, r), "bp", r.uniform(900, 1800), 1.0), 0.001, 0.007), r.uniform(0.15, 1.5), r.uniform(0.05, 0.2))
    return room(x, 0.45, 1.8, 0.5)


def s_siege(r):
    x = silence(2.2)
    add(x, gun(r, 1.7), 0.0, 1.0)
    add(x, gun(r, 1.4), 0.7, 0.7)
    rumble = shape(biquad(biquad(noise(1.5, r), "lp", 180), "lp", 260), 0.2, 0.45)
    add(x, rumble, 0.1, 1.6)
    for i in range(30):
        add(x, wood(r, r.uniform(300, 900), 0.008, 0.04), 0.75 + r.random() ** 2 * 0.9, r.uniform(0.02, 0.09))
    return room(x, 0.35, 1.6, 0.4)


def s_build(r):
    x = silence(0.8)
    for t, f in ((0.0, 300), (0.19, 285), (0.38, 360)):
        add(x, wood(r, f, 0.045, 0.18), t, 1.0)
        add(x, thump(0.1, 200, 100, 0.025), t, 0.5)
    add(x, paper(0.25, r, 1500, 4000, 0.03, 0.07), 0.45, 0.12)
    return room(x, 0.25, 1.0, 0.25)


def s_town_grow(r):
    x = silence(1.3)
    add(x, pluck(293.7, 1.0, r, 0.5, 0.995), 0.0, 0.7)
    add(x, pluck(440.0, 1.0, r, 0.5, 0.995), 0.13, 0.6)
    add(x, pluck(587.3, 1.0, r, 0.4, 0.995), 0.26, 0.5)
    add(x, wood(r, 420, 0.03, 0.12), 0.0, 0.25)
    return room(x, 0.3, 1.2, 0.3)


def s_burn(r):
    x = shape(biquad(biquad(noise(1.8, r), "lp", 1400), "hp", 120), 0.25, 0.7)
    x = [v * 0.45 for v in x]
    for i in range(140):
        t = r.random() * 1.5
        add(x, shape(biquad(noise(0.012, r), "hp", r.uniform(1200, 4000)), 0.0003, 0.002), t, r.random() ** 3 * 1.2)
    return room(biquad(x, "lp", 4500), 0.15, 1.0, 0.2)


def s_spy(r):
    x = swish(0.45, r, 900, 2200, 1.8)
    x = [v * 0.5 for v in x]
    add(x, quill(r, 0.18, 2), 0.28, 0.6)
    add(x, wood(r, 150, 0.04, 0.16), 0.52, 0.5)
    return room(x, 0.3, 1.3, 0.3)


def s_rite(r):
    x = modal(2.2, [(196.0, 1.0, 0.8), (197.3, 0.8, 0.8), (523.0, 0.3, 0.5), (538.0, 0.2, 0.45), (988.0, 0.09, 0.25)], r, 0.002)
    add(x, swish(1.4, r, 300, 1100, 2.5), 0.0, 0.18)
    n = int(0.05 * SR)
    for i in range(n):
        x[i] *= i / n
    return room(x, 0.35, 1.7, 0.5)


def s_round_start(r):
    x = silence(1.8)
    add(x, drum(r, 1.4, 0.55), 0.0, 1.0)
    add(x, bell(r, 587.3, 1.6, 0.55), 0.18, 0.28)
    return room(x, 0.35, 1.5, 0.5)


def s_victory(r):
    x = silence(3.6)
    for i in range(14):
        add(x, drum(r, 0.75, 0.35), i * 0.055, 0.12 + 0.4 * i / 14)
    add(x, drum(r, 1.5, 0.2), 0.8, 1.0)
    for f, t, d, g in ((146.8, 0.8, 0.55, 0.5), (220.0, 0.8, 0.55, 0.35), (196.0, 1.35, 0.45, 0.45), (293.7, 1.35, 0.45, 0.3),
                       (146.8, 1.8, 1.6, 0.45), (220.0, 1.8, 1.6, 0.35), (370.0, 1.8, 1.6, 0.28), (440.0, 1.8, 1.6, 0.2)):
        add(x, horn(f, d, 0.07, 1500), t, g * 0.5)
    add(x, drum(r, 1.5, 0.2), 1.8, 0.8)
    return room(x, 0.3, 1.6, 0.6)


def s_defeat(r):
    x = silence(3.6)
    add(x, drum(r, 1.7, 0.5), 0.0, 0.9)
    for f, t, d in ((146.8, 0.1, 1.0), (130.8, 1.0, 1.0), (116.5, 1.9, 1.6)):
        add(x, horn(f, d, 0.25, 800, 0.007), t, 0.3)
        add(x, horn(f * 1.189, d, 0.3, 700, 0.007), t, 0.16)
    add(x, drum(r, 1.9, 0.6), 1.9, 0.6)
    return room(x, 0.4, 1.8, 0.7)


def ambience(r):
    """Wind outside and the room itself, 20 s, joined end to start by a long cross-fade."""
    length, over = 20.0, 3.0
    total = int((length + over) * SR)
    wind = []
    low = band = 0.0
    drift = [(r.random() * TAU, r.uniform(0.6, 1.0)) for _ in range(3)]
    for i in range(total):
        t = i / SR
        gust = 0.55 + 0.25 * drift[0][1] * math.sin(TAU * 2 * t / length + drift[0][0]) + 0.2 * math.sin(TAU * 5 * t / length + drift[1][0])
        f = 2.0 * math.sin(math.pi * (260 + 340 * gust) / SR)
        low += f * band
        high = r.uniform(-1.0, 1.0) - low - band * 0.8
        band += f * high
        wind.append(low * (0.35 + 0.65 * gust))
    hum = biquad(biquad(noise(length + over, r), "lp", 140), "lp", 200)
    air = biquad(biquad(noise(length + over, r), "hp", 1800), "lp", 4200)
    x = [w * 0.6 + h * 2.2 + a * 0.03 for w, h, a in zip(wind, hum, air)]
    for _ in range(5):  # the odd creak of timber
        add(x, biquad(wood(r, r.uniform(180, 320), 0.05, 0.2), "lp", 900), r.uniform(1.0, 18.0), r.uniform(0.04, 0.1))
    x = biquad(x, "hp", 40.0)
    n = int(length * SR)
    m = int(over * SR)
    out = x[:n]
    for i in range(m):
        k = i / m
        out[i] = x[i] * math.sin(k * math.pi / 2) + x[n + i] * math.cos(k * math.pi / 2)
    return out


def theme(r):
    """40 s in D minor: a slow plucked figure over bowed tones. Notes that run past the end fall on the start."""
    length = 40.0
    x = silence(length)

    def hz(n):  # semitones from A4
        return 440.0 * 2 ** (n / 12.0)

    # ten bars of four beats at 60: root (bowed), then the plucked notes of the bar
    bars = [(-31, (-19, -12, -9, -12)), (-35, (-23, -16, -11, -16)), (-26, (-14, -9, -7, -9)), (-24, (-12, -8, -5, -8)),
            (-31, (-19, -12, -7, -9)), (-28, (-16, -9, -4, -9)), (-26, (-14, -9, -7, -2)), (-31, (-12, -9, -7, -12)),
            (-24, (-12, -8, -5, -2)), (-31, (-7, -9, -12, -19))]
    tune = {1: [(2.0, -4)], 3: [(1.0, -5), (3.0, -8)], 4: [(0.0, -7), (2.0, -4)], 5: [(0.0, -2), (2.5, -4)],
            6: [(1.0, -5)], 7: [(0.0, -7)], 8: [(0.0, -5), (1.5, -8), (3.0, -5)]}
    for b, (root, notes) in enumerate(bars):
        t0 = b * 4.0
        for semi, g in ((root, 0.5), (root + 7, 0.25), (root + 12, 0.18)):
            tone = bowed(hz(semi), 5.2, r)
            add(x, tone, t0, g * 0.55, wrap=True)
        for i, semi in enumerate(notes):
            add(x, pluck(hz(semi), 2.6, r, 0.35, 0.997), t0 + i + r.uniform(-0.012, 0.012), r.uniform(0.3, 0.42), wrap=True)
        for at, semi in tune.get(b, []):
            add(x, pluck(hz(semi), 3.0, r, 0.6, 0.998), t0 + at + 0.02, 0.38, wrap=True)
    # the room, run twice round so that its tail wraps too
    wet = room(x + x, 0.35, 1.7, 0.0)[len(x):]
    return biquad(wet + wet, "lp", 3600)[len(x):]


def bowed(f, sec, r):
    """A soft string: sawtooth partials, slow to speak, with vibrato and a little bow noise."""
    n = int(sec * SR)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        env = max(0.0, min(1.0, t / 1.2, (sec - t) / 1.2))
        phase += TAU * f * (1.0 + 0.003 * math.sin(TAU * 4.7 * t)) / SR
        v = math.sin(phase) + 0.45 * math.sin(2 * phase) + 0.26 * math.sin(3 * phase) + 0.14 * math.sin(4 * phase)
        out.append(v * math.sin(env * math.pi / 2))
    return biquad(out, "lp", 1100)


# name: (function, variants, peak dBFS)
SOUNDS = {
    "hover": (s_hover, 3, -18.0), "click": (s_click, 3, -12.0), "click_big": (s_click_big, 1, -6.0),
    "toggle": (s_toggle, 3, -13.0), "disabled": (s_disabled, 1, -12.0), "tab": (s_tab, 1, -13.0),
    "popup_open": (s_popup_open, 1, -13.0), "popup_close": (s_popup_close, 1, -15.0),
    "card_hover": (s_card_hover, 3, -17.0), "card_pick": (s_card_pick, 3, -12.0), "card_drop": (s_card_drop, 3, -12.0),
    "card_play": (s_card_play, 3, -6.0), "card_draw": (s_card_draw, 3, -14.0), "card_discard": (s_card_discard, 3, -15.0),
    "shuffle": (s_shuffle, 1, -10.0), "coin": (s_coin, 3, -12.0), "works": (s_works, 3, -10.0), "grain": (s_grain, 1, -13.0),
    "seal": (s_seal, 1, -3.0), "alert": (s_alert, 1, -10.0), "alert_urgent": (s_alert_urgent, 1, -8.0),
    "offer": (s_offer, 1, -10.0), "treaty": (s_treaty, 1, -6.0), "war_declared": (s_war_declared, 1, -3.0),
    "march": (s_march, 3, -9.0), "sail": (s_sail, 1, -10.0), "battle": (s_battle, 3, -3.0), "siege": (s_siege, 1, -4.0),
    "build": (s_build, 1, -8.0), "town_grow": (s_town_grow, 1, -10.0), "burn": (s_burn, 1, -7.0), "spy": (s_spy, 1, -11.0),
    "rite": (s_rite, 1, -8.0), "round_start": (s_round_start, 1, -6.0), "victory": (s_victory, 1, -3.0),
    "defeat": (s_defeat, 1, -4.0),
}
LOOPS = {"ambience": (ambience, -20.0), "theme": (theme, -9.0)}


def main():
    want = set(sys.argv[1:])
    for name, (fn, count, peak) in SOUNDS.items():
        if want and name not in want:
            continue
        for v in range(count):
            rng = random.Random(zlib.crc32(("%s%d" % (name, v)).encode()))
            write(name if count == 1 else "%s_%d" % (name, v + 1), finish(fn(rng), peak))
    for name, (fn, peak) in LOOPS.items():
        if not want or name in want:
            write(name, finish(fn(random.Random(zlib.crc32(name.encode()))), peak, fade=False))
    total = sum(p.stat().st_size for p in OUT.glob("*.wav"))
    print("%d files, %.1f MB in %s" % (len(list(OUT.glob("*.wav"))), total / 1e6, OUT))


if __name__ == "__main__":
    main()
