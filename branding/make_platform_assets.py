#!/usr/bin/env python3
"""Writes every platform asset from the SVGs make_svgs.py draws: iOS icon,
launch and branding images, Android launcher, adaptive, splash and branding
drawables, web icons, and the in-app SVG logos. Needs node with Playwright
and ImageMagick's `convert`. Run from the repository root after make_svgs.py:

    python3 branding/make_platform_assets.py
"""
import json
import re
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BR = ROOT / 'branding'
TMP = Path(tempfile.mkdtemp())
CREAM = '#F4EBE1'
PLUM = '#372530'
INK_PLUM = '#2B1A24'


def render(svg, png, w, h, bg=None):
    args = ['node', str(BR / 'render.mjs'), str(svg), str(png), str(w), str(h)]
    if bg:
        args.append(bg)
    subprocess.run(args, check=True)


def convert(*args):
    subprocess.run(['convert', *map(str, args)], check=True)


def svg_size(svg):
    head = Path(svg).read_text()[:300]
    return tuple(int(float(v)) for v in re.search(r'width="([\d.]+)" height="([\d.]+)"', head).groups())


icon = TMP / 'icon.png'
rounded = TMP / 'rounded.png'
fg = TMP / 'fg.png'
render(BR / 'app-icon.svg', icon, 1024, 1024)
render(BR / 'app-icon-rounded.svg', rounded, 1024, 1024)
render(BR / 'app-icon-foreground.svg', fg, 1024, 1024)
logo_w, logo_h = svg_size(BR / 'logo.svg')
logo = TMP / 'logo.png'
render(BR / 'logo.svg', logo, logo_w // 2, logo_h // 2)

# The "Fannana Mail" line alone (no logo) for launch-screen footers.
word = Path(BR / 'wordmark-dark.svg').read_text()
letters = ''.join(re.findall(r'<path fill="#2B1A24" d="[^"]*"/>', word))
ww, wh = svg_size(BR / 'wordmark-dark.svg')
first_x = 221 * 1440 / 1282 + 28
text_svg = TMP / 'text.svg'
text_svg.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{int(ww - first_x)}" height="{wh}" viewBox="{first_x:.1f} 0 {ww - first_x:.1f} {wh}">{letters}</svg>')
text_png = TMP / 'text.png'
render(text_svg, text_png, int((ww - first_x) * 2), wh * 2)

# iOS: every AppIcon size from the full-bleed icon, without alpha.
icon_set = ROOT / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for entry in json.loads((icon_set / 'Contents.json').read_text())['images']:
    name = entry.get('filename')
    if name:
        n = int(name.split('.')[0])
        convert(icon, '-resize', f'{n}x{n}', '-alpha', 'off', icon_set / name)
# iOS launch: the logo on cream, as the Fannana apps open.
launch = ROOT / 'ios/Runner/Assets.xcassets/LaunchImage.imageset'
for size, name in ((96, 'LaunchImage.png'), (192, 'LaunchImage@2x.png'), (288, 'LaunchImage@3x.png')):
    convert(logo, '-resize', f'{size}x{size}', launch / name)
convert('-size', '1x1', f'xc:{CREAM}', ROOT / 'ios/Runner/Assets.xcassets/LaunchBackground.imageset/background.png')
branding = ROOT / 'ios/Runner/Assets.xcassets/BrandingImage.imageset'
for size, name in (('178x26', 'BrandingImage.png'), ('357x53', 'BrandingImage@2x.png'), ('536x80', 'BrandingImage@3x.png')):
    convert(text_png, '-resize', size, '-gravity', 'center', '-background', 'none', '-extent', size, branding / name)

# Flutter assets used by the splash and launcher tooling.
icons = ROOT / 'assets/icons'
convert(rounded, '-resize', '234x234', icons / 'icon_logo_ios.png')
convert(rounded, '-resize', '300x300', '-gravity', 'center', '-background', 'none', '-extent', '486x486', icons / 'icon_android.png')
convert(icon, icons / 'icon_launcher.png')
convert(fg, icons / 'icon_launcher_foreground.png')
convert(text_png, '-resize', '600x90', '-gravity', 'center', '-background', 'none', '-extent', '715x107', icons / 'icon_twp.png')
convert(text_png, '-resize', '600x90', '-gravity', 'center', '-background', 'none', '-extent', '715x285', icons / 'icon_twp_android12.png')

# Android legacy launcher icons (the adaptive ones are vectors below). The
# render is opaque, so '-alpha set' gives the corners an alpha to be cut into;
# without it they came out black.
res = ROOT / 'android/app/src/main/res'
for density, s in (('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)):
    convert(icon, '-resize', f'{s}x{s}', '-alpha', 'set', '(', '-size', f'{s}x{s}', 'xc:none', '-fill', 'white', '-draw',
            f'roundrectangle 0,0,{s - 1},{s - 1},{s * 22 // 100},{s * 22 // 100}', ')',
            '-compose', 'DstIn', '-composite', '-define', 'webp:lossless=true', res / f'mipmap-{density}/ic_launcher.webp')
    convert(icon, '-resize', f'{s}x{s}', '-alpha', 'set', '(', '-size', f'{s}x{s}', 'xc:none', '-fill', 'white', '-draw',
            f'circle {s // 2},{s // 2} {s // 2},0', ')',
            '-compose', 'DstIn', '-composite', '-define', 'webp:lossless=true', res / f'mipmap-{density}/ic_launcher_round.webp')


def vector_from_svg(svg_file, width_dp, height_dp, viewport=None, group=''):
    """Android VectorDrawable from our flat SVGs (paths, circles, rects)."""
    src = Path(svg_file).read_text()
    vw, vh = viewport or svg_size(svg_file)
    items = []
    for m in re.finditer(r'<path ([^>]*)/>', src):
        attrs = dict(re.findall(r'([\w-]+)="([^"]*)"', m.group(1)))
        if 'fill' in attrs and attrs['fill'] != 'none':
            pre, post = '', ''
            t = attrs.get('transform')
            if t:
                tx, ty, sc = map(float, re.search(r'translate\(([-\d.]+) ([-\d.]+)\) scale\(([-\d.]+)\)', t).groups())
                pre = f'<group android:translateX="{tx}" android:translateY="{ty}" android:scaleX="{sc}" android:scaleY="{sc}">'
                post = '</group>'
                turn = re.search(r'rotate\(([-\d.]+) ([-\d.]+) ([-\d.]+)\)', t)
                if turn:  # the stamp's tilted logo
                    deg, px, py = turn.groups()
                    pre = f'<group android:rotation="{deg}" android:pivotX="{px}" android:pivotY="{py}">{pre}'
                    post += '</group>'
            fill_type = ' android:fillType="evenOdd"' if attrs.get('fill-rule') == 'evenodd' else ''
            items.append(f'{pre}<path android:fillColor="{attrs["fill"]}"{fill_type} android:pathData="{attrs["d"]}"/>{post}')
        elif attrs.get('stroke'):
            items.append(f'<path android:strokeColor="{attrs["stroke"]}" android:strokeWidth="{attrs["stroke-width"]}" android:strokeLineCap="round" android:strokeLineJoin="round" android:pathData="{attrs["d"]}"/>')
    for m in re.finditer(r'<circle cx="([\d.]+)" cy="([\d.]+)" r="([\d.]+)" fill="([^"]+)"/>', src):
        cx, cy, r, fill = float(m[1]), float(m[2]), float(m[3]), m[4]
        items.append(f'<path android:fillColor="{fill}" android:pathData="M{cx - r},{cy} a{r},{r} 0 1,0 {2 * r},0 a{r},{r} 0 1,0 {-2 * r},0"/>')
    sw = re.search(r'<g fill="none" stroke="([^"]+)" stroke-width="([\d.]+)"[^>]*><rect x="([\d.]+)" y="([\d.]+)" width="([\d.]+)" height="([\d.]+)" rx="([\d.]+)"/><path d="([^"]+)"/>', src)
    if sw:
        stroke, w, x, y, rw, rh, rx, d = sw.groups()
        x, y, rw, rh, rx = map(float, (x, y, rw, rh, rx))
        rect = (f'M{x + rx},{y} H{x + rw - rx} A{rx},{rx} 0 0 1 {x + rw},{y + rx} V{y + rh - rx} A{rx},{rx} 0 0 1 {x + rw - rx},{y + rh} '
                f'H{x + rx} A{rx},{rx} 0 0 1 {x},{y + rh - rx} V{y + rx} A{rx},{rx} 0 0 1 {x + rx},{y} Z')
        for path in (rect, d):
            items.append(f'<path android:strokeColor="{stroke}" android:strokeWidth="{w}" android:strokeLineCap="round" android:strokeLineJoin="round" android:pathData="{path}"/>')
    body = ''.join(items)
    if group:
        body = f'<group {group}>{body}</group>'
    return ('<?xml version="1.0" encoding="utf-8"?>\n'
            '<!-- Generated by branding/make_platform_assets.py; edit the SVGs instead. -->\n'
            f'<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="{width_dp}dp" android:height="{height_dp}dp" '
            f'android:viewportWidth="{vw}" android:viewportHeight="{vh}">{body}</vector>\n')


# Adaptive icon: the foreground drawing over the plum ground.
(res / 'drawable-v24/ic_launcher_foreground.xml').write_text(vector_from_svg(BR / 'app-icon-foreground.svg', 108, 108, group='android:translateX="215.04" android:translateY="215.04" android:scaleX="0.58" android:scaleY="0.58"'))
(res / 'drawable/ic_launcher_background.xml').write_text(
    '<?xml version="1.0" encoding="utf-8"?>\n<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">\n'
    f'    <solid android:color="{PLUM}" />\n</shape>\n')
# Splash: the logo; branding: the name.
(res / 'drawable/splash.xml').write_text(vector_from_svg(BR / 'logo.svg', 108, 108, viewport=(1440, 1282),
    group='android:translateY="79"').replace('android:viewportHeight="1282"', 'android:viewportHeight="1440"'))
(res / 'drawable/android12splash.xml').write_text(vector_from_svg(BR / 'logo.svg', 288, 288, viewport=(1440, 1282),
    group='android:translateX="360" android:translateY="320" android:scaleX="0.5" android:scaleY="0.5"').replace('android:viewportHeight="1282"', 'android:viewportHeight="1440"'))
for folder in ('drawable', 'drawable-v21'):
    convert('-size', '1x1', f'xc:{CREAM}', res / folder / 'background.png')
text_vec = vector_from_svg(text_svg, 210, 32)
(res / 'drawable/branding.xml').write_text(text_vec)
(res / 'drawable/android12branding.xml').write_text(text_vec)

# Web.
web = ROOT / 'web'
(web / 'favicon.svg').write_text((BR / 'app-icon-rounded.svg').read_text())
for s in (192, 512):
    convert(rounded, '-resize', f'{s}x{s}', web / f'icons/Icon-{s}.png')
    convert(icon, '-resize', f'{s}x{s}', web / f'icons/Icon-maskable-{s}.png')
convert(icons / 'icon_twp.png', web / 'splash/img/icon_twp.png')
for k, s in ((1, 48), (2, 96), (3, 144), (4, 192)):
    convert(rounded, '-resize', f'{s}x{s}', web / f'worker_service/img/tmail-{k}x.png')

# In-app SVG logos, kept under their original names.
images = ROOT / 'assets/images'
(images / 'ic_tmail_logo.svg').write_text((BR / 'app-icon-rounded.svg').read_text())
for name in ('ic_logo_with_text.svg', 'ic_logo_with_text_beta.svg'):
    (images / name).write_text((BR / 'wordmark-dark.svg').read_text())
print('assets written')
