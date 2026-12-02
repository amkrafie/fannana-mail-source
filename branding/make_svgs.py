#!/usr/bin/env python3
"""Draws Fannana Mail's brand SVGs from the Fannana logo.

The logo is the owner's original «فنانة» brush (HebasBrush:
frontend/site/assets/brand/fannana-original-720.webp), traced once to a
vector path at 2x (logo-path.txt, 1440x1282 units) so the app can draw it
as SVG. Colours are Fannana's tokens (HebasBrush docs/DESIGN.md §5,
mobile/apps.js). The app icon is `stamp-plum` from icon_catalog.py, the 30
icons the app can switch to (make_app_icons.py): the logo on a postage stamp
on the artist app's plum, so it is told apart from «فنانة للأعمال» (a makeup
case) on the same phone.

Run: python3 branding/make_svgs.py   (needs fontTools + brotli)
"""
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen

import icon_catalog

HERE = Path(__file__).resolve().parent
LOGO = (HERE / 'logo-path.txt').read_text().strip()
LOGO_W, LOGO_H = 1440, 1282

INK_PLUM = '#2B1A24'  # --plum
ROSE = '#D6908A'      # the logo's own colour
CREAM = '#F4EBE1'     # --cream


def logo(x, y, width, fill=ROSE):
    s = width / LOGO_W
    return f'<path transform="translate({x:.2f} {y:.2f}) scale({s:.5f})" fill="{fill}" fill-rule="evenodd" d="{LOGO}"/>'


def write(name, body, w, h):
    (HERE / name).write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" fill="none">{body}</svg>\n'
    )


def text_path(font_file, text, size, x, baseline, tracking=0.0):
    font = TTFont(font_file)
    glyphs, cmap = font.getGlyphSet(), font.getBestCmap()
    scale = size / font['head'].unitsPerEm
    out = []
    for ch in text:
        name = cmap[ord(ch)]
        pen = SVGPathPen(glyphs)
        glyphs[name].draw(TransformPen(pen, (scale, 0, 0, -scale, x, baseline)))
        out.append(pen.getCommands())
        x += glyphs[name].width * scale + tracking
    return out, x


# App icon: full bleed (iOS masks it), rounded for in-app use, and Android's
# adaptive foreground (the drawing in the 66% safe zone, no ground), all the
# default icon of icon_catalog.py.
DEFAULT_ICON = 'stamp-plum'
(HERE / 'app-icon.svg').write_text(icon_catalog.full(DEFAULT_ICON))
(HERE / 'app-icon-rounded.svg').write_text(icon_catalog.full(DEFAULT_ICON, rounded=True))
(HERE / 'app-icon-foreground.svg').write_text(icon_catalog.foreground(DEFAULT_ICON))
# The logo alone, for a cream launch screen.
write('logo.svg', logo(0, 0, LOGO_W), LOGO_W, LOGO_H)

# Wordmark: the logo, then "Fannana Mail" in Cormorant Garamond italic (the
# English brand line, DESIGN.md §5), plum on light grounds, cream on dark.
FONT = HERE / 'cormorant-garamond-latin-400-italic.woff2'
for name, colour in (('wordmark-dark.svg', INK_PLUM), ('wordmark-light.svg', CREAM)):
    h = 221
    lw = h * LOGO_W / LOGO_H
    text, end = text_path(FONT, 'Fannana Mail', 124, lw + 28, 150, 0)
    # One path per glyph: italic letters overlap their neighbours.
    letters = ''.join(f'<path fill="{colour}" d="{d}"/>' for d in text if d)
    write(name, logo(0, 0, lw) + letters, int(end + 10), h)
