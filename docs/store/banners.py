import sys; sys.path.insert(0, '/private/tmp/claude-501/s/962054594792/scratchpad/store')
from compose import *
ICON = Image.open('/Users/aliabdurahmanli/Desktop/Asteria/mobile/assets/icon/app_icon.png').convert('RGBA')

def brand(img, x, y, scale, anchor_center=False):
    d = ImageDraw.Draw(img)
    isz = int(150 * scale)
    ic = rounded(ICON.resize((isz, isz), Image.LANCZOS), int(isz * 0.225))
    f = font('serif', int(78 * scale))
    label = 'H E S P E R I S'
    tw = d.textlength(label, font=f)
    total = isz + int(30 * scale) + tw
    if anchor_center: x = int(x - total / 2)
    img.alpha_composite(ic, (x, y))
    d.text((x + isz + int(30 * scale), y + isz / 2), label, font=f, fill=GOLD, anchor='lm')

def fan(img, shots, cx, top, pw, spread, tilt):
    n = len(shots)
    for k, i in enumerate([0, 2, 1][:n] if n == 3 else range(n)):
        p = phone(f'{BASE}/raw/{shots[i]}.png', pw if i == 1 else int(pw * 0.86))
        off = (i - (n - 1) / 2)
        p = p.rotate(-off * tilt, expand=True, resample=Image.BICUBIC)
        x = int(cx + off * spread - p.width / 2)
        y = int(top + (0 if i == 1 else pw * 0.12))
        shadowed(img, p, (x, y), blur=40)

def horizontal(W=1920, H=1080, name='banner_1920x1080'):
    img = background(W, H, seed=11)
    d = ImageDraw.Draw(img)
    s = H / 1080
    brand(img, int(120 * s), int(170 * s), 0.75 * s)
    size = int(104 * s); y = int(360 * s)
    for ln in [[('Your sky,', 0)], [('your ', 0), ('ritual', 1)]]:
        x = int(120 * s)
        for t, it in ln:
            f = font('serif_i' if it else 'serif', size)
            d.text((x, y), t, font=f, fill=GOLD if it else WHITE); x += d.textlength(t, font=f)
        y += int(size * 1.08)
    sf = font('sans', int(36 * s))
    for line in ['Daily horoscopes, birth chart, tarot', 'and moon rituals in one calm app.']:
        y += int(12 * s); d.text((int(120 * s), y + int(20 * s)), line, font=sf, fill=LAV); y += int(44 * s)
    fan(img, ['natal', 'today', 'tarot'], int(W * 0.72), int(150 * s), int(430 * s), int(300 * s), 8)
    img.convert('RGB').save(f'{BASE}/out/{name}.png')

def vertical(W=1080, H=1920):
    img = background(W, H, seed=12)
    d = ImageDraw.Draw(img)
    brand(img, W // 2, 150, 0.75, anchor_center=True)
    size = 112; y = 340
    for ln in [[('Your sky,', 0)], [('your ', 0), ('ritual', 1)]]:
        rich_line(d, ln, size, W / 2, y, W); y += int(size * 1.08)
    d.text((W / 2, y + 30), 'Horoscopes · Birth chart · Tarot · Moon rituals', font=font('sans', 34), fill=LAV, anchor='ma')
    fan(img, ['natal', 'today', 'tarot'], W // 2, 760, 470, 300, 8)
    img.convert('RGB').save(f'{BASE}/out/banner_1080x1920.png')

def play_feature(W=1024, H=500):
    img = background(W, H, seed=13)
    d = ImageDraw.Draw(img)
    brand(img, 60, 70, 0.42)
    y = 170
    for ln in [[('Your sky,', 0)], [('your ', 0), ('ritual', 1)]]:
        x = 60
        for t, it in ln:
            f = font('serif_i' if it else 'serif', 66)
            d.text((x, y), t, font=f, fill=GOLD if it else WHITE); x += d.textlength(t, font=f)
        y += 72
    d.text((60, y + 20), 'Horoscopes · Birth chart · Tarot', font=font('sans', 24), fill=LAV)
    fan(img, ['natal', 'today', 'tarot'], 770, 40, 230, 165, 8)
    img.convert('RGB').save(f'{BASE}/out/google_play_feature_1024x500.png')

horizontal(); vertical(); play_feature()
print('ok')
