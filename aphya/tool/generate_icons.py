"""Génère l'icône APHYA (cœur + pouls) pour Android, iOS et l'écran de démarrage.

Usage, depuis le dossier aphya/ :  python3 tool/generate_icons.py .
(nécessite Pillow). Le cœur suit la même courbe que HeartPulse dans
lib/components/aphya_logo.dart.
"""
import math, os, sys
from PIL import Image, ImageDraw

ROOT = sys.argv[1]
PRIMARY, NAVY = (0x43, 0x5E, 0xBE), (0x2F, 0x3F, 0x8F)
SS = 4  # suréchantillonnage pour l'anticrénelage


def heart_points(cx, cy, scale):
    pts = []
    for i in range(720):
        t = 2 * math.pi * i / 720
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((cx + x * scale, cy - y * scale))
    return pts


def pulse_points(cx, cy, w):
    # même tracé que HeartPulse côté Flutter (coordonnées relatives au cœur)
    rel = [(-0.36, 0.0), (-0.14, 0.0), (-0.06, -0.16), (0.04, 0.16), (0.12, -0.04), (0.36, -0.04)]
    return [(cx + x * w, cy + y * w) for x, y in rel]


def draw_mark(img, cx, cy, size, heart, line):
    """Cœur de largeur ~size centré en (cx, cy), traversé du pouls."""
    d = ImageDraw.Draw(img)
    scale = size / 34.0
    d.polygon(heart_points(cx, cy + size * 0.02, scale), fill=heart)
    pts = pulse_points(cx, cy - size * 0.02, size)
    width = max(1, int(size * 0.075))
    d.line(pts, fill=line, width=width, joint='curve')
    r = width / 2
    for x, y in (pts[0], pts[-1]):
        d.ellipse((x - r, y - r, x + r, y + r), fill=line)


def gradient(n):
    img = Image.new('RGB', (n, n))
    px = img.load()
    for y in range(n):
        for x in range(n):
            t = (x + y) / (2 * n - 2)
            px[x, y] = tuple(int(PRIMARY[i] + (NAVY[i] - PRIMARY[i]) * t) for i in range(3))
    return img


def app_icon(n, rounded=False, mark=0.56):
    N = n * SS
    base = gradient(256).resize((N, N), Image.BICUBIC).convert('RGBA')
    draw_mark(base, N / 2, N / 2, N * mark, (255, 255, 255, 255), PRIMARY + (255,))
    if rounded:
        mask = Image.new('L', (N, N), 0)
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, N - 1, N - 1), radius=N * 0.22, fill=255)
        base.putalpha(mask)
    return base.resize((n, n), Image.LANCZOS)


def mark_only(n, mark, color=(255, 255, 255, 255), line=(0, 0, 0, 0)):
    N = n * SS
    img = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    draw_mark(img, N / 2, N / 2, N * mark, color, line if line[3] else PRIMARY + (255,))
    return img.resize((n, n), Image.LANCZOS)


def save(img, *parts):
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)


res = 'android/app/src/main/res'
for folder, px in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
    save(app_icon(px, rounded=True), res, f'mipmap-{folder}', 'ic_launcher.png')
    # icône adaptative (Android 8+) : premier plan 108 dp, cœur dans la zone sûre de 66 dp
    fg = 108 * px // 48
    save(mark_only(fg, 0.40), res, f'mipmap-{folder}', 'ic_launcher_foreground.png')
    # logo de l'écran de démarrage
    save(mark_only(px * 2, 0.62), res, f'drawable-{folder}', 'splash_logo.png')
    # Android 12+ : icône de démarrage (240 dp, contenu dans un cercle de 160 dp)
    save(mark_only(240 * px // 48, 0.42), res, f'drawable-{folder}', 'splash_icon.png')

ios = 'ios/Runner/Assets.xcassets'
for name in os.listdir(os.path.join(ROOT, ios, 'AppIcon.appiconset')):
    if name.endswith('.png'):
        p = os.path.join(ROOT, ios, 'AppIcon.appiconset', name)
        n = Image.open(p).size[0]
        app_icon(n).convert('RGB').save(p)  # iOS : carré plein, sans transparence
for scale, suffix in ((1, ''), (2, '@2x'), (3, '@3x')):
    save(mark_only(96 * scale, 0.62), ios, 'LaunchImage.imageset', f'LaunchImage{suffix}.png')

print('ok')
