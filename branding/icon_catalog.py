#!/usr/bin/env python3
"""The Fannana app icons a Pro artist can pick from (owner, 2026-10-27: «Can we
add all those icons as choices for pro, and different colours and tints»).

Five drawings of the owner's «فنانة» brush logo (the bare logo, a letter
rising from an envelope, a postage stamp, a briefcase, a makeup train case)
in six colourways, 30 icons in all. Each app ships every one and switches
its home-screen icon natively: «فنانة للأعمال» (HebasBrush mobile/) and
«بريد فنانة» (fannana-mail). This file is in both repos, word for word
(HebasBrush mobile/scripts/icon_catalog.py, fannana-mail
branding/icon_catalog.py); change both together.

The logo is the traced vector path (logo-path.txt beside this file, 1440x1282
units, from frontend/site/assets/brand/fannana-original-720.webp). Every
shape is a filled <path>, never a stroke, rect or circle, so the mail app's
SVG-to-Android-vector converter takes the drawings as they are. Colours are
Fannana's tokens (HebasBrush docs/DESIGN.md §5) plus sage, the one colourway
off the token list.
"""
import math
from pathlib import Path

LOGO = (Path(__file__).resolve().parent / 'logo-path.txt').read_text().strip()
LOGO_W, LOGO_H = 1440, 1282

# id -> (Arabic name, English name, colours). ground: the icon's background;
# body / shade / paper: an object's front, its darker part, a letter or a
# stamp's paper; accent: handle, clasps, seal, frame; ink: the logo on an
# object; bare: the logo straight on the ground.
COLOURS = {
    'plum':  ('برقوقي', 'Plum',  dict(ground='#372530', body='#F4EBE1', shade='#E6D5C3', paper='#FFFCF7', accent='#C9A662', ink='#82485D', bare='#D6908A')),
    'cream': ('كريمي', 'Cream', dict(ground='#F2E8DD', body='#3F2A36', shade='#2B1A24', paper='#4A3340', accent='#C9A662', ink='#E2A0B5', bare='#D6908A')),
    'rose':  ('وردي', 'Rose',  dict(ground='#D6908A', body='#FFFCF7', shade='#F2DCD6', paper='#FFFCF7', accent='#372530', ink='#82485D', bare='#FFFCF7')),
    'gold':  ('ذهبي', 'Gold',  dict(ground='#C9A662', body='#FFFCF7', shade='#EFE3CB', paper='#FFFCF7', accent='#372530', ink='#372530', bare='#372530')),
    'night': ('ليلي', 'Night', dict(ground='#1F151C', body='#4A3340', shade='#36252F', paper='#5C4352', accent='#D2B173', ink='#F2C4CF', bare='#E2A0B5')),
    'sage':  ('زيتوني', 'Sage',  dict(ground='#7D8C74', body='#F4EBE1', shade='#E2D9C8', paper='#FFFCF7', accent='#4E3A44', ink='#82485D', bare='#F4EBE1')),
}
# id -> (Arabic name, English name, the scale of the 1024-unit drawing inside
# Android's adaptive-icon foreground: the launcher shows the middle 72 of its
# 108dp and may mask it to a circle, so the objects sit at about 0.6 and the
# bare logo at 0.676, which puts it at half the layer as before).
MARKS = {
    'logo':      ('الشعار', 'Logo', 0.676),
    'letter':    ('رسالة', 'Letter', 0.58),
    'stamp':     ('طابع', 'Stamp', 0.58),
    'briefcase': ('حقيبة عمل', 'Briefcase', 0.58),
    'case':      ('حقيبة مكياج', 'Makeup case', 0.60),
}
# Every icon, in the order the pickers show them: by drawing, then colour.
ICONS = [f'{m}-{c}' for m in MARKS for c in COLOURS]


def _logo(cx, cy, width, fill, rotate=''):
    s = width / LOGO_W
    x, y = cx - width / 2, cy - width * LOGO_H / LOGO_W / 2
    return f'<path transform="{rotate}translate({x:.2f} {y:.2f}) scale({s:.5f})" fill="{fill}" fill-rule="evenodd" d="{LOGO}"/>'


def _rr(x, y, w, h, r):
    """A rounded rectangle as path data."""
    return (f'M{x + r} {y} H{x + w - r} A{r} {r} 0 0 1 {x + w} {y + r} V{y + h - r} A{r} {r} 0 0 1 {x + w - r} {y + h} '
            f'H{x + r} A{r} {r} 0 0 1 {x} {y + h - r} V{y + r} A{r} {r} 0 0 1 {x + r} {y} Z')


def _disc(cx, cy, r):
    return f'M{cx - r} {cy} A{r} {r} 0 1 0 {cx + r} {cy} A{r} {r} 0 1 0 {cx - r} {cy} Z'


def _p(d, fill, evenodd=False):
    return f'<path fill="{fill}"{" fill-rule=\"evenodd\"" if evenodd else ""} d="{d}"/>'


def _turn(points, deg, cx=512, cy=512):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return [(cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c) for x, y in points]


def _quad(points):
    return 'M' + ' L'.join(f'{x:.1f} {y:.1f}' for x, y in points) + ' Z'


def _perforated(x0, y0, side, holes, r, deg):
    """A stamp's outline: a square with a half circle bitten out at each
    perforation and a quarter circle at each corner, turned by deg (baked
    in, so the Android vector needs no transform)."""
    step = side / holes
    corners = [(x0, y0), (x0 + side, y0), (x0 + side, y0 + side), (x0, y0 + side)]
    d = ''
    for k in range(4):
        (ax, ay), (bx, by) = corners[k], corners[(k + 1) % 4]
        ux, uy = (bx - ax) / side, (by - ay) / side
        for i in range(holes):
            cx, cy = ax + ux * step * i, ay + uy * step * i
            p1 = (cx + ux * r, cy + uy * r)
            p2 = (cx + ux * (step - r), cy + uy * (step - r))
            p3 = (cx + ux * (step + r), cy + uy * (step + r)) if i + 1 < holes else (bx - uy * r, by + ux * r)
            p1, p2, p3 = _turn([p1, p2, p3], deg)
            d += ('M' if not d else 'L') + f'{p1[0]:.1f} {p1[1]:.1f} L{p2[0]:.1f} {p2[1]:.1f} A{r} {r} 0 0 0 {p3[0]:.1f} {p3[1]:.1f} '
    return d + 'Z'


TILT = -6  # the stamp sits as if just stuck on


def drawing(mark, colour):
    """The drawing alone in 1024 units, without its ground."""
    c = COLOURS[colour][2]
    if mark == 'logo':
        return _logo(512, 512, 758, c['bare'])
    if mark == 'letter':
        # The logo on a letter rising out of an open envelope, sealed in the accent.
        return (_p(_rr(120, 500, 784, 372, 44), c['shade'])
                + _p('M110 548 L512 304 L914 548 Z', c['shade'])
                + _p(_rr(176, 136, 672, 560, 28), c['paper'])
                + _logo(512, 398, 500, c['ink'])
                + _p('M120 570 L512 762 L904 570 V828 A44 44 0 0 1 860 872 H164 A44 44 0 0 1 120 828 Z', c['body'])
                + _p(_disc(512, 768, 52) + _disc(512, 768, 37) + _disc(512, 768, 30), c['accent'], evenodd=True))
    if mark == 'stamp':
        # The logo as a stamp's picture: perforated paper, an accent frame.
        x0, side = 172, 680
        inset = lambda n: _turn([(x0 + n, x0 + n), (x0 + side - n, x0 + n), (x0 + side - n, x0 + side - n), (x0 + n, x0 + side - n)], TILT)
        return (_p(_perforated(x0, x0, side, 9, 22, TILT), c['paper'])
                + _p(_quad(inset(56)), c['accent']) + _p(_quad(inset(68)), c['body'])
                + _logo(512, 512, 470, c['ink'], f'rotate({TILT} 512 512) '))
    if mark == 'briefcase':
        return (_p(_rr(368, 158, 288, 220, 74) + _rr(412, 202, 200, 176, 30), c['accent'], evenodd=True)
                + _p(_rr(112, 300, 800, 560, 60), c['body'])
                + _p('M112 360 A60 60 0 0 1 172 300 H852 A60 60 0 0 1 912 360 V410 H112 Z', c['shade'])
                + _p(_rr(252, 384, 60, 58, 12) + _rr(712, 384, 60, 58, 12), c['accent'])
                + _logo(512, 606, 460, c['ink']))
    if mark == 'case':
        # A makeup artist's train case: the briefcase she carries to a booking.
        return (_p(_rr(380, 178, 264, 242, 72) + _rr(424, 222, 176, 220, 28), c['accent'], evenodd=True)
                + _p('M184 340 Q188 300 228 300 H796 Q836 300 840 340 L846 420 H178 Z', c['shade'])
                + _p('M168 420 H856 L826 830 Q822 876 776 876 H248 Q202 876 198 830 Z', c['body'])
                + _p(_rr(264, 398, 72, 44, 10) + _rr(688, 398, 72, 44, 10), c['accent'])
                + _logo(512, 640, 440, c['ink']))
    raise KeyError(mark)


def split(icon):
    mark, colour = icon.split('-')
    if mark not in MARKS or colour not in COLOURS:
        raise KeyError(icon)
    return mark, colour


def ground(icon):
    return COLOURS[split(icon)[1]][2]['ground']


def svg(body, size=1024):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 1024 1024" fill="none">{body}</svg>\n'


def full(icon, rounded=False):
    """The square icon, full bleed (iOS and stores mask it themselves), or
    with rounded corners for in-app pictures."""
    mark, colour = split(icon)
    body = f'<rect width="1024" height="1024" fill="{ground(icon)}"/>' + drawing(mark, colour)
    if rounded:
        body = f'<clipPath id="r"><rect width="1024" height="1024" rx="230"/></clipPath><g clip-path="url(#r)">{body}</g>'
    return svg(body)


def foreground(icon):
    """Android's adaptive-icon foreground: the drawing alone, scaled into the
    launcher's safe zone, on nothing (the ground is the background layer)."""
    mark, colour = split(icon)
    k = MARKS[mark][2]
    return svg(f'<g transform="translate(512 512) scale({k:.4f}) translate(-512 -512)">{drawing(mark, colour)}</g>')


def names(icon):
    """('Arabic name', 'English name') for a picker's label."""
    mark, colour = split(icon)
    return f'{MARKS[mark][0]} · {COLOURS[colour][0]}', f'{MARKS[mark][1]} · {COLOURS[colour][1]}'
