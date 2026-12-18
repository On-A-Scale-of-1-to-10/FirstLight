#!/usr/bin/env python3
"""Generates the pixel-art sprites for flies, nymphs and adult insects.

Each sprite is painted as smooth vector art with cairo at 8x resolution, then
box-downsampled to the game's pixel grid with a hard alpha threshold. That keeps
crisp pixel edges but gives shading, tapering, fibers and translucent wings that
would be painful to hand-place pixel by pixel.

    pip install cairocffi numpy pillow
    python3 tools/make_sprites.py            # writes assets/sprites/*.png
    python3 tools/make_sprites.py --sheet    # also writes a contact sheet
"""
import math
import os
import random
import sys

import cairocffi as cairo
import numpy as np
from PIL import Image

SS = 8
HI = 1          # >1: close-up flies for the vise and the tying books, at HI px per unit
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites")


# ----------------------------------------------------------------- helpers
def rgb(h):
    if isinstance(h, tuple):
        return h
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def mix(a, b, t):
    a, b = rgb(a), rgb(b)
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def dark(c, t=0.35):
    return mix(c, (0, 0, 0), t)


def light(c, t=0.35):
    return mix(c, (1, 1, 1), t)


class Canvas:
    def __init__(self, w, h, seed=1):
        self.w, self.h = w * HI, h * HI
        self.ss = SS if HI == 1 else 4
        self.surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, self.w * self.ss, self.h * self.ss)
        self.c = cairo.Context(self.surf)
        self.c.scale(self.ss * HI, self.ss * HI)
        if HI > 1:
            # finer strokes at close range: hackle and tail fibers stay thread-thin
            raw = self.c.set_line_width
            self.c.set_line_width = lambda w: raw(w * 0.55)
        self.c.set_line_cap(cairo.LINE_CAP_ROUND)
        self.c.set_line_join(cairo.LINE_JOIN_ROUND)
        self.r = random.Random(seed)

    # primitives -----------------------------------------------------------
    def col(self, c, a=1.0):
        c = rgb(c)
        self.c.set_source_rgba(c[0], c[1], c[2], a)

    def line(self, x0, y0, x1, y1, c, w=1.0, a=1.0):
        self.col(c, a)
        self.c.set_line_width(w)
        self.c.move_to(x0, y0)
        self.c.line_to(x1, y1)
        self.c.stroke()

    def curve(self, pts, c, w=1.0, a=1.0):
        self.col(c, a)
        self.c.set_line_width(w)
        self.c.move_to(*pts[0])
        if len(pts) == 3:
            self.c.curve_to(pts[1][0], pts[1][1], pts[1][0], pts[1][1], pts[2][0], pts[2][1])
        else:
            for p in pts[1:]:
                self.c.line_to(*p)
        self.c.stroke()

    def ellipse(self, x, y, rx, ry, c, a=1.0, grad=None, stroke=None, sw=0.7):
        self.c.save()
        self.c.translate(x, y)
        self.c.scale(max(rx, 0.01), max(ry, 0.01))
        self.c.arc(0, 0, 1, 0, math.tau)
        self.c.restore()
        if grad:
            g = cairo.LinearGradient(x, y - ry, x, y + ry)
            g.add_color_stop_rgba(0, *rgb(grad[0]), a)
            g.add_color_stop_rgba(1, *rgb(grad[1]), a)
            self.c.set_source(g)
        else:
            self.col(c, a)
        if stroke:
            self.c.fill_preserve()
            self.col(stroke)
            self.c.set_line_width(sw)
            self.c.stroke()
        else:
            self.c.fill()

    def poly(self, pts, c, a=1.0, grad=None, stroke=None, sw=0.7):
        self.c.move_to(*pts[0])
        for p in pts[1:]:
            self.c.line_to(*p)
        self.c.close_path()
        if grad:
            ys = [p[1] for p in pts]
            g = cairo.LinearGradient(0, min(ys), 0, max(ys))
            g.add_color_stop_rgba(0, *rgb(grad[0]), a)
            g.add_color_stop_rgba(1, *rgb(grad[1]), a)
            self.c.set_source(g)
        else:
            self.col(c, a)
        if stroke:
            self.c.fill_preserve()
            self.col(stroke)
            self.c.set_line_width(sw)
            self.c.stroke()
        else:
            self.c.fill()

    def bead(self, x, y, r, c):
        g = cairo.RadialGradient(x - r * 0.35, y - r * 0.4, r * 0.1, x, y, r)
        g.add_color_stop_rgb(0, *light(c, 0.6))
        g.add_color_stop_rgb(0.5, *rgb(c))
        g.add_color_stop_rgb(1, *dark(c, 0.45))
        self.c.arc(x, y, r, 0, math.tau)
        self.c.set_source(g)
        self.c.fill()
        self.ellipse(x - r * 0.35, y - r * 0.4, r * 0.28, r * 0.22, (1, 1, 1), 0.9)

    # compound shapes ------------------------------------------------------
    def body(self, x0, x1, y, r0, r1, c, seg=0, seg_c=None, fuzz=0.0, bulge=0.0, stroke=True):
        """A tapered, cylinder-shaded body along a horizontal axis."""
        n = 16
        top, bot = [], []
        for i in range(n + 1):
            t = i / n
            r = r0 + (r1 - r0) * t + bulge * math.sin(t * math.pi)
            x = x0 + (x1 - x0) * t
            top.append((x, y - r))
            bot.append((x, y + r))
        pts = top + bot[::-1]
        self.poly(pts, c, grad=(light(c, 0.35), dark(c, 0.35)), stroke=dark(c, 0.55) if stroke else None, sw=0.6)
        if seg:
            for i in range(1, seg):
                t = i / seg
                x = x0 + (x1 - x0) * t
                r = r0 + (r1 - r0) * t + bulge * math.sin(t * math.pi)
                self.line(x, y - r + 0.2, x - 0.3, y + r - 0.2, seg_c or dark(c, 0.4), 0.55, 0.85)
        if fuzz:
            for i in range(int((x1 - x0) * (2.5 if HI == 1 else 7.0))):
                t = self.r.random()
                x = x0 + (x1 - x0) * t
                r = r0 + (r1 - r0) * t + bulge * math.sin(t * math.pi)
                side = self.r.choice((-1, 1))
                self.line(x, y + side * r * 0.8, x + self.r.uniform(-0.6, 0.6), y + side * (r + self.r.uniform(0.3, fuzz)),
                          mix(c, self.r.choice([(0, 0, 0), (1, 1, 1)]), 0.25), 0.5, 0.9)

    def fibers(self, x, y, n, ang, spread, lmin, lmax, colors, w=0.55, droop=0.0, a=1.0):
        if HI > 1:
            n = int(n * 2.4) + 1
        for i in range(n):
            th = math.radians(ang + self.r.uniform(-spread, spread))
            L = self.r.uniform(lmin, lmax)
            ex, ey = x + math.cos(th) * L, y + math.sin(th) * L + droop * L * L / 40
            mx, my = x + math.cos(th) * L * 0.5, y + math.sin(th) * L * 0.5
            self.c.move_to(x, y)
            self.c.curve_to(mx, my, mx, my + droop * 0.5, ex, ey)
            self.col(self.r.choice(colors), a)
            self.c.set_line_width(w)
            self.c.stroke()

    def hook(self, x_eye, x_bend, y, gap):
        steel, shade = (0.46, 0.45, 0.48), (0.16, 0.15, 0.17)
        for c, w in ((shade, 1.3), (steel, 0.7)):
            self.col(c)
            self.c.set_line_width(w)
            self.c.move_to(x_eye, y)
            self.c.line_to(x_bend, y)
            self.c.arc_negative(x_bend, y + gap / 2, gap / 2, -math.pi / 2, math.pi / 2)
            self.c.line_to(x_bend + gap * 0.9, y + gap * 0.55)
            self.c.stroke()
            self.c.arc(x_eye + 0.9, y - 0.2, 0.9, 0, math.tau)
            self.c.stroke()
        self.line(x_bend + 1, y - 0.25, x_eye - 1, y - 0.25, (0.80, 0.80, 0.84), 0.3, 0.7)

    # output ---------------------------------------------------------------
    def pixels(self, thresh=0.42):
        self.surf.flush()
        stride = self.surf.get_stride()
        buf = np.frombuffer(self.surf.get_data(), np.uint8).reshape(self.h * self.ss, stride // 4, 4)[:, : self.w * self.ss]
        f = buf.astype(np.float32) / 255.0
        ss = self.ss
        blk = f.reshape(self.h, ss, self.w, ss, 4).mean(axis=(1, 3))
        a = blk[..., 3]
        col = blk[..., [2, 1, 0]] / np.maximum(a[..., None], 1e-6)
        out = np.zeros((self.h, self.w, 4), np.uint8)
        if HI > 1:
            # close-ups keep their soft edges and full color
            out[..., :3] = (np.clip(col, 0, 1) * 255).astype(np.uint8)
            out[..., 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8)
            return out
        col = np.clip(np.round(col * 64) / 64, 0, 1)
        out[..., :3] = (col * 255).astype(np.uint8)
        out[..., 3] = np.where(a > thresh, 255, 0)
        return out


def save(arr, name):
    Image.fromarray(arr, "RGBA").save(os.path.join(OUT, name + ".png"))


# ======================================================================= flies
SHANK = {20: 16, 18: 18, 16: 20, 14: 23, 12: 25, 10: 27, 8: 29, 6: 30, 4: 30}
GRIZZLY = [(0.12, 0.11, 0.12), (0.95, 0.94, 0.90), (0.55, 0.53, 0.52)]
BROWN_HACKLE = [(0.48, 0.30, 0.16), (0.62, 0.40, 0.22), (0.36, 0.22, 0.12)]
DUN = [(0.50, 0.50, 0.55), (0.62, 0.62, 0.66), (0.40, 0.40, 0.45)]
ELK = [(0.80, 0.68, 0.48), (0.68, 0.55, 0.36), (0.88, 0.78, 0.60), (0.45, 0.36, 0.26)]


def fly(f):
    W, H = 44, 36
    cv = Canvas(W, H, seed=hash(f["id"]) & 0xFFFF)
    tail_room = {"bugger": 15, "sculpin": 15, "cray": 11, "stone": 6}.get(f["kind"], 6)
    S = min(SHANK[f["hook"]], W - tail_room - 4)
    gap = S * 0.26 + 1.6
    xb = (W - S - tail_room) / 2 + tail_room
    xe = xb + S
    y = 17 if f["method"] != "dry" else 20
    body = rgb(f["body"])
    k = f["kind"]
    cv.hook(xe, xb, y, gap)

    if k in ("para", "compara"):
        tail = f.get("tail", DUN)
        if k == "compara":
            cv.fibers(xb, y - 0.3, 3, 195, 6, S * 0.5, S * 0.6, tail, 0.5)
            cv.fibers(xb, y + 0.3, 3, 165, 6, S * 0.5, S * 0.6, tail, 0.5)
            if f.get("shuck"):
                cv.fibers(xb, y, 8, 180, 10, S * 0.35, S * 0.55, [(0.75, 0.50, 0.25), (0.85, 0.62, 0.35)], 0.6, a=0.85)
        else:
            cv.fibers(xb, y - 0.4, 9, 180, 7, S * 0.5, S * 0.62, tail, 0.45)
        if f.get("quill"):
            cv.body(xb, xb + S * 0.68, y - 0.6, 0.9, 1.5, body, seg=7, seg_c=light(body, 0.45))
        else:
            cv.body(xb, xb + S * 0.68, y - 0.6, 0.8, 1.6, body, fuzz=0.6)
        cv.body(xb + S * 0.62, xb + S * 0.92, y - 0.6, 1.6, 1.3, dark(body, 0.15), fuzz=0.7)
        px = xb + S * 0.74
        if k == "para":
            post = rgb(f["post"])
            for i in range(9):
                dx = cv.r.uniform(-1.1, 1.1)
                cv.line(px + dx * 0.5, y - 1.5, px + dx * 1.3, y - 1.5 - S * 0.4 - cv.r.uniform(0, 1.2), mix(post, (0.7, 0.7, 0.75), cv.r.random() * 0.4), 0.65)
            hack = f.get("hackle", GRIZZLY)
            for i in range(44):
                side = -1 if i % 2 else 1
                L = cv.r.uniform(S * 0.22, S * 0.42)
                yy = y - 2.6 - cv.r.uniform(-0.6, 0.6)
                cv.line(px, yy, px + side * L, yy + cv.r.uniform(-0.2, 1.8), cv.r.choice(hack), 0.6)
        else:
            wing = f.get("wing", ELK)
            for i in range(26):
                th = math.radians(cv.r.uniform(-160, -25))
                L = cv.r.uniform(S * 0.5, S * 0.68)
                cv.line(px, y - 1.6, px + math.cos(th) * L * 0.7, y - 1.6 + math.sin(th) * L, cv.r.choice(wing), 0.5)
        cv.ellipse(xe - 0.6, y - 0.4, 1.1, 1.0, (0.15, 0.12, 0.10))

    elif k == "caddis":
        cv.body(xb, xb + S * 0.85, y - 0.5, 1.0, 1.7, body, fuzz=0.5)
        for i in range(10):
            x = xb + 1 + i * S * 0.08
            cv.line(x, y - 1.2, x + 0.4, y - 3.2 - cv.r.random(), cv.r.choice(BROWN_HACKLE), 0.5)
            cv.line(x, y + 0.2, x + 0.4, y + 2.4 + cv.r.random(), cv.r.choice(BROWN_HACKLE), 0.5)
        hx = xb + S * 0.86
        for i in range(22):
            yy = y - 1.8 - cv.r.uniform(0, 2.2)
            cv.line(hx, yy + 1.2, xb - S * 0.12 - cv.r.uniform(0, 2.5), yy - cv.r.uniform(-0.5, 0.8), cv.r.choice(ELK), 0.55)
        for i in range(6):
            cv.line(hx + 0.5, y - 1.5, hx + 1.4, y - 3.6 - cv.r.random() * 1.2, (0.78, 0.66, 0.46), 0.6)

    elif k == "stimi":
        cv.fibers(xb, y - 0.5, 7, 185, 8, S * 0.25, S * 0.35, ELK, 0.55)
        cv.body(xb, xb + S * 0.62, y - 0.6, 1.2, 1.8, body, seg=6, seg_c=dark(body, 0.25), fuzz=0.4)
        for i in range(8):
            x = xb + 1 + i * S * 0.075
            cv.line(x, y - 1.6, x + 0.5, y - 3.6 - cv.r.random(), cv.r.choice(GRIZZLY), 0.45)
            cv.line(x, y + 0.6, x + 0.5, y + 2.6 + cv.r.random(), cv.r.choice(GRIZZLY), 0.45)
        for i in range(22):
            yy = y - 2.2 - cv.r.uniform(0, 2.4)
            cv.line(xb + S * 0.66, yy + 1.0, xb - S * 0.05 - cv.r.uniform(0, 3), yy - cv.r.uniform(-0.3, 1.0), cv.r.choice(ELK), 0.55)
        cv.body(xb + S * 0.6, xb + S * 0.92, y - 0.6, 1.8, 1.6, (0.95, 0.42, 0.12), fuzz=0.5)
        for i in range(18):
            th = math.radians(cv.r.uniform(-120, 120) + 90)
            cv.line(xb + S * 0.78, y - 0.6, xb + S * 0.78 + math.cos(th) * 3.6, y - 0.6 + math.sin(th) * 4.5, cv.r.choice(GRIZZLY), 0.45)

    elif k == "chubby":
        x0, x1 = xb - 3, xe + 1
        cv.poly([(x0 + 2, y - 6), (x1 - 2, y - 6), (x1, y - 4.5), (x1 - 1, y - 2), (x0 + 1, y - 2), (x0, y - 4)], body,
                grad=(light(body, 0.25), dark(body, 0.2)), stroke=dark(body, 0.5))
        cv.poly([(x0 + 1, y - 2), (x1 - 1, y - 2), (x1 - 2, y - 0.6), (x0 + 2, y - 0.6)], (0.12, 0.10, 0.10), stroke=(0.05, 0.05, 0.05))
        for i in range(1, 5):
            x = x0 + (x1 - x0) * i / 5
            cv.line(x, y - 6, x, y - 2, dark(body, 0.4), 0.5)
        cv.body(xb + 2, xe - 2, y + 0.6, 1.4, 1.4, (0.85, 0.55, 0.30), fuzz=0.6)
        for i in range(10):
            cv.line(xb + S * 0.45 + cv.r.uniform(-1, 1), y - 6, xb + S * 0.2 + cv.r.uniform(-1, 1), y - 12 - cv.r.uniform(0, 2), (0.96, 0.96, 0.98), 0.6)
        for lx, ang in ((xb + 2, 200), (xb + S * 0.5, 120), (xe - 2, 60), (xb + 2, 150), (xe - 2, 20)):
            L = 9
            th = math.radians(ang)
            for j in range(4):
                t0, t1 = j / 4, (j + 1) / 4
                cv.line(lx + math.cos(th) * L * t0, y - 1 + math.sin(th) * L * t0, lx + math.cos(th) * L * t1,
                        y - 1 + math.sin(th) * L * t1, (0.95, 0.75, 0.25) if j % 2 else (0.12, 0.12, 0.12), 0.65)

    elif k == "gnat":
        cv.body(xb, xe - 1, y - 0.5, 1.0, 1.3, (0.20, 0.30, 0.20), seg=6, seg_c=(0.55, 0.55, 0.25), fuzz=0.3)
        for i in range(12):
            x = xb + 0.5 + i * S * 0.075
            cv.line(x, y - 1.2, x + 0.4, y - 3.4, cv.r.choice(GRIZZLY), 0.45)
            cv.line(x, y + 0.2, x + 0.4, y + 2.3, cv.r.choice(GRIZZLY), 0.45)

    elif k == "nymph":
        tail = f.get("tail", [dark(body, 0.15), light(body, 0.15)])
        cv.fibers(xb, y, 5, 180, 8, S * 0.3, S * 0.42, tail, 0.5)
        cv.body(xb, xb + S * 0.6, y, 0.7, 1.4, body, seg=6, seg_c=f.get("rib", (0.85, 0.55, 0.25)), fuzz=f.get("fuzz", 0.0))
        thorax = f.get("thorax", dark(body, 0.2))
        cv.body(xb + S * 0.55, xb + S * 0.85, y, 1.6, 1.8, thorax, fuzz=f.get("fuzz", 0.3) + 0.2)
        cv.poly([(xb + S * 0.55, y - 1.6), (xb + S * 0.86, y - 2.1), (xb + S * 0.86, y - 0.9), (xb + S * 0.55, y - 0.9)],
                (0.10, 0.09, 0.09), grad=((0.38, 0.32, 0.28), (0.08, 0.07, 0.07)))
        if f.get("hot"):
            cv.body(xb + S * 0.84, xb + S * 0.92, y, 1.5, 1.5, f["hot"], stroke=False)
        cv.bead(xe - 0.5, y, 1.5 + S * 0.05, f["post"])

    elif k == "larva":
        pts = []
        for i in range(13):
            t = i / 12
            pts.append((xb - 1 + (S + 0.5) * t, y + 1.4 + math.sin(t * math.pi) * 2.2))
        for i, (px, py) in enumerate(pts[:-2]):
            r = 1.6 + math.sin(i / 11 * math.pi) * 0.3
            cv.ellipse(px, py, 1.4, r, body, grad=(light(body, 0.3), dark(body, 0.3)))
            cv.line(px + 0.7, py - r + 0.3, px + 0.7, py + r - 0.3, dark(body, 0.35), 0.45)
        cv.ellipse(pts[-2][0] + 0.5, pts[-2][1] - 0.4, 1.7, 1.6, f["post"], grad=((0.40, 0.30, 0.22), (0.12, 0.09, 0.07)))
        for i in range(3):
            cv.line(pts[-3][0] - i, pts[-3][1] + 1.2, pts[-3][0] - i - 0.4, pts[-3][1] + 2.6, (0.22, 0.17, 0.12), 0.45)

    elif k == "stone":
        tails = f.get("legc", [dark(body, 0.2)])
        cv.line(xb + 0.5, y, xb - S * 0.22, y - 2.8, tails[0], 0.7)
        cv.line(xb + 0.5, y, xb - S * 0.22, y + 2.8, tails[0], 0.7)
        cv.body(xb, xb + S * 0.6, y, 1.4, 2.3, body, seg=8, seg_c=f.get("rib", dark(body, 0.45)), fuzz=f.get("fuzz", 0.0))
        for j in range(2):
            x = xb + S * (0.6 + j * 0.15)
            cv.ellipse(x + 1.6, y - 1.1, 2.0, 1.4, dark(body, 0.35), grad=(dark(body, 0.15), dark(body, 0.55)))
        cv.body(xb + S * 0.58, xb + S * 0.9, y, 2.4, 2.0, body, fuzz=f.get("fuzz", 0.0))
        legs = f.get("legc", [(0.25, 0.20, 0.16)])
        for j, ang in enumerate((150, 120, 60, 210, 240, 300)):
            lx = xb + S * (0.62 + (j % 3) * 0.1)
            th = math.radians(ang)
            L = S * (0.32 if f.get("rubber") else 0.22)
            ex, ey = lx + math.cos(th) * L, y + math.sin(th) * L
            if f.get("rubber"):
                for q in range(5):
                    a0, a1 = q / 5, (q + 1) / 5
                    cv.line(lx + (ex - lx) * a0, y + (ey - y) * a0, lx + (ex - lx) * a1, y + (ey - y) * a1, legs[q % len(legs)], 0.65)
            else:
                cv.line(lx, y, (lx + ex) / 2, (y + ey) / 2 - 0.6, legs[0], 0.8)
                cv.line((lx + ex) / 2, (y + ey) / 2 - 0.6, ex, ey, legs[0], 0.55)
        if f.get("rubber"):
            for ang in (200, 160):
                th = math.radians(ang)
                for q in range(5):
                    a0, a1 = q / 5, (q + 1) / 5
                    L = S * 0.45
                    cv.line(xb + math.cos(th) * L * a0, y + math.sin(th) * L * a0, xb + math.cos(th) * L * a1, y + math.sin(th) * L * a1, legs[q % len(legs)], 0.65)
        cv.bead(xe - 0.5, y, 1.6 + S * 0.04, f["post"])

    elif k == "midge":
        cv.body(xb + 1, xe - 1, y + 0.3, 0.7, 1.0, body, seg=8, seg_c=(0.88, 0.88, 0.94))
        cv.bead(xe - 0.4, y, 1.4, f["post"])

    elif k == "bugger":
        for i in range(30):
            yy = y - 1 + cv.r.uniform(-1.6, 1.4)
            L = cv.r.uniform(S * 0.35, S * 0.5)
            c = cv.r.choice([dark(body, 0.1), dark(body, 0.35), light(body, 0.1)])
            cv.curve([(xb + 1, yy), (xb - L * 0.5, yy + cv.r.uniform(-2, 2)), (xb - L, yy + cv.r.uniform(-1.5, 2.5))], c, 0.6, 0.9)
        for i in range(3):
            cv.curve([(xb + 1, y - 0.5), (xb - S * 0.3, y - 1 + i), (xb - S * 0.6, y - 0.5 + i * 0.8)], (0.95, 0.80, 0.35), 0.35)
        cv.body(xb, xe - 2, y, 2.2, 2.6, body, fuzz=0.9)
        for i in range(14):
            x = xb + 1 + i * S * 0.065
            cv.line(x, y - 2.4, x + 0.8, y - 4.6 - cv.r.random(), (0.10, 0.10, 0.08), 0.5)
            cv.line(x, y + 2.2, x + 0.8, y + 4.4 + cv.r.random(), (0.10, 0.10, 0.08), 0.5)
        cv.bead(xe - 0.5, y, 1.8, f["post"])

    elif k == "sculpin":
        pts_top, pts_bot = [], []
        L = S * 0.75
        for i in range(11):
            t = i / 10
            x = xb + 1 - L * t
            wv = math.sin(t * 5.0) * 0.8 * t
            r = 1.8 * (1 - t) + 0.4
            pts_top.append((x, y - r + wv))
            pts_bot.append((x, y + r + wv))
        cv.poly(pts_top + pts_bot[::-1], body, grad=(light(body, 0.15), dark(body, 0.35)))
        for i in range(30):
            t = cv.r.random()
            cv.line(xb + 1 - L * t, y + cv.r.uniform(-1.5, 1.5) * (1 - t), xb + 1 - L * t - 1.2, y + cv.r.uniform(-2, 2) * (1 - t),
                    cv.r.choice([dark(body, 0.4), light(body, 0.2)]), 0.4, 0.9)
        cv.body(xb, xb + S * 0.45, y, 1.8, 2.2, body, fuzz=0.6)
        for side in (-1, 1):
            for i in range(7):
                th = math.radians(150 + i * 10) if side < 0 else math.radians(210 - i * 10)
                cv.line(xb + S * 0.5, y + side * 1.5, xb + S * 0.5 + math.cos(th) * 5, y + side * 1.5 + math.sin(th) * 5 * side * -1,
                        (0.25, 0.20, 0.14) if i % 2 else (0.55, 0.48, 0.32), 0.55)
        cx = xb + S * 0.72
        for i in range(140):
            a = cv.r.uniform(0, math.tau)
            rr = math.sqrt(cv.r.random())
            c = cv.r.choice([body, dark(body, 0.4), light(body, 0.25), (0.20, 0.18, 0.12)])
            cv.ellipse(cx + math.cos(a) * rr * 5.2, y - 0.6 + math.sin(a) * rr * 4.3, 0.55, 0.55, c)
        cv.ellipse(cx + 2.5, y - 1.8, 1.1, 1.1, (0.95, 0.85, 0.25), stroke=(0.15, 0.12, 0.05), sw=0.4)
        cv.ellipse(cx + 2.8, y - 1.8, 0.45, 0.45, (0.05, 0.05, 0.05))

    elif k == "cray":
        for side in (-1, 1):
            cv.poly([(xb + 1, y + side * 0.8), (xb - 4, y + side * 3.6), (xb - 9, y + side * 4.2), (xb - 10, y + side * 2.8),
                     (xb - 5, y + side * 1.5)], body, grad=(light(body, 0.2), dark(body, 0.35)), stroke=dark(body, 0.55), sw=0.5)
            cv.line(xb - 9, y + side * 4.0, xb - 11, y + side * 3.0, (0.95, 0.55, 0.25), 0.7)
        cv.body(xb, xe - 2, y, 2.2, 1.6, body, seg=6, seg_c=dark(body, 0.45))
        cv.poly([(xe - 2.5, y - 1.5), (xe + 1.5, y - 3.4), (xe + 1.5, y + 3.4), (xe - 2.5, y + 1.5)], dark(body, 0.1),
                grad=(light(body, 0.1), dark(body, 0.35)), stroke=dark(body, 0.55), sw=0.5)
        for i in range(4):
            x = xb + 2 + i * S * 0.13
            cv.line(x, y + 1.8, x - 1.4, y + 4.2, f["post"], 0.5)
        cv.ellipse(xb + 1.2, y - 1.6, 0.6, 0.6, (0.05, 0.05, 0.05))
        cv.ellipse(xb + 1.2, y + 1.6, 0.6, 0.6, (0.05, 0.05, 0.05))

    return cv.pixels()


FLIES = [
    dict(id="adams", hook=14, method="dry", kind="para", body="#73706f", post="#f2f2f2", hackle=GRIZZLY + BROWN_HACKLE,
         tail=GRIZZLY[:2] + BROWN_HACKLE[:1]),
    dict(id="bwo_dry", hook=20, method="dry", kind="para", body="#6f7540", post="#8a8c99", hackle=DUN),
    dict(id="sulphur_dry", hook=16, method="dry", kind="compara", body="#f2b33a", post="#d8cfa0", wing=[(0.88, 0.85, 0.70), (0.78, 0.74, 0.58), (0.94, 0.92, 0.82)]),
    dict(id="red_quill", hook=14, method="dry", kind="para", body="#9a5a4a", post="#8c8c96", hackle=DUN + BROWN_HACKLE[:1], quill=True),
    dict(id="pmd_dry", hook=16, method="dry", kind="compara", body="#cfc47a", post="#c9c9c4", shuck=True,
         wing=[(0.80, 0.80, 0.78), (0.70, 0.70, 0.72), (0.88, 0.88, 0.86)]),
    dict(id="ehc", hook=16, method="dry", kind="caddis", body="#6a5c40", post="#c7a875"),
    dict(id="stimi", hook=10, method="dry", kind="stimi", body="#f2c43f", post="#c7a875"),
    dict(id="chubby", hook=8, method="dry", kind="chubby", body="#ef7a2e", post="#f2f2f2"),
    dict(id="gnat", hook=20, method="dry", kind="gnat", body="#33503a", post="#999999"),
    dict(id="pt", hook=18, method="nymph", kind="nymph", body="#7a4528", post="#d9ae40", tail=[(0.48, 0.28, 0.16), (0.62, 0.38, 0.22)],
         thorax=(0.16, 0.24, 0.18), rib=(0.92, 0.58, 0.30)),
    dict(id="hares_ear", hook=14, method="nymph", kind="nymph", body="#8c7352", post="#d9ae40", tail=[(0.42, 0.33, 0.24), (0.55, 0.45, 0.32)],
         rib=(0.88, 0.75, 0.40), fuzz=0.9, thorax=(0.38, 0.30, 0.22)),
    dict(id="frenchie", hook=16, method="nymph", kind="nymph", body="#8a5a33", post="#c9cbd1", tail=[(0.70, 0.62, 0.50), (0.35, 0.30, 0.25)],
         rib=(0.92, 0.58, 0.30), hot=(0.98, 0.42, 0.62), thorax=(0.98, 0.42, 0.62)),
    dict(id="rockworm", hook=14, method="nymph", kind="larva", body="#6fcc4f", post="#3a2a1c"),
    dict(id="golden_n", hook=10, method="nymph", kind="stone", body="#b8863a", post="#d9ae40", rib=(0.45, 0.30, 0.15), legc=[(0.55, 0.40, 0.20)]),
    dict(id="rubberlegs", hook=8, method="nymph", kind="stone", body="#2c2420", post="#d9ae40", rubber=True, fuzz=0.8,
         legc=[(0.85, 0.62, 0.25), (0.10, 0.10, 0.10)], rib=(0.45, 0.32, 0.20)),
    dict(id="zebra", hook=20, method="nymph", kind="midge", body="#151518", post="#c9cbd1"),
    dict(id="bugger", hook=8, method="streamer", kind="bugger", body="#5a6630", post="#d9ae40"),
    dict(id="sculpin_f", hook=4, method="streamer", kind="sculpin", body="#7a6b44", post="#3c3222"),
    dict(id="cray_f", hook=6, method="streamer", kind="cray", body="#a8613a", post="#5a3420"),
]


# ============================================================ rock critters
BUGS = {
    "bwo": dict(order="mayfly", size=1, col="#6b6638", pat="#3a3520"),
    "sulphur": dict(order="mayfly", size=1, col="#8c5e32", pat="#4e3018"),
    "hendrickson": dict(order="mayfly", size=2, col="#5c3e28", pat="#2e1e12", flat=True),
    "pmd": dict(order="mayfly", size=1, col="#715734", pat="#3c2c1a"),
    "caddis": dict(order="caddis", size=2, col="#6fcc4f", pat="#3a7a2a"),
    "golden_stone": dict(order="stone", size=3, col="#b88a3e", pat="#5a3a18"),
    "salmonfly": dict(order="stone", size=4, col="#2c2420", pat="#120e0c", tint="#c2602a"),
    "midge": dict(order="midge", size=0, col="#b02424", pat="#6a1010"),
    "sculpin": dict(order="fish", size=3, col="#776a46", pat="#3a3020"),
    "crayfish": dict(order="crust", size=3, col="#9c5a36", pat="#4e2a18"),
}


def leg(cv, x, y, ang, L, c, w=0.75, knee=0.55, bend=25):
    th = math.radians(ang)
    kx, ky = x + math.cos(th) * L * knee, y + math.sin(th) * L * knee
    th2 = th + math.radians(bend if math.sin(th) > 0 else -bend)
    ex, ey = kx + math.cos(th2) * L * (1 - knee), ky + math.sin(th2) * L * (1 - knee)
    cv.line(x, y, kx, ky, c, w)
    cv.line(kx, ky, ex, ey, c, w * 0.7)


def mayfly_nymph(b, frame):
    big = b["size"] >= 2
    W, H = (40, 24) if big else (34, 20)
    cv = Canvas(W, H, seed=7)
    c, p = rgb(b["col"]), rgb(b["pat"])
    y = H / 2
    L = 24 if big else 19
    x0 = (W - L) / 2 + 3
    x1 = x0 + L
    wig = 1.5 if frame else -1.5
    for dy in (-1.6, 0, 1.6):
        cv.curve([(x0 + 1, y), (x0 - 3, y + dy * 1.2), (x0 - 7, y + dy * 2.2 + wig * 0.3)], dark(c, 0.15), 0.6)
    ab = L * 0.5
    for i in range(7):
        t = i / 6
        x = x0 + ab * t
        r = 1.2 + 1.3 * t + (0.7 if b.get("flat") else 0)
        cv.ellipse(x + 1.6, y, 2.0, r, c, grad=(light(c, 0.25), dark(c, 0.35)), stroke=dark(c, 0.55), sw=0.4)
        cv.ellipse(x + 1.4, y, 0.9, r * 0.45, p, 0.6)
        for side in (-1, 1):
            cv.ellipse(x + 1.5, y + side * (r + 0.9), 0.9, 0.7, light(c, 0.35), 0.75)
    tx = x0 + ab + 1
    tw = 3.2 + (0.8 if b.get("flat") else 0)
    cv.ellipse(tx + 3, y, 4.0, tw, c, grad=(light(c, 0.2), dark(c, 0.35)), stroke=dark(c, 0.55), sw=0.4)
    for side in (-1, 1):
        cv.ellipse(tx + 1.8, y + side * 1.4, 2.6, 1.3, dark(c, 0.45), grad=(dark(c, 0.25), dark(c, 0.6)))
    for i, (lx, ang) in enumerate(((tx + 1, 115), (tx + 3, 95), (tx + 5, 65))):
        a = ang + (8 if (i + frame) % 2 else -8)
        leg(cv, lx, y + tw * 0.6, a, 6 if big else 5, dark(c, 0.25))
        leg(cv, lx, y - tw * 0.6, -a, 6 if big else 5, dark(c, 0.25))
    hx = tx + 7.5
    hw = 2.6 + (1.0 if b.get("flat") else 0)
    cv.ellipse(hx, y, 2.2, hw, c, grad=(light(c, 0.15), dark(c, 0.35)), stroke=dark(c, 0.55), sw=0.4)
    cv.ellipse(hx + 0.4, y - hw * 0.6, 0.8, 0.8, (0.05, 0.05, 0.05))
    cv.ellipse(hx + 0.4, y + hw * 0.6, 0.8, 0.8, (0.05, 0.05, 0.05))
    cv.line(hx + 1.6, y - 0.8, hx + 5, y - 2.6, dark(c, 0.3), 0.4)
    cv.line(hx + 1.6, y + 0.8, hx + 5, y + 2.6, dark(c, 0.3), 0.4)
    return cv.pixels()


def stone_nymph(b, frame):
    huge = b["size"] >= 4
    W, H = (52, 28) if huge else (46, 26)
    cv = Canvas(W, H, seed=11)
    c, p = rgb(b["col"]), rgb(b["pat"])
    y = H / 2
    L = 36 if huge else 31
    x0 = (W - L) / 2 + 2
    cv.curve([(x0 + 1, y - 0.5), (x0 - 2, y - 2), (x0 - 5, y - 4.5)], dark(c, 0.1), 0.8)
    cv.curve([(x0 + 1, y + 0.5), (x0 - 2, y + 2), (x0 - 5, y + 4.5)], dark(c, 0.1), 0.8)
    ab = L * 0.48
    for i in range(10):
        t = i / 9
        x = x0 + ab * t
        r = 1.6 + 1.8 * t
        cv.ellipse(x + 1.3, y, 1.6, r, c, grad=(light(c, 0.2), dark(c, 0.3)), stroke=dark(c, 0.6), sw=0.35)
        cv.ellipse(x + 1.0, y, 0.6, r * 0.6, p, 0.8)
        if b.get("tint"):
            cv.line(x + 2.4, y - r + 0.4, x + 2.4, y + r - 0.4, b["tint"], 0.35, 0.6)
    tx = x0 + ab + 1
    for j in range(3):
        x = tx + j * 3.4
        cv.ellipse(x + 1.6, y, 2.0, 3.9 - j * 0.2, c, grad=(light(c, 0.15), dark(c, 0.35)), stroke=dark(c, 0.6), sw=0.35)
        if j > 0:
            for side in (-1, 1):
                cv.ellipse(x, y + side * 1.9, 2.1, 1.4, p, grad=(dark(c, 0.2), p))
        for side in (-1, 1):
            a = side * (100 - j * 30 + (10 if (j + frame) % 2 else -10))
            leg(cv, x + 1.5, y + side * 3.0, a, 8.5 if huge else 7.5, dark(c, 0.2), 1.0)
    hx = tx + 11.5
    cv.ellipse(hx, y, 2.6, 3.3, c, grad=(light(c, 0.15), dark(c, 0.35)), stroke=dark(c, 0.6), sw=0.35)
    cv.ellipse(hx - 0.4, y, 0.9, 1.4, p, 0.8)
    cv.ellipse(hx + 0.8, y - 2.0, 0.7, 0.7, (0.05, 0.05, 0.05))
    cv.ellipse(hx + 0.8, y + 2.0, 0.7, 0.7, (0.05, 0.05, 0.05))
    cv.curve([(hx + 2.2, y - 1), (hx + 5, y - 3), (hx + 8, y - 5 + (0.6 if frame else 0))], dark(c, 0.2), 0.45)
    cv.curve([(hx + 2.2, y + 1), (hx + 5, y + 3), (hx + 8, y + 5 - (0.6 if frame else 0))], dark(c, 0.2), 0.45)
    return cv.pixels()


def caddis_larva(b, frame, cased=False):
    W, H = 32, 18
    cv = Canvas(W, H, seed=3 + frame)
    c, p = rgb(b["col"]), rgb(b["pat"])
    y = H / 2
    if cased:
        for i in range(40):
            x = 5 + cv.r.uniform(0, 17)
            yy = y + cv.r.uniform(-3, 3) * (0.7 + 0.3 * x / 22)
            g = cv.r.uniform(0.35, 0.65)
            cv.ellipse(x, yy, cv.r.uniform(0.8, 1.5), cv.r.uniform(0.7, 1.2), (g, g * 0.95, g * 0.88), stroke=(0.18, 0.16, 0.14), sw=0.3)
        hx = 23.5
        cv.ellipse(hx, y, 2.0, 2.0, (0.45, 0.33, 0.20), grad=((0.55, 0.42, 0.26), (0.20, 0.14, 0.08)))
        for side in (-1, 1):
            leg(cv, hx - 0.5, y + side * 1.5, side * (60 + (15 if frame else -5)), 3.5, (0.25, 0.18, 0.10), 0.6)
        return cv.pixels()
    pts = []
    for i in range(11):
        t = i / 10
        pts.append((5 + 20 * t, y + math.sin(t * math.pi * 1.2 + (0.3 if frame else 0)) * 2.4 - 1.0))
    for i, (x, yy) in enumerate(pts[:-2]):
        r = 1.9 + math.sin(i / 8 * math.pi) * 0.5
        cv.ellipse(x, yy, 1.5, r, c, grad=(light(c, 0.3), dark(c, 0.3)), stroke=dark(c, 0.5), sw=0.35)
        cv.ellipse(x - 0.2, yy, 0.5, r * 0.5, p, 0.7)
    cv.ellipse(pts[0][0] - 1.2, pts[0][1], 1.0, 1.4, dark(c, 0.2))
    tx, ty = pts[-2]
    cv.ellipse(tx + 0.3, ty, 1.6, 2.0, (0.50, 0.36, 0.20), grad=((0.62, 0.46, 0.26), (0.30, 0.20, 0.10)))
    hx, hy = pts[-1]
    cv.ellipse(hx + 0.2, hy, 1.8, 1.8, (0.40, 0.28, 0.16), grad=((0.55, 0.40, 0.24), (0.18, 0.12, 0.06)))
    cv.ellipse(hx + 0.5, hy - 0.7, 0.5, 0.4, (0.1, 0.08, 0.05))
    for k, side in enumerate((-1, 1)):
        for j in range(3):
            leg(cv, tx - j * 1.1 + 0.6, ty + side * 1.6, side * (75 + (12 if (j + frame) % 2 else -6)), 3.0, (0.30, 0.20, 0.10), 0.55)
    return cv.pixels()


def midge_larva(b, frame):
    W, H = 20, 12
    cv = Canvas(W, H, seed=5)
    c = rgb(b["col"])
    y = H / 2
    prev = None
    for i in range(11):
        t = i / 10
        x = 3 + 13 * t
        yy = y + math.sin(t * math.pi * 2 + (1.2 if frame else 0)) * 1.8
        cv.ellipse(x, yy, 1.0, 0.95, c, grad=(light(c, 0.3), dark(c, 0.3)))
        prev = (x, yy)
    cv.ellipse(prev[0] + 0.8, prev[1], 0.9, 0.8, (0.15, 0.08, 0.06))
    return cv.pixels()


def sculpin(b, frame):
    W, H = 46, 26
    cv = Canvas(W, H, seed=9)
    c, p = rgb(b["col"]), rgb(b["pat"])
    y = H / 2
    sw = 1.0 if frame else -1.0
    pts_t, pts_b = [], []
    for i in range(13):
        t = i / 12
        x = 6 + 30 * t
        r = 0.9 + 4.6 * t ** 0.8
        wv = math.sin((1 - t) * 3) * sw * (1 - t) * 1.5
        pts_t.append((x, y - r + wv))
        pts_b.append((x, y + r + wv))
    cv.poly(pts_t + pts_b[::-1], c, grad=(light(c, 0.15), dark(c, 0.3)), stroke=dark(c, 0.6), sw=0.45)
    cv.poly([(6, y + sw * 1.5), (1.5, y - 3 + sw * 1.8), (1.5, y + 3 + sw * 1.8)], dark(c, 0.15), stroke=dark(c, 0.5), sw=0.4)
    for i in range(4):
        x = 12 + i * 6
        cv.ellipse(x, y, 1.8, 2.0 + i * 0.6, p, 0.85)
    for side in (-1, 1):
        base = (30, y + side * 3.5)
        for i in range(7):
            th = math.radians(side * (100 + i * 12 + (6 if frame else 0)))
            ex, ey = base[0] + math.cos(th) * 7, base[1] + math.sin(th) * 7
            cv.line(base[0], base[1], ex, ey, light(c, 0.15) if i % 2 else dark(c, 0.3), 0.7)
    cv.ellipse(38.5, y, 5.0, 5.6, c, grad=(light(c, 0.2), dark(c, 0.3)), stroke=dark(c, 0.6), sw=0.45)
    for i in range(18):
        a = cv.r.uniform(0, math.tau)
        rr = math.sqrt(cv.r.random())
        cv.ellipse(38 + math.cos(a) * rr * 4, y + math.sin(a) * rr * 4.6, 0.55, 0.55, p, 0.8)
    cv.ellipse(40.5, y - 2.2, 1.1, 1.1, (0.90, 0.80, 0.30), stroke=(0.1, 0.1, 0.05), sw=0.35)
    cv.ellipse(40.5, y + 2.2, 1.1, 1.1, (0.90, 0.80, 0.30), stroke=(0.1, 0.1, 0.05), sw=0.35)
    return cv.pixels()


def crayfish(b, frame):
    W, H = 46, 30
    cv = Canvas(W, H, seed=13)
    c, p = rgb(b["col"]), rgb(b["pat"])
    y = H / 2
    cv.poly([(4, y), (1.5, y - 4), (6, y - 3.2), (6, y + 3.2), (1.5, y + 4)], dark(c, 0.1), stroke=dark(c, 0.55), sw=0.4)
    for i in range(6):
        x = 6 + i * 2.6
        r = 2.4 + i * 0.35
        cv.ellipse(x + 1.3, y, 1.6, r, c, grad=(light(c, 0.2), dark(c, 0.3)), stroke=dark(c, 0.6), sw=0.35)
    cv.ellipse(28, y, 7.5, 4.4, c, grad=(light(c, 0.2), dark(c, 0.35)), stroke=dark(c, 0.6), sw=0.45)
    cv.line(23, y, 33, y, p, 0.5, 0.7)
    for side in (-1, 1):
        for j in range(4):
            leg(cv, 24 + j * 2.4, y + side * 3.5, side * (100 + j * 10 + (8 if (j + frame) % 2 else -6)), 5, dark(c, 0.25), 0.6)
        arm = [(33, y + side * 3), (37, y + side * 6.5), (40, y + side * 7)]
        cv.curve(arm, c, 1.2)
        cv.poly([(39, y + side * 5.5), (45, y + side * 4.2), (45.5, y + side * 6.5), (41, y + side * 9)], c,
                grad=(light(c, 0.15), dark(c, 0.3)), stroke=dark(c, 0.6), sw=0.4)
        cv.line(44, y + side * 4.6, 42.5, y + side * 6.4, (0.95, 0.55, 0.30), 0.6)
        cv.curve([(35, y + side * 1), (40, y + side * (2 + (1 if frame else 0))), (45, y + side * 0.5)], dark(c, 0.2), 0.35)
    cv.ellipse(35.3, y - 1.4, 0.7, 0.7, (0.05, 0.05, 0.05))
    cv.ellipse(35.3, y + 1.4, 0.7, 0.7, (0.05, 0.05, 0.05))
    return cv.pixels()


# =============================================================== adults
ADULTS = {
    "bwo": dict(body="#6f7543", wing="#8e93a3", size=1),
    "sulphur": dict(body="#f0a63a", wing="#f2e7b0", size=1),
    "hendrickson": dict(body="#b07e68", wing="#8f8f99", size=2),
    "pmd": dict(body="#d5c66f", wing="#d9dbd9", size=1),
    "caddis": dict(body="#6a5e3e", wing="#a98a5a", size=2),
    "golden_stone": dict(body="#e9b73a", wing="#c9ad78", size=3),
    "salmonfly": dict(body="#ec6a24", wing="#5e5048", size=4),
    "midge": dict(body="#1d1a1e", wing="#d8dbe6", size=0),
}


def dun(b, frame):
    big = b["size"] >= 2
    W, H = (36, 32) if big else (32, 28)
    cv = Canvas(W, H, seed=21)
    body, wing = rgb(b["body"]), rgb(b["wing"])
    by = H - 9
    tx = W * 0.5
    # tails
    for dy in (-0.8, 0.6):
        cv.curve([(tx - 9, by - 2), (tx - 13, by - 4 + dy), (tx - 16, by - 8 + dy * 2)], dark(body, 0.2), 0.45)
    # abdomen curving up to the tail
    for i in range(9):
        t = i / 8
        x = tx - 9 + 9 * t
        yy = by - 2.2 * (1 - t) ** 2
        r = 0.9 + 0.8 * t
        cv.ellipse(x, yy, 1.1, r, body, grad=(light(body, 0.2), dark(body, 0.35)))
        cv.line(x + 0.5, yy - r + 0.3, x + 0.5, yy + r - 0.3, dark(body, 0.3), 0.35, 0.7)
    cv.ellipse(tx + 1.8, by - 0.2, 2.4, 2.0, dark(body, 0.15), grad=(light(body, 0.1), dark(body, 0.4)))
    cv.ellipse(tx + 4.6, by - 0.6, 1.4, 1.3, dark(body, 0.2))
    cv.ellipse(tx + 5.2, by - 1.1, 0.6, 0.6, (0.08, 0.06, 0.06))
    for j, ang in enumerate((115, 80, 55)):
        leg(cv, tx + 0.8 + j * 1.3, by + 1.5, ang + (6 if frame else 0), 5, dark(body, 0.3), 0.45, 0.5, 30)
    # sailboat wing with veins
    tilt = -0.15 if frame else 0.0
    wh = 17 if big else 14
    base = (tx + 1.6, by - 1.5)
    tip = (base[0] - 3 + tilt * 20, base[1] - wh)
    front = (base[0] + 3.5, base[1] - wh * 0.55)
    back = (base[0] - 3.8, base[1] - wh * 0.35)
    cv.poly([base, front, tip, back], wing, 0.88, grad=(light(wing, 0.25), wing), stroke=dark(wing, 0.35), sw=0.45)
    for k in range(4):
        t = (k + 1) / 5
        cv.line(base[0], base[1], back[0] + (front[0] - back[0]) * t + (tip[0] - base[0]) * 0.55,
                back[1] + (tip[1] - back[1]) * (0.75 + 0.1 * t), dark(wing, 0.25), 0.35, 0.7)
    cv.line(base[0], base[1], tip[0], tip[1], dark(wing, 0.4), 0.5)
    cv.poly([(base[0] - 1, base[1]), (base[0] - 3.5, base[1] - 3), (base[0] - 0.5, base[1] - 4)], wing, 0.8, stroke=dark(wing, 0.3), sw=0.35)
    return cv.pixels()


def caddis_adult(b, frame):
    W, H = 36, 24
    cv = Canvas(W, H, seed=23)
    body, wing = rgb(b["body"]), rgb(b["wing"])
    y = H * 0.6
    cv.body(9, 23, y, 1.0, 1.8, body, seg=6, stroke=True)
    cv.ellipse(25, y - 0.4, 1.8, 1.7, dark(body, 0.2))
    cv.ellipse(26.2, y - 0.6, 0.6, 0.6, (0.05, 0.05, 0.05))
    for k, side in enumerate((-1, 1)):
        cv.curve([(26.5, y - 1.5), (31, y - 5 - k), (35, y - 7 - k * 0.5)], dark(body, 0.2), 0.4)
    for j in range(3):
        leg(cv, 20 + j * 1.6, y + 1.4, 100 - j * 25, 5, dark(body, 0.3), 0.45)
    if frame == 0:
        cv.poly([(26, y - 1.5), (21, y - 4.8), (6, y - 2.8), (4, y), (8, y + 0.8), (24, y + 0.2)], wing,
                grad=(light(wing, 0.15), dark(wing, 0.25)), stroke=dark(wing, 0.5), sw=0.45)
        for i in range(14):
            cv.ellipse(cv.r.uniform(8, 22), y + cv.r.uniform(-3.5, -0.4), 0.5, 0.4, dark(wing, 0.4), 0.8)
    else:
        for k in range(2):
            ox = k * 3
            cv.poly([(22 - ox, y - 1.5), (16 - ox, y - 12 + k), (12 - ox, y - 10 + k), (19 - ox, y - 1.2)], wing, 0.9,
                    grad=(light(wing, 0.2), wing), stroke=dark(wing, 0.5), sw=0.4)
    return cv.pixels()


def stone_adult(b, frame):
    huge = b["size"] >= 4
    W, H = (50, 24) if huge else (44, 22)
    cv = Canvas(W, H, seed=25)
    body, wing = rgb(b["body"]), rgb(b["wing"])
    y = H * 0.62
    L = 30 if huge else 25
    x0 = (W - L) / 2 - 1
    cv.line(x0, y, x0 - 2.5, y - 1.2, dark(body, 0.2), 0.6)
    cv.body(x0, x0 + L * 0.72, y, 1.2, 2.2, body, seg=9, seg_c=dark(body, 0.35))
    cv.body(x0 + L * 0.7, x0 + L * 0.92, y - 0.2, 2.3, 2.0, body)
    hx = x0 + L
    cv.ellipse(hx - 0.8, y - 0.4, 2.0, 1.9, dark(body, 0.15))
    cv.ellipse(hx, y - 1.0, 0.7, 0.7, (0.05, 0.05, 0.05))
    cv.curve([(hx + 0.5, y - 1.5), (hx + 4, y - 4), (hx + 8, y - 5)], dark(body, 0.4), 0.45)
    for j in range(3):
        leg(cv, x0 + L * (0.68 + j * 0.08), y + 1.8, 105 - j * 25 + (6 if frame else 0), 7, dark(body, 0.35), 0.55)
    if frame == 0:
        cv.poly([(x0 + L * 0.9, y - 2.2), (x0 + L * 0.3, y - 3.6), (x0 - 4, y - 2.8), (x0 - 4.5, y - 1.4), (x0 + L * 0.9, y - 1.4)],
                wing, 0.92, grad=(light(wing, 0.15), dark(wing, 0.2)), stroke=dark(wing, 0.5), sw=0.45)
        for k in range(5):
            xx = x0 + L * (0.1 + k * 0.17)
            cv.line(xx, y - 3.4, xx + 3, y - 1.6, dark(wing, 0.35), 0.35, 0.8)
    else:
        for k in range(2):
            ox = k * 5
            cv.poly([(x0 + L * 0.8 - ox, y - 2), (x0 + L * 0.45 - ox, y - 13 + k * 2), (x0 + L * 0.25 - ox, y - 12 + k * 2), (x0 + L * 0.6 - ox, y - 1.8)],
                    wing, 0.85, grad=(light(wing, 0.2), wing), stroke=dark(wing, 0.5), sw=0.4)
    return cv.pixels()


def midge_adult(b, frame):
    W, H = 18, 16
    cv = Canvas(W, H, seed=27)
    body, wing = rgb(b["body"]), rgb(b["wing"])
    y = H * 0.62
    cv.curve([(3, y + 1.2), (7, y + 0.6), (11, y)], body, 1.0)
    cv.ellipse(12, y - 0.4, 1.5, 1.3, body)
    cv.ellipse(13.6, y - 0.6, 0.8, 0.8, body)
    for k in range(4):
        cv.line(14, y - 1, 16 + k * 0.4, y - 3.5 + k * 0.6, (0.35, 0.33, 0.35), 0.35)
    for j in range(3):
        leg(cv, 11 + j, y + 1, 95 - j * 20, 5, (0.25, 0.23, 0.25), 0.35)
    wy = -4.0 if frame else -1.5
    cv.poly([(12, y - 1), (5, y + wy - 1), (4.5, y + wy + 0.6), (11.5, y - 0.2)], wing, 0.75, stroke=(0.55, 0.57, 0.65), sw=0.35)
    return cv.pixels()


# ============================================================ rock + hands
SKIN = (0.86, 0.64, 0.50)
SLEEVE = (0.34, 0.36, 0.22)


def blob_pts(cx, cy, rx, ry, seed, n=48, rough=0.08):
    r = random.Random(seed)
    ph = [r.uniform(0, math.tau) for _ in range(4)]
    pts = []
    for i in range(n):
        a = math.tau * i / n
        k = 1 + rough * (math.sin(a * 3 + ph[0]) + 0.6 * math.sin(a * 5 + ph[1]) + 0.3 * math.sin(a * 9 + ph[2]))
        pts.append((cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k))
    return pts


def rock_under():
    W, H = 212, 160
    cv = Canvas(W, H, seed=31)
    cx, cy = W / 2, H / 2
    side = blob_pts(cx, cy + 5, 100, 70, 4)
    cv.poly(side, (0.20, 0.18, 0.20))
    face = blob_pts(cx - 2, cy - 1, 96, 66, 4)
    cv.c.move_to(*face[0])
    for p in face[1:]:
        cv.c.line_to(*p)
    cv.c.close_path()
    g = cairo.RadialGradient(cx - 25, cy - 20, 10, cx, cy, 105)
    g.add_color_stop_rgb(0, 0.50, 0.46, 0.44)
    g.add_color_stop_rgb(0.7, 0.40, 0.36, 0.36)
    g.add_color_stop_rgb(1, 0.27, 0.24, 0.26)
    cv.c.set_source(g)
    cv.c.fill_preserve()
    cv.c.save()
    cv.c.clip()
    for i in range(900):
        x, y = cv.r.uniform(0, W), cv.r.uniform(0, H)
        t = cv.r.random()
        c = (0.30, 0.27, 0.28) if t < 0.4 else ((0.56, 0.52, 0.50) if t < 0.8 else (0.62, 0.58, 0.52))
        cv.ellipse(x, y, cv.r.uniform(0.5, 1.6), cv.r.uniform(0.4, 1.1), c, 0.55)
    for i in range(9):
        a = cv.r.uniform(0, math.tau)
        x, y = cx + math.cos(a) * cv.r.uniform(45, 90), cy + math.sin(a) * cv.r.uniform(30, 62)
        for j in range(14):
            cv.ellipse(x + cv.r.uniform(-6, 6), y + cv.r.uniform(-4, 4), cv.r.uniform(1.5, 3.5), cv.r.uniform(1, 2.4),
                       cv.r.choice([(0.30, 0.38, 0.18), (0.38, 0.46, 0.22), (0.24, 0.30, 0.14)]), 0.8)
    for i in range(6):
        x, y = cv.r.uniform(cx - 70, cx + 70), cv.r.uniform(cy - 45, cy + 45)
        cv.ellipse(x, y, cv.r.uniform(6, 12), cv.r.uniform(2, 4), (0.42, 0.34, 0.24), 0.35)
    for i in range(7):
        x, y = cx + cv.r.uniform(-70, 40), cy + cv.r.uniform(-50, 0)
        cv.curve([(x, y), (x + 8, y - 2), (x + 16, y - 1)], (1, 1, 1), 0.7, 0.35)
    cv.c.restore()
    cv.poly(face, (0, 0, 0), 0.0, stroke=(0.18, 0.16, 0.18), sw=1.0)
    return cv.pixels()


def _skin_fill(cv, pts, x0, y0, x1, y1):
    cv.c.move_to(*pts[0])
    for p in pts[1:]:
        cv.c.line_to(*p)
    cv.c.close_path()
    g = cairo.LinearGradient(x0, y0, x1, y1)
    g.add_color_stop_rgb(0, *light(SKIN, 0.18))
    g.add_color_stop_rgb(0.55, *SKIN)
    g.add_color_stop_rgb(1, *dark(SKIN, 0.28))
    cv.c.set_source(g)
    cv.c.fill_preserve()
    cv.col(dark(SKIN, 0.5))
    cv.c.set_line_width(0.9)
    cv.c.stroke()


def digit(cv, base, tip, w0, w1, bend=0.0, nail=True, crease=True):
    """A finger or thumb: tapered, slightly curved, rounded tip, shaded across its width."""
    bx, by = base
    tx, ty = tip
    dx, dy = tx - bx, ty - by
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    nx, ny = -uy, ux
    pts_l, pts_r = [], []
    for i in range(13):
        t = i / 12
        w = (w0 + (w1 - w0) * t) / 2
        off = math.sin(t * math.pi) * bend
        cx, cy = bx + dx * t + nx * off, by + dy * t + ny * off
        pts_l.append((cx + nx * w, cy + ny * w))
        pts_r.append((cx - nx * w, cy - ny * w))
    cap = []
    for i in range(1, 8):
        a = math.pi * i / 8
        cap.append((tx + nx * w1 / 2 * math.cos(a) + ux * w1 / 2 * math.sin(a),
                    ty + ny * w1 / 2 * math.cos(a) + uy * w1 / 2 * math.sin(a)))
    pts = pts_l + cap + pts_r[::-1]
    _skin_fill(cv, pts, bx + nx * w0, by + ny * w0, bx - nx * w0, by - ny * w0)
    if crease:
        for t in (0.45,):
            cx, cy = bx + dx * t, by + dy * t
            w = (w0 + (w1 - w0) * t) / 2 * 0.6
            cv.line(cx + nx * w, cy + ny * w, cx - nx * w * 0.4, cy - ny * w * 0.4, dark(SKIN, 0.3), 0.55, 0.8)
    if nail:
        nx0, ny0 = tx - ux * w1 * 0.35, ty - uy * w1 * 0.35
        cv.c.save()
        cv.c.translate(nx0, ny0)
        cv.c.rotate(math.atan2(uy, ux))
        cv.c.scale(w1 * 0.42, w1 * 0.3)
        cv.c.arc(0, 0, 1, 0, math.tau)
        cv.c.restore()
        cv.col((0.95, 0.80, 0.74))
        cv.c.fill_preserve()
        cv.col(dark(SKIN, 0.35))
        cv.c.set_line_width(0.5)
        cv.c.stroke()
        cv.ellipse(nx0 - uy * 0.8 - ux * 0.6, ny0 + ux * 0.8 - uy * 0.6, w1 * 0.16, w1 * 0.08, (1, 1, 1), 0.8)


def sleeve(cv, pts, cuff):
    cv.poly(pts, SLEEVE, grad=(light(SLEEVE, 0.12), dark(SLEEVE, 0.35)), stroke=dark(SLEEVE, 0.55), sw=1.0)
    cv.poly(cuff, dark(SLEEVE, 0.12), grad=(SLEEVE, dark(SLEEVE, 0.4)), stroke=dark(SLEEVE, 0.55), sw=0.8)
    for i in range(5):
        x0, y0 = cuff[0]
        x1, y1 = cuff[1]
        t = (i + 1) / 6
        cv.line(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, x0 + (x1 - x0) * t + 2, y0 + (y1 - y0) * t + 6, dark(SLEEVE, 0.5), 0.5, 0.6)


# Rock in the left hand (first-person): forearm from the lower left, palm hidden under
# the rock, thumb across the near edge, fingertips curling over the far edge.
RC = (128, 131)


def rock_hand_back():
    cv = Canvas(256, 270, seed=33)
    _skin_fill(cv, [(58, 214), (96, 196), (130, 206), (104, 240), (70, 246)], 60, 200, 110, 246)
    sleeve(cv, [(0, 270), (0, 214), (52, 206), (92, 232), (80, 270)], [(46, 204), (92, 230), (86, 240), (40, 214)])
    return cv.pixels()


def rock_hand_front():
    cv = Canvas(256, 270, seed=35)
    digit(cv, (54, 206), (92, 170), 13, 10, bend=-3)
    for i, th in enumerate((58, 42, 27, 12)):
        a = math.radians(th)
        ex, ey = RC[0] + math.cos(a) * 97, RC[1] + math.sin(a) * 67
        ix, iy = RC[0] + math.cos(a) * 86, RC[1] + math.sin(a) * 58
        digit(cv, (ex + math.cos(a) * 3, ey + math.sin(a) * 3), (ix, iy), 10 - i * 0.4, 9 - i * 0.4, bend=0.5, crease=False)
    return cv.pixels()


# Fly box in the right hand: forearm from the lower right, thumb over the front rim,
# fingertips curling around the right side.
def box_hand():
    cv = Canvas(224, 270, seed=37)
    _skin_fill(cv, [(150, 226), (210, 222), (224, 236), (196, 256), (150, 248)], 150, 224, 200, 256)
    sleeve(cv, [(224, 270), (224, 226), (196, 232), (168, 270)], [(194, 230), (224, 222), (224, 234), (200, 244)])
    digit(cv, (44, 246), (60, 214), 13, 10, bend=2)
    for i, y in enumerate((150, 166, 182, 198)):
        digit(cv, (218, y + 3), (206, y), 10, 9, bend=0.4, crease=False)
    return cv.pixels()


def tiny(arr, scale):
    """Shrinks a sprite for the specks in the air over the water."""
    h, w = arr.shape[:2]
    nw, nh = max(3, int(round(w * scale))), max(3, int(round(h * scale)))
    im = Image.fromarray(arr, "RGBA")
    a = np.asarray(im.split()[-1].resize((nw, nh), Image.BOX)).astype(np.float32) / 255
    premul = np.asarray(im).astype(np.float32) / 255
    premul[..., :3] *= premul[..., 3:4]
    small = np.stack([np.asarray(Image.fromarray((premul[..., i] * 255).astype(np.uint8)).resize((nw, nh), Image.BOX)).astype(np.float32) / 255 for i in range(3)], -1)
    col = small / np.maximum(a[..., None], 1e-6)
    out = np.zeros((nh, nw, 4), np.uint8)
    out[..., :3] = np.clip(col * 255, 0, 255)
    out[..., 3] = np.where(a > 0.3, 255, 0)
    return out


def bare_hook(f):
    """Just the hook, as it sits in the vise before anything's tied on."""
    W, H = 44, 36
    cv = Canvas(W, H)
    tail_room = {"bugger": 15, "sculpin": 15, "cray": 11, "stone": 6}.get(f["kind"], 6)
    S = min(SHANK[f["hook"]], W - tail_room - 4)
    gap = S * 0.26 + 1.6
    xb = (W - S - tail_room) / 2 + tail_room
    y = 17 if f["method"] != "dry" else 20
    cv.hook(xb + S, xb, y, gap)
    return cv.pixels()


def main_hi():
    global HI
    HI = 5
    for f in FLIES:
        save(fly(f), "flyhi_" + f["id"])
        save(bare_hook(f), "hookhi_" + f["id"])
    print("wrote close-up flies")


def main():
    if "--hi" in sys.argv:
        main_hi()
        return
    os.makedirs(OUT, exist_ok=True)
    sheet = []
    for f in FLIES:
        arr = fly(f)
        save(arr, "fly_" + f["id"])
        sheet.append(arr)
    for bid, b in BUGS.items():
        for fr in (0, 1):
            if b["order"] == "mayfly":
                arr = mayfly_nymph(b, fr)
            elif b["order"] == "stone":
                arr = stone_nymph(b, fr)
            elif b["order"] == "caddis":
                arr = caddis_larva(b, fr)
                save(caddis_larva(b, fr, cased=True), "nymph_caddis_cased_%d" % fr)
            elif b["order"] == "midge":
                arr = midge_larva(b, fr)
            elif b["order"] == "fish":
                arr = sculpin(b, fr)
            else:
                arr = crayfish(b, fr)
            save(arr, "nymph_%s_%d" % (bid, fr))
            if fr == 0:
                sheet.append(arr)
    for aid, b in ADULTS.items():
        for fr in (0, 1):
            if aid == "caddis":
                arr = caddis_adult(b, fr)
            elif aid in ("golden_stone", "salmonfly"):
                arr = stone_adult(b, fr)
            elif aid == "midge":
                arr = midge_adult(b, fr)
            else:
                arr = dun(b, fr)
            save(arr, "adult_%s_%d" % (aid, fr))
            save(tiny(arr, 0.3 if aid != "midge" else 0.4), "tiny_%s_%d" % (aid, fr))
            if fr == 0:
                sheet.append(arr)
    save(rock_under(), "rock_under")
    if "--sheet" in sys.argv:
        cell, cols = 56, 8
        rows = (len(sheet) + cols - 1) // cols
        big = Image.new("RGBA", (cols * cell, rows * cell), (205, 200, 188, 255))
        for i, a in enumerate(sheet):
            im = Image.fromarray(a, "RGBA")
            big.alpha_composite(im, ((i % cols) * cell + (cell - im.width) // 2, (i // cols) * cell + (cell - im.height) // 2))
        big = big.resize((big.width * 3, big.height * 3), Image.NEAREST)
        big.save(os.path.join(os.path.dirname(__file__), "sprite_sheet.png"))
    print("wrote", len(os.listdir(OUT)), "sprites")


if __name__ == "__main__":
    main()
