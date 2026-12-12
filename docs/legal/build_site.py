#!/usr/bin/env python3
"""Builds the static pages of easiergoods.store (home, support, legal) from docs/legal/*.md.

    python3 docs/legal/build_site.py <out_dir>

English is the root version (/, /support, /privacy, /terms); other languages live under
/<lang>/. Upload <out_dir> to /var/www/easiergoods/public on the server.
"""
import html
import os
import re
import sys

LANGS = ['en', 'az', 'ru', 'tr']
PAGES = ['home', 'support', 'privacy', 'terms']
HERE = os.path.dirname(os.path.abspath(__file__))


def inline(text):
    text = html.escape(text, quote=False)
    text = re.sub(r'\[([^\]]+)\]\(([^)]+)\)', r'<a href="\2">\1</a>', text)
    text = re.sub(r'\*\*([^*]+)\*\*', r'<strong>\1</strong>', text)
    text = re.sub(r'(?<![\w*])_([^_]+)_(?!\w)', r'<em>\1</em>', text)
    return text


def to_html(md):
    out, para, lst, table = [], [], None, []

    def flush():
        nonlocal para, lst, table
        if para:
            out.append('<p>' + inline(' '.join(para)) + '</p>')
            para = []
        if lst:
            tag, items = lst
            out.append(f'<{tag}>' + ''.join(f'<li>{inline(i)}</li>' for i in items) + f'</{tag}>')
            lst = None
        if table:
            rows = [[c.strip() for c in r.strip('|').split('|')] for r in table if not re.match(r'^\|[\s|:-]+\|$', r)]
            head, body = rows[0], rows[1:]
            out.append('<div class="table"><table><thead><tr>' + ''.join(f'<th>{inline(c)}</th>' for c in head) + '</tr></thead><tbody>'
                       + ''.join('<tr>' + ''.join(f'<td>{inline(c)}</td>' for c in r) + '</tr>' for r in body) + '</tbody></table></div>')
            table = []

    for line in md.splitlines():
        s = line.strip()
        if not s:
            flush()
        elif s.startswith('|'):
            if para or lst:
                flush()
            table.append(s)
        elif m := re.match(r'^(#{1,3})\s+(.*)', s):
            flush()
            n = len(m.group(1))
            out.append(f'<h{n}>{inline(m.group(2))}</h{n}>')
        elif m := re.match(r'^[-*]\s+(.*)', s):
            if para or table:
                flush()
            if not lst or lst[0] != 'ul':
                flush()
                lst = ('ul', [])
            lst[1].append(m.group(1))
        elif m := re.match(r'^\d+\.\s+(.*)', s):
            if para or table:
                flush()
            if not lst or lst[0] != 'ol':
                flush()
                lst = ('ol', [])
            lst[1].append(m.group(1))
        else:
            if lst or table:
                flush()
            para.append(s)
    flush()
    return '\n'.join(out)


CSS = """
:root{color-scheme:dark}
body{margin:0;background:#0d0b1a;color:#e9e4f5;font:16px/1.65 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif}
main{max-width:760px;margin:0 auto;padding:32px 20px 64px}
nav{display:flex;gap:14px;justify-content:space-between;align-items:center;margin-bottom:28px;font-size:14px}
nav .brand{font-family:Georgia,serif;font-size:20px;color:#e8c77a;text-decoration:none;letter-spacing:.5px}
nav .langs a{color:#a99fc4;text-decoration:none;margin-left:10px}
nav .langs a.on{color:#e8c77a;font-weight:600}
h1{font-family:Georgia,serif;font-weight:400;font-size:32px;line-height:1.25;margin:0 0 8px}
h2{font-size:19px;margin:32px 0 8px;color:#e8c77a}
h3{font-size:16px;margin:22px 0 4px;color:#f4f0ff}
a{color:#c9b6ff}
em{color:#a99fc4}
.table{overflow-x:auto}
table{border-collapse:collapse;width:100%;font-size:14px;margin:8px 0}
th,td{border:1px solid #2c2647;padding:8px 10px;text-align:left;vertical-align:top}
th{background:#1a1630}
footer{margin-top:48px;font-size:13px;color:#7d7499}
footer a{color:#a99fc4}
"""

TITLES = {
    'privacy': {'en': 'Privacy Policy', 'az': 'Məxfilik siyasəti', 'ru': 'Политика конфиденциальности', 'tr': 'Gizlilik Politikası'},
    'terms': {'en': 'Terms of Use', 'az': 'İstifadə şərtləri', 'ru': 'Условия использования', 'tr': 'Kullanım Koşulları'},
    'support': {'en': 'Support', 'az': 'Dəstək', 'ru': 'Поддержка', 'tr': 'Destek'},
    'home': {'en': 'Your sky, your ritual', 'az': 'Sənin səman, sənin ritualın', 'ru': 'Твоё небо, твой ритуал', 'tr': 'Senin gökyüzün, senin ritüelin'},
}


def url(lang, page):
    if page == 'home':
        return '/' if lang == 'en' else f'/{lang}/'
    return f'/{page}' if lang == 'en' else f'/{lang}/{page}'


def path(lang, page):
    """File the page is written to (nginx serves /x from x.html, / from index.html)."""
    return url(lang, page).lstrip('/') + ('index.html' if page == 'home' else '.html')


def render(lang, page, body):
    langs = ''.join(f'<a class="{"on" if l == lang else ""}" href="{url(l, page)}" hreflang="{l}">{l.upper()}</a>' for l in LANGS)
    links = ' · '.join(f'<a href="{url(lang, p)}">{TITLES[p][lang]}</a>' for p in ('support', 'privacy', 'terms') if p != page)
    alt = ''.join(f'<link rel="alternate" hreflang="{l}" href="https://easiergoods.store{url(l, page)}">' for l in LANGS)
    return f"""<!DOCTYPE html>
<html lang="{lang}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Hesperis · {TITLES[page][lang]}</title><meta name="description" content="Hesperis: horoscopes, birth chart, tarot and moon rituals.">{alt}
<style>{CSS}</style></head>
<body><main>
<nav><a class="brand" href="{url(lang, 'home')}">Hesperis</a><span class="langs">{langs}</span></nav>
{body}
<footer>{links} · <a href="mailto:abdurahmanliali2@gmail.com">abdurahmanliali2@gmail.com</a></footer>
</main></body></html>
"""


def main(out):
    for lang in LANGS:
        for page in PAGES:
            src = os.path.join(HERE, f'{page}.{lang}.md')
            with open(src, encoding='utf-8') as f:
                body = to_html(f.read())
            dest = os.path.join(out, path(lang, page))
            os.makedirs(os.path.dirname(dest) or out, exist_ok=True)
            with open(dest, 'w', encoding='utf-8') as f:
                f.write(render(lang, page, body))
            print(dest)


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else 'site')
