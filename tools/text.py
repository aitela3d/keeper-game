"""Все надписи игры и их английский перевод. Без ключей: чего не хватает в data/en.json и docs/secret/data/en.json.
list: напечатать все русские строки, secret: только тайные."""
import json, re, glob, sys
RU = re.compile('[а-яА-ЯёЁ]')
# Пояснения внутри таблиц и служебные сообщения на экран не попадают.
SKIP_KEYS = {'note', 'about_file', '_', 'comment'}
SKIP_CODE = ('push_error', 'push_warning', 'print(', 'assert(')
def walk(x, out, key=''):
    if isinstance(x, dict):
        for k, v in x.items():
            if k not in SKIP_KEYS: walk(v, out, k)
    elif isinstance(x, list):
        for v in x: walk(v, out, key)
    elif isinstance(x, str) and RU.search(x): out.setdefault(x, key)
def code(path, out):
    for line in open(path, encoding='utf8'):
        s = line.strip()
        if s.startswith('#') or any(k in s for k in SKIP_CODE): continue
        for m in re.finditer(r'"((?:[^"\\]|\\.)*)"', re.sub(r'\s#[^"]*$', '', line)):
            t = m.group(1).replace('\\n', '\n').replace('\\u00a0', '\u00a0').replace('\\"', '"')
            if RU.search(t) and 'АБВГД' not in t: out.setdefault(t, path)
def gather(secret):
    out = {}
    base = 'docs/secret/' if secret else ''
    for f in sorted(glob.glob(base + 'data/*.json')):
        if f.endswith('en.json'): continue
        d = json.load(open(f, encoding='utf8'))
        # Пояснение к самому файлу, а не надпись.
        if isinstance(d.get('about'), str): del d['about']
        walk(d, out)
    for f in sorted(glob.glob(base + 'src/**/*.gd', recursive=True)):
        if '/dev/' not in f: code(f, out)
    return out
if __name__ == '__main__':
    bad = 0
    for secret in (False, True):
        all_ = gather(secret); p = ('docs/secret/' if secret else '') + 'data/en.json'
        if 'list' in sys.argv and not secret or 'secret' in sys.argv and secret:
            for k, v in all_.items(): print(json.dumps(k, ensure_ascii=False), '' if v == 'text' else v.split('/')[-1])
            continue
        if len(sys.argv) > 1: continue
        try: en = json.load(open(p, encoding='utf8'))
        except FileNotFoundError: en = {}
        miss = [k for k in all_ if k not in en]; extra = [k for k in en if k not in all_]
        for k in all_:
            if k in en and k != 'Русский' and (RU.search(en[k]) or re.findall(r'%[-+.\d]*[a-z%]', k) != re.findall(r'%[-+.\d]*[a-z%]', en[k])): miss.append(k)
        bad += len(miss)
        print(('тайные' if secret else 'обычные'), 'строк', len(all_), 'не переведено или не сходится', len(miss), 'лишних', len(extra))
        if not secret: [print('  нет:', json.dumps(k, ensure_ascii=False)) for k in miss[:40]]; [print('  лишняя:', k) for k in extra[:10]]
    sys.exit(bad > 0)
