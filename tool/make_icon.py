# Genera le icone Android/web: python3 tool/make_icon.py .  (richiede Pillow)
import math, os, sys
from PIL import Image, ImageDraw, ImageFilter

ROOT = sys.argv[1]
S = 1024

def radial(size, inner, outer):
    img = Image.new('RGB', (size, size), outer)
    d = ImageDraw.Draw(img)
    for i in range(size // 2, 0, -2):
        t = i / (size / 2)
        c = tuple(int(inner[k] * (1 - t) + outer[k] * t) for k in range(3))
        d.ellipse([size / 2 - i, size / 2 - i * 1.0 - size * 0.08, size / 2 + i, size / 2 + i - size * 0.08], fill=c)
    return img

def stars(img, n=60, seed=3):
    import random
    r = random.Random(seed)
    d = ImageDraw.Draw(img)
    w = img.size[0]
    for _ in range(n):
        x, y, s = r.random() * w, r.random() * w, r.random() * w / 300 + 1
        d.ellipse([x - s, y - s, x + s, y + s], fill=(255, 255, 255, int(120 + r.random() * 135)))

def foreground(size):
    """Spore + plasma orb, centred inside the adaptive-icon safe zone."""
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    c = size / 2
    r = size * 0.26
    # glow
    glow = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([c - r * 1.25, c - r * 1.2, c + r * 1.25, c + r * 1.3], fill=(124, 255, 107, 110))
    img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(size * 0.04)))
    d = ImageDraw.Draw(img)
    # wobbly blob
    pts = []
    for i in range(90):
        a = i / 90 * 2 * math.pi
        k = 1 + 0.06 * math.sin(a * 3 + 0.7) + 0.035 * math.sin(a * 5)
        pts.append((c + math.cos(a) * r * k, c + 0.05 * size + math.sin(a) * r * k * 0.93))
    d.polygon(pts, fill=(63, 224, 140, 255), outline=(20, 90, 60, 255), width=max(2, size // 90))
    # shading/highlight on their own layer, then composited
    hl = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hl)
    hd.ellipse([c - r * 0.75, c - r * 0.6, c - r * 0.1, c - r * 0.25], fill=(200, 255, 215, 140))
    hd.ellipse([c + r * 0.4, c + r * 0.55, c + r * 0.62, c + r * 0.77], fill=(25, 140, 85, 170))
    hd.ellipse([c - r * 0.62, c + r * 0.62, c - r * 0.46, c + r * 0.78], fill=(25, 140, 85, 170))
    img = Image.alpha_composite(img, hl.filter(ImageFilter.GaussianBlur(size * 0.004)))
    d = ImageDraw.Draw(img)
    # eyes
    for ex in (-0.36, 0.36):
        ecx, ecy, er = c + ex * r, c + 0.05 * size - r * 0.15, r * 0.26
        d.ellipse([ecx - er, ecy - er, ecx + er, ecy + er], fill='white', outline=(20, 90, 60, 255), width=max(1, size // 200))
        pr = er * 0.5
        d.ellipse([ecx - pr + er * 0.15, ecy - pr + er * 0.2, ecx + pr + er * 0.15, ecy + pr + er * 0.2], fill='black')
    # plasma orb hitting it from below-left
    ox, oy, orr = c - r * 0.82, c + r * 0.98, size * 0.04
    og = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    ImageDraw.Draw(og).ellipse([ox - orr * 2.4, oy - orr * 2.4, ox + orr * 2.4, oy + orr * 2.4], fill=(128, 232, 255, 160))
    img = Image.alpha_composite(img, og.filter(ImageFilter.GaussianBlur(size * 0.02)))
    d = ImageDraw.Draw(img)
    d.ellipse([ox - orr, oy - orr, ox + orr, oy + orr], fill=(200, 248, 255, 255))
    return img

BG_IN, BG_OUT = (45, 60, 130), (8, 10, 32)

def full_icon(size, rounded=False):
    bg = radial(size, BG_IN, BG_OUT).convert('RGBA')
    stars(bg, seed=size)
    fg = foreground(size)
    # scale the spore up a bit for the legacy icon (no safe-zone crop)
    big = fg.resize((int(size * 1.25), int(size * 1.25)), Image.LANCZOS)
    off = (size - big.size[0]) // 2
    bg.alpha_composite(big, (off, off))
    if rounded:
        mask = Image.new('L', (size, size), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, size - 1, size - 1], radius=size * 0.22, fill=255)
        out = Image.new('RGBA', (size, size), (0, 0, 0, 0))
        out.paste(bg, (0, 0), mask)
        return out
    return bg

master = full_icon(S)
fg_master = foreground(S)
bg_master = radial(S, BG_IN, BG_OUT).convert('RGBA'); stars(bg_master, seed=9)

res = f'{ROOT}/android/app/src/main/res'
for name, px in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
    full_icon(S, rounded=True).resize((px, px), Image.LANCZOS).save(f'{res}/mipmap-{name}/ic_launcher.png')
    a = int(px * 108 / 48)
    fg_master.resize((a, a), Image.LANCZOS).save(f'{res}/mipmap-{name}/ic_launcher_foreground.png')
    bg_master.resize((a, a), Image.LANCZOS).save(f'{res}/mipmap-{name}/ic_launcher_background.png')
os.makedirs(f'{res}/mipmap-anydpi-v26', exist_ok=True)
open(f'{res}/mipmap-anydpi-v26/ic_launcher.xml', 'w').write('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
''')
web = f'{ROOT}/web'
master.resize((192, 192), Image.LANCZOS).save(f'{web}/icons/Icon-192.png')
master.resize((512, 512), Image.LANCZOS).save(f'{web}/icons/Icon-512.png')
master.resize((192, 192), Image.LANCZOS).save(f'{web}/icons/Icon-maskable-192.png')
master.resize((512, 512), Image.LANCZOS).save(f'{web}/icons/Icon-maskable-512.png')
full_icon(S, rounded=True).resize((32, 32), Image.LANCZOS).save(f'{web}/favicon.png')
os.makedirs(f'{ROOT}/assets', exist_ok=True)
full_icon(S, rounded=True).save(f'{ROOT}/assets/icon.png')
print('ok')
