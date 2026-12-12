import glob, random, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

BASE = '/private/tmp/claude-501/s/962054594792/scratchpad/store'
F = {k: glob.glob(f'{BASE}/fonts/{p}*')[0] for k, p in {
    'serif': 'CormorantGaramond_500_', 'serif_i': 'CormorantGaramond_500italic',
    'sans': 'Inter_regular', 'sans_m': 'Inter_500', 'sans_b': 'Inter_600'}.items()}
GOLD = (230, 201, 138); WHITE = (244, 240, 255); LAV = (167, 159, 194)
TOP = (34, 26, 72); BOTTOM = (10, 8, 22)

def font(k, s): return ImageFont.truetype(F[k], s)

def background(w, h, seed=1):
    img = Image.new('RGB', (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / h
        d.line([(0, y), (w, y)], fill=tuple(int(TOP[i] * (1 - t) + BOTTOM[i] * t) for i in range(3)))
    # soft glow
    glow = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    r = int(min(w, h) * 0.55)
    gd.ellipse([w // 2 - r, int(h * 0.05) - r // 2, w // 2 + r, int(h * 0.05) + r * 3 // 2], fill=(120, 90, 200, 70))
    glow = glow.filter(ImageFilter.GaussianBlur(r // 3))
    img = Image.alpha_composite(img.convert('RGBA'), glow)
    d = ImageDraw.Draw(img)
    rnd = random.Random(seed)
    for _ in range(int(w * h / 9000)):
        x, y = rnd.randrange(w), rnd.randrange(h)
        s = rnd.choice([1, 1, 1, 2, 2, 3])
        a = rnd.randrange(60, 220)
        c = GOLD if rnd.random() < 0.15 else (230, 225, 255)
        d.ellipse([x, y, x + s, y + s], fill=c + (a,))
    return img

def rich_line(d, segs, size, cx, y, img_w):
    parts = [(t, font('serif_i' if it else 'serif', size), GOLD if it else WHITE) for t, it in segs]
    total = sum(d.textlength(t, font=f) for t, f, _ in parts)
    x = cx - total / 2
    for t, f, c in parts:
        d.text((x, y), t, font=f, fill=c)
        x += d.textlength(t, font=f)

def rounded(img, r):
    m = Image.new('L', img.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, img.size[0] - 1, img.size[1] - 1], r, fill=255)
    out = Image.new('RGBA', img.size, (0, 0, 0, 0)); out.paste(img, (0, 0), m)
    return out

def phone(shot, width):
    s = Image.open(shot).convert('RGBA')
    h = int(s.height * width / s.width)
    s = s.resize((width, h), Image.LANCZOS)
    s = rounded(s, int(width * 0.115))
    bezel = int(width * 0.028)
    frame = Image.new('RGBA', (width + 2 * bezel, h + 2 * bezel), (0, 0, 0, 0))
    fd = ImageDraw.Draw(frame)
    fd.rounded_rectangle([0, 0, frame.width - 1, frame.height - 1], int(width * 0.14), fill=(20, 16, 36, 255), outline=(110, 96, 150, 255), width=4)
    frame.alpha_composite(s, (bezel, bezel))
    return frame

def shadowed(base, item, pos, blur=60):
    sh = Image.new('RGBA', base.size, (0, 0, 0, 0))
    m = Image.new('RGBA', item.size, (0, 0, 0, 170)); m.putalpha(item.getchannel('A').point(lambda a: int(a * 0.7)))
    sh.alpha_composite(m, (pos[0], pos[1] + 40))
    sh = sh.filter(ImageFilter.GaussianBlur(blur))
    base.alpha_composite(sh); base.alpha_composite(item, pos)

SLIDES = [
    ('today', [[('Your daily ', 0), ('ritual', 1)]], 'A personal message from the sky, every morning'),
    ('horoscope', [[('Horoscopes from', 0)], [('the ', 0), ('real sky', 1)]], 'Daily, weekly and monthly, written for your sign'),
    ('natal', [[('Your ', 0), ('birth chart', 1)], [('decoded', 0)]], 'Planets, houses and aspects from a precise ephemeris'),
    ('tarot', [[('Tarot that ', 0), ('speaks', 1)], [('to you', 0)]], '78 cards, classic spreads and deeper readings'),
    ('cosmos', [[('Love, career,', 0)], [('energy', 1)]], 'Daily ratings, lucky colour, number and time'),
    ('ritual', [[('Move with', 0)], [('the ', 0), ('moon', 1)]], 'Intentions, affirmations and Full Moon rituals'),
]

def slide(i, name, lines, sub, W=1320, H=2868):
    img = background(W, H, seed=i + 3)
    d = ImageDraw.Draw(img)
    size = int(W * 0.105)
    y = int(H * 0.075)
    for ln in lines:
        rich_line(d, ln, size, W / 2, y, W); y += int(size * 1.08)
    sf = font('sans', int(W * 0.036))
    y += int(size * 0.25)
    d.text((W / 2, y), sub, font=sf, fill=LAV, anchor='ma')
    pw = int(W * 0.76)
    ph = phone(f'{BASE}/raw/{name}.png', pw)
    top = int(H * 0.075) + 2 * int(size * 1.08) + int(size * 0.25) + int(W * 0.036) + int(H * 0.06)
    shadowed(img, ph, ((W - ph.width) // 2, top))
    img.convert('RGB').save(f'{BASE}/out/iphone69_{i+1:02d}_{name}.png')

if __name__ == '__main__':
    for i, s in enumerate(SLIDES): slide(i, *s)
print('ok')
