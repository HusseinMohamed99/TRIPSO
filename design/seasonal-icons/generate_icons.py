#!/usr/bin/env python3
"""TRIPSO seasonal app icons - original artwork in the almasar identity.

One geometry spec (108x108 adaptive-icon canvas) emits:
  svg/*.svg                      full icon + foreground/background layers
  android/*.xml                  vector drawables + adaptive-icon XML
  res/mipmap-*/ic_launcher_*.png legacy densities
  ios/*.png                      1024 alternate-icon masters
  preview/contact-sheet.png      original + 3 variants, large and 48px

Identity (DESIGN.md): navy #0B1E3A, cobalt #2456E6, cobaltDeep #173A9E,
coral #FF5A3C pin, sunny #FFB020, teal #00A896. Dotted route + stations.
No clip-art, no emoji: every shape below is drawn from primitives.
"""
import math, os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.abspath(__file__))
NAVY, COBALT, COBALT_DEEP = "#0B1E3A", "#2456E6", "#173A9E"
CORAL, SUNNY, TEAL, WHITE = "#FF5A3C", "#FFB020", "#00A896", "#FFFFFF"
TEAL_LIGHT, SUNNY_LIGHT, INK_DEEP = "#2BD9BE", "#FFD166", "#071426"

# ---------- primitive helpers (tuples consumed by SVG / vector / PIL) ----------
def circ(cx, cy, r, fill, op=1.0): return ("circle", cx, cy, r, fill, op)
def ell(cx, cy, rx, ry, fill, op=1.0, rot=0): return ("ellipse", cx, cy, rx, ry, fill, op, rot)
def rect(x, y, w, h, r, fill, op=1.0): return ("rect", x, y, w, h, r, fill, op)
def poly(pts, fill, op=1.0): return ("poly", pts, fill, op)
def line(pts, stroke, w, op=1.0): return ("line", pts, stroke, w, op)
def ring(cx, cy, r, stroke, w, op=1.0): return ("ring", cx, cy, r, stroke, w, op)
def crescent(cx, cy, r, dx, dy, cut_r, fill, op=1.0):
    return ("crescent", cx, cy, r, dx, dy, cut_r, fill, op)
def star(cx, cy, r, fill, op=1.0, rot=-90):
    pts = []
    for i in range(10):
        rad = r if i % 2 == 0 else r * 0.46
        a = math.radians(rot + i * 36)
        pts.append((cx + rad * math.cos(a), cy + rad * math.sin(a)))
    return poly(pts, fill, op)
def pin(cx, cy, r, fill):
    """Map pin: circle head centre (cx,cy) radius r, tip below."""
    tip_y = cy + r * 1.55
    d = (f"M {cx-r:.2f} {cy:.2f} A {r:.2f} {r:.2f} 0 1 1 {cx+r:.2f} {cy:.2f} "
         f"C {cx+r:.2f} {cy+r*0.85:.2f} {cx+r*0.38:.2f} {cy+r*1.18:.2f} {cx:.2f} {tip_y:.2f} "
         f"C {cx-r*0.38:.2f} {cy+r*1.18:.2f} {cx-r:.2f} {cy+r*0.85:.2f} {cx-r:.2f} {cy:.2f} Z")
    return ("path", d, fill, 1.0)
def cubic_dots(p0, p1, p2, p3, n, r, fill, op=1.0, skip_first=False):
    out = []
    for i in range(n):
        if skip_first and i == 0: continue
        t = i / (n - 1)
        x = ((1-t)**3*p0[0] + 3*(1-t)**2*t*p1[0] + 3*(1-t)*t*t*p2[0] + t**3*p3[0])
        y = ((1-t)**3*p0[1] + 3*(1-t)**2*t*p1[1] + 3*(1-t)*t*t*p2[1] + t**3*p3[1])
        out.append(circ(x, y, r, fill, op))
    return out
def ellipse_dots(cx, cy, rx, ry, a0, a1, n, r, fill, op=1.0):
    out = []
    for i in range(n):
        a = math.radians(a0 + (a1 - a0) * i / (n - 1))
        out.append(circ(cx + rx*math.cos(a), cy + ry*math.sin(a), r, fill, op))
    return out
def station(cx, cy, r, ring_color):
    return [circ(cx, cy, r, WHITE), ring(cx, cy, r - 1.4, ring_color, 2.8),
            circ(cx, cy, r * 0.34, ring_color)]

# ---------- scenes ----------
def background(accent_circle=COBALT):
    return [
        rect(0, 0, 108, 108, 0, NAVY),
        circ(88, 10, 56, accent_circle),                 # cobalt sweep, top-right
        circ(88, 10, 56, COBALT_DEEP, 0.35),
        circ(2, 104, 38, COBALT_DEEP),                   # deep pool, bottom-left
        ring(54, 54, 48.5, SUNNY, 2.6, 0.95),            # sunny ring (identity)
        circ(24, 22, 1.7, WHITE, 0.85), circ(84, 82, 1.7, TEAL_LIGHT, 0.9),
        circ(18, 58, 1.4, SUNNY_LIGHT, 0.9), circ(92, 44, 1.4, WHITE, 0.7),
    ]

def lantern(cx, top):
    """Geometric fanous: cap, teal body, sunny glow diamond, coral finial."""
    return [
        line([(cx, top - 7), (cx, top)], SUNNY, 2.4),
        circ(cx, top - 8.5, 2.2, SUNNY),
        poly([(cx-8, top+5), (cx+8, top+5), (cx+4.5, top), (cx-4.5, top)], SUNNY),
        poly([(cx-7.5, top+5), (cx+7.5, top+5), (cx+6, top+21), (cx-6, top+21)], TEAL),
        poly([(cx-7.5, top+5), (cx, top+5), (cx, top+21), (cx-6, top+21)], TEAL_LIGHT, 0.55),
        poly([(cx, top+8.5), (cx+3.6, top+13), (cx, top+17.5), (cx-3.6, top+13)], SUNNY_LIGHT),
        circ(cx, top+13, 1.7, WHITE),
        rect(cx-6, top+21, 12, 3, 1.5, SUNNY),
        line([(cx, top+24), (cx, top+27)], SUNNY, 2.2),
        circ(cx, top+29, 2.4, CORAL),
    ]

def gift(cx, top):
    """Gift station: coral box, teal lid, sunny ribbon and bow."""
    return [
        ell(cx-6, top-4.5, 6, 3.6, SUNNY, 1.0, -28),
        ell(cx+6, top-4.5, 6, 3.6, SUNNY_LIGHT, 1.0, 28),
        circ(cx, top-2, 3, CORAL),
        rect(cx-14, top, 28, 7, 2.5, TEAL),
        rect(cx-12, top+7, 24, 19, 2.5, CORAL),
        rect(cx-12, top+7, 24, 19, 2.5, WHITE, 0.10),
        rect(cx-3, top, 6, 26, 0, SUNNY),
    ]

def cube(cx, cy, w=30, h=37):
    """Abstract geometric cube (Kaaba-inspired, no calligraphy, no detail copy):
    ink faces, one sunny band, teal top edge light."""
    x0, x1 = cx - w/2, cx + w/2
    top_y, bot_y = cy - h/2, cy + h/2
    skew = 8  # isometric top offset
    return [
        poly([(x0, top_y+skew), (x0+skew, top_y), (x1+skew, top_y), (x1, top_y+skew)], COBALT_DEEP),
        poly([(x0, top_y+skew), (x1, top_y+skew), (x1, bot_y), (x0, bot_y)], "#12294D"),
        poly([(x1, top_y+skew), (x1+skew, top_y), (x1+skew, bot_y-skew), (x1, bot_y)], INK_DEEP),
        rect(x0, top_y+skew+5, w, 4.6, 0, SUNNY),                         # band, front
        poly([(x1, top_y+skew+5), (x1+skew, top_y+5),
              (x1+skew, top_y+9.6), (x1, top_y+skew+9.6)], SUNNY_LIGHT), # band, side
        rect(cx+2, bot_y-15, 8, 12, 1, INK_DEEP),                          # abstract door
        rect(cx+2, bot_y-15, 8, 12, 1, SUNNY, 0.0),
        line([(cx+2, bot_y-15), (cx+10, bot_y-15), (cx+10, bot_y-3)], SUNNY_LIGHT, 1.6),
        line([(x0, top_y+skew), (x1, top_y+skew)], TEAL_LIGHT, 2.2),
        rect(x0, bot_y-3, w, 3, 0, COBALT, 0.85),
    ]

def ramadan_fg():
    s = []
    s += cubic_dots((31, 82), (44, 74), (52, 66), (68, 58), 6, 2.5, WHITE)
    s += lantern(35, 33)
    s += station(31, 82, 6.2, TEAL)
    s += [circ(51, 68.5, 4.2, SUNNY), circ(51, 68.5, 1.8, WHITE)]
    s += [pin(73, 40, 15, CORAL),
          circ(73, 40, 9.6, WHITE),
          crescent(71.5, 40, 6.8, 3.2, -1.6, 5.6, SUNNY),
          star(78.5, 34.5, 3.0, TEAL)]
    return s

def eid_fitr_fg():
    s = []
    s += cubic_dots((42, 60), (54, 52), (60, 50), (70, 56), 5, 2.5, WHITE)
    s += [crescent(35, 33, 11.5, 4.6, -2.4, 9.4, SUNNY),
          star(47, 25, 4.2, TEAL_LIGHT), circ(28, 50, 1.8, WHITE, 0.9)]
    s += gift(38, 62)
    s += [pin(74, 40, 15, CORAL),
          circ(74, 40, 9.6, WHITE),
          star(74, 40, 6.4, SUNNY),
          circ(74, 40, 2.0, CORAL)]
    s += [circ(60, 78, 4.2, TEAL), circ(60, 78, 1.8, WHITE)]
    s += cubic_dots((52, 84), (58, 82), (62, 80), (66, 76), 3, 2.2, WHITE, 0.9)
    return s

def eid_adha_fg():
    s = []
    s += ellipse_dots(54, 72, 32, 13, 180, 360, 7, 2.4, WHITE, 0.75)  # orbit, back
    s += cube(50, 60)
    s += ellipse_dots(54, 72, 32, 13, 15, 165, 7, 2.5, WHITE)         # orbit, front
    s += station(24, 76, 5.6, TEAL)
    s += [circ(84, 74, 4.0, SUNNY), circ(84, 74, 1.7, WHITE)]
    s += [pin(74, 34, 13.5, CORAL),
          circ(74, 34, 8.6, WHITE),
          circ(74, 34, 3.6, COBALT)]
    s += [star(32, 30, 4.4, SUNNY), circ(44, 22, 1.8, TEAL_LIGHT)]
    return s

def original_scene():
    """Current appmark per DESIGN.md s13, for the contact sheet only."""
    s = [("gradrect", 0, 0, 108, 108, 24, COBALT, COBALT_DEEP),
         ring(54, 54, 46, SUNNY, 3.2)]
    s += cubic_dots((32, 80), (44, 62), (54, 56), (68, 50), 6, 3.0, WHITE)
    s += station(32, 80, 7, TEAL)
    s += [circ(53, 60, 5, SUNNY), circ(53, 60, 2.2, WHITE)]
    s += [pin(72, 38, 15, CORAL), circ(72, 38, 6.4, WHITE)]
    return s

VARIANTS = {
    "ramadan":   ("رمضان", "Ramadan", ramadan_fg),
    "eid_fitr":  ("عيد الفطر", "Eid al-Fitr", eid_fitr_fg),
    "eid_adha":  ("عيد الأضحى", "Eid al-Adha", eid_adha_fg),
}

# ---------- SVG emitter ----------
def f(v): return f"{v:.2f}".rstrip("0").rstrip(".")
def circle_path(cx, cy, r):
    return (f"M {f(cx-r)} {f(cy)} a {f(r)} {f(r)} 0 1 0 {f(2*r)} 0 "
            f"a {f(r)} {f(r)} 0 1 0 {f(-2*r)} 0 Z")
def svg_shape(s):
    k = s[0]
    if k == "circle": _, cx, cy, r, fill, op = s; return f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r)}" fill="{fill}" fill-opacity="{op}"/>'
    if k == "ellipse":
        _, cx, cy, rx, ry, fill, op, rot = s
        tr = f' transform="rotate({rot} {f(cx)} {f(cy)})"' if rot else ""
        return f'<ellipse cx="{f(cx)}" cy="{f(cy)}" rx="{f(rx)}" ry="{f(ry)}" fill="{fill}" fill-opacity="{op}"{tr}/>'
    if k == "rect":
        _, x, y, w, h, r, fill, op = s
        return f'<rect x="{f(x)}" y="{f(y)}" width="{f(w)}" height="{f(h)}" rx="{f(r)}" fill="{fill}" fill-opacity="{op}"/>'
    if k == "gradrect":
        _, x, y, w, h, r, c1, c2 = s
        return (f'<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">'
                f'<stop offset="0" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/>'
                f'</linearGradient></defs><rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="url(#g)"/>')
    if k == "poly":
        _, pts, fill, op = s
        p = " ".join(f"{f(x)},{f(y)}" for x, y in pts)
        return f'<polygon points="{p}" fill="{fill}" fill-opacity="{op}"/>'
    if k == "line":
        _, pts, stroke, w, op = s
        p = " ".join(f"{f(x)},{f(y)}" for x, y in pts)
        return f'<polyline points="{p}" fill="none" stroke="{stroke}" stroke-width="{w}" stroke-linecap="round" stroke-opacity="{op}"/>'
    if k == "ring":
        _, cx, cy, r, stroke, w, op = s
        return f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(r)}" fill="none" stroke="{stroke}" stroke-width="{w}" stroke-opacity="{op}"/>'
    if k == "crescent":
        _, cx, cy, r, dx, dy, cr, fill, op = s
        d = circle_path(cx, cy, r) + " " + circle_path(cx+dx, cy+dy, cr)
        return f'<path d="{d}" fill="{fill}" fill-opacity="{op}" fill-rule="evenodd"/>'
    if k == "path":
        _, d, fill, op = s
        return f'<path d="{d}" fill="{fill}" fill-opacity="{op}"/>'
    raise ValueError(k)
def svg_doc(shapes, title):
    body = "\n  ".join(svg_shape(s) for s in shapes)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108" '
            f'width="108" height="108" role="img" aria-label="{title}">\n'
            f'  <title>{title}</title>\n  {body}\n</svg>\n')

# ---------- Android vector drawable emitter ----------
def rect_path(x, y, w, h, r):
    if r <= 0: return f"M {f(x)} {f(y)} h {f(w)} v {f(h)} h {f(-w)} Z"
    return (f"M {f(x+r)} {f(y)} h {f(w-2*r)} a {f(r)} {f(r)} 0 0 1 {f(r)} {f(r)} "
            f"v {f(h-2*r)} a {f(r)} {f(r)} 0 0 1 {f(-r)} {f(r)} h {f(-(w-2*r))} "
            f"a {f(r)} {f(r)} 0 0 1 {f(-r)} {f(-r)} v {f(-(h-2*r))} "
            f"a {f(r)} {f(r)} 0 0 1 {f(r)} {f(-r)} Z")
def alpha_hex(color, op):
    a = int(round(op * 255))
    return f"#{a:02X}{color[1:]}" if a < 255 else color
def vector_shape(s):
    k = s[0]
    if k == "circle":
        _, cx, cy, r, fill, op = s
        return f'    <path android:fillColor="{alpha_hex(fill,op)}" android:pathData="{circle_path(cx,cy,r)}"/>'
    if k == "ellipse":
        _, cx, cy, rx, ry, fill, op, rot = s
        d = (f"M {f(cx-rx)} {f(cy)} a {f(rx)} {f(ry)} 0 1 0 {f(2*rx)} 0 "
             f"a {f(rx)} {f(ry)} 0 1 0 {f(-2*rx)} 0 Z")
        g = (f'    <group android:pivotX="{f(cx)}" android:pivotY="{f(cy)}" android:rotation="{rot}">\n'
             f'        <path android:fillColor="{alpha_hex(fill,op)}" android:pathData="{d}"/>\n    </group>')
        return g if rot else f'    <path android:fillColor="{alpha_hex(fill,op)}" android:pathData="{d}"/>'
    if k == "rect":
        _, x, y, w, h, r, fill, op = s
        return f'    <path android:fillColor="{alpha_hex(fill,op)}" android:pathData="{rect_path(x,y,w,h,r)}"/>'
    if k == "poly":
        _, pts, fill, op = s
        d = "M " + " L ".join(f"{f(x)} {f(y)}" for x, y in pts) + " Z"
        return f'    <path android:fillColor="{alpha_hex(fill,op)}" android:pathData="{d}"/>'
    if k == "line":
        _, pts, stroke, w, op = s
        d = "M " + " L ".join(f"{f(x)} {f(y)}" for x, y in pts)
        return (f'    <path android:strokeColor="{alpha_hex(stroke,op)}" android:strokeWidth="{w}" '
                f'android:strokeLineCap="round" android:pathData="{d}"/>')
    if k == "ring":
        _, cx, cy, r, stroke, w, op = s
        return (f'    <path android:strokeColor="{alpha_hex(stroke,op)}" android:strokeWidth="{w}" '
                f'android:pathData="{circle_path(cx,cy,r)}"/>')
    if k == "crescent":
        _, cx, cy, r, dx, dy, cr, fill, op = s
        d = circle_path(cx, cy, r) + " " + circle_path(cx+dx, cy+dy, cr)
        return (f'    <path android:fillColor="{alpha_hex(fill,op)}" android:fillType="evenOdd" '
                f'android:pathData="{d}"/>')
    if k == "path":
        _, d, fill, op = s
        return f'    <path android:fillColor="{alpha_hex(fill,op)}" android:pathData="{d}"/>'
    raise ValueError(k)
def vector_doc(shapes, comment):
    body = "\n".join(vector_shape(s) for s in shapes)
    return (f'<?xml version="1.0" encoding="utf-8"?>\n<!-- {comment} -->\n'
            f'<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
            f'    android:width="108dp" android:height="108dp"\n'
            f'    android:viewportWidth="108" android:viewportHeight="108">\n{body}\n</vector>\n')

# ---------- PIL renderer ----------
def hex_rgb(c): return tuple(int(c[i:i+2], 16) for i in (1, 3, 5))
def render(shapes, size=1024, rounded=None):
    SS = 4
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    k = S / 108.0
    def P(x, y): return (x * k, y * k)
    for s in shapes:
        layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        kind = s[0]
        if kind == "gradrect":
            _, x, y, w, h, r, c1, c2 = s
            grad = Image.new("RGBA", (S, S))
            gd = ImageDraw.Draw(grad)
            a, b = hex_rgb(c1), hex_rgb(c2)
            for i in range(S):
                t = i / S
                gd.line([(0, i), (S, i)], fill=tuple(int(a[j]+(b[j]-a[j])*t) for j in range(3)) + (255,))
            mask = Image.new("L", (S, S), 0)
            ImageDraw.Draw(mask).rounded_rectangle([P(x, y), P(x+w, y+h)], radius=r*k, fill=255)
            layer.paste(grad, (0, 0), mask)
        elif kind == "circle":
            _, cx, cy, r, fill, op = s
            d.ellipse([P(cx-r, cy-r), P(cx+r, cy+r)], fill=hex_rgb(fill) + (int(op*255),))
        elif kind == "ellipse":
            _, cx, cy, rx, ry, fill, op, rot = s
            tmp = Image.new("RGBA", (S, S), (0, 0, 0, 0))
            ImageDraw.Draw(tmp).ellipse([P(cx-rx, cy-ry), P(cx+rx, cy+ry)],
                                        fill=hex_rgb(fill) + (int(op*255),))
            if rot: tmp = tmp.rotate(-rot, center=P(cx, cy), resample=Image.BICUBIC)
            layer = tmp
        elif kind == "rect":
            _, x, y, w, h, r, fill, op = s
            if r > 0:
                d.rounded_rectangle([P(x, y), P(x+w, y+h)], radius=r*k,
                                    fill=hex_rgb(fill) + (int(op*255),))
            else:
                d.rectangle([P(x, y), P(x+w, y+h)], fill=hex_rgb(fill) + (int(op*255),))
        elif kind == "poly":
            _, pts, fill, op = s
            d.polygon([P(x, y) for x, y in pts], fill=hex_rgb(fill) + (int(op*255),))
        elif kind == "line":
            _, pts, stroke, w, op = s
            d.line([P(x, y) for x, y in pts], fill=hex_rgb(stroke) + (int(op*255),),
                   width=max(1, int(w*k)), joint="curve")
            for x, y in (pts[0], pts[-1]):
                d.ellipse([P(x-w/2, y-w/2), P(x+w/2, y+w/2)],
                          fill=hex_rgb(stroke) + (int(op*255),))
        elif kind == "ring":
            _, cx, cy, r, stroke, w, op = s
            d.ellipse([P(cx-r, cy-r), P(cx+r, cy+r)], outline=hex_rgb(stroke) + (int(op*255),),
                      width=max(1, int(w*k)))
        elif kind == "crescent":
            _, cx, cy, r, dx, dy, cr, fill, op = s
            d.ellipse([P(cx-r, cy-r), P(cx+r, cy+r)], fill=hex_rgb(fill) + (int(op*255),))
            cut = Image.new("L", (S, S), 0)
            ImageDraw.Draw(cut).ellipse([P(cx+dx-cr, cy+dy-cr), P(cx+dx+cr, cy+dy+cr)], fill=255)
            alpha = layer.split()[3].point(lambda v: v)
            from PIL import ImageChops
            layer.putalpha(ImageChops.subtract(alpha, cut))
        elif kind == "path":  # pin: head circle + tapered body polygon approx of the beziers
            # recover cx, cy, r from the path start "M cx-r cy A r r ..."
            parts = s[1].replace("M", " ").split()
            x0, cy = float(parts[0]), float(parts[1]); r = float(parts[3]); cx = x0 + r
            fill = s[2]
            d.ellipse([P(cx-r, cy-r), P(cx+r, cy+r)], fill=hex_rgb(fill) + (255,))
            tip = cy + r * 1.55
            pts = []
            for i in range(21):  # right bezier (cx+r,cy)->(cx,tip)
                t = i / 20
                bx = (1-t)**3*(cx+r) + 3*(1-t)**2*t*(cx+r) + 3*(1-t)*t*t*(cx+r*0.38) + t**3*cx
                by = (1-t)**3*cy + 3*(1-t)**2*t*(cy+r*0.85) + 3*(1-t)*t*t*(cy+r*1.18) + t**3*tip
                pts.append(P(bx, by))
            for i in range(20, -1, -1):
                t = i / 20
                bx = (1-t)**3*(cx-r) + 3*(1-t)**2*t*(cx-r) + 3*(1-t)*t*t*(cx-r*0.38) + t**3*cx
                by = (1-t)**3*cy + 3*(1-t)**2*t*(cy+r*0.85) + 3*(1-t)*t*t*(cy+r*1.18) + t**3*tip
                pts.append(P(bx, by))
            d.polygon(pts, fill=hex_rgb(fill) + (255,))
        img.alpha_composite(layer)
    if rounded is not None:
        mask = Image.new("L", (S, S), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, S, S], radius=rounded*k, fill=255)
        img.putalpha(mask)
    return img.resize((size, size), Image.LANCZOS)

# ---------- emit everything ----------
def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh: fh.write(text)
    print("wrote", os.path.relpath(path, ROOT))

DENSITIES = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
icons = {}
for key, (ar, en, fg_fn) in VARIANTS.items():
    bg, fg = background(), fg_fn()
    full = bg + fg
    write(f"{ROOT}/svg/ic_launcher_{key}.svg", svg_doc(full, f"TRIPSO {en}"))
    write(f"{ROOT}/svg/ic_launcher_{key}_foreground.svg", svg_doc(fg, f"TRIPSO {en} foreground"))
    write(f"{ROOT}/svg/ic_launcher_{key}_background.svg", svg_doc(bg, f"TRIPSO {en} background"))
    write(f"{ROOT}/android/drawable/ic_launcher_{key}_foreground.xml",
          vector_doc(fg, f"TRIPSO {en} adaptive foreground - original almasar artwork"))
    write(f"{ROOT}/android/drawable/ic_launcher_{key}_background.xml",
          vector_doc(bg, f"TRIPSO {en} adaptive background - navy/cobalt, sunny ring"))
    write(f"{ROOT}/android/mipmap-anydpi-v26/ic_launcher_{key}.xml",
          '<?xml version="1.0" encoding="utf-8"?>\n'
          f'<!-- TRIPSO {en} adaptive icon -->\n'
          '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
          f'    <background android:drawable="@drawable/ic_launcher_{key}_background" />\n'
          f'    <foreground android:drawable="@drawable/ic_launcher_{key}_foreground" />\n'
          '</adaptive-icon>\n')
    write(f"{ROOT}/android/mipmap/ic_launcher_{key}.xml",
          '<?xml version="1.0" encoding="utf-8"?>\n'
          f'<!-- TRIPSO {en} legacy (pre-API 26) icon: same layers, unmasked -->\n'
          '<layer-list xmlns:android="http://schemas.android.com/apk/res/android">\n'
          f'    <item android:drawable="@drawable/ic_launcher_{key}_background" />\n'
          f'    <item android:drawable="@drawable/ic_launcher_{key}_foreground" />\n'
          '</layer-list>\n')
    img = render(full, 1024)
    icons[key] = img
    img.save(f"{ROOT}/ios/AppIcon-{key}-1024.png")
    img.resize((180, 180), Image.LANCZOS).save(f"{ROOT}/ios/AppIcon-{key}-180.png")
    img.resize((120, 120), Image.LANCZOS).save(f"{ROOT}/ios/AppIcon-{key}-120.png")
    for dens, px in DENSITIES.items():
        d = f"{ROOT}/res/mipmap-{dens}"
        os.makedirs(d, exist_ok=True)
        render(full, px * 4, rounded=12).resize((px, px), Image.LANCZOS).save(
            f"{d}/ic_launcher_{key}.png")
    print("rendered", key)

orig = render(original_scene(), 1024)
icons["original"] = orig
write(f"{ROOT}/svg/ic_launcher_original_reference.svg",
      svg_doc(original_scene(), "TRIPSO original appmark (reference recreation)"))

# ---------- contact sheet ----------
order = [("original", "الأصلية", "Original"), ("ramadan", "رمضان", "Ramadan"),
         ("eid_fitr", "عيد الفطر", "Eid al-Fitr"), ("eid_adha", "عيد الأضحى", "Eid al-Adha")]
W, H = 1680, 760
sheet = Image.new("RGB", (W, H), (238, 243, 255))
d = ImageDraw.Draw(sheet)
fb = "/usr/share/fonts/truetype/noto/NotoSansArabic-Bold.ttf"
fe = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
title_f = ImageFont.truetype(fb, 44)
ar_f = ImageFont.truetype(fb, 40)
en_f = ImageFont.truetype(fe, 30)
small_f = ImageFont.truetype(fe, 24)
d.text((W/2, 46), "أيقونات موسمية «المسار»", font=title_f, fill=hex_rgb(NAVY),
       anchor="mm", direction="rtl", language="ar")
for i, (key, ar, en) in enumerate(order):
    cx = 210 + i * 420
    big = icons[key].resize((300, 300), Image.LANCZOS)
    # rounded-corner mask like a launcher, over white card
    card = Image.new("RGBA", (324, 324), (255, 255, 255, 255))
    mask = Image.new("L", (300, 300), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, 300, 300], radius=66, fill=255)
    big.putalpha(mask)
    card.alpha_composite(big, (12, 12))
    sheet.paste(card, (cx - 162, 110), card)
    d.text((cx, 478), ar, font=ar_f, fill=hex_rgb(NAVY), anchor="mm",
           direction="rtl", language="ar")
    d.text((cx, 522), en, font=en_f, fill=hex_rgb(COBALT_DEEP), anchor="mm")
    # true 48px + 48px shown x3 nearest-neighbour to judge pixels honestly
    s48 = icons[key].resize((48, 48), Image.LANCZOS)
    m48 = Image.new("L", (48, 48), 0)
    ImageDraw.Draw(m48).rounded_rectangle([0, 0, 48, 48], radius=11, fill=255)
    s48.putalpha(m48)
    sheet.paste(s48, (cx - 110, 580), s48)
    sheet.paste(s48.resize((144, 144), Image.NEAREST), (cx - 30, 560),
                s48.resize((144, 144), Image.NEAREST))
    d.text((cx - 86, 648), "48px", font=small_f, fill=hex_rgb(NAVY), anchor="mm")
    d.text((cx + 42, 724), "48px x3 pixels", font=small_f, fill=hex_rgb(NAVY), anchor="mm")
sheet.save(f"{ROOT}/preview/contact-sheet.png")
print("contact sheet done")
