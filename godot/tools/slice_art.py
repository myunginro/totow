#!/usr/bin/env python3
"""Cut the placeholder art sheets into single pictures under art/fm/<set>/<name>.png.
Scenes keep their painted background (cropped inside the ragged edge); figures, crests, portraits,
ships and miniatures get a transparent background (white flood-filled from the cell border).
Usage: python3 tools/slice_art.py <folder with the sheet PNGs>"""
import os, sys
import cv2, numpy as np

SRC = sys.argv[1] if len(sys.argv) > 1 else "/tmp/art_in"
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "fm")

# sheet file stem -> (set, cols, rows, cutout?, names in reading order)
SHEETS = {
    "c98eb9a7": ("works", 4, 4, False, ["railway", "foundry", "port", "telegraph", "parliament", "observatory", "mill", "farmland",
                                         "mine", "bridge", "waterworks", "university", "fortress", "shipyard", "airship", "exhibition"]),
    "d0f66f29": ("people", 4, 4, False, ["crown", "nobility", "clergy", "merchants", "workers", "academy", "army", "admiralty",
                                          "chancery", "caravan", "explorer", "partisan", "industrialists", "alchemist", "press", "revolution"]),
    "0013115a": ("estates", 4, 4, True, ["Crown", "Nobility", "Clergy", "Merchants", "Workers", "Academy", "Army", "Admiralty", "Chancery"]),
    "fd0a0f36": ("lands", 4, 4, False, ["alpine", "hilltown", "industrial", "terraces", "coastcastle", "foundryriver", "cliffport", "walledcity",
                                         "desertgate", "mountaincity", "steppe", "stilts", "capital", "palace", "tropicport", "rivercastle"]),
    "d94d5816": ("leaders", 4, 4, True, ["Aurebor", "Pashar Empire", "Haus Rang de Fre", "Ascended Emperor", "Gyomori Tal'ad", "Qolla",
                                          "Savona", "Lords of Sirepis", "Kahedriya", "Abnite Kingdom", "Mari Dorion", "Order of Jubal Haikhor",
                                          "Khasadar", "Adrora Coalition", "Hierarchy of Dyspek", "Amoridad"]),
    "5eda82aa": ("crests", 4, 4, True, ["Aurebor", "Haus Rang de Fre", "Qolla", "Ascended Emperor", "Gyomori Tal'ad", "Amoridad",
                                         "Adrora Coalition", "Kahedriya", "Hierarchy of Dyspek", "Khasadar", "Mari Dorion", "Order of Jubal Haikhor",
                                         "Abnite Kingdom", "Savona", "Pashar Empire", "Lords of Sirepis"]),
    "72882ff2": ("units", 4, 4, True, ["Levy", "Conscripts", "Jager", "Uhlans", "Artillery", "Marines", "Grenadiers", "Cuirassiers",
                                        "Sappers", "Battle Wizards", "Landship"]),
    "32cf955f": ("units", 4, 4, False, ["Free Pike Companies", "Veche Militia", "Rail Guns", "Rocket Batteries", "Samurai Retainers", "Grand Bombards",
                                         "Musketeers of the Crown", "Ushkuiniki", "Janissaries", "Silver Guard", "Cossack Host", "Dhow Raiders",
                                         "Condottieri", "Balloon Corps", "Raid Barques", "Akinci Raiders"]),
    "eeed2a39": ("ships", 4, 4, True, ["Survey Sloop", "Transport", "Frigate", "Ship of the Line", "Monitor", "Ironclad", "Pirate Brig", "Merchant Warships"]),
    "f92b59a5": ("wonders", 4, 2, False, ["Cloud Dreadnought", "Lightning Tower", "Grand Difference Engine", "Clockwork Legion", "The Great Lighthouse",
                                           "Grand Foundry", "Orrery of the Spheres", "Mirror of the Fey Court"]),
    "9829ddae": ("actions", 4, 4, False, ["charge", "fortify", "rail", "construction", "treaty", "letters", "academy", "troops",
                                           "bombard", "gold", "factory", "port", "summit", "revolt", "expansion", "decree"]),
    "c241e2c2": ("landmarks", 4, 2, False, ["Crystal Spires", "Ruins of Aio", "The Ancient Wall", "The Door", "The Hole"]),
    "c4bc6778": ("events", 4, 4, False, ["stone circle", "rift", "horror hound", "horror giant", "covert", "veil mist", "veil storm", "ritual",
                                          "fog", "sea storm", "survey", "voyage", "refugees", "border"]),
    "12e176d2": ("minis", 4, 4, True, ["Levy", "Conscripts", "Jager", "Uhlans", "Artillery", "Marines", "Grenadiers", "Cuirassiers",
                                        "Sappers", "Battle Wizards", "Landship"]),
}


def cutout(cell):
    """White background connected to the border becomes transparent, with a soft 1-2 px edge."""
    h, w = cell.shape[:2]
    white = (cell.min(axis=2) > 232).astype(np.uint8)
    ff = np.zeros((h + 2, w + 2), np.uint8)
    bg = np.zeros((h, w), np.uint8)
    work = white.copy()
    for (x, y) in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)] + [(x, 0) for x in range(0, w, 16)] + [(x, h - 1) for x in range(0, w, 16)] + \
            [(0, y) for y in range(0, h, 16)] + [(w - 1, y) for y in range(0, h, 16)]:
        if work[y, x] == 1 and bg[y, x] == 0:
            m = np.zeros((h + 2, w + 2), np.uint8)
            cv2.floodFill(work, m, (x, y), 2)
    bg = (work == 2).astype(np.uint8)
    bg = cv2.morphologyEx(bg, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    alpha = 1.0 - cv2.GaussianBlur(bg.astype(np.float32), (0, 0), 0.8)
    return np.dstack([cell, (alpha * 255).astype(np.uint8)])


def bbox(mask, pad=4):
    ys, xs = np.where(mask)
    if len(xs) == 0:
        return None
    return max(0, xs.min() - pad), max(0, ys.min() - pad), xs.max() + pad + 1, ys.max() + pad + 1


def main():
    n_out = 0
    for stem, (st, cols, rows, cut, names) in SHEETS.items():
        path = os.path.join(SRC, stem + "-image.png")
        if not os.path.exists(path):
            print("missing", path)
            continue
        raw = cv2.imread(path, cv2.IMREAD_UNCHANGED)
        has_a = raw.ndim == 3 and raw.shape[2] == 4
        im = raw[..., :3] if has_a else raw
        H, W = im.shape[:2]
        os.makedirs(os.path.join(OUT, st), exist_ok=True)
        k = 0
        for r in range(rows):
            for c in range(cols):
                x0, x1 = int(c * W / cols), int((c + 1) * W / cols)
                y0, y1 = int(r * H / rows), int((r + 1) * H / rows)
                cell = im[y0:y1, x0:x1]
                ink = (raw[y0:y1, x0:x1, 3] > 40) if has_a else (cell.min(axis=2) < 215)
                if ink.mean() < 0.03 or k >= len(names):
                    continue
                bb = bbox(ink)
                if has_a:
                    img = raw[y0:y1, x0:x1][bb[1]:bb[3], bb[0]:bb[2]]
                    cut = True
                cell = cell[bb[1]:bb[3], bb[0]:bb[2]]
                if has_a:
                    mx = 384
                elif cut:
                    img = cutout(cell)
                    mx = 384
                else:
                    # scenes: crop inside the ragged dotted edge
                    h, w = cell.shape[:2]
                    ix, iy = int(w * 0.06), int(h * 0.07)
                    img = cell[iy:h - iy, ix:w - ix]
                    mx = 512 if st in ("wonders", "landmarks") else 384
                s = mx / max(img.shape[:2])
                if s < 1:
                    img = cv2.resize(img, (int(img.shape[1] * s), int(img.shape[0] * s)), interpolation=cv2.INTER_AREA)
                name = names[k].replace("'", "")
                cv2.imwrite(os.path.join(OUT, st, name + ".png"), img)
                k += 1
                n_out += 1
        print(st, stem, k, "of", len(names))
    print("wrote", n_out)


if __name__ == "__main__":
    main()
